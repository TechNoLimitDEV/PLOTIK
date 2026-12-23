shader_type sky;
uniform vec3 zenith;
uniform vec3 horizon;
uniform vec3 sun_dir;
uniform float clock;
uniform float storm;
float hash(vec2 p){
 vec3 p3=fract(vec3(p.xyx)*.1031);
 p3+=dot(p3,p3.yzx+33.33);
 return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p){
 vec2 f=fract(p); f=f*f*(3.-2.*f); vec2 i=floor(p);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void sky(){
 vec3 d=EYEDIR;
 float h=max(.0,d.y);
 vec3 col=mix(horizon,zenith,pow(min(1.,h*1.6),.54));
 float s=max(0.,dot(d,sun_dir));
 col+=vec3(1.,.65,.35)*(.44*pow(s,9.)+pow(s,100.)*.64+smoothstep(.9992,.9995,s)*3.);
 vec2 u=d.xz/(h+.09)*1.3+vec2(clock*.008,clock*.004);
 float v=noise(u)*.53+noise(u*2.4)*.26+noise(u*5.)*.13+noise(u*11.)*.08;
 float cover=smoothstep(.49-storm*.14,.70-storm*.12,v);
 col=mix(col,horizon*(.79+v*.54-storm*.25),cover*smoothstep(.0,.13,h));
 col+=smoothstep(.998,1.,hash(floor(d.xy*550.)))*clamp(-sun_dir.y*2.,0.,1.)*smoothstep(.05,.4,h);
 COLOR=col;
}
