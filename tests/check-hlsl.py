"""Compile the hand-written HLSL stages with Windows SDK fxc and Unity's CGIncludes.
This is independent of ShaderLab import, variant stripping and Metal conversion.
"""
import os,re,subprocess,tempfile
from pathlib import Path
src=Path('game/Unity/Assets/Resources/Shaders').resolve()
headers=next(Path(os.environ['RUNNER_TEMP']).glob('shader-sdk/**/UnityCG.cginc')).parent
fxc=sorted(Path("C:/Program Files (x86)/Windows Kits/10/bin").glob("*/x64/fxc.exe"))[-1]
defines=['SHADER_API_D3D11','UNITY_COMPILER_HLSL','UNITY_VERSION=600039','SHADER_TARGET=40',
         'DIRECTIONAL','UNITY_PASS_FORWARDBASE','UNITY_COLORSPACE_GAMMA_DISABLED']
with tempfile.TemporaryDirectory() as tmp:
    for source in sorted(src.glob('*.shader')):
        code=re.search(r'CGPROGRAM(.*?)ENDCG',source.read_text(),re.S)[1]
        entry=[('ps_5_0','frag'),('vs_5_0','vert_img' if source.stem=='Lens' else 'vert')]
        if source.stem=='Coast':
            # Exercise the surf function against Unity's SurfaceOutputStandard, before ShaderLab generates passes.
            code='''#include "UnityPBSLighting.cginc"
#define INTERNAL_DATA half3 tangentX; half3 tangentY; half3 tangentZ;
#define WorldNormalVector(i,n) half3(dot(i.tangentX,n),dot(i.tangentY,n),dot(i.tangentZ,n))
'''+code+'''
float4 checkSurface(float3 pos:TEXCOORD0,float3 n:TEXCOORD1):SV_Target {
    Input i=(Input)0; i.worldPos=pos; i.worldNormal=n; i.tangentZ=n;
    SurfaceOutputStandard o=(SurfaceOutputStandard)0; surf(i,o);
    return float4(o.Albedo+o.Normal,o.Smoothness);
}'''
            entry=[('ps_5_0','checkSurface')]
        file=Path(tmp)/'stage.hlsl'
        file.write_text('#include "HLSLSupport.cginc"\n#include "UnityShaderVariables.cginc"\n'+code)
        for profile,name in entry:
            for variant in ([],['SHADOWS_SCREEN','FOG_EXP2']) if source.stem=='Ocean' else ([],):
                macros=defines+variant+['SHADER_STAGE_VERTEX' if profile.startswith('vs') else 'SHADER_STAGE_FRAGMENT']
                print(source.stem,profile,variant,flush=True)
                subprocess.run([fxc,'/nologo','/T',profile,'/E',name,'/I',headers,'/I',src,
                                *['/D'+s for s in macros],'/Fo',Path(tmp)/'stage.bin',file],check=True)
