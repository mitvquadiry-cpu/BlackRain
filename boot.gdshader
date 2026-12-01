shader_type canvas_item;
render_mode unshaded;
uniform vec4 blood : source_color = vec4(0.28,0.005,0.012,1.0);
uniform float pulse = 0.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(41.7,113.1)))*43758.5);}
void fragment(){
 vec2 uv=UV; vec4 base=texture(TEXTURE,uv);
 float grit=hash(floor(uv*vec2(140.0,34.0)));
 float drip=smoothstep(.02,.0,abs(fract(uv.x*19.0)-.5)) * smoothstep(.62,.98,uv.y);
 float stain=smoothstep(.7,.15,abs(sin(uv.x*17.0+uv.y*3.0)))*.12;
 vec3 c=base.rgb + blood.rgb*(stain+drip*.16+grit*.025);
 c*=1.0+sin(pulse+uv.y*8.0)*.025; COLOR=vec4(c,base.a);
}