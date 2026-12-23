using System;
using System.IO;
using System.Collections.Generic;
using System.Linq;
using Newtonsoft.Json.Linq;
using UnityEngine;
using static UnityEngine.Mathf;

namespace Plotik
{
    public sealed partial class Voyage : MonoBehaviour
    {
        sealed class Instance
        {
            public GameObject Obj;
            public Vector3 Target;
            public bool Afloat;
            public string Kind;
        }
        Rules rules;
        Camera eye;
        OceanLight sun;
        Shipyard models;
        Islands terrain;
        GameObject menu,crew,ghost;
        Ambience sound;
        readonly Dictionary<string,Instance> objects=new Dictionary<string,Instance>();
        JObject state,items,recipes,plans;
        JArray islands;
        JToken Me=>state?["me"];
        JToken Bag=>Me?["bag"];
        string[] builds,crafts;
        readonly string[] food={"water","fruit","meal","herb"};
        string address,password,nick,notice="",error="",chat="",seedText="72";
        string blueprint="";
        int plan=-1,rot,craft,slot=1,mode=1;
        bool lite,ru,joining,third,pack,map,paused,photo,typing;
        float heading,pitch=11,clock,nextMove,nextWorld,level,sensitivity,zoom;
        Vector3 focus;
        static bool Down(KeyCode key)=>Input.GetKey(key);
        static bool Press(KeyCode key)=>Input.GetKeyDown(key);
        string T(string a,string b)=>ru?a:b;
        static Vector3 Position(JToken p)=>new Vector3((float)p["x"],(float)p["y"],-(float)p["z"]);
        static string Env(string key,string alt)=>Environment.GetEnvironmentVariable("PLOTIK_"+key)??alt;

        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
        static void Boot()
        {
            if(FindAnyObjectByType<Voyage>()!=null)return;
            foreach(var c in Camera.allCameras)c.gameObject.SetActive(false);
            foreach(var light in FindObjectsByType<Light>(FindObjectsSortMode.None))light.enabled=false;
            new GameObject("PLOTIK").AddComponent<Voyage>();
        }

        void Awake()
        {
            var args=Environment.GetCommandLineArgs();
            ru=!args.Contains("--en") && (args.Contains("--ru")||PlayerPrefs.GetInt("ru",1)==1);
            nick=Env("NICK","Skipper");
            if(string.IsNullOrWhiteSpace(nick))nick="Skipper";
            address=Env("IP","127.0.0.1");
            if(string.IsNullOrWhiteSpace(address))address="127.0.0.1";
            password=Env("PASSWORD","");
            bool oldMac=Application.platform==RuntimePlatform.OSXPlayer &&
                System.Runtime.InteropServices.RuntimeInformation.ProcessArchitecture==System.Runtime.InteropServices.Architecture.X64;
            lite=args.Contains("--safe")||PlayerPrefs.GetInt("lite",oldMac||SystemInfo.graphicsMemorySize<3000?1:0)==1;
            level=PlayerPrefs.GetFloat("audio",.56f);
            sensitivity=PlayerPrefs.GetFloat("mouse",2.4f);
            zoom=PlayerPrefs.GetFloat("fov",69);
            Application.runInBackground=true;
            var cam=new GameObject("Helm");
            eye=cam.AddComponent<Camera>();
            eye.tag="MainCamera";
            cam.AddComponent<AudioListener>();
            sound=cam.AddComponent<Ambience>();
            sun=cam.AddComponent<OceanLight>();
            sun.Setup(lite);
            sun.Exposure=PlayerPrefs.GetFloat("exposure",1);
            models=new Shipyard();
            menu=new GameObject("At anchor");
            for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++)
                models.Place("deck",menu.transform,new Vector3(i*2,0,j*2));
            models.Place("sail",menu.transform,new Vector3(2,0,0));
            models.Place("box",menu.transform,new Vector3(-2,0,0));
            models.Place("rail",menu.transform,new Vector3(0,0,2));
            models.Place("lamp",menu.transform,new Vector3(-2,0,2));
            models.Place("still",menu.transform,new Vector3(2,0,-2));
            models.Place("crop",menu.transform,new Vector3(0,0,-2));
            terrain=new Islands(models,new JArray(new JObject {
                ["id"]=0,["type"]=0,["r"]=44,["x"]=22,["z"]=-81,["h"]=8.5,["phase"]=2}),lite);
            StartWorker();
        }

        void StartWorker()
        {
            try
            {
                string folder=Application.platform==RuntimePlatform.OSXPlayer
                    ?Path.Combine(Application.dataPath,"MacOS"):Path.GetDirectoryName(Application.dataPath);
                string file=Application.platform==RuntimePlatform.WindowsPlayer?"PlotikRules.exe":"PlotikRules";
                rules=new Rules(Env("RULES",Path.Combine(folder,file)),Env("PROJECT",null));
            }
            catch(Exception e){error=e.Message;Debug.LogException(e);}
        }
        void ClearSession()
        {
            foreach(var o in objects.Values)Destroy(o.Obj);
            objects.Clear();
            if(crew)Destroy(crew);
            if(ghost)Destroy(ghost);
            plan=-1;blueprint="";craft=rot=0;
            state=null;paused=typing=joining=pack=map=photo=false;
            menu.SetActive(true);
            terrain.Dispose();
            terrain=new Islands(models,new JArray(),lite);
            Cursor.lockState=CursorLockMode.None;
            Cursor.visible=true;
        }
        void StartVoyage(string kind)
        {
            if(!int.TryParse(seedText,out int seed))seed=72;
            joining=true;notice="";
            rules.Send(new{start=kind,slot,mode,seed,ip=address,nick,password});
        }
        void Act(string act,string item=""){ rules.Send(new{act,item,rot}); }
        void PostPreview(){rules.Send(new{preview=blueprint,rot});}

        void Track(string id,string kind,Vector3 position,float angle,bool afloat)
        {
            if(!objects.TryGetValue(id,out var entry)||entry.Kind!=kind)
            {
                if(entry!=null)Destroy(entry.Obj);
                entry=objects[id]=new Instance {Kind=kind,Obj=models.Place(kind,transform,position)};
            }
            entry.Target=position;
            entry.Afloat=afloat;
            entry.Obj.transform.localRotation=Quaternion.Euler(0,angle,0);
        }

        void Sync(JObject frame)
        {
            notice=(string)frame["notice"]??"";
            if(frame["me"]==null)
            {
                if(state!=null)ClearSession();
                if(notice!="" && !(bool)frame["joining"])joining=false;
                return;
            }
            state=frame;
            if(frame["isles"] is JArray list)
            {
                islands=list;
                plans=(JObject)frame["plans"];
                recipes=(JObject)frame["craft"];
                items=(JObject)frame["items"];
                builds=plans.Properties().Select(x=>x.Name).OrderBy(x=>x=="deck"?0:1).ToArray();
                crafts=recipes.Properties().Select(x=>x.Name).OrderBy(x=>x=="rod"?0:1).ToArray();
                terrain.Dispose();
                terrain=new Islands(models,list,lite);
                menu.SetActive(false);
                focus=Position(Me);
                heading=(float)Me["angle"]*Rad2Deg;
                joining=false;
            }
            clock=(float)frame["time"];
            if(frame["props"] is JArray props)
            {
                var ids=new HashSet<string>();
                foreach(var b in props)
                {
                    string id="p"+b[0], k=(string)b[1];
                    ids.Add(id);
                    bool animal=k=="shark"||k=="deer"||k=="boar";
                    var pt=new Vector3((float)b[2],(float)b[3],-(float)b[4]);
                    Track(id,k,pt,animal?180-(float)b[7]*Rad2Deg:-(float)b[5]*90,(bool)b[6]);
                }
                foreach(string id in objects.Keys.Where(s=>s.StartsWith("p")&&!ids.Contains(s)).ToArray())
                {Destroy(objects[id].Obj);objects.Remove(id);}
            }
            int i=0;
            foreach(var o in frame["others"])
                Track("c"+i++,"crew",new Vector3((float)o[0],(float)o[1],-(float)o[2]),(float)o[3]*Rad2Deg,false);
            while(objects.TryGetValue("c"+i,out var stale)){Destroy(stale.Obj);objects.Remove("c"+i++);}
            var g=frame["ghost"];
            if(g==null||blueprint!=(string)g[0])
            { if(ghost)Destroy(ghost);ghost=null;return; }
            if(!ghost||ghost.name!=blueprint)
            {
                if(ghost)Destroy(ghost);
                ghost=models.Place(blueprint,transform,Vector3.zero,true);
            }
            ghost.transform.SetPositionAndRotation(new Vector3((float)g[1],(float)g[2]+.025f,-(float)g[3]),
                Quaternion.Euler(0,-90*(int)g[4],0));
            var block=new MaterialPropertyBlock();
            block.SetColor("_Color",(bool)g[5]?new Color(.14f,1,.65f):new Color(1,.08f,.055f));
            ghost.GetComponent<MeshRenderer>().SetPropertyBlock(block);
        }

        void Keys()
        {
            if(typing)
            {
                if(Press(KeyCode.Escape)){ typing=false;chat=""; }
                else if(Press(KeyCode.Return))
                {
                    if(chat.Trim()!="")rules.Send(new{chat});
                    typing=false;chat="";
                }
                return;
            }
            if(Press(KeyCode.Escape))
            {
                if(pack||map){pack=map=false;}
                else if(plan>=0){plan=-1;blueprint="";PostPreview();}
                else paused=!paused;
            }
            if(paused)return;
            if(Press(KeyCode.I)){pack=!pack;map=false;}
            if(Press(KeyCode.M)){map=!map;pack=false;}
            if(Press(KeyCode.F5))Act("save");
            if(Press(KeyCode.P))Act("mark");
            if(Press(KeyCode.Return)){typing=true;return;}
            if(pack||map)return;
            heading=Repeat(heading+Input.GetAxisRaw("Mouse X")*sensitivity,360);
            pitch=Clamp(pitch-Input.GetAxisRaw("Mouse Y")*sensitivity,-83,85);
            if(Press(KeyCode.F9))photo=!photo;
            if(Press(KeyCode.V))third=!third;
            if(Press(KeyCode.H))Act("helm");
            if(Press(KeyCode.G))Act("anchor");
            if(Press(KeyCode.E))Act("use");
            if(Press(KeyCode.F))Act("fish");
            if(Press(KeyCode.X))Act("remove");
            if(Press(KeyCode.T))Act("repair");
            if(Press(KeyCode.Tab))craft=(craft+1)%crafts.Length;
            if(Press(KeyCode.C))Act("craft",crafts[craft]);
            if(Press(KeyCode.R)){rot=(rot+1)%4;PostPreview();}
            if(Press(KeyCode.B)){ plan=(plan+1)%builds.Length;blueprint=builds[plan];PostPreview(); }
            if(Input.GetMouseButtonDown(1)){plan=-1;blueprint="";PostPreview();}
            if(Input.GetMouseButtonDown(0))Act(plan>=0?"build":"use",blueprint);
            for(int i=0;i<food.Length;i++)if(Press(KeyCode.Alpha1+i))Act("eat",food[i]);
        }

        void Update()
        {
            if(Press(KeyCode.F2)){ru=!ru;PlayerPrefs.SetInt("ru",ru?1:0);}
            if(rules!=null)
            {
                while(rules.Frames.TryDequeue(out var snap))Sync(snap);
                if(rules.Fault!=null){error=rules.Fault;if(state!=null)ClearSession();}
            }
            float dt=Time.deltaTime;
            clock+=dt;
            AimAudio();
            if(state==null)
            {
                float a=Time.time*.062f;
                menu.transform.position=Vector3.up*(.55f+Sin(clock*1.3f)*.16f-Sin(clock*1.7f)*.105f);
                menu.transform.rotation=Quaternion.Euler(Sin(clock)*1.25f,0,Cos(clock)*.89f);
                eye.transform.position=new Vector3(-8+Sin(a)*3,5.5f,-11.2f);
                eye.transform.LookAt(new Vector3(-3.15f,2.4f,1.67f));
                eye.fieldOfView=38;
                sun.Weather(clock,7.23f,0);
            }
            else
            {
                Keys();
                bool free=paused||typing||pack||map;
                Cursor.lockState=free?CursorLockMode.None:CursorLockMode.Locked;
                Cursor.visible=free;
                if(Time.unscaledTime>=nextMove)
                {
                    nextMove=Time.unscaledTime+.025f;
                    int Axis(KeyCode a,KeyCode b)=>free?0:(Down(a)?1:0)-(Down(b)?1:0);
                    object[] move={Axis(KeyCode.D,KeyCode.A),Axis(KeyCode.W,KeyCode.S),heading*Deg2Rad,
                        !free&&Down(KeyCode.LeftShift),!free&&Down(KeyCode.Space),!free&&Down(KeyCode.LeftControl)};
                    rules.Send(new{move});
                }
                focus=Vector3.Lerp(focus,Position(Me),1-Exp(-23*dt));
                float bounce=Sin(clock*10)*.029f*((bool)Me["moving"]?1:0);
                if(third&&!crew)crew=models.Place("crew",transform,focus);
                if(crew){crew.SetActive(third);crew.transform.SetPositionAndRotation(focus+Vector3.up*bounce,Quaternion.Euler(0,heading,0));}
                eye.transform.rotation=Quaternion.Euler(pitch,heading,0);
                eye.transform.position=focus+Vector3.up*(1.54f+bounce)+(third?-eye.transform.forward*3.65f+Vector3.up*.39f:Vector3.zero);
                eye.fieldOfView=Lerp(eye.fieldOfView,Down(KeyCode.Z)&&Bag["lens"]!=null?21:zoom,1-Exp(-12*dt));
                var raftLevel=WaveAtRaft();
                foreach(var o in objects.Values)
                {
                    var t=o.Obj.transform;
                    var dest=o.Target;
                    if(o.Afloat)dest.y=raftLevel+.55f;
                    t.position=Vector3.Lerp(t.position,dest,1-Exp(-(o.Afloat?21:15)*dt));
                }
                sun.Weather(clock,(float)state["sun"],(int)state["weather"]);
            }
            if(Time.time>=nextWorld){terrain.Update(eye.transform.position);nextWorld=Time.time+.135f;}
        }
        float WaveAtRaft()
        {
            var r=state["raft"];
            float x=(float)r["x"], z=(float)r["z"];
            return (Sin(.36f*x+.21f*z+clock*1.3f)*.16f+Sin(.55f*z-clock*1.7f)*.105f)*((int)state["weather"]==2?2.2f:1);
        }
        void AimAudio()
        {
            sound.Level=level;
            sound.Wet=sun.Submerged;
            sound.Weather=state==null?0:(int)state["weather"];
            sound.Walking=Me!=null && (bool)Me["moving"] && !(bool)Me["swim"];
            sound.Wood=Me?["riding"]?.Value<bool>()??false;
        }
        void OnDestroy()
        {
            rules?.Dispose();models?.Dispose();terrain?.Dispose();
            Cursor.lockState=CursorLockMode.None; Cursor.visible=true;
        }
    }
}
