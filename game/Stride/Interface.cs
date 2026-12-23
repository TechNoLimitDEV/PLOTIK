using Stride.Core.Mathematics;
using Stride.Engine;
using Stride.Graphics;
using Stride.Games;
using System.IO.Compression;
namespace Plotik;
sealed class PlotikGame : Game
{
    Texture? font;
    SpriteBatch? batch;
    readonly List<(int X,int Y,string Line,float Scale,Color4 Ink)> lines=[];
    readonly List<(int X,int Y,int W,int H,Color4 Color)> panels=[];
    public void BeginUI(){lines.Clear();panels.Clear();}
    public void Panel(int x,int y,int w,int h,Color4 color)=>panels.Add((x,y,w,h,color));
    public void Text(int x,int y,string text,float size=.68f,Color4? ink=null)=>lines.Add((x,y,text,size,ink??Color4.White));
    protected override void Draw(GameTime time)
    {
        base.Draw(time);
        if(lines.Count==0)return;
        if(batch==null)
        {
            batch=new SpriteBatch(GraphicsDevice);
            var pixels=new Color[512*352];
            using var stream=new GZipStream(new MemoryStream(Convert.FromBase64String(Glyphs.Coverage)),CompressionMode.Decompress);
            var coverage=new byte[pixels.Length];
            stream.ReadExactly(coverage);
            for(int i=0;i<coverage.Length;i++){var a=coverage[i];pixels[i]=new Color(a,a,a,a);}
            font=Texture.New2D(GraphicsDevice,512,352,PixelFormat.R8G8B8A8_UNorm,pixels);
        }
        var target=GraphicsDevice.Presenter.BackBuffer;
        GraphicsContext.CommandList.SetRenderTargetAndViewport(null,target);
        float s=MathF.Min(target.Width/1120f,target.Height/720f);
        batch.Begin(GraphicsContext);
        foreach(var p in panels)
            batch.Draw(font,new Vector2(p.X*s,p.Y*s),new RectangleF(509,349,1,1),p.Color,0,Vector2.Zero,new Vector2(p.W*s,p.H*s),SpriteEffects.None,ImageOrientation.AsIs,0);
        foreach(var row in lines)
        {
            float x=row.X*s;
            foreach(char c in row.Line)
            {
                int i=Glyphs.Symbols.IndexOf(c);
                if(i<0)i=0;
                var area=new RectangleF((i%16)*32,(i/16)*32,32,32);
                batch.Draw(font,new Vector2(MathF.Round(x),row.Y*s),area,row.Ink,0,Vector2.Zero,row.Scale*s,SpriteEffects.None,ImageOrientation.AsIs,0);
                x+=row.Scale*s*Glyphs.Advance[i];
            }
        }
        batch.End();
    }
}
