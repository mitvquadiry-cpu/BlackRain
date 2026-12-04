extends RefCounted
# Local +Z faces the market. Identical seeds restore a neighbourhood on the way back.
const LENGTH=48
const SIGNS=["سینما مهتاب","قهوه‌خانهٔ پل","مهمانخانهٔ کاج","نانوایی سحر","پست شبانه","داروخانهٔ ساحل"]
var forest=preload("res://wildwood.gd").new()
var loaded={}
var shapes={}
var batch={}
var root:Node3D
var rng=RandomNumberGenerator.new()
var g
var road
var water
func index(z):return maxi(0,floori((-63.-z)/LENGTH))
func zone(i):return mini(i,6)
func height_at(p):
	if p.z<=-63. and absf(p.x)<7.:return 0.
	return forest.ground(p)
func walk(p):
	var i=index(p.z);var t=fposmod(-63.-p.z,LENGTH);var x=absf(p.x)
	if p.z<=-63. and zone(i)<3 and x>=9.6 and x<=21.4 and absf(t-24.)>3.2:return false
	if p.z<=-63. and zone(i)==3 and x>=6.8 and x<=7.22:return false
	return not forest.blocked(p)
func prepare(game,surface):
	g=game;road=surface
	var fir=CylinderMesh.new();fir.top_radius=0;fir.bottom_radius=1;fir.height=1;fir.radial_segments=9;fir.rings=0
	shapes={"box":BoxMesh.new(),"fir":fir};shapes.box.size=Vector3.ONE
	for pair in [["brick","826455"],["plaster","a7a08c"],["slate","424b50"],["pine","2e5147"],["tip","466453"],["bark","53493d"],["verge","545e4b"],["stripe","ada991"],["paving","797a70"]]:g.mat(pair[0],Color(pair[1]))
	water=ShaderMaterial.new();water.shader=preload("res://valley_water.gdshader");forest.setup(game,water);shapes.fir=forest.forms.cone;shapes.wood=forest.forms.wood
signal road_slice
var road_busy=false
func stream(p):
	if road_busy:
		road_slice.emit();return
	var n=index(p.z)
	for k in loaded.keys():
		if k<n-2 or k>n+3 or absf(p.x)>150 or p.z>87:loaded[k].queue_free();loaded.erase(k)
	if absf(p.x)<=62 and p.z<=87:
		for offset in [0,1,-1,2,-2,3]:
			var k=n+offset
			if k>=0 and not loaded.has(k):
				build(k)
				return # Don't generate forest geometry in this same frame.
	forest.stream(p)
func part(p,size,paint,kind="box",angle=0.):
	var key=kind+":"+paint
	if not batch.has(key):batch[key]=[]
	batch[key].append(Transform3D(Basis(Vector3.FORWARD,angle)*Basis.from_scale(size),p))
func build(i):
	road_busy=true
	root=Node3D.new();g.add_child(root);loaded[i]=root;root.position.z=-63-i*LENGTH;batch={};rng.seed=80477+i*919
	var mode=zone(i);var bridge=mode==3
	part(Vector3(0,-.19,-24),Vector3(14,.36,48),"road")
	for j in 8:part(Vector3(0,.012,-3-j*6),Vector3(.12,.018,2.5),"stripe")
	for s in [-1,1]:
		part(Vector3(s*6.38,.012,-24),Vector3(.1,.018,48),"stripe")
		# The shared forest heightfield now owns both riverbanks and distant ridges.
		if bridge:
			part(Vector3(s*6.98,1.05,-24),Vector3(.12,.16,48),"iron");part(Vector3(s*6.98,.48,-24),Vector3(.1,.11,48),"iron")
			for j in 12:part(Vector3(s*6.98,.54,-2-j*4),Vector3(.17,1.08,.17),"stone")
		elif mode<3:
			part(Vector3(s*8.25,-.025,-24),Vector3(2.5,.14,48),"paving");part(Vector3(s*18,-.08,-24),Vector3(19,.14,6),"road")
			for j in 2:
				await road_slice
				house(s,-11-j*26,i*4+j+int(s+1))
		if mode<3:
			for j in 8:
				var x=rng.randf_range(9.8 if mode>=4 else 23.,29.);var z=-rng.randf_range(.3,47.7)
				if mode<3 and absf(z+24)<4:continue
				pine(s*x,z,rng.randf_range(5.3,12.))
		var lx=s*(6.8 if bridge else 9.4);var lz=-12 if s<0 else -36
		part(Vector3(lx,2.8,lz),Vector3(.13,5.6,.13),"iron");part(Vector3(lx-s*.68,5.57,lz),Vector3(1.5,.12,.16),"iron");part(Vector3(lx-s*1.32,5.46,lz),Vector3(.67,.11,.4),"amber")
	var groups=0
	for key in batch:
		if groups%3==0:await road_slice
		groups+=1
		var a=key.split(":");var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=shapes[a[0]];mm.instance_count=batch[key].size()
		for j in mm.instance_count:mm.set_instance_transform(j,batch[key][j])
		var obj=MultiMeshInstance3D.new();obj.multimesh=mm;obj.material_override=road if a[1]=="road" else g.mats[a[1]];root.add_child(obj)
	road_busy=false
func pine(x,z,h):
	part(Vector3(x,0,z),Vector3.ONE*h,"bark","wood")
	for j in 3:
		var r=h*(.23-.047*j);part(Vector3(x,h*(.38+.20*j),z),Vector3(r*2,h*(.57-.05*j),r*2),"tip" if j==2 else "pine","fir")
func house(s,z,id):
	var floors=rng.randi_range(1,3);var h=3.+floors*2.65;var x=s*15.6;var w=rng.randf_range(13.8,17.8)
	part(Vector3(x,h*.5,z),Vector3(11,h,w),"brick" if id%2==0 else "plaster");part(Vector3(x,h+.12,z),Vector3(11.5,.32,w+.6),"slate");part(Vector3(x+2*s,h+.92,z+3),Vector3(.9,1.8,1.1),"brick")
	for j in 4:
		var wz=z+(j-1.5)*3.1
		part(Vector3(s*10,1.26,wz),Vector3(.24,2.3,2.74),"panes");part(Vector3(s*9.85,1.36,wz),Vector3(.08,2.42,.09),"iron")
		for f in floors:
			var y=4.12+2.65*f;part(Vector3(s*10,y,wz),Vector3(.25,1.7,1.6),"amber" if rng.randf()<.19 else "panes");part(Vector3(s*9.88,y-.9,wz),Vector3(.48,.14,1.93),"paving");part(Vector3(s*9.86,y,wz),Vector3(.07,1.72,.09),"slate")
	part(Vector3(s*9.62,2.8,z),Vector3(1.25,.22,w-.4),"slate");part(Vector3(s*9.91,3.24,z),Vector3(.38,.73,5.8),"iron")
	# The store awnings and their illuminated edges share the existing material batches.
	var accent="blue" if id%2 else "amber"
	for b in [-1,1]:
		var bay=z+b*w*.26
		part(Vector3(s*9.32,2.57,bay),Vector3(1.52,.16,w*.35),"slate")
		part(Vector3(s*8.58,2.55,bay),Vector3(.065,.09,w*.35),accent)
		part(Vector3(s*9.83,1.95,bay),Vector3(.16,.07,w*.32),"paving")
	part(Vector3(s*10.02,h-.34,z),Vector3(.31,.19,w+.12),"paving")
	var label=Label3D.new();label.shaded=true;root.add_child(label);label.position=Vector3(s*9.69,3.24,z);label.rotation.y=-s*PI/2;label.text=SIGNS[id%SIGNS.size()];label.pixel_size=.008;label.modulate=Color("ffd6a1");label.outline_size=0
func landscape(s,i,bridge):
	# Continuous bank and ridge profiles use absolute distance, not the chunk seed.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var last=[]
	for j in 9:
		var d=i*48+j*6;var z=-j*6.;var near_bank=34.+2.5*sin(d*.037+s);var far_bank=near_bank+13.+2.*sin(d*.065);var crest=12.+7.*sin(d*.031+s)+3.*sin(d*.096)
		var row=[Vector3(6.9*s,-.14,z),Vector3(30*s,-.14,z),Vector3(near_bank*s,-2.9,z),Vector3(far_bank*s,-2.9,z),Vector3((far_bank+6)*s,.8,z),Vector3((far_bank+24)*s,crest,z),Vector3(105*s,crest*.44,z)]
		for k in 6:
			if j==0 or (bridge and k<3):continue
			for pair in [[last[k],row[k],row[k+1]],[last[k],row[k+1],last[k+1]]]:
				if s>0:pair.reverse()
				for v in pair:st.add_vertex(v)
		last=row
	st.generate_normals();var m=MeshInstance3D.new();m.mesh=st.commit();var land=g.mats.verge;land.cull_mode=BaseMaterial3D.CULL_DISABLED;m.material_override=land;root.add_child(m)
	var sheet=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(54 if bridge else 25,48);sheet.mesh=plane;sheet.position=Vector3(s*(27 if bridge else 41),-1.65,-24);sheet.material_override=water;root.add_child(sheet)
