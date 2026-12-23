using Stride.Core.Mathematics;
using Stride.Engine;
using Stride.Input;
using Stride.Rendering;
using System.Text.Json;
using V=Stride.Core.Mathematics.Vector3;
using static System.MathF;
namespace Plotik;

sealed class Play(Game game,Scene scene,Entity camera,Session session,Sea sea,Material paint)
{
    readonly Dictionary<string,Entity> objects=[];
    readonly Dictionary<string,Model> models=[];
    readonly Dictionary<string,V> targets=[];
    readonly string[] plans=["deck","sail","still","net","box","fire","bed","lamp","crop","wall","rail","window","roof","steel","motor"];
    readonly string[] tools=["rod","spear","lens"];
    readonly string[] slots=["water","fruit","meal","herb"];
    int plan=-1,rot,craft=0,mode=1,slot=1;
    bool started,playing,inventory,map,third;
    float angle,pitch=-.24f,now,sendIn;
    string notice="";
    int testFrames=0;
    int shot=0;
    bool photo=false;
    V focus;
    JsonElement state;
    JsonElement[] islands=[];
    static float F(JsonElement v,string name)=>v.GetProperty(name).GetSingle();
    static V Pos(JsonElement v)=>new(F(v,"x"),F(v,"y"),F(v,"z"));
    bool Click(Keys key)=>game.Input.IsKeyPressed(key);
    bool Down(Keys key)=>game.Input.IsKeyDown(key);
    void Hud(int x,int y,string text)=>game.DebugTextSystem.Print(text,new Int2(x,y));
    void Act(string act,string item="")=>session.Send(new{act,item,rot});
    void Spawn(string id,string type,V point,float rotation,Func<Surface> geometry)
    {
        if(!objects.TryGetValue(id,out var entity))
        {
            if(!models.TryGetValue(type,out var model))
            {
                model=geometry().Bake(game,paint);
                models[type]=model;
            }
            entity=new Entity(id){new ModelComponent(model)};
            entity.Transform.Position=point;
            objects[id]=entity;
            scene.Entities.Add(entity);
        }
        targets[id]=point;
        entity.Transform.Rotation=Quaternion.RotationY(rotation);
    }
    void Remove(string id)
    {
        if(objects.Remove(id,out var e))scene.Entities.Remove(e);
        targets.Remove(id);
    }
    void Mirror(JsonElement packet)
    {
        notice=packet.GetProperty("notice").GetString()??"";
        if(!packet.TryGetProperty("me",out var p))
        {
            if(playing||notice!="") started=playing=false;
            return;
        }
        state=packet;
        if(!playing){
            angle=F(p,"angle");
            focus=Pos(p);
            game.Input.LockMousePosition(true);
            game.IsMouseVisible=false;
        }
        playing=true;
        now=F(packet,"time");
        if(packet.TryGetProperty("isles",out var list))islands=list.EnumerateArray().ToArray();
        if(packet.TryGetProperty("props",out var props)){
            var ids=new HashSet<string>();
            foreach(var b in props.EnumerateArray())
            {
                string id="p"+b[0].GetString(),kind=b[1].GetString()!;
                ids.Add(id);
                Spawn(id,kind,new(b[2].GetSingle(),b[3].GetSingle(),b[4].GetSingle()),-b[5].GetSingle()*PI/2,()=>Archipelago.Prop(kind));
            }
            foreach(string k in objects.Keys.Where(k=>k.StartsWith('p')&&!ids.Contains(k)).ToArray()) Remove(k);
        }
        int count=0;
        foreach(var b in packet.GetProperty("others").EnumerateArray())
            Spawn("crew"+count++,"crew",new(b[0].GetSingle(),b[1].GetSingle(),b[2].GetSingle()),-b[3].GetSingle(),Archipelago.Sailor);
        while(objects.ContainsKey("crew"+count))Remove("crew"+count++);
        foreach(var a in islands)
        {
            V pos=new(F(a,"x"),0,F(a,"z"));
            string id="isle"+a.GetProperty("id");
            if(V.Distance(pos,Pos(p))<480+F(a,"r"))
                Spawn(id,id,pos,0,()=>Archipelago.Island(F(a,"r"),F(a,"h"),F(a,"phase"),(int)F(a,"type"),(int)F(a,"id")+72));
            else Remove(id);
        }
    }
    public void Step(float dt,string[] args)
    {
        while(session.Frames.TryDequeue(out var packet)) Mirror(packet);
        if(Click(Keys.Escape)){game.Exit();return;}
        if(session.Lost) {Hud(22,22,"Session closed. Esc - quit.");return;}
        if(!playing)
        {
            Hud(54,58,"P L O T I K    /    STRIDE    /    ALPHA");
            Hud(54,103,"[Enter] Sail solo     [H] Host a world     [J] Join server");
            Hud(54,138,$"[Tab] World {slot}          [M] {new[]{"Creative","Survival","Hard"}[mode]} (new world)");
            Hud(54,172,"[Esc] Exit        "+(started?"Connecting...":notice));
            if(Click(Keys.Tab))slot=slot%5+1;
            if(Click(Keys.M))mode=(mode+1)%3;
            if(!started&&(Click(Keys.Enter)||Click(Keys.H)||Click(Keys.J)||args.Contains("--solo"))){
                string start=Click(Keys.J)?"client":Click(Keys.H)?"host":"solo";
                session.Send(new{start,slot,mode,seed=72+slot,ip=Environment.GetEnvironmentVariable("PLOTIK_IP")??"127.0.0.1"});
                started=true;
            }
            return;
        }
        var me=state.GetProperty("me");
        var bag=me.GetProperty("bag");
        var player=Pos(me);
        float blend=1-Exp(-16*dt);
        focus=V.Distance(focus,player)>4?player:V.Lerp(focus,player,blend);
        foreach(var (id,e) in objects)e.Transform.Position=V.Lerp(e.Transform.Position,targets[id],blend);
        angle+=game.Input.MouseDelta.X*2.35f+(Down(Keys.Right)?dt*1.6f:0)-(Down(Keys.Left)?dt*1.6f:0);
        pitch=Math.Clamp(pitch-game.Input.MouseDelta.Y*2.35f+(Down(Keys.Up)?dt:0)-(Down(Keys.Down)?dt:0),-1.42f,1.42f);
        bool test=args.Contains("--playtest");
        if(Click(Keys.V))third=!third;
        if(Click(Keys.F9))photo=!photo;
        if(test){
            testFrames++;
            photo=true;
            if(testFrames==2)Act("craft","rod");
            if(testFrames==5)Act("save");
            if(testFrames==8&&bag.TryGetProperty("rod",out _))shot=1;
            if(testFrames==16)shot=2;
            if(testFrames==24)shot=3;
            if(testFrames==28){
                if(!bag.TryGetProperty("rod",out _))throw new Exception("Craft not replicated");
                Console.WriteLine("STRIDE_SESSION_OK");
                game.Exit();
            }
            if(shot>0){
                Console.WriteLine("CAPTURE "+new[]{"","deck","frame","shore"}[shot]);
                Thread.Sleep(2100);
                shot=0;
            }
        }
        if(third)Spawn("self","crew",focus,-angle,Archipelago.Sailor);
        else Remove("self");
        camera.Transform.Rotation=Quaternion.RotationYawPitchRoll(-angle,pitch,0);
        camera.Transform.Position=focus+V.UnitY*1.54f+(third?new V(-Sin(angle)*4,1.1f,Cos(angle)*4):V.Zero);
        camera.Get<CameraComponent>().VerticalFieldOfView=Down(Keys.Z)&&bag.TryGetProperty("lens",out _)?22:69;
        if(test){
            if(testFrames<=8){
                camera.Transform.Position=new(-.42f,2.38f,2.23f);
                camera.Transform.Rotation=Quaternion.RotationYawPitchRoll(.01f,-.175f,0);
            } else if(testFrames<=16){
                camera.Transform.Position=new(4.1f,3.8f,10.6f);
                camera.Transform.Rotation=Quaternion.RotationYawPitchRoll(.30f,-.125f,0);
                camera.Get<CameraComponent>().VerticalFieldOfView=53;
            } else {
                camera.Transform.Position=new(7,3.65f,-28);
                camera.Transform.Rotation=Quaternion.RotationYawPitchRoll(.26f,.03f,0);
            }
        }
        sendIn-=dt;
        if(sendIn<=0){
            sendIn=1f/40;
            object[] move=[(Down(Keys.D)?1:0)-(Down(Keys.A)?1:0),(Down(Keys.W)?1:0)-(Down(Keys.S)?1:0),angle,Down(Keys.LeftShift),Down(Keys.Space),Down(Keys.LeftCtrl)];
            session.Send(new{move});
        }
        if(Click(Keys.H))Act("helm");
        if(Click(Keys.G))Act("anchor");
        if(Click(Keys.E))Act("use");
        if(Click(Keys.F))Act("fish");
        if(Click(Keys.X))Act("remove");
        if(Click(Keys.T))Act("repair");
        if(Click(Keys.R))rot=(rot+1)%4;
        if(Click(Keys.B))plan=(plan+1)%plans.Length;
        if(game.Input.IsMouseButtonPressed(MouseButton.Right))plan=-1;
        if(game.Input.IsMouseButtonPressed(MouseButton.Left)){
            if(plan>=0)Act("build",plans[plan]);else Act("use");
        }
        if(Click(Keys.I))inventory=!inventory;
        if(Click(Keys.Tab))craft=(craft+1)%tools.Length;
        if(Click(Keys.C))Act("craft",tools[craft]);
        if(Click(Keys.M))map=!map;
        if(Click(Keys.P))Act("mark");
        if(Click(Keys.F5))Act("save");
        Keys[] hot=[Keys.D1,Keys.D2,Keys.D3,Keys.D4];
        for(int i=0;i<4;i++)if(Click(hot[i]))Act("eat",slots[i]);
        now+=dt;
        sea.Update(camera.Transform.Position,now,F(state,"weather")==2);
        game.Window.Title=$"PLOTIK    /    {player.X:F0}, {player.Z:F0}    /    {F(state,"sun"):F1} h";
        if(photo)return;
        Hud(20,18,$"HP {F(me,"hp"):F0}    Food {F(me,"food"):F0}    Water {F(me,"drink"):F0}    O2 {F(me,"air"):F0}    {F(me,"temp"):F1} C");
        Hud(20,40,$"[H] steer  [G] anchor  [V] view  [F] fish  [I] pack  [M] map   [F5] save");
        Hud(20,62,$"[E] {state.GetProperty("target")}    [B] {(plan<0?"build":plans[plan])}   [Tab] {tools[craft]}  [C] craft    {notice}");
        if(inventory){
            int y=100;
            foreach(var kv in bag.EnumerateObject())Hud(20,y+=20,$"{kv.Name}   {kv.Value}");
            Hud(20,y+35,"1 Water   2 Mango   3 Roast   4 Aloe");
        }
        if(map){
            Hud(340,118,"N     |    1 square = 1 km    [P] add mark");
            foreach(var island in islands)
                if(me.GetProperty("seen").EnumerateArray().Any(id=>id.GetSingle()==F(island,"id")))
                    Hud(560+(int)(F(island,"x")*.05f),345+(int)(F(island,"z")*.05f),"o");
            foreach(var pin in me.GetProperty("marks").EnumerateArray())
                Hud(560+(int)(pin[0].GetSingle()*.05f),345+(int)(pin[1].GetSingle()*.05f),"*");
            Hud(560+(int)(player.X*.05f),345+(int)(player.Z*.05f),"+");
        }
    }
}
