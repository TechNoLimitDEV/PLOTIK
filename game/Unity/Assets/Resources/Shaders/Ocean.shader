Shader "Plotik/Pelagic" {
 Properties { _Ripples ("Capillaries", 2D) = "bump" {} }
 SubShader {
  Tags { "Queue"="Transparent-100" "RenderType"="Transparent" "DisableBatching"="True" }
  GrabPass { "_RefractedCoast" }
  Pass {
   Tags { "LightMode"="ForwardBase" }
   Cull Off ZWrite On
   CGPROGRAM
   #pragma target 3.0
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile_fwdbase
   #pragma multi_compile_fog
   #include "UnityCG.cginc"
   #include "AutoLight.cginc"
   #include "Atmosphere.cginc"
   sampler2D _Ripples, _RefractedCoast, _Mirror;
   UNITY_DECLARE_DEPTH_TEXTURE(_CameraDepthTexture);
   float _HasMirror;
   struct v2f {
     float4 pos:SV_POSITION;
     float3 p:TEXCOORD0;
     float4 screen:TEXCOORD1;
     float4 grab:TEXCOORD2;
     float3 n:TEXCOORD3;
     UNITY_FOG_COORDS(4)
     SHADOW_COORDS(5)
   };
   v2f vert(appdata_base v) {
     v2f o;
     float3 p=mul(unity_ObjectToWorld,v.vertex).xyz;
     float a=p.x*.36-p.z*.21+_OceanTime*1.3;
     float b=-p.z*.55-_OceanTime*1.7;
     float k=1.+1.2*_Squall;
     v.vertex.y=k*(sin(a)*.16+sin(b)*.105);
     o.n=float3(-.0576*cos(a)*k,1,k*(.0336*cos(a)+.05775*cos(b)));
     o.p=mul(unity_ObjectToWorld,v.vertex).xyz;
     o.pos=UnityObjectToClipPos(v.vertex);
     o.screen=ComputeScreenPos(o.pos);
     o.grab=ComputeGrabScreenPos(o.pos);
     UNITY_TRANSFER_FOG(o,o.pos);
     TRANSFER_SHADOW(o);
     return o;
   }
   float4 frag(v2f i):SV_Target {
     float3 eye=normalize(_WorldSpaceCameraPos-i.p);
     float2 p=i.p.xz;
     float2 uv=i.screen.xy/i.screen.w;
     float scene=LinearEyeDepth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,uv));
     float depth=max(0.,scene-i.screen.w);
     float2 fine=UnpackNormal(tex2D(_Ripples,p*.157+_OceanTime*float2(.031,.017))).xy;
     float2 coarse=UnpackNormal(tex2D(_Ripples,p.yx*.067-_OceanTime*float2(.018,.021))).yx;
     float3 n=normalize(i.n+float3(fine.x+coarse.x,0,fine.y+coarse.y)*(.24+.27*_Squall));
     float fresnel=.026+.974*pow(1.-saturate(dot(n,eye)),4.6);
     float2 offset=n.xz*.024*saturate(depth);
     float3 behind=tex2D(_RefractedCoast,i.grab.xy/i.grab.w+offset).rgb;
     float3 reflected=skyColour(reflect(-eye,n));
     if (_HasMirror>.5) {
        float2 sampleUV=uv+offset;
        float3 mirror=tex2D(_Mirror,saturate(sampleUV)).rgb;
        reflected=lerp(reflected,mirror,saturate(min(min(uv.x,1-uv.x),min(uv.y,1-uv.y))*15));
     }
     float3 through=exp(-depth*float3(.56,.172,.12));
     float3 tint=lerp(float3(.012,.417,.337),float3(.003,.084,.144),1.-exp(-.105*depth));
     float shade=SHADOW_ATTENUATION(i);
     float3 body=lerp(tint*(.12+.85*_Solar.w)*(.52+.48*shade),behind,through);
     float3 col=lerp(body,reflected,fresnel);
     float sun=saturate(dot(reflect(-eye,n),_Solar.xyz));
     col+=_Radiance*shade*(pow(sun,420.)*5.2+pow(sun,89.)*.22);
     float lace=valueNoise(p*5+fine+_OceanTime*.19);
     float edge=(1.-smoothstep(.04,.65,depth))*(.54+lace);
     float crest=smoothstep(.43,.58,i.p.y)*smoothstep(.42,.85,lace);
     col=lerp(col,(_Mist+.39)*(.45+.55*shade),saturate(edge+crest));
     if(_WorldSpaceCameraPos.y<i.p.y-.04) col=lerp(behind,float3(.012,.256,.242),.56);
     UNITY_APPLY_FOG(i.fogCoord,col);
     return float4(col,1);
   }
   ENDCG
  }
 }
}
