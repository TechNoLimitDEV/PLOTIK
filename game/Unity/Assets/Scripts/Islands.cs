using UnityEngine;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using static UnityEngine.Mathf;
using Object = UnityEngine.Object;

namespace Plotik
{
    public sealed class Islands : IDisposable
    {
        // Match world.gd in world coordinates, with Godot Z inverted for Unity.
        public static float Height(float x, float z, float r, float h, float phase)
        {
            x /= r;
            z /= -r;
            float d = Sqrt(x*x + z*z);
            float a = Atan2(z,x) + phase;
            float shore = 1 + .07f*Sin(3*a) + .04f*Sin(7*a + phase);
            return Max(-16, h*(shore - d + Clamp01(1-d)*(.14f*Sin(11*x+phase)*Cos(9*z) + .08f*Sin(4*a)*d)));
        }

        public static Mesh Grid(int n, Vector3[] points, bool normals = true)
        {
            var uv = new Vector2[points.Length];
            int[] tris = new int[n*n*6];
            for (int i = 0; i < points.Length; ++i) uv[i] = new Vector2(points[i].x, points[i].z);
            for (int j = 0, k = 0; j < n; ++j)
            for (int i = 0; i < n; ++i)
            {
                int a = j*(n+1)+i, b = a+n+1;
                tris[k++]=a; tris[k++]=b; tris[k++]=a+1;
                tris[k++]=b; tris[k++]=b+1; tris[k++]=a+1;
            }
            var mesh = new Mesh { vertices = points, uv = uv, triangles = tris };
            if (normals) { mesh.RecalculateNormals(); mesh.RecalculateTangents(); }
            return mesh;
        }

        sealed class Land
        {
            public float R,H,A;
            public int Kind,Id;
            public Vector3 Pos;
            public GameObject Root;
            public Task<Vector3[]> Bake;
            public Mesh Mesh;
            public Vector3[] Heights(int n)
            {
                var vertices = new Vector3[(n+1)*(n+1)];
                for(int j=0;j<=n;j++)
                for(int i=0;i<=n;i++)
                {
                    float x=R*2.9f*(i/(float)n-.5f), z=R*2.9f*(j/(float)n-.5f);
                    float y=Height(x,z,R,H,A);
                    if (i==0 || i==n || j==0 || j==n) y=-16;
                    vertices[j*(n+1)+i]=new Vector3(x,y,z);
                }
                return vertices;
            }
        }

        readonly List<Land> lands = new List<Land>();
        readonly Shipyard assets;
        readonly Material[] biomes = new Material[4];
        readonly bool light;
        readonly int resolution;
        public Islands(Shipyard yard,JArray islands,bool lite)
        {
            assets=yard;
            light=lite;
            resolution=lite?96:184;
            for (int i=0;i<4;i++)
            {
                var mat=biomes[i]=new Material(Resources.Load<Shader>("Shaders/Coast"));
                mat.SetFloat("_Biome",i);
                foreach(string kind in new[]{"reef","shoal"})
                {
                    mat.SetTexture("_"+kind,assets[kind].mainTexture);
                    mat.SetTexture("_"+kind+"N",assets[kind].GetTexture("_BumpMap"));
                }
            }
            foreach (var a in islands)
                lands.Add(new Land {Pos=new Vector3((float)a["x"],0,-(float)a["z"]),
                    R=(float)a["r"],H=(float)a["h"],A=(float)a["phase"],Kind=(int)a["type"],Id=(int)a["id"]});
        }

        void Plant(Land land)
        {
            var rng=new System.Random(land.Id*719+(int)(land.A*943));
            float Next()=>(float)rng.NextDouble();
            int count=(int)(land.R* (light?1.05f:2.55f));
            for(int i=0;i<count;i++)
            {
                float t=Next()*6.283185f, r=land.R*Sqrt(Next());
                float x=r*Cos(t), z=r*Sin(t);
                float y=Height(x,z,land.R,land.H,land.A);
                if (r<6 || y<.15f) continue;
                bool rock=land.Kind==2 || (land.Kind==1 && Next()<.7f) || Next()<.18f;
                bool palm=!rock && i%4==0;
                string asset=rock?"stone":palm?"palm":"herb";
                float size=rock?2+Next()*9:palm?.69f+.59f*Next():1.2f+1.6f*Next();
                var go=assets.Place(asset,land.Root.transform,new Vector3(x,y-(rock?.11f*size:.115f),z));
                go.transform.localScale=Vector3.one*size;
                go.transform.localRotation=Quaternion.Euler(Next()*8,Next()*360,Next()*9);
                var group=go.AddComponent<LODGroup>();
                var renders=go.GetComponents<Renderer>();
                group.SetLODs(new[]{new LOD(palm?.018f:rock?.022f:.029f,renders)});
                group.RecalculateBounds();
            }
        }

        public void Update(Vector3 eye)
        {
            foreach(var land in lands)
            {
                float d=Vector3.Distance(eye,land.Pos)-land.R;
                if(d>(light?405:850))
                {
                    if(land.Root){ Object.Destroy(land.Root); Object.Destroy(land.Mesh); }
                    land.Bake=null;
                    continue;
                }
                if(land.Root)continue;
                if(land.Bake==null)land.Bake=Task.Run(()=>land.Heights(resolution));
                if(!land.Bake.IsCompleted)continue;
                var go=land.Root=new GameObject("Island "+land.Id);
                go.transform.position=land.Pos;
                land.Mesh=Grid(resolution,land.Bake.Result);
                land.Bake=null;
                go.AddComponent<MeshFilter>().sharedMesh=land.Mesh;
                go.AddComponent<MeshRenderer>().sharedMaterial=biomes[land.Kind];
                Plant(land);
            }
        }
        public void Dispose()
        {
            foreach(var land in lands) { Object.Destroy(land.Root); Object.Destroy(land.Mesh); }
            foreach(var m in biomes) Object.Destroy(m);
        }
    }
}
