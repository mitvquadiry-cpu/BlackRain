shader_type spatial;
// Hand-painted bands on the water; no reflection viewport or screen copy.
uniform bool powered=true;
varying vec2 basin;
void vertex(){basin=(MODEL_MATRIX*vec4(VERTEX,1.)).xz-vec2(0.,-3.);}
void fragment(){
 float r=length(basin); float wave=r*20.-TIME*2.8+0.65*sin(basin.x*4.+TIME);
 float crest=smoothstep(.69,.98,cos(wave))*(1.-smoothstep(.35,1.25,fwidth(wave)));
 float glint=crest*smoothstep(-.5,.85,sin(2.5*basin.y-basin.x+TIME*.42));
 ALBEDO=mix(vec3(.025,.115,.135),vec3(.18,.54,.51),.16*crest+.73*glint);
 EMISSION=powered ? vec3(.05,.20,.19)*glint : vec3(0.);ROUGHNESS=.29;METALLIC=.26;
}
