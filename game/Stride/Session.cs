using System.Diagnostics;
using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Collections.Concurrent;
namespace Plotik;

/// The local rules worker is identical in offline and network sessions.
/// Each launch receives a fresh secret, inherited only by the child process.
sealed class Session : IDisposable
{
    readonly Process worker;
    readonly TcpClient peer;
    readonly StreamWriter writer;
    public readonly ConcurrentQueue<JsonElement> Frames=new();
    public volatile bool Lost;
    readonly StreamReader reader;
    public Session()
    {
        using var listener=new TcpListener(IPAddress.Loopback,0);
        listener.Start(1);
        string secret=Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
        string name=OperatingSystem.IsWindows()?"PlotikRules.exe":"PlotikRules";
        string exe=Environment.GetEnvironmentVariable("PLOTIK_RULES")??Path.Combine(AppContext.BaseDirectory,name);
        var start=new ProcessStartInfo(exe){UseShellExecute=false,CreateNoWindow=true};
        start.ArgumentList.Add("--headless");
        if(Environment.GetEnvironmentVariable("PLOTIK_PROJECT") is string project) {
            start.ArgumentList.Add("--path");start.ArgumentList.Add(project);
        }
        start.ArgumentList.Add("--");start.ArgumentList.Add("--stride");
        start.Environment["PLOTIK_PORT"]=((IPEndPoint)listener.LocalEndpoint).Port.ToString();
        start.Environment["PLOTIK_SESSION"]=secret;
        worker=Process.Start(start)??throw new InvalidOperationException("Failed to start world");
        using var limit=new CancellationTokenSource(20000);
        peer=listener.AcceptTcpClientAsync(limit.Token).AsTask().GetAwaiter().GetResult();
        peer.NoDelay=true;
        peer.ReceiveTimeout=10000;
        reader=new StreamReader(peer.GetStream(),Encoding.UTF8);
        writer=new StreamWriter(peer.GetStream(),new UTF8Encoding(false)){AutoFlush=true,NewLine="\n"};
        if(JsonSerializer.Deserialize<JsonElement>(reader.ReadLine()!).GetProperty("token").GetString()!=secret)
            throw new InvalidDataException("Local worker did not match session");
        Task.Run(Read);
    }
    void Read()
    {
        try {
            while(reader.ReadLine() is string line) {
                if(line.Length>2_000_000)break;
                Frames.Enqueue(JsonSerializer.Deserialize<JsonElement>(line));
                if(Frames.Count>1000)break;
            }
        } catch(Exception e) when (e is IOException or ObjectDisposedException or JsonException) {Console.WriteLine(e.Message);}
        finally { Lost=true; }
    }
    public void Send(object message)
    {
        if(Lost)return;
        try { writer.WriteLine(JsonSerializer.Serialize(message)); }
        catch(IOException){Lost=true;}
    }
    public void Dispose()
    {
        Send(new {quit=true});
        if(!worker.WaitForExit(6000))worker.Kill();
        peer.Dispose();
        worker.Dispose();
    }
}
