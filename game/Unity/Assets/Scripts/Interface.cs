using UnityEngine;
using Newtonsoft.Json.Linq;
using System.Linq;
using static UnityEngine.Mathf;

namespace Plotik
{
    public sealed partial class Voyage
    {
        static readonly Color Ink=new Color(.018f,.064f,.09f,.91f),Ice=new Color(.78f,.9f,.91f),
            Gold=new Color(1,.72f,.31f),Mint=new Color(.33f,.92f,.77f);
        GUIStyle label,button,field;
        Vector2 scroll;
        bool settings;
        string NameOf(string id)=>items?[id]?[ru?0:1]?.ToString()??id;
        string Cost(JToken recipe)=>string.Join("    ",((JObject)recipe).Properties().Select(p=>NameOf(p.Name)+" × "+p.Value));
        string Message(string text)=>text switch {
            "log1"=>T("Мотор открыт. Сигнал на 375, −405","Motor unlocked. Signal at 375, -405"),
            "log2"=>T("Третий сигнал на −490, −640","Third signal at -490, -640"),
            "log3"=>T("Экипаж спасён","Crew rescued"),
            "trade"=>T("Мира меняет металл и воду на рыбу","Mira trades metal and water for fish"),
            "deal"=>T("Обмен завершён","Trade complete"),"tech"=>T("Изучите радиобуй","Scan a buoy"),
            "rod"=>T("Нужна удочка","Craft a rod"),"spear"=>T("Нужна острога","Craft a spear"),
            "box"=>T("Нажмите I для обмена","Press I to store items"),"ok"=>T("Готово","Done"),
            "place"=>T("Здесь строить нельзя","Invalid position"),"lack"=>T("Мало ресурсов","Missing resources"),
            "near"=>T("Подойдите ближе","Get closer"),"raft"=>T("Вернитесь на плот","Board the raft"),
            "wait"=>T("Ещё рано","Not yet"),"late"=>T("Рыба сорвалась","Fish escaped"),
            "sleep"=>T("Ждём остальных","Waiting for crew"),"saved"=>T("Мир сохранён","World saved"),
            "savefail"=>T("Ошибка сохранения","Save error"),"denied"=>T("Вход отклонён","Access denied"),
            "version"=>T("Другая версия игры","Version mismatch"),"lost"=>T("Соединение потеряно","Connection lost"),
            _=>text
        };
        static void Panel(float x,float y,float w,float h,Color c)
        {
            GUI.color=c;GUI.DrawTexture(new Rect(x,y,w,h),Texture2D.whiteTexture);GUI.color=Color.white;
        }
        void Text(float x,float y,string value,int size=16,Color? c=null,float width=1120)
        {
            label.fontSize=size;label.normal.textColor=c??Ice;
            GUI.Label(new Rect(x,y,width,size*1.55f+4),value,label);
        }
        bool Btn(float x,float y,float w,string value,bool accent=false)
        {
            var r=new Rect(x,y,w,35);
            bool hover=r.Contains(Event.current.mousePosition);
            Panel(x,y,w,35,accent?(hover?Gold:Mint):hover?new Color(.14f,.38f,.43f):new Color(.097f,.216f,.261f));
            button.normal.textColor=accent?Ink:Ice;
            button.hover.textColor=button.normal.textColor;
            return GUI.Button(r,value,button);
        }
        string Field(float x,float y,int width,string s,int max=24,bool secret=false)
        {
            var rect=new Rect(x,y,width,32);
            Panel(x,y,width,32,new Color(.09f,.169f,.2f));
            return secret?GUI.PasswordField(rect,s,'*',max,field):GUI.TextField(rect,s,max,field);
        }
        void OnGUI()
        {
            float scale=Min(Screen.width/1280f,Screen.height/720f);
            GUI.matrix=Matrix4x4.TRS(new Vector3((Screen.width-1280*scale)*.5f,(Screen.height-720*scale)*.5f,0),
                Quaternion.identity,new Vector3(scale,scale,1));
            if(label==null)
            {
                label=new GUIStyle(GUI.skin.label){richText=false,wordWrap=false,clipping=TextClipping.Clip};
                button=new GUIStyle(label){fontSize=16,alignment=TextAnchor.MiddleCenter,fontStyle=FontStyle.Bold};
                field=new GUIStyle(GUI.skin.textField){fontSize=17,alignment=TextAnchor.MiddleLeft,richText=false};
                field.normal.textColor=Ice;
            }
            if(state==null){Home();return;}
            if(paused){Options(true);return;}
            if(photo&&!pack&&!map&&!typing)return;
            Panel(27,25,389,80,Ink);
            string[] stats={"hp","food","drink","air","energy","rest"};
            var fields=ru?new[]{"ЖИЗНЬ","ЕДА","ВОДА","O₂","СИЛЫ","СОН"}:new[]{"HP","FOOD","WATER","O₂","STA","REST"};
            for(int j=0;j<6;j++)
            {
                int x=39+j*62;
                float q=(float)Me[stats[j]];
                Text(x,37,fields[j],12);
                Text(x,53,q.ToString("F0"),19,q<24?Gold:Mint);
                Panel(x+3,88,48*Clamp01(q*.01f),3,q<24?Gold:Mint);
            }
            Panel(945,25,309,80,Ink);
            float hour=(float)state["sun"];
            Text(958,35,$"{heading:000}°   /   {(int)hour:00}:{(int)(hour%1*60):00}    /   {(float)Me["temp"]:F1} °C",20,Gold);
            Text(958,67,$"{focus.x:F0}   {-focus.z:F0}     {T("Сигналы","Signals")}  {state["quests"]} / 3");
            Text(635,346,"+",18);
            string target=(string)state["target"];
            if(target!="")Text(584,389,"E   "+NameOf(target),17,Gold);
            Panel(27,629,1227,67,Ink);
            Text(43,636,T("H  Курс      G  Якорь      V  Вид      F  Рыба      I  Рюкзак      M  Карта      Enter  Чат      Esc  Меню",
                "H  Sail      G  Anchor      V  Camera      F  Fish      I  Pack      M  Chart      Enter  Chat      Esc  Menu"),16);
            Text(43,664,(plan<0?T("B   Строить","B   Build"):"B   "+NameOf(blueprint)+"   "+Cost(plans[blueprint])+"    R "+rot*90+"°")+
                "       Tab / C    "+NameOf(crafts[craft])+"     "+Cost(recipes[crafts[craft]]),15,Mint);
            if(notice!=""){Panel(27,576,570,38,Ink);Text(40,581,Message(notice),16,Gold,547);}
            if((float)Me["cast"]>0)Text(578,434,"F   "+Max(0,(float)Me["cast"]-clock).ToString("F1"),22,Gold);
            if(pack)Pack();
            if(map)Chart();
            if(typing)
            {
                GUI.SetNextControlName("say");
                chat=Field(290,538,700,chat,150);
                GUI.FocusControl("say");
            }
        }
        void Home()
        {
            if(settings){Options(false);return;}
            Panel(52,37,451,646,Ink);
            Panel(52,37,451,4,Mint);
            Text(84,62,T("ПЛОТИК","PLOTIK"),49,Color.white);
            Text(86,135,T("Э Х О    « С К А Т А »","T H E    S K A T    E C H O"),15,Gold);
            if(Btn(382,77,83,ru?"EN":"RU")){ru=!ru;PlayerPrefs.SetInt("ru",ru?1:0);}
            Text(86,190,T("Мир","World"));
            if(Btn(180,184,84,"# "+slot))slot=slot%5+1;
            Text(287,190,"Seed");
            seedText=Field(350,185,115,seedText,9);
            if(Btn(86,236,379,(ru?new[]{"Творческий","Выживание","Шторм"}:new[]{"Creative","Survival","Storm"})[mode]))
                mode=(mode+1)%3;
            Text(86,282,T("Занятый слот загрузит сохранение","An occupied slot resumes the save"),14);
            Text(86,324,T("Имя","Name"));nick=Field(178,318,287,nick);
            Text(86,366,"IP");address=Field(178,360,287,address,80);
            Text(86,408,T("Пароль","Password"));password=Field(178,402,287,password,64,true);
            GUI.enabled=rules!=null&&rules.Ready&&!joining&&error=="";
            if(Btn(86,455,379,T("Выйти в море","Set sail"),true))StartVoyage("solo");
            if(Btn(86,500,182,T("Создать сервер","Host world")))StartVoyage("host");
            if(Btn(278,500,187,T("Подключиться","Join")))StartVoyage("client");
            GUI.enabled=true;
            if(Btn(86,549,182,T("Настройки","Settings")))settings=true;
            if(Btn(278,549,187,T("Выход","Quit")))Application.Quit();
            Text(86,605,error!=""?error:joining?T("Подключение…","Connecting…"):Message(notice),15,Gold,385);
            Text(86,639,lite?"Unity 6.3   ·   Eco":"Unity 6.3   ·   High",13,Mint);
        }
        void Options(bool playing)
        {
            Panel(370,73,540,569,Ink);
            Text(411,101,T("Настройки","Settings"),28,Mint);
            float Slider(int y,string n,float val,float a,float b)
            {
                Text(410,y,n+"    "+val.ToString("F2"));
                return GUI.HorizontalSlider(new Rect(649,y+8,218,23),val,a,b);
            }
            level=Slider(166,T("Звук","Audio"),level,0,1);
            sensitivity=Slider(211,T("Мышь","Mouse"),sensitivity,.4f,6);
            zoom=Slider(256,"FOV",zoom,50,94);
            sun.Exposure=Slider(301,T("Экспозиция","Exposure"),sun.Exposure,.4f,2);
            int next=PlayerPrefs.GetInt("lite",lite?1:0);
            if(Btn(411,350,455,(next==1?"Eco":"High")+T("   ·   смена после перезапуска","   ·   switch on restart")))
                PlayerPrefs.SetInt("lite",1-next);
            if(Btn(411,400,455,T("Применить и вернуться","Apply and return"),true)){
                PlayerPrefs.SetFloat("audio",level);PlayerPrefs.SetFloat("mouse",sensitivity);
                PlayerPrefs.SetFloat("fov",zoom);PlayerPrefs.SetFloat("exposure",sun.Exposure);PlayerPrefs.Save();
                paused=settings=false;
            }
            if(playing)
            {
                if(Btn(411,449,455,T("Сохранить у владельца","Save on host")))Act("save");
                if(Btn(411,496,455,T("В главное меню","Main menu")))
                {rules.Dispose();ClearSession();StartWorker();}
                Text(411,547,T("Мир продолжает жить","World simulation continues"),14,Gold);
            }
            Text(411,590,SystemInfo.graphicsDeviceName,14,Ice,450);
        }
        void Pack()
        {
            Panel(56,119,1168,449,Ink);
            Text(87,133,T("Рюкзак","Inventory"),23,Mint);
            Text(680,133,T("Снаряжение","Gear"),23,Mint);
            var contents=((JObject)Bag).Properties().OrderBy(x=>x.Name).ToArray();
            scroll=GUI.BeginScrollView(new Rect(85,185,555,312),scroll,new Rect(0,0,521,contents.Length*42));
            int i=0;
            foreach(var item in contents)
            {
                int y=i++*42;
                Text(4,y+3,NameOf(item.Name)+"   "+item.Value);
                if(food.Contains(item.Name)&&Btn(177,y,108,T("Принять","Use")))Act("eat",item.Name);
                if(Btn(294,y,106,T("Отдать","Give")))Act("give",item.Name);
                if(state["chest"]!=null&&Btn(408,y,110,T("В сундук","Store")))Act("store",item.Name);
            }
            GUI.EndScrollView();
            int yy=184;
            foreach(string k in crafts)
            {
                if(Btn(680,yy,160,NameOf(k)))Act("craft",k);
                Text(854,yy+5,Cost(recipes[k]),15);yy+=43;
            }
            if(state["chest"] is JObject box)
            {
                var chest=box.Properties().ToArray();
                chestScroll=GUI.BeginScrollView(new Rect(680,320,480,171),chestScroll,new Rect(0,0,455,42*chest.Length));
                int j=0;
                foreach(var k in chest)
                    if(Btn(0,42*j++,436,T("Взять   ","Take   ")+NameOf(k.Name)+"   × "+k.Value))Act("fetch",k.Name);
                GUI.EndScrollView();
            }
            Text(85,513,T("1 Вода    2 Манго    3 Жаркое    4 Алоэ","1 Water    2 Mango    3 Roast    4 Aloe"),16,Gold);
        }
        Vector2 chestScroll;
        void Chart()
        {
            Panel(202,108,880,458,Ink);
            Text(230,128,T("Архипелаг","Archipelago"),23,Mint);
            Text(230,173,T("Север  ↑   /   1 км","North  ↑   /   1 km"));
            Text(230,207,T("P   Метка","P   Pin"),16,Gold);
            Text(230,260,(string)Me["nick"],16,Mint,286);
            int y=284;
            foreach(var person in state["others"]){ Text(230,y,(string)person[4],14,Ice,290); y+=17; }
            for(int i=0;i<9;i++){
                Panel(610+50*i,132,1,400,new Color(.16f,.32f,.35f));
                Panel(610,132+i*50,400,1,new Color(.16f,.32f,.35f));
            }
            void Point(float x,float z,int r,Color color)=>Panel(810+x*.05f-r,332+z*.05f-r,r*2,r*2,color);
            foreach(var island in islands)
                if(Me["seen"].Any(i=>(int)i==(int)island["id"]))Point((float)island["x"],(float)island["z"],5,Mint);
            foreach(var pin in Me["marks"])Point((float)pin[0],(float)pin[1],3,Gold);
            Point((float)state["raft"]["x"],(float)state["raft"]["z"],4,new Color(.88f,.42f,.19f));
            Point(focus.x,-focus.z,3,Color.white);
        }
    }
}
