using Stride.Core.Mathematics;
using Stride.Engine;
using Stride.Graphics;
using Stride.Rendering;
using Stride.Rendering.Materials;
using Stride.Rendering.Materials.ComputeColors;
using Buffer = Stride.Graphics.Buffer;
using V = Stride.Core.Mathematics.Vector3;
using static System.MathF;

namespace Plotik;

/// Indexed parametric surfaces. All procedural parts of one prop share a single draw.
public sealed class Surface(int seed = 197)
{
    public readonly List<VertexPositionNormalColor> Vertices = [];
    public readonly List<int> Triangles = [];
    public readonly Random Dice = new(seed);
    public float R(float a, float b) => a+(b-a)*Dice.NextSingle();
    public static V Rad(float a) => new(Cos(a),0,Sin(a));
    public static V Up => V.UnitY;
    public static Color Tint(int rgb,float f=1)
    {
        static byte Channel(int n,float factor) => (byte)Math.Clamp((int)(255*Pow((n & 255)/255f,2.1f)*factor),0,255);
        return new Color(Channel(rgb>>16,f),Channel(rgb>>8,f),Channel(rgb,f),(byte)255);
    }
    public void Patch(int w,int h,Func<float,float,V> position,Func<float,float,Color> paint,bool both=false)
    {
        var offset=Vertices.Count;
        for(int j=0;j<=h;j++)
        for(int i=0;i<=w;i++)
        {
            float u=(float)i/w,v=(float)j/h;
            V p=position(u,v);
            V a=position(Math.Min(1,u+.001f),v)-position(Math.Max(0,u-.001f),v);
            V b=position(u,Math.Min(1,v+.001f))-position(u,Math.Max(0,v-.001f));
            var normal=V.Cross(a,b);
            if(normal.LengthSquared()<1e-22f) normal=Up;
            else normal.Normalize();
            Vertices.Add(new(p,normal,paint(u,v)));
            if(i==w||j==h)continue;
            int k=offset+j*(w+1)+i,l=k+w+1;
            Triangles.AddRange([k,l,k+1,l,l+1,k+1]);
            if(both) Triangles.AddRange([k,k+1,l,l,k+1,l+1]);
        }
    }
    public void Tube(V a,V b,float r,float end,int col,int count=10)
    {
        var axis=V.Normalize(b-a);
        V x=V.Normalize(V.Cross(axis,Abs(axis.Y)<.95f?Up:V.UnitZ)),z=V.Cross(axis,x);
        V Direction(float u)=>x*Cos(Tau*u)+z*Sin(Tau*u);
        Patch(count,1,(u,v)=>V.Lerp(a,b,v)+Direction(u)*(r+(end-r)*v),(u,v)=>Tint(col,.92f+.08f*v));
        Patch(count,1,(u,v)=>a+Direction(u)*r*v,(u,v)=>Tint(col,.77f));
        Patch(count,1,(u,v)=>b+Direction(u)*end*(1-v),(u,v)=>Tint(col,1.08f));
    }
    public void Rope(V a,V b,float sag,float thickness=.016f,int color=0xd7ac69,int num=12)
    {
        V P(float u)=>V.Lerp(a,b,u)-Up*(sag*4*u*(1-u));
        for(int j=0;j<num;j++) Tube(P((float)j/num),P((float)(j+1)/num),thickness,thickness,color,6);
    }
    public void Oval(V p,V size,int col,int seg=14,float distortion=0)
    {
        V Point(float u,float v)
        {
            float angle=(v-.5f)*3.139f;
            V d=Rad(-Tau*u)*Cos(angle)+Up*Sin(angle);
            float f=1+distortion*(.54f*Sin(6*d.X+3*d.Y)+.37f*Cos(8*d.Z-d.X*3)+.2f*Sin(10*d.Y));
            return p+new V(d.X*size.X,d.Y*size.Y,d.Z*size.Z)*f;
        }
        Patch(seg,seg/2,Point,(u,v)=>Tint(col,.55f+.52f*v));
    }
    public void Plank(V center,float width,float depth,float thick,int col,int detail=1)
    {
        float w=width*.5f,d=depth*.5f,h=thick*.5f,phase=R(0,6),bend=R(-.012f,.012f);
        V P(float u,float v,float y)=>center+new V((2*u-1)*w,y+Sin(u*PI)*bend+.003f*Sin(14*v+phase),d*(1-2*v)+.006f*Sin(6*u+phase));
        Patch(8*detail,4*detail,(u,v)=>P(u,v,h),(u,v)=>Tint(col,.92f+.061f*Sin(34*v+Sin(u*6+phase))+.045f*Cos(11*u+v)));
        Patch(3,1,(u,v)=>P(1-u,v,-h),(u,v)=>Tint(col,.58f));
        for(int k=0;k<4;k++)
        {
            V Edge(float t,float y)=>k switch{0=>P(t,0,y),1=>P(1,t,y),2=>P(1-t,1,y),_=>P(0,1-t,y)};
            Patch(8,2,(u,v)=>Edge(u,h*(2*v-1)),(u,v)=>Tint(col,.45f+.35f*v),true);
        }
        if(detail==1)return;
        for(int i=0;i<11;i++)
        {
            float start=R(.02f,.8f),length=R(.06f,.97f-start),y=R(.06f,.93f),wobble=R(.01f,.025f);
            Patch(16,1,(u,v)=>P(start+length*u,y+Sin(u*5+phase)*wobble+v*.019f*Sin(PI*u),h+.0035f),(u,v)=>Tint(col,i%3==0?1.27f:.62f));
        }
        foreach(float u in new[]{.1f,.9f}) foreach(float v in new[]{.17f,.83f})
        {
            V a=P(u,v,h);
            Tube(a-Up*.003f,a+Up*.006f,.014f,.012f,0x443832,8);
        }
    }
    public Model Bake(Game game,Material mat,bool dynamic=false)
    {
        var v=Vertices.ToArray();
        var i=Triangles.ToArray();
        var vb=Buffer.New(game.GraphicsDevice,v,BufferFlags.VertexBuffer,dynamic?GraphicsResourceUsage.Dynamic:GraphicsResourceUsage.Default);
        var ib=Buffer.New(game.GraphicsDevice,i,BufferFlags.IndexBuffer,GraphicsResourceUsage.Default);
        var draw=new MeshDraw{
            VertexBuffers=[new VertexBufferBinding(vb,VertexPositionNormalColor.Layout,v.Length)],
            IndexBuffer=new IndexBufferBinding(ib,true,i.Length),DrawCount=i.Length,PrimitiveType=PrimitiveType.TriangleList};
        var bounds=BoundingBox.FromPoints(v.Select(p=>p.Position).ToArray());
        var sphere=BoundingSphere.FromBox(bounds);
        var mesh=new Mesh{Draw=draw,BoundingBox=bounds,BoundingSphere=sphere};
        var model=new Model{mesh,mat};
        model.BoundingBox=bounds;
        model.BoundingSphere=sphere;
        return model;
    }
    public static Material Paint(Game game,bool water=false)
    {
        return Material.New(game.GraphicsDevice,new MaterialDescriptor{Attributes={
            Diffuse=new MaterialDiffuseMapFeature(new ComputeVertexStreamColor()),
            DiffuseModel=new MaterialDiffuseLambertModelFeature(),
            Specular=new MaterialMetalnessMapFeature(new ComputeFloat(0.0f)),
            SpecularModel=new MaterialSpecularMicrofacetModelFeature(),
            MicroSurface=new MaterialGlossinessMapFeature(new ComputeFloat(water?.76f:.24f))
        }});
    }
}
