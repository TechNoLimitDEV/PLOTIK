using Stride.Core.Mathematics;
using Stride.Engine;
using Stride.Graphics;
using Stride.Rendering;
using V=Stride.Core.Mathematics.Vector3;
using static System.MathF;
using static Plotik.Surface;
namespace Plotik;
sealed class Sea
{
    const int N=264;
    readonly V[] grid=new V[(N+1)*(N+1)];
    readonly VertexPositionNormalColor[] data=new VertexPositionNormalColor[(N+1)*(N+1)];
    readonly Stride.Graphics.Buffer buffer;
    readonly Game game;
    public readonly Entity Ocean;
    public readonly Entity Sky;
    public Sea(Game g,Scene scene)
    {
        game=g;
        var s=new Surface();
        static float Distance(float t)
        {
            float a=2*t-1;
            return 25*a+580*Pow(a,7);
        }
        s.Patch(N,N,(u,v)=>new(Distance(u),0,Distance(1-v)),(u,v)=>Tint(0x10888d),true);
        for(int i=0;i<grid.Length;i++)grid[i]=s.Vertices[i].Position;
        var model=s.Bake(g,Paint(g,true),true);
        buffer=model.Meshes[0].Draw.VertexBuffers[0].Buffer;
        Ocean=new Entity("Tidal surface"){new ModelComponent(model){IsShadowCaster=false}};
        scene.Entities.Add(Ocean);
        var sky=new Surface();
        static float Noise(float x,float z){
            static float Hash(int a,int b){
                uint n=unchecked((uint)(a*1597334677+b*3812015801L));
                n=(n^(n>>15))*2246822519u;
                return (n^(n>>16))/4294967295f;
            }
            int i=(int)Floor(x),j=(int)Floor(z);
            float a=x-i,b=z-j;
            a=a*a*(3-2*a);b=b*b*(3-2*b);
            return (Hash(i,j)*(1-a)+Hash(i+1,j)*a)*(1-b)+(Hash(i,j+1)*(1-a)+Hash(i+1,j+1)*a)*b;
        }
        static V Direction(float u,float v)=>Rad(Tau*u)*Cos(v*1.63f-.06f)+Up*Sin(v*1.63f-.06f);
        sky.Patch(600,180,(u,v)=>Direction(u,v)*760,(u,v)=>{
            var d=Direction(u,v);
            float h=Math.Max(0,d.Y);
            float x=3*d.X/(.17f+h),z=3*d.Z/(.17f+h);
            float n=Noise(x,z)*.51f+Noise(x*2.35f,z*2.35f)*.265f+Noise(x*5,z*5)*.135f+Noise(x*11,z*11)*.09f;
            float alpha=Math.Clamp((n-.49f)*6,0,1)*Math.Clamp(h*9,0,1);
            var col=Color.Lerp(Tint(0xffe6bc),Tint(0x2d85cd),Math.Clamp(Pow(h,.47f)*1.5f,0,1));
            return Color.Lerp(col,Tint(0xfffbec,.68f+.32f*n),alpha);
        },true);
        for(int i=0;i<sky.Vertices.Count;i++){
            var vertex=sky.Vertices[i];
            vertex.Normal=Up;
            sky.Vertices[i]=vertex;
        }
        Sky=new Entity("Trade clouds"){new ModelComponent(sky.Bake(g,Paint(g))){IsShadowCaster=false}};
        scene.Entities.Add(Sky);
    }
    public void Update(V eye,float time,bool storm)
    {
        var offset=new V(Round(eye.X),0,Round(eye.Z));
        Ocean.Transform.Position=offset;
        Sky.Transform.Position=offset;
        Sky.Transform.Rotation=Quaternion.RotationY(time*.002f);
        float amp=storm?2.2f:1;
        Parallel.For(0,N+1,j=>{
            for(int i=j*(N+1);i<(j+1)*(N+1);i++)
            {
                V q=grid[i],p=q+offset;
                float a=p.X*.36f+p.Z*.21f+time*1.3f,b=p.Z*.55f-time*1.7f;
                float c=Sin(p.X*2.1f+p.Z*1.7f+time*1.2f),d=Cos(p.Z*3.1f+p.X*.71f-time*2.71f);
                q.Y=(Sin(a)*.16f+Sin(b)*.105f)*amp+.023f*(c+d);
                V normal=V.Normalize(new V(-.058f*Cos(a)*amp+c*.069f,1,-.034f*Cos(a)*amp-.058f*Cos(b)*amp+d*.07f));
                var dir=V.Normalize(eye-(q+offset));
                float fresnel=Pow(1-Math.Clamp(V.Dot(dir,normal),0,1),4);
                float shine=Pow(Math.Max(0,V.Dot(normal,V.Normalize(dir+new V(-.62f,.43f,-.656f)))),310)*(.24f+.53f*Abs(d));
                float lace=Sin(p.X*5.7f-p.Z*2.9f+time*3.1f)*Cos(p.Z*4.1f+p.X*1.79f+time*.9f);
                float foam=Math.Clamp((q.Y/amp+.027f*lace-.267f)*12,0,1);
                var color=Color.Lerp(Tint(0x05355c),Tint(0x139792),Math.Clamp(.39f+q.Y+.11f*c+.085f*d+.075f*lace,0,1));
                color=Color.Lerp(color,Tint(0x548cae),.49f*fresnel);
                data[i]=new(q,normal,Color.Lerp(color,Tint(0xfff7db),Math.Clamp(shine+foam,0,1)));
            }
        });
        buffer.SetData(game.GraphicsContext.CommandList,data);
    }
}
