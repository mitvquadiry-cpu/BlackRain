shader_type spatial;
varying vec2 river;
void vertex(){river=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
void fragment(){float ripple=sin(river.y*5.4+TIME*1.3+2.1*sin(river.x*2.3+river.y*.17));float glint=pow(max(ripple,0.),12.)*(.5+.5*sin(river.x*1.7-river.y*.51+TIME));ALBEDO=mix(vec3(.025,.075,.085),vec3(.19,.33,.36),glint*.58);ROUGHNESS=.24;METALLIC=.35;}
