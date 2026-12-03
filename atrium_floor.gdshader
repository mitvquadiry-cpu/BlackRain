shader_type spatial;
render_mode diffuse_burley;
varying vec2 ground;
float hash_tile(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float stripe(float d,float width,float aa){return 1.-smoothstep(width-aa,width+aa,abs(d));}
void vertex(){ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
 vec2 cell=ground/.84;vec2 uv=abs(fract(cell)-.5);float edge=.5-max(uv.x,uv.y);float aa=clamp(fwidth(edge),.002,.08);
 float grout=stripe(edge,.018,aa);float seed=hash_tile(floor(cell));float x=abs(ground.x);float r=length(ground-vec2(0.,-3.));
 vec3 tile=mix(vec3(.32,.36,.34),vec3(.056,.118,.129),smoothstep(6.85,6.88,x));
 float veins=sin(ground.x*7.+ground.y*2.8+seed+1.8*sin(ground.y*.84+ground.x));tile*=.90+.15*seed+.04*smoothstep(.70,1.,veins);
 float w=clamp(fwidth(r),.003,.12);float ax=clamp(fwidth(x),.003,.12);
 float brass=max(max(stripe(r-2.75,.045,w),stripe(r-3.12,.022,w)),max(stripe(x-6.86,.055,ax),stripe(x-7.12,.024,ax)));
 float diamond=abs(fract(ground.y*.52)-.5)*.52+abs(x-6.56);brass=max(brass,1.-smoothstep(.10,.10+ax,diamond));
 ALBEDO=mix(mix(tile,tile*.37,grout),vec3(.57,.36,.14),brass);METALLIC=brass*.48;ROUGHNESS=mix(.41+.07*seed+.30*grout,.31,brass);
}
