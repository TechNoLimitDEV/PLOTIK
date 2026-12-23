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
        using var game = new Game();
        game.Script.AddTask(async () => {
            var pipeline = GraphicsCompositorHelper.CreateDefault(enablePostEffects:false, clearColor:new Color(116,198,231));
            game.SceneSystem.GraphicsCompositor = pipeline;
            var scene = game.SceneSystem.SceneInstance.RootScene;
            var camera = new Entity("Helm") { new CameraComponent { Slot=pipeline.Cameras[0].ToSlotId(), FarClipPlane=1200 } };
            scene.Entities.Add(camera);
            camera.Transform.Position=new(0,3,7);
            camera.Transform.Rotation=Quaternion.RotationX(-0.2f);
            var sun=new Entity("Sun") { new LightComponent { Type=new LightDirectional { Shadow={ Enabled=true } }, Intensity=2.4f }};
            sun.Transform.Rotation=Quaternion.RotationYawPitchRoll(0.7f,-0.87f,0);
            scene.Entities.Add(sun);
            scene.Entities.Add(new Entity("Sky") {new LightComponent { Type=new LightAmbient(),Intensity=0.48f }});
            game.Window.Title="PLOTIK • Stride";
            var water=new PlaneProceduralModel{ Size=new Vector2(700,700) }.Generate(game.Services);
            water.Materials.Add(Material.New(game.GraphicsDevice,new MaterialDescriptor { Attributes = {
                Diffuse=new MaterialDiffuseMapFeature(new ComputeColor(new Color(16,137,156))),
                DiffuseModel=new MaterialDiffuseLambertModelFeature() }}));
            scene.Entities.Add(new Entity("Ocean"){new ModelComponent(water)});
            int frame=0;
            while(game.IsRunning) {
                await game.Script.NextFrame();
                if(++frame==15) {
                    Console.WriteLine("STRIDE_RENDERED");
                    if(args.Contains("--capture")) {
                        File.WriteAllText("ready.txt","OK");
                        await Task.Delay(3500);
                        game.Exit();
                    }
                }
            }
        });
        game.Run();
    }
}
