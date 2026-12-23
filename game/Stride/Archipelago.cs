using Stride.Core.Mathematics;
using V = Stride.Core.Mathematics.Vector3;
using static Plotik.Surface;
using static System.MathF;
namespace Plotik;

static class Archipelago
{
    static readonly int[] Timber=[0xb96a38,0xc17b48,0xb87743,0xcf955f,0xae6b40,0xc78850];
    const int Cord=0xc99758, Oak=0x87512c, Canvas=0xf3d8ad, Coral=0xe34f32, Iron=0x354956;
    public static Surface Deck(int seed)
    {
        var m=new Surface(seed);
        for(int i=0;i<7;i++)
            m.Plank(new(0,-.074f,(i-3)*.2845f),m.R(1.957f,1.99f),m.R(.265f,.279f),.146f,Timber[m.Dice.Next(Timber.Length)],3);
        foreach(float x in new[]{-.78f,.78f})
        {
            m.Tube(new(x,-.29f,-.986f),new(x,-.29f,.986f),.189f,.19f,Oak,16);
            foreach(float z in new[]{-.8f,.8f})
            for(int j=-2;j<3;j++)
            {
                float zz=z+j*.033f;
                V P(float t)=>new(x+.212f*Cos(t),-.231f+.25f*Sin(t),zz);
                for(int k=0;k<16;k++)m.Tube(P(k*Tau/16),P((k+1)*Tau/16),.017f,.017f,Cord,6);
            }
        }
        return m;
    }
    public static Surface Sail()
    {
        var m=new Surface();
        m.Tube(new(0,0,0),new(.04f,4.7f,0),.104f,.062f,Oak,18);
        for(int i=0;i<7;i++)
        {
            float y=1+i*.047f;
            m.Tube(Up*y,Up*(y+.047f),.126f,.126f,Cord);
        }
        V SailPoint(float u,float v)
        {
            float bow=Sin(PI*u)*Sin(PI*v);
            return new V((u-.5f)*(3.45f-1.6f*v)+.26f*v,1.22f+3.02f*v+.16f*u-.125f*Sin(PI*u),.128f+.68f*bow+.064f*Sin(PI*v)+.018f*Sin(Tau*u*7)*Sin(PI*v));
        }
        m.Patch(162,122,SailPoint,(u,v)=>{
            float x=u-.5f,y=v-.55f;
            float radius=Sqrt(x*x+y*y*1.35f);
            bool line=Abs(radius-.177f)<.024f || (radius<.14f&&Abs(x*.28f+y)<.029f);
            int c=line||v<.077f||v>.92f?Coral:Canvas;
            if(u<.019f||u>.981f)c=Oak;
            return Tint(c,.89f+.09f*Sin(u*7*PI)+.028f*Sin(v*47));
        },true);
        foreach(int i in new[]{0,1})
        {
            m.Tube(SailPoint(-.06f,i),SailPoint(1.06f,i),.052f,.05f,Oak,12);
            m.Rope(new(.04f,4.61f,0),new((i-.5f)*2,.1f,-.89f),.045f,.017f);
            m.Rope(SailPoint(i,0),new((i-.5f)*1.76f,.06f,.89f),.11f);
        }
        for(int x=0;x<=6;x++)
        for(int j=0;j<20;j++)
        {
            V P(int n)=>SailPoint(x/6f,n*.05f)+V.UnitZ*.012f;
            m.Tube(P(j),P(j+1),.008f,.008f,0xd7b891,6);
        }
        m.Patch(20,4,(u,v)=>new(.07f+u*.88f,4.66f-.3f*v+.07f*Sin(u*7)-u*.08f,Sin(u*Tau)*.09f),(u,v)=>Tint(u>.72f?Canvas:Coral),true);
        return m;
    }
    static void Palm(Surface m,V basePt,float scale)
    {
        float tilt=m.R(.1f,.42f),theta=m.R(0,Tau);
        V Stem(float t)=>basePt+(Up*(t*6.4f)+Rad(theta)*((t+t*t*.27f)*tilt*5))*scale;
        for(int i=0;i<20;i++)
        {
            float t=i*.05f,r=(.25f-.12f*t)*scale;
            m.Tube(Stem(t),Stem(t+.052f),r*1.06f,r*.87f,i%3==0?0x876143:0x986c47,9);
        }
        var top=Stem(1);
        for(int i=0;i<14;i++)
        {
            V d=Rad(i*2.39996f+theta);
            V lateral=V.Cross(Up,d);
            float rise=.9f+i*.183f;
            float length=scale*(3.74f-i*.099f);
            int c=new[]{0x358454,0x288358,0x459647,0x72ad40,0x9ac44b}[i/3];
            V Mid(float u)=>top+d*(length*u)+Up*scale*(rise*u-2.52f*u*u);
            for(int j=0;j<11;j++)
                m.Tube(Mid(j/11f),Mid((j+1)/11f),.032f,.024f,0x8caa4c,5);
            for(int j=0;j<16;j++)
            foreach(int sign in new[]{-1,1})
            {
                float t=j/16f;
                float width=(.11f+.49f*Sin(PI*t))*scale*m.R(.8f,1.2f);
                V Leaf(float u,float v)
                {
                    float q=t+v*(.074f-.026f*u);
                    return Mid(q)+(lateral*(sign*u)+d*(.66f*u)-Up*(.69f*u*u+.15f*v))*width;
                }
                m.Patch(3,1,Leaf,(u,v)=>Tint(c,.65f+u*.36f+v*.12f),true);
            }
        }
        for(int i=0;i<6;i++)m.Oval(top+Rad(i*1.13f)*.23f-Up*.23f,new(.155f,.22f,.155f),0x926535,8);
    }

    public static Surface Island(float radius,float height,float phase,int biome,int seed)
    {
        var m=new Surface(seed);
        float H(float x,float z)
        {
            float d=Sqrt(x*x+z*z);
            float k=Atan2(z,x)+phase;
            float shore=1+.07f*Sin(3*k)+.04f*Sin(7*k+phase);
            return (shore-d)*height+Math.Clamp(1-d,0,1)*height*(.14f*Sin(x*11+phase)*Cos(z*9)+.08f*Sin(k*4)*d);
        }
        V Point(float u,float v)
        {
            float x=(u-.5f)*2.65f,z=(.5f-v)*2.65f;
            return new(x*radius,H(x,z),z*radius);
        }
        m.Patch(134,134,Point,(u,v)=>{
            V p=Point(u,v);
            float grain=.95f+.07f*Sin(p.X*2.6f)*Sin(p.Z*3);
            int col=biome==2?0xc0e1e9:p.Y<.26f?0xe4b877:p.Y<1.6f?0xffdb94:biome==1?0x927c61:0x7fac47;
            return Tint(col,grain);
        });
        for(int i=0;i<128;i++)
        {
            V p=Rad(m.R(0,Tau))*m.R(.2f,.99f);
            float y=H(p.X,p.Z);
            if(y<.3f)continue;
            p=p*radius+Up*y;
            if(i<31&&biome!=2)Palm(m,p,m.R(.84f,1.58f));
            else if(i%3==0||biome==2)
            {
                float r=m.R(.6f,3.8f);
                m.Oval(p,new V(r,r*m.R(.62f,1.42f),r*.85f),biome==2?0x99cadf:0x756557,18,.21f);
            }
            else for(int j=0;j<14;j++)
            {
                V d=Rad(j*2.4f);
                float rise=m.R(1,3.1f),length=m.R(.94f,2.4f);
                int green=new[]{0x236f49,0x419742,0x86bb44}[j%3];
                m.Patch(6,2,(u,v)=>p+d*(length*u)+Up*(rise*u-1.2f*u*u-.22f*Abs(v-.5f)*u)+V.Cross(d,Up)*((v-.5f)*Sin(PI*u)*.94f),(u,v)=>Tint(green,.35f+u*.8f),true);
            }
        }
        return m;
    }
    public static Surface Sailor()
    {
        var m=new Surface();
        int skin=0xb06d46,hair=0x39271e,coat=0x1e7783;
        foreach(float side in new[]{-1f,1f}){
            float x=side*.128f;
            m.Oval(new(x,.073f,-.044f),new(.105f,.084f,.185f),0x6a4833);
            m.Tube(new(x,.11f,0),new(x,.5f,-.012f),.071f,.098f,0x35485a);
            m.Tube(new(x,.47f,-.012f),new(x,.89f,0),.099f,.129f,0x39495a);
            m.Tube(new(side*.234f,1.31f,0),new(side*.313f,1.025f,.02f),.103f,.082f,coat);
            m.Tube(new(side*.313f,1.04f,.02f),new(side*.34f,.78f,-.074f),.079f,.047f,skin);
            m.Oval(new(side*.34f,.739f,-.09f),new(.062f,.086f,.061f),skin);
        }
        m.Oval(new(0,1.12f,0),new(.279f,.398f,.181f),coat,22);
        m.Tube(Up*1.35f,Up*1.53f,.104f,.105f,skin);
        m.Oval(new(0,1.6f,0),new(.174f,.207f,.177f),skin,24);
        m.Oval(new(0,1.705f,.026f),new(.184f,.14f,.181f),hair,24,.059f);
        for(int j=0;j<12;j++)m.Oval(new V(0,1.659f,.02f)+Rad(j*.29f)*.151f,new(.05f,.097f,.054f),hair);
        foreach(float x in new[]{-.065f,.065f}){
            m.Oval(new(x,1.606f,-.161f),new(.028f,.018f,.012f),0xffead1);
            m.Oval(new(x,1.605f,-.171f),new(.011f,.013f,.009f),hair);
            m.Tube(new(x-.03f,1.644f,-.155f),new(x+.03f,1.647f,-.155f),.009f,.01f,hair);
        }
        m.Oval(new(0,1.566f,-.171f),new(.022f,.028f,.026f),skin);
        m.Tube(Up*1.38f,Up*1.445f,.165f,.179f,Coral);
        m.Plank(new(0,1.136f,.19f),.34f,.183f,.417f,0x95602e);
        foreach(float x in new[]{-.126f,.126f})m.Plank(new(x,1.14f,.199f),.034f,.19f,.424f,0x533926);
        m.Tube(new(-.23f,1.36f,.187f),new(.23f,1.36f,.187f),.076f,.076f,0xe2be7e);
        return m;
    }
    public static Surface Prop(string kind)
    {
        var m=new Surface();
        if(kind=="sail")return Sail();
        if(kind=="trader")return Sailor();
        if(kind=="deck"||kind=="steel")return Deck(4);
        if(kind=="shark")
        {
            m.Oval(new(0,-.4f,0),new(.38f,.37f,1.58f),0x466278,28);
            m.Oval(new(0,-.525f,.04f),new(.338f,.274f,1.41f),0xbdced1,24);
            m.Patch(9,8,(u,v)=>new(.018f*Sin(u*PI),-.13f+.55f*v,-.45f*v+.66f*(u-.5f)*(1-v)),(u,v)=>Tint(0x41576b),true);
            m.Oval(new(0,-.4f,-1.45f),new(.062f,.56f,.2f),0x38596f);
            m.Oval(new(0,-.49f,.12f),new(1.02f,.044f,.29f),0x426073);
            foreach(float x in new[]{-.22f,.22f})m.Oval(new(x,-.34f,1.18f),new(.033f,.033f,.042f),0x162834);
        }
        else if(kind is "deer" or "boar")
        {
            bool deer=kind=="deer";
            int coat=deer?0xbe7c45:0x5a3730;
            m.Oval(new(0,.71f,0),new(.34f,.374f,.693f),coat,20);
            m.Tube(new(0,.71f,.42f),new(0,deer?1.32f:.81f,.72f),.235f,.16f,coat);
            m.Oval(new(0,deer?1.32f:.81f,.76f),new(.205f,.23f,.32f),coat,16);
            m.Oval(new(0,deer?1.27f:.78f,1.03f),new(.133f,.09f,.12f),0x30292b);
            foreach(float x in new[]{-.18f,.18f}){
                m.Tube(new(x*.63f,deer?1.43f:.89f,.7f),new(x*1.48f,deer?1.65f:1.13f,.61f),.086f,.014f,coat);
                foreach(float z in new[]{-.4f,.42f}){
                    m.Tube(new(x,.66f,z),new(x,.09f,z),.11f,.051f,coat);
                    m.Tube(new(x,.1f,z),new(x,.02f,z+.023f),.063f,.08f,0x42322b);
                }
                m.Oval(new(x,deer?1.364f:.856f,.879f),new(.027f,.032f,.028f),0x1d1b19);
                if(deer)
                {
                    m.Tube(new(x*.56f,1.47f,.755f),new(x*1.35f,1.95f,.48f),.04f,.011f,0xdbc393);
                    m.Tube(new(x,1.709f,.6f),new(x*2,1.86f,.69f),.026f,.009f,0xdbc393);
                }
            }
        }
        else if(kind=="wreck")
        {
            for(int i=0;i<10;i++)
            foreach(float x in new[]{-1f,1f})m.Plank(new(x*(1+i*.083f),i*.25f,0),.19f,9.3f,.23f,Oak);
            m.Tube(V.Zero,new(-1,5,0),.18f,.12f,Oak);
            m.Plank(new(0,1.13f,0),3,.0f+7,.14f,0x715031);
        }
        else if(kind=="still"||kind=="motor")
        {
            m.Tube(V.Zero,Up*.77f,.41f,.39f,Iron,24);
            for(int i=0;i<4;i++)m.Tube(Up*(.19f*i),Up*(.19f*i+.041f),.425f,.425f,i==3?Coral:0x72808b,20);
            m.Tube(Up*.77f,Up*.79f,.38f,.38f,kind=="still"?0x52c8ca:0xd54d23);
            m.Tube(new(.375f,.2f,0),new(.375f,1.03f,0),.062f,.062f,0xb98551);
            m.Tube(new(.375f,1.03f,0),new(.18f,1.03f,0),.061f,.05f,0xb98551);
        }
        else if(kind=="net")
        {
            for(int i=0;i<13;i++){
                float s=i*.14f-.84f;
                m.Rope(new(s,.09f,-.87f),new(s,.09f,.87f),.05f,.012f,Cord,6);
                m.Rope(new(-.87f,.09f,s),new(.87f,.09f,s),.05f,.012f,Cord,6);
            }
        }
        else if(kind=="fire")
        {
            for(int i=0;i<10;i++){
                V d=Rad(i*Tau/10);
                m.Oval(d*.48f+Up*.11f,new(.16f,.12f,.16f),0x786960,10,.26f);
                m.Tube(d*.24f,Up*m.R(.41f,.84f),.124f,.002f,i%2==0?0xffbe38:0xfd6819);
            }
        }
        else if(kind=="beacon"||kind=="lamp")
        {
            float h=kind=="lamp"?1.8f:6;
            m.Tube(V.Zero,Up*h,.092f,.062f,Iron);
            for(int i=0;i<6;i++)m.Tube(Up*h*(i*.155f),Up*h*(i*.155f+.07f),.104f,.102f,Coral);
            m.Tube(Up*h,Up*(h+.28f),.15f,.15f,0xffdb70,18);
            m.Tube(Up*(h+.28f),Up*(h+.41f),.25f,.03f,Iron);
        }
        else if(kind=="box"||kind=="crop")
        {
            for(int i=0;i<(kind=="box"?5:3);i++)
                m.Plank(Up*(.09f+.155f*i),1.32f,.89f,.15f,Timber[i],2);
            foreach(float x in new[]{-.48f,.48f}) {
                m.Plank(new(x,.81f,0),.097f,.94f,.054f,Iron);
                foreach(float z in new[]{-.453f,.453f})m.Plank(new(x,.42f,z),.097f,.036f,.78f,Iron);
            }
            m.Plank(new(0,.61f,.46f),.23f,.06f,.21f,0xe4ac4a);
        }
        else if(kind=="wood")m.Plank(new(0,.085f,0),1.32f,.26f,.13f,0xc88749,2);
        else if(kind is "wall" or "rail" or "window" or "roof" or "bed")
        {
            if(kind!="bed")
                foreach(float x in new[]{-.87f,.87f})m.Tube(new(x,0,-.89f),new(x,kind=="rail"?1:2.4f,-.89f),.08f,.067f,Oak);
            for(int i=0;i<10;i++)
            {
                if(kind=="rail"&&i!=3 ||kind=="window"&&i>=4&&i<8)continue;
                if(kind=="roof"||kind=="bed")m.Plank(new(0,kind=="roof"?2.4f:.16f,i*.2f-.9f),1.98f,.198f,.1f,Timber[i%6]);
                else m.Plank(new(0,.16f+i*.23f,-.87f),1.99f,.105f,.215f,Timber[i%6]);
            }
        }
        else if(kind=="fruit"){
            m.Oval(new(0,.19f,0),new(.164f,.212f,.157f),0xff8a15);
            m.Oval(new(.1f,.38f,0),new(.14f,.028f,.052f),0x569b3a);
        }
        else{
            int col=kind switch{"stone"=>0x8d8982,"iron"=>0x5d727e,"fiber"=>Cord,"ore"=>0xbb6333,"herb"=>0x519643,"pearl"=>0xdcfff8,_=>0xb48548};
            m.Oval(new(0,.165f,0),new(.29f,.22f,.23f),col,16,.22f);
        }
        return m;
    }
}
