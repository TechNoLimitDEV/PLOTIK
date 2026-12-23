using System;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

namespace Plotik.Editor
{
    sealed class SurfaceImport : AssetPostprocessor
    {
        void OnPreprocessTexture()
        {
            if(!assetPath.StartsWith("Assets/Resources/Materials/"))return;
            var t=(TextureImporter)assetImporter;
            t.wrapMode=TextureWrapMode.Repeat;
            t.mipmapEnabled=true;
            t.filterMode=FilterMode.Trilinear;
            t.anisoLevel=8;
            t.maxTextureSize=1024;
            t.textureCompression=TextureImporterCompression.CompressedHQ;
            if(assetPath.EndsWith("_n.png"))
            {
                t.textureType=TextureImporterType.NormalMap;
                t.sRGBTexture=false;
            }
        }
    }

    public static class PlayerBuild
    {
        const string ScenePath="Assets/Passage.unity";
        [MenuItem("PLOTIK/Prepare ocean scene")]
        public static void Scene()
        {
            if(!File.Exists(ScenePath))
            {
                var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
                if(!EditorSceneManager.SaveScene(scene,ScenePath))throw new IOException(ScenePath);
            }
            EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(ScenePath,true)};
            PlayerSettings.productName="PLOTIK";
            PlayerSettings.companyName="TechNoLimitDEV";
            PlayerSettings.bundleVersion="0.2.0";
            PlayerSettings.colorSpace=ColorSpace.Linear;
            PlayerSettings.runInBackground=true;
            PlayerSettings.SetApplicationIdentifier(NamedBuildTarget.Standalone,"org.technolimitdev.plotik");
            PlayerSettings.SetScriptingBackend(NamedBuildTarget.Standalone,ScriptingImplementation.Mono2x);
            var shader=Shader.Find("Standard");
            if(!shader)throw new BuildFailedException("Standard PBR shader unavailable");
            // Include the normal/emission keyword sets for runtime materials after player stripping.
            foreach(bool light in new[]{false,true})
            {
                string path=light?"Assets/Resources/Filament.mat":"Assets/Resources/Paint.mat";
                if(File.Exists(path))continue;
                var m=new Material(shader){enableInstancing=true};
                m.SetTexture("_BumpMap",Resources.Load<Texture2D>("Materials/teak_n"));
                m.EnableKeyword("_NORMALMAP");
                if(light){m.EnableKeyword("_EMISSION");m.SetColor("_EmissionColor",Color.white);}
                AssetDatabase.CreateAsset(m,path);
            }
            foreach(string name in new[]{"Sky","Ocean","Lens","Rain","Coast"})
            {
                var s=Resources.Load<Shader>("Shaders/"+name);
                if(!s||ShaderUtil.ShaderHasError(s))throw new BuildFailedException("Shader "+name);
            }
            foreach(string path in Directory.GetFiles("Assets/Resources/Materials","*_n.png"))
                if(((TextureImporter)AssetImporter.GetAtPath(path.Replace('\\','/'))).textureType!=TextureImporterType.NormalMap)
                    throw new BuildFailedException("Normal map import: "+path);
            AssetDatabase.SaveAssets();
        }
        public static void Build()
        {
            string target=Environment.GetEnvironmentVariable("PLOTIK_TARGET");
            bool mac=target=="macOS-ARM64"||target=="macOS-Intel";
            if(!mac&&target!="Windows-x64")throw new BuildFailedException("PLOTIK_TARGET");
            var platform=mac?BuildTarget.StandaloneOSX:BuildTarget.StandaloneWindows64;
            if(EditorUserBuildSettings.activeBuildTarget!=platform)
                throw new BuildFailedException("Wrong -buildTarget");
            string output=Path.GetFullPath("../../build/Unity/"+target);
            Directory.CreateDirectory(output);
            Scene();
            PlayerSettings.SetArchitecture(NamedBuildTarget.Standalone,target=="macOS-ARM64"?1:0);
            PlayerSettings.SetUseDefaultGraphicsAPIs(platform,false);
            PlayerSettings.SetGraphicsAPIs(platform,new[]{mac?GraphicsDeviceType.Metal:GraphicsDeviceType.Direct3D11});
            var config=new BuildPlayerOptions {
                target=platform,scenes=new[]{ScenePath},
                locationPathName=Path.Combine(output,mac?"PLOTIK.app":"Plotik.exe"),
                options=BuildOptions.CompressWithLz4HC|BuildOptions.StrictMode
            };
            var report=BuildPipeline.BuildPlayer(config);
            if(report.summary.result!=BuildResult.Succeeded||report.summary.totalErrors>0)
                throw new BuildFailedException(report.summary.result.ToString());
            Debug.Log("Unity player built for "+target);
        }
    }
}
