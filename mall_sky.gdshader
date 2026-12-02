shader_type sky;
float hash2(vec2 v){return fract(sin(dot(v,vec2(27.13,97.41)))*4358.31);}
float grain(vec2 p){vec2 i=floor(p),u=fract(p);u=u*u*(3.0-2.0*u);return mix(mix(hash2(i),hash2(i+vec2(1,0)),u.x),mix(hash2(i+vec2(0,1)),hash2(i+1.0),u.x),u.y);}
void sky(){vec3 d=EYEDIR;float y=max(d.y,0.0);vec3 base=mix(vec3(.25,.27,.29),vec3(.035,.075,.14),smoothstep(0.,.85,y));vec2 uv=d.xz/(.22+y)*2.1;float n=.55*grain(uv)+.29*grain(uv*2.1)+.16*grain(uv*4.5);float cloud=smoothstep(.29,.72,n);float m=distance(d,normalize(vec3(-.26,.74,-.57)));base+=vec3(.7,.78,.86)*(1.-smoothstep(.035,.042,m)) + vec3(.14,.19,.23)*exp(-m*8.);COLOR=mix(base,vec3(.10,.135,.17)+.12*n,cloud*.89);}
