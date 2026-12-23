Shader "Plotik/Coast" {
Properties {
 _shoal ("Shells", 2D) = "white" {}
 _shoalN ("Sand", 2D) = "bump" {}
 _reef ("Basalt", 2D) = "white" {}
 _reefN ("Basalt detail", 2D) = "bump" {}
 _Biome ("Biome", Float) = 0
}
SubShader {
 Tags { "RenderType"="Opaque" }
 CGPROGRAM
 #pragma target 3.0
 #pragma surface surf Standard fullforwardshadows addshadow
 sampler2D _shoal, _shoalN, _reef, _reefN;
 float _Biome;
 struct Input { float3 worldPos; float3 worldNormal; INTERNAL_DATA };
 void surf(Input i, inout SurfaceOutputStandard o) {
     float3 p = i.worldPos;
     float3 N = WorldNormalVector(i, float3(0,0,1));
     float2 uv = p.xz + p.y * float2(.29,.13);
     float patch = tex2D(_reef, uv * .047).g;
     float wet = 1 - smoothstep(.08,.72,p.y + patch);
     float stones = saturate((1-N.y)*4.1 + (patch-.15)*3 + .28*(_Biome==1));
     float inland = smoothstep(.45,2.4,p.y + patch*4);
     float3 sand = tex2D(_shoal,uv*.65).rgb;
     float3 rock = tex2D(_reef,uv*.31).rgb;
     float3 turf = lerp(float3(.063,.153,.032),float3(.26,.32,.091),saturate(patch*4));
     if (_Biome==3) turf *= float3(.44,.77,.55);
     float3 bed = lerp(sand,turf*(.62+rock*2.7),inland);
     if (_Biome==2) bed = sand*float3(1.13,1.63,2.5);
     o.Albedo = lerp(bed,rock,stones)*lerp(1,.52,wet);
     o.Normal = normalize(lerp(UnpackNormal(tex2D(_shoalN,uv*.65)),UnpackNormal(tex2D(_reefN,uv*.31)),stones));
     o.Smoothness = .16 + .53*wet;
     o.Metallic = 0;
     o.Alpha = 1;
 }
 ENDCG
}
Fallback "Diffuse"
}
