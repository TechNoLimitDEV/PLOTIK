using System;
using System.Collections.Concurrent;
using System.Diagnostics;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace Plotik
{
    // One authenticated local connection per game window. Only the worker touches world files.
    public sealed class Rules : IDisposable
    {
        readonly TcpListener listener = new TcpListener(IPAddress.Loopback, 0);
        readonly Process worker;
        readonly string nonce;
        TcpClient client;
        StreamWriter writer;
        volatile bool closing;
        public volatile bool Ready;
        public volatile string Fault;
        public readonly ConcurrentQueue<JObject> Frames = new ConcurrentQueue<JObject>();

        public Rules(string exe, string project = null)
        {
            var bytes = new byte[32];
            using (var rng = RandomNumberGenerator.Create()) rng.GetBytes(bytes);
            nonce = BitConverter.ToString(bytes).Replace("-", "");
            listener.Start(1);
            var info = new ProcessStartInfo(exe) { UseShellExecute = false, CreateNoWindow = true };
            info.Arguments = "--headless " + (string.IsNullOrEmpty(project) ? "" :
                "--path \"" + project.Replace("\"", "") + "\" ") + "-- --unity";
            info.EnvironmentVariables["PLOTIK_PORT"] = ((IPEndPoint)listener.LocalEndpoint).Port.ToString();
            info.EnvironmentVariables["PLOTIK_SESSION"] = nonce;
            try { worker = Process.Start(info) ?? throw new IOException("Cannot start PlotikRules"); }
            catch { listener.Stop(); throw; }
            Task.Run(Receive);
        }

        async Task Receive()
        {
            try
            {
                var accept = listener.AcceptTcpClientAsync();
                if (await Task.WhenAny(accept, Task.Delay(18000)) != accept)
                    throw new TimeoutException("PlotikRules did not start");
                client = await accept;
                listener.Stop();
                if (closing) { client.Close(); return; }
                client.NoDelay = true;
                client.SendTimeout = 1500;
                client.ReceiveTimeout = 15000;
                using var input = new StreamReader(client.GetStream(), Encoding.UTF8);
                var hello = JObject.Parse(input.ReadLine() ?? "{}");
                if ((string)hello["token"] != nonce) throw new InvalidDataException("Worker handshake");
                writer = new StreamWriter(client.GetStream(), new UTF8Encoding(false)) { AutoFlush = true, NewLine = "\n" };
                Ready = true;
                while (input.ReadLine() is string line)
                {
                    if (line.Length > 2000000 || Frames.Count > 500) throw new IOException("Frame limit");
                    Frames.Enqueue(JObject.Parse(line));
                }
                if (!closing) Fault = "PlotikRules closed";
            }
            catch (Exception e) { if (!closing) Fault = e.Message; }
            finally { Ready = false; client?.Close(); }
        }

        public void Send(object message)
        {
            if (!Ready) return;
            try { writer.WriteLine(JsonConvert.SerializeObject(message)); }
            catch (Exception e) when (e is IOException || e is ObjectDisposedException)
            { Ready = false; Fault = e.Message; }
        }

        public void Dispose()
        {
            if (closing) return;
            closing = true;
            Send(new { quit = true });
            listener.Stop();
            client?.Close();
            if (!worker.WaitForExit(6000)) worker.Kill();
            worker.Dispose();
        }
    }
}
