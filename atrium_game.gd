extends "res://city.gd"
func _ready():
	district=preload("res://atrium.gd").new();super();rain.hide();survivor()
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.fog_density=.015;child.environment.ambient_light_color=Color("d8d6bd");child.environment.ambient_light_energy=.54
func survivor():
	# The observer stands in the closed shop recess outside the playable aisle.
	var p=Node3D.new();add_child(p);p.position=Vector3(-11.0,0,4.0);p.rotation.y=1.16
	var coat=mat("raincoat",Color("494842"));var band=mat("hatband",Color("b0a581"));var felt=mat("fedora",Color("302e2a"));var skin=mat("observer_skin",Color("c1ad91"));var black=mat("observer_hair",Color("392f28"))
	_capsule(p,Vector3(0,1.10,0),.8,.23,coat);flesh(p,Vector3(0,1.64,0),Vector3(.33,.42,.32),skin);flesh(p,Vector3(0,1.69,-.047),Vector3(.34,.35,.29),black)
	for s in [-1,1]:
		_segment(p,Vector3(s*.105,.82,0),Vector3(s*.125,.12,.025),.077,felt);flesh(p,Vector3(s*.125,.075,.069),Vector3(.16,.14,.27),black)
		_segment(p,Vector3(s*.204,1.37,0),Vector3(s*.25,.91,.10),.069,coat);flesh(p,Vector3(s*.25,.88,.11),Vector3(.099,.14,.091),skin);flesh(p,Vector3(s*.058,1.66,.145),Vector3(.03,.016,.014),felt)
	flesh(p,Vector3(0,1.61,.151),Vector3(.061,.092,.056),skin)
	for a in [[1.797,.255,.04,felt],[1.88,.17,.176,felt],[1.833,.174,.043,band]]:
		var h=CylinderMesh.new();h.height=a[2];h.bottom_radius=a[1];h.top_radius=a[1]*.94;var o=mesh(p,h,Vector3(0,a[0],0),a[3]);o.scale.z=.86;o.rotation.z=.055
func spawn():
	super();var e=enemies.back()
	if remaining%2!=0:return
	# Curved front apron sewn over the existing animated civilian; open back and neck straps.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows=[[.59,.208,.145],[.99,.18,.154],[1.17,.177,.158],[1.39,.113,.157]]
	for y in 3:
		for j in 8:
			for k in [[0,0],[1,0],[0,1],[1,0],[1,1],[0,1]]:
				var a=rows[y+k[1]];var t=(j+k[0]-4)/4.;st.add_vertex(Vector3(t*a[1],a[0],a[2]-.079*t*t))
	st.generate_normals();var fabric=mat("shop_apron",Color("a3967c"));fabric.cull_mode=BaseMaterial3D.CULL_DISABLED;mesh(e.body,st.commit(),Vector3.ZERO,fabric)
	for s in [-1,1]:_segment(e.body,Vector3(s*.102,1.38,.099),Vector3(s*.073,1.476,.048),.014,fabric)
