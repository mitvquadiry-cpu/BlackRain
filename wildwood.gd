extends RefCounted
# World-space samples are shared across tile edges. Mesh and locomotion use the same triangle diagonal.
const S=48
const STEP=4
const N=13
var tiles={}
var maps={}
var trunks={}
var cells={}
signal next_slice
var building=false
var pending=[]
var center=Vector2i(999999,999999)
var relief=FastNoiseLite.new()
var groves=FastNoiseLite.new()
var terrain=StandardMaterial3D.new()
var batch={}
var forms={}
var rng=RandomNumberGenerator.new()
var g
var indices=PackedInt32Array()
var river_plane=PlaneMesh.new()
var water
func setup(game,w):
	g=game;water=w;relief.seed=2187;relief.frequency=.009;relief.fractal_octaves=3;groves.seed=907;groves.frequency=.025;groves.fractal_octaves=2
	river_plane.size=Vector2(S,S)
	for j in N-1:
		for i in N-1:
			var n=j*N+i
			indices.append_array(PackedInt32Array([n,n+1,n+N,n+1,n+N+1,n+N]))
	terrain.vertex_color_use_as_albedo=true;terrain.roughness=.96;terrain.albedo_texture=preload('res://assets/textures/forest_floor.res');terrain.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var leaf=SphereMesh.new();leaf.radial_segments=8;leaf.rings=3;leaf.radius=.5;leaf.height=1.
	var tree=preload("res://night_trees.gd")
	forms={"box":BoxMesh.new(),"cone":tree.needles(),"wood":tree.wood(),"leaf":leaf};forms.box.size=Vector3.ONE
	for a in [["cedar","244a42"],["needle","446856"],["birch","b1b0a0"],["crown","64774e"],["rock","65716d"],["fern","677c52"],["timber","665448"]]:g.mat(a[0],Color(a[1]))
func wild(p):return p.z<=-63. or absf(p.x)>=32. or p.z>=36.
func key(p):return Vector2i(floori(p.x/S),floori((p.z+63.)/S))
func origin(k):return Vector3(k.x*S,0,k.y*S-63)
func sample(x,z):
	var a=absf(x);var winding=44.+6.*sin(z*.017)+3.*sin(z*.047);var d=absf(a-winding)
	var hills=(11.+20.*relief.get_noise_2d(x,z)+6.*sin(x*.027+z*.011))*smoothstep(50.,82.,a)
	var bank=lerpf(-1.25,-.16,smoothstep(4.,11.,d));var inlet=(1.-smoothstep(13.,23.,absf(z+231.)))*(1.-smoothstep(36.,53.,a));return lerpf(bank,-1.25,inlet)+hills+.13*groves.get_noise_2d(x,z)*smoothstep(28.,40.,a)
func grid(k):
	if maps.has(k):return maps[k]
	var h=PackedFloat32Array();h.resize(N*N);var o=origin(k)
	for j in N:
		for i in N:h[j*N+i]=sample(o.x+i*STEP,o.z+j*STEP)
	maps[k]=h;return h
func ground(p):
	var k=key(p);var o=(p-origin(k))/STEP;var i=clampi(floori(o.x),0,11);var j=clampi(floori(o.z),0,11);var x=o.x-i;var z=o.z-j;var h=grid(k);var n=j*N+i
	if x+z<=1.:return h[n]+(h[n+1]-h[n])*x+(h[n+N]-h[n])*z
	return h[n+N+1]+(h[n+N]-h[n+N+1])*(1.-x)+(h[n+1]-h[n+N+1])*(1.-z)
func stream(p):
	if building:
		next_slice.emit()
		return
	var k=key(p)
	if k!=center:
		center=k;pending.clear()
		for old in tiles.keys():
			if (old-k).abs().x>2 or (old-k).abs().y>2:
				for cell in cells[old]:trunks.erase(cell)
				cells.erase(old);tiles[old].queue_free();tiles.erase(old)
		for old in maps.keys():
			if (old-k).length_squared()>25:maps.erase(old)
		for j in range(-2,3):
			for i in range(-2,3):
				var id=k+Vector2i(i,j)
				if not tiles.has(id):pending.append(id)
		pending.sort_custom(func(a,b):return (a-k).length_squared()<(b-k).length_squared())
	if not pending.is_empty():build(pending.pop_front())
func cell_at(p):return Vector2i(floori(p.x/4),floori(p.z/4))
func blocked(p):
	if absf(p.x)<9. and p.z<=-63.:return false
	var c=cell_at(p)
	for y in range(-1,2):
		for x in range(-1,2):
			for v in trunks.get(c+Vector2i(x,y),[]):
				if Vector2(p.x-v.x,p.z-v.z).length_squared()<.25:return true
	return false
func add(kind,mat,p,scale,turn=0.,tilt=0.):
	var id=kind+":"+mat
	if not batch.has(id):batch[id]=[]
	batch[id].append(Transform3D(Basis(Vector3.UP,turn)*Basis(Vector3.FORWARD,tilt)*Basis.from_scale(scale),p))
func build(k):
	building=true
	var obj=Node3D.new();g.add_child(obj);tiles[k]=obj;var o=origin(k);obj.position=o;batch={};cells[k]=[];rng.seed=hash(k)^913657
	var h=grid(k);var verts=PackedVector3Array();var norms=PackedVector3Array();var colors=PackedColorArray();verts.resize(N*N);norms.resize(N*N);colors.resize(N*N)
	var uv=PackedVector2Array();uv.resize(N*N)
	var moss=Color("c5cfad");var crest=Color("c6c3ae");var gravel=Color("d0b598")
	for j in N:
		for i in N:
			var n=j*N+i;var y=h[n];var x=o.x+i*STEP;var z=o.z+j*STEP
			var left=h[n-1] if i>0 else sample(x-STEP,z);var right=h[n+1] if i<N-1 else sample(x+STEP,z)
			var back=h[n-N] if j>0 else sample(x,z-STEP);var front=h[n+N] if j<N-1 else sample(x,z+STEP)
			uv[n]=Vector2(x,z)*.25;verts[n]=Vector3(i*STEP,y,j*STEP);norms[n]=Vector3(left-right,2*STEP,back-front).normalized()
			colors[n]=moss.lerp(crest,clampf(.18+y*.033+(1.-norms[n].y)*1.8,0.,1.)).lerp(gravel,1.-smoothstep(-.48,-.20,y))
	var arrays=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=norms;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_COLOR]=colors;arrays[Mesh.ARRAY_INDEX]=indices
	var land=ArrayMesh.new();land.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);var mesh=MeshInstance3D.new();mesh.mesh=land;mesh.material_override=terrain;obj.add_child(mesh)
	var flooded=false
	for level in h:
		if level<-.52:flooded=true;break
	if flooded:
		var sheet=MeshInstance3D.new();sheet.mesh=river_plane;sheet.position=Vector3(24,-.52,24);sheet.material_override=water;obj.add_child(sheet)
	var birches=groves.get_noise_2d(o.x,o.z)>.04;var count=rng.randi_range(58,86);var landmark=rng.randf()<.22 and absf(o.x+24)>68.
	await next_slice
	for j in count:
		if j>0 and j%12==0:await next_slice
		var q=Vector3(rng.randf_range(.8,47.2),0,rng.randf_range(.8,47.2));var p=o+q;var ax=absf(p.x);q.y=ground(p)
		if q.y<-.44 or (ax<32 and p.z>-258 and p.z<36) or (ax<10 and p.z<=-63) or (landmark and Vector2(q.x-24,q.z-24).length()<6):continue
		var c=cell_at(p)
		if trunks.has(c):continue
		trunks[c]=[p];cells[k].append(c);var ht=rng.randf_range(4.,12.);var birch=birches!=(rng.randf()<.15);var rot=rng.randf()*TAU
		add("wood","birch" if birch else "timber",q,Vector3.ONE*ht,rot)
		if birch:
			if rng.randf()<.18:continue # Bare, forked snags among the leafy crowns.
			for a in 3:add("leaf","crown",q+Vector3(cos(rot+a)*.86,ht*(.58+a*.08),sin(rot+a)*.86),Vector3(ht*.34,ht*.43,ht*.35),rot)
		else:
			for a in 3:add("cone","cedar" if a<2 else "needle",q+Vector3.UP*ht*(.39+.21*a),Vector3(ht*(.51-.09*a),ht*.54,ht*(.51-.09*a)),rot+a)
		var f=q+Vector3(1.,0,1.);f.y=ground(o+f);add("leaf","fern",f,Vector3(1.6,.73,1.2),rot)
		if j%3==0:add('leaf','rock',f+Vector3.UP*.06,Vector3(.72,.41,.53),rot)
		for blade in 4:
			var v=f+Vector3(cos(rot+blade)*.43,0,sin(rot+blade)*.43);v.y=ground(o+v)+.16
			add('cone','fern',v,Vector3(.17,.43,.12),rot+blade,.21)
	if landmark:
		var p=Vector3(24,ground(o+Vector3(24,0,24)),24);var t=rng.randf()*TAU
		if rng.randf()<.5:
			for a in 6:
				var f=p+Vector3(cos(t+a)*2,0,sin(t+a)*2);f.y=ground(o+f)+.28;add("leaf","rock",f,Vector3(1.4,1.,1.2),t+a)
		else:
			add("box","timber",p+Vector3.UP*1.1,Vector3(.24,2.2,.24));add("box","slate",p+Vector3.UP*2.1,Vector3(1.7,.45,.16),t);add("box","amber",p+Vector3.UP*2.6,Vector3(.23,.33,.23))
	var groups=0
	for id in batch:
		if groups%3==0:await next_slice
		groups+=1
		var a=id.split(":");var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=forms[a[0]];mm.instance_count=batch[id].size()
		for j in mm.instance_count:mm.set_instance_transform(j,batch[id][j])
		var m=MultiMeshInstance3D.new();m.visibility_range_end=72.;m.multimesh=mm;m.material_override=g.mats[a[1]];obj.add_child(m)
	building=false
