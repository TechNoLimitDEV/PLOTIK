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
            var paint=Surface.Paint(game);
            void Show(string name,Surface s,Vector3 position)
            {
                var obj=new Entity(name){new ModelComponent(s.Bake(game,paint))};
                obj.Transform.Position=position;
                scene.Entities.Add(obj);
            }
            Show("island",Archipelago.Island(52,8.84f,1.3f,0,72),new Vector3(0,0,-66));
            for(int x=-1;x<=1;x++)
            for(int z=-1;z<=1;z++) Show("deck",Archipelago.Deck(x*3+z+9),new(x*2,.55f,z*2));
            Show("sail",Archipelago.Sail(),new(1,.55f,0));
            Show("chest",Archipelago.Prop("box"),new(-1.9f,.55f,1));
            Show("lamp",Archipelago.Prop("lamp"),new(-1.9f,.55f,-2));
            camera.Transform.Position=new(4.6f,3.8f,7.6f);
            camera.Transform.Rotation=Quaternion.RotationYawPitchRoll(.48f,-.265f,0);
            int frame=0;
            while(game.IsRunning) {
                await game.Script.NextFrame();
                if(++frame==15) {
                    Console.WriteLine("STRIDE_RENDERED");
                    if(args.Contains("--capture")) {
                        File.WriteAllText("ready.txt","OK");
                        Thread.Sleep(3500);
                        game.Exit();
                    }
                }
            }
        });
        game.Run();
    }
}
