Shader "Plotik/Rain" {
 SubShader {
  Tags { "Queue"="Transparent" "RenderType"="Transparent" }
  Blend SrcAlpha OneMinusSrcAlpha Cull Off ZWrite Off
  Pass {
   CGPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #include "UnityCG.cginc"
   struct v2f { float4 pos:SV_POSITION; fixed4 tint:COLOR; float2 uv:TEXCOORD0; };
   v2f vert(float4 vertex:POSITION, float4 tint:COLOR, float2 uv:TEXCOORD0){
      v2f o; o.pos=UnityObjectToClipPos(vertex); o.tint=tint; o.uv=uv; return o;
   }
   fixed4 frag(v2f i):SV_Target { return fixed4(i.tint.rgb,i.tint.a*sin(i.uv.y*3.14159)); }
   ENDCG
  }
 }
}
