shader_type spatial;
render_mode cull_back;
varying vec3 wp;
uniform sampler2D surface_tex : source_color, repeat_enable;
uniform sampler2D surface_normal : hint_normal, repeat_enable;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void fragment(){vec2 p=wp.xz;float grit=noise2(p*40.);float wet=smoothstep(.38,.67,noise2(p*.5)+.09*noise2(p*4.));float stripe=(1.-smoothstep(.04,.09,abs(abs(p.x)-.16)))*step(.4,fract(p.y*.14));vec3 texel=texture(surface_tex,p*.085).rgb;vec3 asphalt=mix(vec3(.033,.041,.05),vec3(.075,.083,.09),grit)*(.62+texel*.8); NORMAL_MAP=texture(surface_normal,p*.085).rgb; NORMAL_MAP_DEPTH=.32;ALBEDO=mix(asphalt,vec3(.45,.37,.18),stripe*.85);ROUGHNESS=mix(.88,.14,wet);METALLIC=.24*wet;float lane=mod(p.y+3.,12.)-6.;float smear=exp(-abs(abs(p.x)-5.)*.9-lane*lane*.095)*wet*(.4+.6*noise2(vec2(p.x*12.,p.y*2.)));EMISSION=smear*mix(vec3(.68,.22,.06),vec3(.08,.42,.59),step(0.,p.x));}
