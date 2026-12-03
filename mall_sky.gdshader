shader_type sky;
float hash2(vec2 p){vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float noise2(vec2 p){vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);return mix(mix(hash2(i),hash2(i+vec2(1,0)),u.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),u.x),u.y);}
void sky(){
 vec3 d=EYEDIR;float h=max(d.y,0.);vec2 p=d.xz/(1.+h);
 vec3 ink=mix(vec3(.105,.154,.213),vec3(.012,.021,.062),smoothstep(0.,.74,h));
 vec2 grid=p*94.,cell=floor(grid);float seed=hash2(cell);vec2 pos=.2+.6*vec2(hash2(cell+3.1),hash2(cell-17.7));
 float star=(1.-smoothstep(.045,.135,length(fract(grid)-pos)))*smoothstep(.875,.94,seed)*smoothstep(.015,.18,h);
 float moon=distance(d,normalize(vec3(-.33,.43,-.78)));
 ink+=star*mix(vec3(.7,.82,1.),vec3(1.,.84,.61),hash2(cell+9.))+vec3(.16,.23,.37)*exp(-moon*14.)+vec3(.83,.89,.94)*(1.-smoothstep(.032,.036,moon));
 vec2 band=p*vec2(6.,15.);float clouds=smoothstep(.54,.78,.72*noise2(band)+.28*noise2(band*2.));COLOR=mix(ink,vec3(.096,.125,.192),clouds*.57);
}
