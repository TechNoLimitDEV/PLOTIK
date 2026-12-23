#ifndef PLOTIK_ATMOSPHERE
#define PLOTIK_ATMOSPHERE
float4 _Solar;
float3 _Mist, _Zenith, _Radiance;
float _OceanTime, _Squall, _CloudCover;
float hashCloud(float2 p) {
 float3 q = frac(p.xyx*float3(.1031,.103,.0973));
 q += dot(q,q.yzx+33.33);
 return frac((q.x+q.y)*q.z);
}
float valueNoise(float2 p) {
 float2 i=floor(p), q=frac(p);
 q=q*q*(3.-2.*q);
 return lerp(lerp(hashCloud(i),hashCloud(i+float2(1,0)),q.x),
             lerp(hashCloud(i+float2(0,1)),hashCloud(i+1.),q.x),q.y);
}
float3 skyColour(float3 v) {
 float d=saturate(dot(v,_Solar.xyz));
 float3 sky=lerp(_Mist,_Zenith,pow(saturate(v.y),.52));
 return sky+_Radiance*(pow(d,17.)*.35+pow(d,415.)*.75+smoothstep(.99989,.99998,d)*11.);
}
#endif
