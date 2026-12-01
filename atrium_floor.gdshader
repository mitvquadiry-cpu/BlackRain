shader_type spatial;
render_mode diffuse_burley;
varying vec2 ground;
float grain(vec2 p){return fract(sin(dot(p,vec2(17.13,37.81)))*4375.17);}
void vertex(){ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){vec2 cell=ground/0.84;vec2 f=abs(fract(cell)-0.5);float edge=max(f.x,f.y);float v=grain(floor(cell));float dust=grain(floor(ground*38.));float border=step(8.8,abs(ground.x));vec3 base=mix(vec3(.30,.31,.28),vec3(.115,.145,.14),border);base*=.79+.28*v+.08*dust;float line=smoothstep(.474,.494,edge);ALBEDO=mix(base,base*.34,line);ROUGHNESS=mix(.46,.86,line);}
