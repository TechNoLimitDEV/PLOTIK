using System;
using System.Linq;
using System.Threading;
using Newtonsoft.Json.Linq;
using Plotik;
class Integration
{
    static JObject Read(Rules r, Func<JObject,bool> predicate)
    {
        for(int i=0;i<1000;i++)
        {
            if(r.Fault!=null)throw new Exception(r.Fault);
            while(r.Frames.TryDequeue(out var f)) if(predicate(f))return f;
            Thread.Sleep(12);
        }
        throw new TimeoutException();
    }
    static void Main(string[] args)
    {
        for(int run=0;run<2;run++)
        {
            using var rules=new Rules(args[0],args[1]);
            Read(rules,f=>f["joining"]!=null);
            rules.Send(new{start="solo",slot=4,mode=1,seed=154,nick="Фёдор"});
            var intro=Read(rules,f=>f["isles"]!=null);
            if(intro["isles"].Count()!=20 || (int)intro["plans"]["lamp"]["iron"]!=1 ||
                (string)intro["me"]["nick"]!="Фёдор")throw new Exception("Invalid handshake");
            if(run==0){
                rules.Send(new{act="craft",item="rod"});
                rules.Send(new{preview="lamp",rot=2});
                Read(rules,f=>f["ghost"]!=null&&(bool)f["ghost"][5]&&(int)f["ghost"][4]==2);
                rules.Send(new{act="build",item="lamp",rot=2});
                Read(rules,f=>f["ghost"]!=null&&!(bool)f["ghost"][5]);
                rules.Send(new{act="save"});
                Read(rules,f=>(string)f["notice"]=="saved");
            }
            var frame=Read(rules,f=>f["props"]!=null&&f["props"].Count(x=>(string)x[1]=="lamp")==2);
            if((int)frame["me"]["bag"]["rod"]!=24)throw new Exception("Inventory lost");
        }
        Console.WriteLine("C# worker session, preview, construction, inventory and reload passed");
    }
}
