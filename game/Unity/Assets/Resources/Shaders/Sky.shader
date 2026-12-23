Shader "Plotik/Stratus" {
 SubShader {
  Tags { "Queue"="Background" "RenderType"="Background" "PreviewType"="Skybox" }
  Cull Off ZWrite Off
  Pass {
   CGPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #pragma target 3.0
   #include "UnityCG.cginc"
   #include "Atmosphere.cginc"
   struct v2f { float4 pos:SV_POSITION; float3 d:TEXCOORD0; };
   v2f vert(float4 vertex:POSITION) {
     v2f o; o.pos=UnityObjectToClipPos(vertex); o.d=vertex.xyz; return o;
   }
   float bank(float2 p) {
     float r=.0, a=.54;
     for (int i=0;i<5;i++){
       r+=valueNoise(p)*a;
       p=mul(float2x2(1.64,1.21,-1.21,1.64),p)+7.3;
       a*=.52;
     }
     return r;
   }
   float4 frag(v2f i):SV_Target {
     float3 v=normalize(i.d);
     float2 p=v.xz*1.35/(.08+max(0.,v.y))+float2(.009,.002)*_OceanTime;
     float base=bank(p);
     float a=smoothstep(.57-_CloudCover,.77-_CloudCover,base)*smoothstep(.01,.17,v.y);
     float edge=saturate(.51+5.*(base-bank(p+_Solar.xz*.083)));
     float3 cloud=lerp(_Mist*.57,_Radiance*1.2+_Mist*.56,edge);
     float3 sky=lerp(skyColour(v),cloud,a);
     float stars=step(.998,hashCloud(floor(p*119.)))*(1.-_Solar.w)*saturate(v.y*2.);
     return float4(sky+stars*.39,1);
   }
   ENDCG
  }
 }
}
