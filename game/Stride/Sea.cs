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
    const int N=216;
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
        sky.Patch(144,48,(u,v)=>Rad(Tau*u)*Cos(v*1.62f-.06f)*760+Up*Sin(v*1.62f-.06f)*760,
          (u,v)=>Color.Lerp(Tint(0x98bcd2),Tint(0x1d699e),Math.Clamp(Pow(v,.55f)*1.3f,0,1)),true);
        for(int i=0;i<48;i++)
        {
            var a=Rad(i*2.39f)*sky.R(310,510)+Up*sky.R(38,147);
            for(int j=0;j<6;j++)
            {
                float r=sky.R(12,40);
                sky.Oval(a+V.UnitX*(j-3)*20+Up*sky.R(-5,5),new(r*1.33f,r*.52f,r),0xccccbf,16,.14f);
            }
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
                float shine=Pow(Math.Max(0,V.Dot(normal,V.Normalize(dir+new V(-.62f,.43f,-.656f)))),185);
                float foam=Math.Clamp((q.Y/amp-.262f)*12,0,1);
                var color=Color.Lerp(Tint(0x05355c),Tint(0x139792),Math.Clamp(.43f+q.Y+.12f*c+.09f*d,0,1));
                color=Color.Lerp(color,Tint(0x548cae),.49f*fresnel);
                data[i]=new(q,normal,Color.Lerp(color,Tint(0xfff7db),Math.Clamp(shine+foam,0,1)));
            }
        });
        buffer.SetData(game.GraphicsContext.CommandList,data);
    }
}
