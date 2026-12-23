shader_type canvas_item;
float swell(vec2 p,float t){
 return sin(p.x*6.+t)*.046+sin(p.x*17.-t*.7)*.016+cos(p.x*34.+t)*.009;
}
void fragment(){
 vec2 uv=UV;
 vec3 c=mix(vec3(.021,.116,.19),vec3(.075,.48,.54),uv.x);
 vec2 p=uv-vec2(.765,.335);p.x*=1.63;
 float r=length(p);
 c+=vec3(.89,.46,.20)*exp(-r*5.);
 c=mix(c,vec3(1.,.79,.44),1.-smoothstep(.137,.139,r));
 for(int i=0;i<13;i++){
  float f=float(i);
  float edge=.355+.052*f+swell(uv+f*.42,TIME*.49+f);
  vec3 water=mix(vec3(.16,.71,.68),vec3(.016,.09,.16),f*.081);
  water+=vec3(.55,.29,.12)*exp(-abs(uv.x-.76)*22.)*(1.-f*.08);
  c=mix(c,water,smoothstep(edge-.002,edge+.002,uv.y));
  c+=vec3(.08,.14,.12)*exp(-abs(uv.y-edge)*350.);
 }
 COLOR=vec4(c,1.);
}
