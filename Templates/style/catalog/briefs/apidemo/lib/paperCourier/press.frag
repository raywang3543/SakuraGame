precision highp float;
precision highp int;
#include <material_varyings.glsl>
uniform sampler2D print_texture;
uniform Paper {
  vec4 params; // surface, number of boxes, X handedness, grain strength
  vec4 sun;    // light direction, paper lighting enabled
  vec4 person; // foot position and visibility
  vec4 pose;   // paper's horizontal axis in XZ
  vec4 boxes[36]; // pairs: XZ center and half extent, height in .x
} paper;

float grain(vec2 p) {
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float clouds(vec2 u){
 vec2 i=floor(u);vec2 f=fract(u);f=f*f*(3.0-2.0*f);
 return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),mix(grain(i+vec2(0,1)),grain(i+1.),f.x),f.y);
}
vec3 space(vec3 ray){
 vec2 uv=vec2(atan(ray.x,ray.z),ray.y);
 vec2 field=uv*295.;
 float stars=step(.988,grain(floor(field)))*(1.-smoothstep(.03,.38,length(fract(field)-.5)));
 float a=.218-.35*abs(ray.x*ray.x)-ray.y;
 vec3 sky=mix(vec3(.004,.009,.066),vec3(.028,.124,.54),exp(-abs(a)*17.));
 sky+=stars*.86+vec3(.12,.42,.58)*exp(-abs(a)*55.);
 float sea=clouds(uv*vec2(16.,60.))*.51+clouds(uv*vec2(49.,105.))*.29+clouds(uv*vec2(121.,233.))*.2;
 vec3 earth=mix(vec3(.022,.19,.6),vec3(.04,.62,.91),sea);
 earth=mix(earth,vec3(.72,.87,1.),smoothstep(.53,.67,sea));
 earth+=vec3(.33,.54,.53)*exp(-abs(a)*35.);
 vec2 ds=ray.xy-vec2(-.624,.344);
 vec3 halo=vec3(1.,.53,.18)*(exp(-length(ds)*12.)*.85+.28*exp(-length(ds)*6.));
 halo+=vec3(1.,.85,.53)*exp(-length(ds)*61.)*(3.+cos(12.*atan(ds.y,ds.x)));
 return mix(sky,earth,smoothstep(-.004,.002,a))+halo;
}
// Intersect a ray towards the light with each vertical box.
float shade(vec3 p,vec2 slope){
  float shadow = 0.;
  vec2 inv = 1. / mix(vec2(.00001), slope, step(vec2(.00001), abs(slope)));
  for(int i=0; i<18; i++){
    if(float(i)>=paper.params.y) break;
    vec4 box = paper.boxes[2*i];
    vec2 o = box.xy - p.xz;
    vec2 a = (o-box.zw)*inv, b = (o+box.zw)*inv;
    vec2 lo = min(a,b), hi = max(a,b);
    float height = paper.boxes[2*i+1].x;
    float f = min(min(hi.x,hi.y),height-p.y)-max(.025,max(lo.x,lo.y));
    shadow = max(shadow,smoothstep(-.019,.044,f));
  }
  return shadow;
}

// Project the light ray into the courier plane and soften the cutout.
// Near grazing incidence only the contact patch should remain.
float silhouette(vec3 p,vec2 slope){
  vec3 foot = paper.person.xyz;
  if(paper.person.w < .5 || p.y > foot.y+1.9) return 0.;
  vec2 base = p.xz-foot.xz+slope*(foot.y-p.y);
  vec2 axis = paper.pose.xy;
  float contact = length((p.xz-foot.xz)*vec2(1.,1.27));
  float ground = (1.-smoothstep(.07,.53,contact))*exp(-3.*abs(foot.y-p.y));
  float denom = slope.x*axis.y-slope.y*axis.x;
  if(abs(denom)<.0001) return ground;
  float t = -(base.x*axis.y-base.y*axis.x)/denom;
  float u = dot(base+slope*t,axis);
  float legs = length(vec2((abs(u)-.16)*1.7,(t-.23)*.8))-.21;
  float body = length(vec2(u*.92,t-.74))-.45;
  float head = length(vec2(u*.85,t-1.38))-.457;
  float arm = length(vec2(abs(u)-.425,(t-.91)*.9))-.132;
  float hat = length(vec2(u*.75,t-1.6))-.366;
  float edge = min(min(min(body,head),legs),min(hat,arm));
  float blur = .028+max(0.,foot.y-p.y)*.056;
  float f = (1.-smoothstep(-blur,blur,edge))*step(p.y,foot.y+t);
  return max(f*.86,ground);
}

void main(){
  float kind = paper.params.x;
  // Flutter Scene binds ViewInfo. Keep it live so Metal assigns a buffer slot.
  vec3 view = GetViewDirection();
  if(kind==2.) {frag_color=vec4(space(-view),1.);return;}
  vec3 n = normalize(v_normal);
  vec4 tex = texture(print_texture,v_texture_coords);
  if(tex.a<.31) discard;
  bool actor = kind==1.;
  vec3 c = pow(tex.rgb,vec3(2.2))*v_color.rgb;
  vec3 light = normalize(paper.sun.xyz);
  vec3 P = v_position;
  n.x *= paper.params.z;
  P.x *= paper.params.z;
  view.x *= paper.params.z;
  float f = dot(n,light);
  float t = .69+.20*smoothstep(-.24,-.16,f)+.18*smoothstep(.28,.34,f);
  float alpha = 1.;
  if(kind==3.){
    float edge = pow(1.-abs(dot(n,view)),2.);
    alpha = .22+edge*.65;
    c += vec3(.3,.42,.44)*edge;
  }
  if(paper.sun.w>.5){
    vec2 slope = paper.sun.xz/paper.sun.y;
    float dark = shade(P,slope);
    if(!actor && n.y>.8) dark = max(dark,silhouette(P,slope));

    // The ink moves with each cutout. The stage keeps a fixed grain size.
    vec2 uv = actor ? v_texture_coords*12. :
              (abs(n.y)>.7 ? P.xz : vec2(P.x+P.z,P.y));
    float fiber = grain(floor(uv*vec2(255.,540.)))-.5;
    float tooth = grain(floor(uv*vec2(90.,210.)))-.5;
    float rough = .13*fiber+.069*tooth;
    float spec = pow(max(0.,dot(normalize(view+light),n)),32.);
    float brass = smoothstep(.26,.61,c.r-c.b)*step(.3,c.g);
    c *= mix(vec3(.91,.91,1.06),vec3(1.04,1.,.95),smoothstep(-.3,.46,f))*t;
    c += spec*(.012+brass*.47);
    c *= 1.+rough*paper.params.w;
    c *= mix(vec3(1.),vec3(.32,.36,.62),dark*.92);
    c = mix(c,vec3(.39,.53,.86),smoothstep(14.,77.,length(v_viewvector))*.49);
  }
  frag_color = vec4(c*alpha,alpha);
}
