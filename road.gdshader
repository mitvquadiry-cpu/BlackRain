shader_type spatial;
render_mode cull_back;
uniform float street_glow=1.0;
varying vec3 wp;
uniform sampler2D surface_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D surface_normal : hint_normal, repeat_enable, filter_linear_mipmap;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec2 p=wp.xz;vec4 road=texture(surface_tex,p*.085);float wet=smoothstep(.27,.79,road.a);float stripe=(1.-smoothstep(.04,.09,abs(abs(p.x)-.16)))*step(.4,fract(p.y*.14));NORMAL_MAP=texture(surface_normal,p*.085).rgb;NORMAL_MAP_DEPTH=mix(.46,.09,wet);ALBEDO=mix(road.rgb*mix(.84,.53,wet),vec3(.40,.31,.14),stripe*.78);ROUGHNESS=mix(.92,.19,wet);METALLIC=.17*wet;float lane=mod(p.y+3.,12.)-6.;float smear=exp(-abs(abs(p.x)-5.)*.9-lane*lane*.095)*wet;EMISSION=street_glow*smear*mix(vec3(.40,.12,.035),vec3(.04,.21,.32),step(0.,p.x));}
