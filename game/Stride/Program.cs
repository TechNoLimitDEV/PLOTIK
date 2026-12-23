using Stride.Core.Mathematics;
using Stride.Engine;
using Stride.Rendering;
using Stride.Rendering.Compositing;
using Stride.Rendering.Lights;
using Stride.Rendering.Materials;
using Stride.Rendering.Materials.ComputeColors;
using Stride.Rendering.ProceduralModels;

namespace Plotik;
internal static class Program
{
    static void Main(string[] args)
    {
        using var rules = new Session();
        if(args.Contains("--rules-test"))
        {
            rules.Send(new{start="solo",slot=5,mode=1,seed=72});
            var limit=DateTime.UtcNow.AddSeconds(12);
            bool crafted=false;
            while(DateTime.UtcNow<limit)
            {
                if(rules.Frames.TryDequeue(out var packet)&&packet.TryGetProperty("me",out var player))
                {
                    if(player.GetProperty("bag").TryGetProperty("rod",out _)){
                        Console.WriteLine("WORLD_CLIENT_OK");return;
                    }
                    if(!crafted){rules.Send(new{act="craft",item="rod"});crafted=true;}
                }
                Thread.Sleep(20);
            }
            throw new TimeoutException("World did not reply");
        }
        using var game = new PlotikGame();
        game.Script.AddTask(async () => {
            var pipeline = GraphicsCompositorHelper.CreateDefault(enablePostEffects:false, clearColor:new Color(116,198,231));
            game.SceneSystem.GraphicsCompositor = pipeline;
            var scene = game.SceneSystem.SceneInstance.RootScene;
            var camera = new Entity("Helm") { new CameraComponent { Slot=pipeline.Cameras[0].ToSlotId(), VerticalFieldOfView=55, FarClipPlane=1200 } };
            scene.Entities.Add(camera);
            camera.Transform.Position=new(0,3,7);
            camera.Transform.Rotation=Quaternion.RotationX(-0.2f);
            var sun=new Entity("Sun") { new LightComponent { Type=new LightDirectional { Shadow={ Enabled=true } }, Intensity=1.16f }};
            sun.Transform.Rotation=Quaternion.RotationYawPitchRoll(0.7f,-0.87f,0);
            scene.Entities.Add(sun);
            scene.Entities.Add(new Entity("Sky") {new LightComponent { Type=new LightAmbient(),Intensity=0.40f }});
            game.Window.Title="PLOTIK • Stride";
            var waves=new Sea(game,scene);
            var paint=Surface.Paint(game);
            var client=new Play(game,scene,camera,rules,waves,paint);
            while(game.IsRunning) {
                await game.Script.NextFrame();
                client.Step(Math.Clamp((float)game.UpdateTime.Elapsed.TotalSeconds,0.001f,0.1f),args);
            }
        });
        game.Run();
    }
}
