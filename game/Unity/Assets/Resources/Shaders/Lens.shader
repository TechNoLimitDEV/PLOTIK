Shader "Plotik/Lens" {
 Properties { _MainTex ("Scene",2D)="white"{} }
 SubShader {
  Cull Off ZWrite Off ZTest Always
  Pass {
   CGPROGRAM
   #pragma vertex vert_img
   #pragma fragment frag
   #include "UnityCG.cginc"
   sampler2D _MainTex;
   float4 _MainTex_TexelSize;
   float _Bloom, _Exposure;
   float4 frag(v2f_img i):SV_Target {
     float3 c=tex2D(_MainTex,i.uv).rgb;
     if(_Bloom>.0){
       float3 glint=0;
       [unroll] for(int j=0;j<12;j++){
         float a=j*2.39996;
         float2 o=float2(cos(a),sin(a))*_MainTex_TexelSize.xy*(1.+j*1.19);
         glint+=max(0.,tex2D(_MainTex,i.uv+o).rgb-1.);
       }
       c+=glint*_Bloom/12.;
     }
     float2 r=i.uv-.5;
     c*=_Exposure*(1.-dot(r,r)*.39);
     c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14);
     return float4(saturate(c),1);
   }
   ENDCG
  }
 }
}
