using UnityEngine;
using UnityEngine.Rendering;
using static UnityEngine.Mathf;

namespace Plotik
{
    [RequireComponent(typeof(Camera))]
    public sealed class OceanLight : MonoBehaviour
    {
        Camera eye, reflection;
        Mesh grid;
        Material sea,sky,lens;
        GameObject surface;
        RenderTexture mirror;
        Light key;
        ParticleSystem rain;
        bool reduced;
        public float Exposure=1;
        public float Bloom=.25f;
        public bool Submerged {get; private set;}

        public void Setup(bool lite)
        {
            reduced=lite;
            eye=GetComponent<Camera>();
            eye.allowHDR=true;
            eye.nearClipPlane=.065f;
            eye.farClipPlane=lite?650:1200;
            eye.depthTextureMode=DepthTextureMode.Depth;
            eye.renderingPath=RenderingPath.Forward;
            eye.clearFlags=CameraClearFlags.Skybox;
            QualitySettings.shadows=ShadowQuality.All;
            QualitySettings.shadowResolution=lite?ShadowResolution.Medium:ShadowResolution.High;
            QualitySettings.shadowCascades=lite?2:4;
            QualitySettings.shadowDistance=lite?45:119;
            QualitySettings.anisotropicFiltering=AnisotropicFiltering.ForceEnable;
            QualitySettings.antiAliasing=lite?0:4;
            QualitySettings.pixelLightCount=lite?2:6;
            QualitySettings.vSyncCount=1;
            RenderSettings.ambientMode=AmbientMode.Trilight;
            RenderSettings.fog=true;
            RenderSettings.fogMode=FogMode.ExponentialSquared;
            key=new GameObject("Sun and moon").AddComponent<Light>();
            key.type=LightType.Directional;
            key.shadows=lite?LightShadows.Hard:LightShadows.Soft;
            key.shadowBias=.035f;
            key.shadowNormalBias=.23f;
            key.shadowStrength=.87f;
            RenderSettings.sun=key;
            sky=RenderSettings.skybox=new Material(Resources.Load<Shader>("Shaders/Sky"));
            lens=new Material(Resources.Load<Shader>("Shaders/Lens"));
            sea=new Material(Resources.Load<Shader>("Shaders/Ocean"));
            sea.SetTexture("_Ripples",Resources.Load<Texture2D>("Materials/water_n"));
            surface=new GameObject("Ocean"){layer=4};
            surface.AddComponent<MeshRenderer>().sharedMaterial=sea;
            int n=lite?128:242;
            var pts=new Vector3[(n+1)*(n+1)];
            // Dense central grid stretches to the horizon. Never move an individual crest with the camera.
            float Grid(int step)
            {
                float t=step*2f/n-1;
                return 32*t+1280*Pow(Abs(t),6)*Sign(t);
            }
            for(int j=0;j<=n;j++)
            for(int i=0;i<=n;i++)pts[j*(n+1)+i]=new Vector3(Grid(i),0,Grid(j));
            grid=Islands.Grid(n,pts,false);
            grid.bounds=new Bounds(Vector3.zero,new Vector3(2700,5,2700));
            surface.AddComponent<MeshFilter>().sharedMesh=grid;
            if(!lite)
            {
                reflection=new GameObject("Reflected coast").AddComponent<Camera>();
                reflection.enabled=false;
                mirror=new RenderTexture(768,432,24,RenderTextureFormat.DefaultHDR);
                sea.SetTexture("_Mirror",mirror);
            }
            rain=new GameObject("Rain").AddComponent<ParticleSystem>();
            rain.Stop(true,ParticleSystemStopBehavior.StopEmittingAndClear);
            var main=rain.main;
            main.simulationSpace=ParticleSystemSimulationSpace.World;
            main.startSpeed=19;
            main.startLifetime=1.1f;
            main.startSize=.017f;
            main.startColor=new Color(.74f,.85f,.97f,.38f);
            main.maxParticles=lite?900:3100;
            var shape=rain.shape;
            shape.shapeType=ParticleSystemShapeType.Box;
            shape.scale=new Vector3(22,22,1);
            var draw=rain.GetComponent<ParticleSystemRenderer>();
            draw.renderMode=ParticleSystemRenderMode.Stretch;
            draw.velocityScale=.016f;
            draw.lengthScale=1;
            draw.sharedMaterial=new Material(Resources.Load<Shader>("Shaders/Rain"));
            rain.transform.rotation=Quaternion.Euler(81,35,0);
            rain.Play();
        }

        public void Weather(float clock,float hour,int weather)
        {
            var p=eye.transform.position;
            bool storm=weather==2;
            surface.transform.position=new Vector3(Round(p.x),0,Round(p.z));
            float height=(Sin(.36f*p.x-.21f*p.z+1.3f*clock)*.16f+
                          Sin(-.55f*p.z-1.7f*clock)*.105f)*(storm?2.2f:1);
            Submerged=p.y<height;
            float a=(hour-6)*PI/12;
            var sun=new Vector3(Cos(a),Sin(a),.34f).normalized;
            float day=SmoothStep(0,1,InverseLerp(-.17f,.17f,sun.y));
            float heat=SmoothStep(0,1,InverseLerp(.02f,.55f,sun.y));
            float haze=storm?.36f:weather==1?.66f:1;
            var dusk=Color.Lerp(new Color(1,.41f,.177f),new Color(.98f,.88f,.72f),heat);
            key.transform.rotation=Quaternion.LookRotation(sun.y>=0?-sun:sun);
            key.color=Color.Lerp(new Color(.41f,.62f,.95f),dusk,day);
            key.intensity=Lerp(.22f,2.1f,day)*haze;
            var mist=Color.Lerp(new Color(.016f,.036f,.085f),Color.Lerp(new Color(1.02f,.42f,.18f),
                new Color(.56f,.76f,.87f),heat),day)*haze;
            var zenith=Color.Lerp(new Color(.003f,.006f,.02f),new Color(.039f,.257f,.516f),day)*haze;
            RenderSettings.ambientSkyColor=Color.Lerp(new Color(.061f,.09f,.18f),new Color(.58f,.78f,.98f),day)*haze;
            RenderSettings.ambientEquatorColor=Color.Lerp(new Color(.035f,.055f,.1f),new Color(.52f,.61f,.65f),day)*haze;
            RenderSettings.ambientGroundColor=new Color(.23f,.25f,.235f)*Lerp(.26f,1,day)*haze;
            RenderSettings.fogColor=Submerged?new Color(.014f,.208f,.24f):mist;
            RenderSettings.fogDensity=Submerged?.096f:weather==3?.019f:storm?.0091f:reduced?.0041f:.0025f;
            Shader.SetGlobalFloat("_OceanTime",clock);
            Shader.SetGlobalFloat("_Squall",storm?1:0);
            Shader.SetGlobalFloat("_CloudCover",1-haze);
            Shader.SetGlobalVector("_Solar",new Vector4(sun.x,sun.y,sun.z,day));
            Shader.SetGlobalColor("_Zenith",zenith);
            Shader.SetGlobalColor("_Mist",mist);
            Shader.SetGlobalColor("_Radiance",dusk*(day*haze));
            rain.transform.position=p+Vector3.up*10;
            var emission=rain.emission;
            emission.rateOverTime=Submerged?0:storm?(reduced?755:2700):weather==1?530:0;
        }

        void OnPreCull()
        {
            if(!sea)return;
            bool active=reflection && !Submerged && transform.position.y>.16f;
            sea.SetFloat("_HasMirror",active?1:0);
            if(!active)return;
            reflection.CopyFrom(eye);
            reflection.enabled=false;
            reflection.cullingMask=eye.cullingMask & ~(1<<4);
            reflection.allowMSAA=false;
            reflection.targetTexture=mirror;
            reflection.depthTextureMode=DepthTextureMode.None;
            var flip=Matrix4x4.Scale(new Vector3(1,-1,1));
            reflection.transform.position=flip.MultiplyPoint(transform.position);
            var view=reflection.worldToCameraMatrix=eye.worldToCameraMatrix*flip;
            var point=view.MultiplyPoint(new Vector3(0,-.075f,0));
            var normal=view.MultiplyVector(Vector3.up).normalized;
            reflection.projectionMatrix=eye.CalculateObliqueMatrix(new Vector4(normal.x,normal.y,normal.z,-Vector3.Dot(point,normal)));
            bool old=GL.invertCulling;
            try { GL.invertCulling=!old; reflection.Render(); }
            finally { GL.invertCulling=old; }
        }
        void OnRenderImage(RenderTexture src, RenderTexture dest)
        {
            if(!lens){Graphics.Blit(src,dest);return;}
            lens.SetFloat("_Exposure",Exposure);
            lens.SetFloat("_Bloom",reduced?0:Bloom);
            Graphics.Blit(src,dest,lens);
        }
        void OnDestroy()
        {
            if(mirror)mirror.Release();
            if(rain)Destroy(rain.GetComponent<ParticleSystemRenderer>().sharedMaterial);
            Destroy(grid); Destroy(mirror); Destroy(lens); Destroy(sea); Destroy(sky);
        }
    }
}
