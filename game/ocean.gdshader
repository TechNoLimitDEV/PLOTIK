shader_type spatial;
render_mode cull_disabled, depth_draw_always;
uniform float time;
uniform float amplitude=1.;
uniform vec3 sun_dir;
uniform vec3 tint;
uniform float detail=1.0;
varying vec3 wp;

float wave(vec2 p){
 return (sin(p.x*.36+p.y*.21+time*1.3)*.16+sin(p.y*.55-time*1.7)*.105)*amplitude;
}
void vertex(){
 vec3 q=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 VERTEX.y=wave(q.xz);
 wp=vec3(q.x,VERTEX.y,q.z);
}
void fragment(){
 vec2 p=wp.xz;
 vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
 float dist=length(CAMERA_POSITION_WORLD-wp);
 float fine=detail*.045*clamp(1.0-dist/145.,0.,1.);
 vec2 rip=vec2(sin(p.x*3.1+p.y*1.7+time*1.9)+cos(p.y*6.-time*2.7),sin(p.y*3.95-p.x*1.4-time*2.)+sin(p.x*8.+time*4.))*fine;
 float c=.16*amplitude*cos(p.x*.36+p.y*.21+time*1.3);
 vec3 n=normalize(vec3(-.36*c+rip.x,1.,-.21*c-.05775*amplitude*cos(p.y*.55-time*1.7)+rip.y));
 float fres=pow(1.-clamp(abs(dot(n,eye)),0.,1.),4.);
 vec3 ref=reflect(-eye,n);
 float sparkle=pow(max(0.,dot(ref,sun_dir)),320.);
 float streak=pow(max(0.,dot(ref,sun_dir)),18.);
 float foam=smoothstep(.22,.27,wp.y/amplitude+rip.x*.26);
 vec3 pool=mix(vec3(.006,.17,.265),vec3(.025,.42,.49),smoothstep(-.2,.35,wp.y+sin(p.y*.12)*.09));
 vec3 sky=mix(tint,vec3(.10,.39,.61),clamp(ref.y*1.8,0.,1.));
 ALBEDO=mix(pool,sky,.18+.78*fres)+vec3(foam*.26);
 ROUGHNESS=.24;
 METALLIC=.12;
 EMISSION=(vec3(1.,.80,.48)*(sparkle*1.8+streak*.13)+tint*.08)*max(sun_dir.y,0.);
 NORMAL=mat3(VIEW_MATRIX)*n;
 if(!FRONT_FACING){ NORMAL=-NORMAL; ALBEDO=vec3(.03,.54,.52); }
}
