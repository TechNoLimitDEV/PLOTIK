using Stride.Core.Mathematics;
using Stride.Engine;
using Stride.Input;
using Stride.Rendering;
using System.Text.Json;
using V=Stride.Core.Mathematics.Vector3;
using static System.MathF;
namespace Plotik;

sealed class Play(PlotikGame game,Scene scene,Entity camera,Session session,Sea sea,Material paint)
{
    readonly Dictionary<string,Entity> objects=[];
    readonly Dictionary<string,Model> models=[];
    readonly Dictionary<string,V> targets=[];
    readonly string[] plans=["deck","sail","still","net","box","fire","bed","lamp","crop","wall","rail","window","roof","steel","motor"];
    readonly string[] tools=["rod","spear","lens"];
    readonly string[] slots=["water","fruit","meal","herb"];
    int packIndex=0;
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
    bool ru=!Environment.GetCommandLineArgs().Contains("--en");
    string T(string russian,string english)=>ru?russian:english;
    static readonly Color4 Ink=new(.014f,.043f,.068f,.92f),Mint=new(.19f,.86f,.69f,1),Gold=new(1,.60f,.18f,1);
    void Hud(int x,int y,string text)=>game.Text(x,y,text,.64f);
    string Name(string id)=>!ru?id:id switch{
        "deck"=>"настил","sail"=>"парус","still"=>"опреснитель","net"=>"сеть","box"=>"сундук",
        "fire"=>"костёр","bed"=>"спальник","lamp"=>"фонарь","crop"=>"грядка","wall"=>"стена",
        "rail"=>"перила","window"=>"окно","roof"=>"навес","steel"=>"сталь","motor"=>"мотор",
        "rod"=>"удочка","spear"=>"острога","lens"=>"бинокль","wood"=>"дерево","fruit"=>"манго",
        "herb"=>"алоэ","water"=>"вода","meal"=>"жаркое","iron"=>"металл","stone"=>"камень","fish"=>"рыба",
        "pearl"=>"жемчуг","fiber"=>"волокно","seed"=>"семена","beacon"=>"радиобуй","trader"=>"Мира",
        "ore"=>"медь","shark"=>"акула","deer"=>"олень","boar"=>"кабан","wreck"=>"самописец",_=>id};
    string Notice(string id)=>id switch{
        "ok"=>T("Готово","Done"),"saved"=>T("Мир сохранён","World saved"),"lack"=>T("Мало ресурсов","Not enough resources"),
        "place"=>T("Выберите другое место","Invalid placement"),"wait"=>T("Ещё не готово","Not ready"),
        "near"=>T("Подойдите ближе","Get closer"),"raft"=>T("Нужен плот","Board the raft"),"rod"=>T("Нужна удочка","Craft a rod"),
        "log1"=>T("Сигнал 375, -405. Изучен мотор.","Signal at 375, -405. Motor unlocked."),
        "log2"=>T("Третий буй -490, -640","Final buoy -490, -640"),"log3"=>T("Экипаж спасён!","Crew rescued!"),
        "tech"=>T("Исследуйте радиобуй","Scan a radio buoy"),"lost"=>T("Нет связи","Connection lost"),
        "trade"=>T("Мира даёт металл и воду за рыбу","Mira trades water and metal for fish"),_=>id};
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
        game.BeginUI();
        if(Click(Keys.F2))ru=!ru;
        while(session.Frames.TryDequeue(out var packet)) Mirror(packet);
        if(Click(Keys.Escape)){game.Exit();return;}
        if(session.Lost) {Hud(22,22,"Session closed. Esc - quit.");return;}
        if(!playing)
        {
            game.Panel(44,76,448,543,Ink);
            game.Panel(74,114,42,4,Mint);
            game.Text(74,134,"P L O T I K    /    STRIDE    ALPHA",.61f,Mint);
            game.Text(70,167,T("ПЛОТИК","PLOTIK"),2.14f);
            game.Text(74,254,T("ЭХО СКАТА    ·    20 ОСТРОВОВ","SKATE ECHO    ·    20 ISLANDS"),.64f,Gold);
            game.Panel(74,310,386,56,new(.11f,.68f,.53f,1));
            game.Text(92,325,T("ENTER     Выйти в море","ENTER     Sail solo"),.85f,Ink);
            Hud(76,391,T("H    Открыть мир друзьям","H    Host a world"));
            Hud(76,428,T("J     Подключиться","J     Join a server"));
            Hud(76,473,T("TAB    Мир ","TAB    Slot ")+slot+"     M    "+(ru?new[]{"Творческий","Выживание","Шторм"}:new[]{"Creative","Survival","Hard"})[mode]);
            Hud(76,528,T("F2    RU / EN         ESC    Выход","F2    EN / RU         ESC    Quit"));
            game.Text(76,568,started?T("Соединение...","Connecting..."):Notice(notice),.67f,Gold);
            now+=dt;
            sea.Update(camera.Transform.Position,now,false);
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
        float solar=Sin((F(state,"sun")-6)*PI/12);
        float day=Math.Clamp(solar*2.7f+.1f,0,1);
        var sun=scene.Entities.First(e=>e.Name=="Sun");
        sun.Get<LightComponent>().Intensity=(.05f+1.11f*day)*(F(state,"weather")==2?.52f:1f);
        sun.Transform.Rotation=Quaternion.RotationYawPitchRoll(.7f,-.2f-.87f*Math.Max(0,solar),0);
        scene.Entities.First(e=>e.Name=="Sky").Get<LightComponent>().Intensity=.13f+.27f*day;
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
            photo=testFrames>6;
            if(testFrames==6){Console.WriteLine("CAPTURE hud");Thread.Sleep(2100);}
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
        if(Click(Keys.I)){inventory=!inventory;packIndex=0;}
        if(inventory){
            var keys=bag.EnumerateObject().Select(pair=>pair.Name).OrderBy(k=>k).ToArray();
            if(keys.Length>0){
                if(Click(Keys.Q))packIndex++;
                packIndex%=keys.Length;
                if(Click(Keys.O))Act("store",keys[packIndex]);
                if(Click(Keys.U))Act("give",keys[packIndex]);
            }
            if(Click(Keys.L)&&state.TryGetProperty("chest",out var box)&&box.EnumerateObject().Any())
                Act("fetch",box.EnumerateObject().First().Name);
        }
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
        if(F(me,"cast")>0){
            float remaining=F(me,"cast")-now;
            game.Panel(444,386,232,42,Ink);
            game.Text(462,395,remaining<=0?T("F    Подсечь","F    Reel in"):$"F    {remaining:F1} s",.72f,Gold);
        }
        game.Panel(16,16,580,80,Ink);
        game.Text(32,27,$"{T("Здоровье","Health")} {F(me,"hp"):F0}    {T("Еда","Food")} {F(me,"food"):F0}    {T("Вода","Water")} {F(me,"drink"):F0}    O2 {F(me,"air"):F0}    {F(me,"temp"):F1}°C",.67f,Mint);
        Hud(32,61,T("H Курс    G Якорь    V Вид    F Рыба    I Рюкзак    M Карта    F5","H Steer   G Anchor   V View   F Fish   I Pack   M Map   F5"));
        game.Panel(820,16,284,80,Ink);
        game.Text(838,28,$"{((int)(angle*180/PI)%360+360)%360:000}°   /   {player.X:F0}, {player.Z:F0}   /   {F(state,"sun"):F1} h",.69f,Gold);
        Hud(838,60,T("Сигналы  ","Signals  ")+state.GetProperty("quests")+" / 3");
        game.Panel(16,646,1088,54,Ink);
        Hud(33,661,$"E   {Name(state.GetProperty("target").GetString()!)}      B   {(plan<0?T("Стройка","Build"):Name(plans[plan]))}      TAB   {Name(tools[craft])}      C   {T("Создать","Craft")}      R   {90*rot}°");
        game.Text(684,661,Notice(notice),.60f,Gold);
        Hud(553,345,"+");
        if(inventory){
            game.Panel(16,108,334,515,Ink);
            int y=105;
            int ii=0;
            foreach(var kv in bag.EnumerateObject().OrderBy(k=>k.Name))
                Hud(32,y+=19,(ii++==packIndex?">  ":"   ")+Name(kv.Name)+"   "+kv.Value);
            Hud(28,539,T("Q Выбор   U Отдать   O В сундук","Q Select   U Give   O Store"));
            if(state.TryGetProperty("chest",out var chest)&&chest.EnumerateObject().Any())
                Hud(28,566,T("L Взять   ","L Take   ")+Name(chest.EnumerateObject().First().Name));
            Hud(28,592,T("1 Вода  2 Манго  3 Еда  4 Алоэ","1 Water  2 Fruit  3 Meal  4 Aloe"));
        }
        if(map){
            game.Panel(328,111,465,470,Ink);
            for(int i=0;i<9;i++){
                game.Panel(560+(i-4)*50,345-200,1,400,new(.075f,.22f,.26f,1));
                game.Panel(360,345+(i-4)*50,400,1,new(.075f,.22f,.26f,1));
            }
            Hud(340,118,T("Север    /    сетка 1 км     P метка","North   /   grid 1 km   P to mark"));
            foreach(var island in islands)
                if(me.GetProperty("seen").EnumerateArray().Any(id=>id.GetSingle()==F(island,"id")))
                    Hud(560+(int)(F(island,"x")*.05f),345+(int)(F(island,"z")*.05f),"o");
            foreach(var pin in me.GetProperty("marks").EnumerateArray())
                Hud(560+(int)(pin[0].GetSingle()*.05f),345+(int)(pin[1].GetSingle()*.05f),"*");
            Hud(560+(int)(player.X*.05f),345+(int)(player.Z*.05f),"+");
        }
    }
}
