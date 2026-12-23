using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using UnityEngine;
using UnityEngine.Rendering;
using Object = UnityEngine.Object;

namespace Plotik
{
    // One immutable shared mesh per design, split by material. No external model loader.
    public sealed class Shipyard : IDisposable
    {
        readonly Dictionary<string, Material> palette = new Dictionary<string, Material>();
        readonly Dictionary<string, (Mesh mesh, Material[] mats)> library =
            new Dictionary<string, (Mesh, Material[])>();
        public Material this[string id] => palette[id];

        public Shipyard()
        {
            foreach (var row in Resources.Load<TextAsset>("palette").text.Split('\n'))
            {
                if (string.IsNullOrWhiteSpace(row)) continue;
                var f = row.Trim().Split(' ');
                var mat = new Material(Shader.Find("Standard")) { name = f[0], enableInstancing = true };
                ColorUtility.TryParseHtmlString("#" + f[2], out var tint);
                mat.color = tint;
                mat.mainTexture = Resources.Load<Texture2D>("Materials/" + f[1]);
                mat.SetTexture("_BumpMap", Resources.Load<Texture2D>("Materials/" + f[1] + "_n"));
                mat.SetFloat("_BumpScale", .67f);
                mat.EnableKeyword("_NORMALMAP");
                mat.SetFloat("_Metallic", float.Parse(f[3], System.Globalization.CultureInfo.InvariantCulture));
                mat.SetFloat("_Glossiness", float.Parse(f[4], System.Globalization.CultureInfo.InvariantCulture));
                if (f[0] == "amber")
                {
                    mat.EnableKeyword("_EMISSION");
                    mat.SetColor("_EmissionColor", new Color(5, 1.65f, .22f));
                }
                palette.Add(f[0], mat);
            }
        }

        static Vector3 Point(BinaryReader br)
        {
            float x = br.ReadSingle(), north = br.ReadSingle(), up = br.ReadSingle();
            return new Vector3(x, up, north);
        }

        public (Mesh mesh, Material[] mats) Read(string id)
        {
            if (library.TryGetValue(id, out var cached)) return cached;
            var bytes = Resources.Load<TextAsset>("Ships/" + id);
            if (!bytes) throw new InvalidDataException("Missing model " + id);
            using var br = new BinaryReader(new MemoryStream(bytes.bytes));
            if (Encoding.ASCII.GetString(br.ReadBytes(4)) != "PLT1") throw new InvalidDataException(id);
            int count = br.ReadInt32();
            var parts = new int[count][];
            var surface = new Material[count];
            var v = new List<Vector3>();
            var normals = new List<Vector3>();
            var uv = new List<Vector2>();
            for (int i = 0; i < count; ++i)
            {
                var key = Encoding.ASCII.GetString(br.ReadBytes(16)).TrimEnd('\0');
                surface[i] = palette[key];
                int nv = br.ReadInt32(), ni = br.ReadInt32(), start = v.Count;
                for (int j = 0; j < nv; ++j)
                {
                    v.Add(Point(br));
                    normals.Add(Point(br));
                    uv.Add(new Vector2(br.ReadSingle(), br.ReadSingle()));
                }
                int[] face = parts[i] = new int[ni];
                for (int j = 0; j < ni; j += 3)
                {
                    face[j] = start + br.ReadInt32();
                    face[j + 2] = start + br.ReadInt32();
                    face[j + 1] = start + br.ReadInt32();
                }
            }
            if (br.BaseStream.Position != br.BaseStream.Length) throw new InvalidDataException(id);
            var mesh = new Mesh { name = id, subMeshCount = count };
            mesh.SetVertices(v);
            mesh.SetNormals(normals);
            mesh.SetUVs(0, uv);
            for (int i = 0; i < count; ++i) mesh.SetTriangles(parts[i], i);
            mesh.RecalculateTangents();
            mesh.UploadMeshData(true);
            Resources.UnloadAsset(bytes);
            return library[id] = (mesh, surface);
        }

        public GameObject Place(string id, Transform parent, Vector3 pos, bool preview = false)
        {
            var model = Read(id);
            var go = new GameObject(id);
            go.transform.SetParent(parent, false);
            go.transform.localPosition = pos;
            go.AddComponent<MeshFilter>().sharedMesh = model.mesh;
            var renderer = go.AddComponent<MeshRenderer>();
            renderer.sharedMaterials = model.mats;
            if (preview) renderer.shadowCastingMode = ShadowCastingMode.Off;
            if (!preview && (id == "lamp" || id == "fire" || id == "beacon"))
            {
                var node = new GameObject("Filament");
                node.transform.SetParent(go.transform, false);
                node.transform.localPosition = Vector3.up * (id == "lamp" ? 1.65f : id == "fire" ? .65f : 3.64f);
                var light = node.AddComponent<Light>();
                light.type = LightType.Point;
                light.color = new Color(1, .53f, .23f);
                light.range = 7;
                light.intensity = 2.45f;
            }
            return go;
        }

        public void Dispose()
        {
            foreach (var asset in library.Values) Object.Destroy(asset.mesh);
            foreach (var mat in palette.Values) Object.Destroy(mat);
        }
    }
}
