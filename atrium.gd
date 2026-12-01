extends "res://district.gd"
# Distances in metres. The same footprint drives touch movement, pursuit and occlusion.
var graph=AStarGrid2D.new()
var g
func street(p):
	var hall=absf(p.x)<10.3 and p.z> -14.4 and p.z<8.1
	var corridor=absf(p.x)<2.12 and p.z>=7.8 and p.z<21.2
	return (hall or corridor) and Vector2(p.x,p.z+3).length()>2.55
func clear(a,b):
	var n=maxi(1,ceili(a.distance_to(b)*4))
	for i in range(1,n+1):
		if not street(a.lerp(b,float(i)/n)):return false
	return true
func corners(p):return [Vector3(0,0,10) if p.z<0 else Vector3(5,0,-7)]
func nearest_cell(p):
	var k=Vector2i(roundi(p.x),roundi(p.z));var best=k;var cost=INF
	for x in range(k.x-1,k.x+2):
		for z in range(k.y-1,k.y+2):
			var q=Vector2i(x,z);var v=Vector3(x,0,z)
			if graph.is_in_boundsv(q) and not graph.is_point_solid(q) and v.distance_squared_to(p)<cost and clear(p,v):best=q;cost=v.distance_squared_to(p)
	return best
func waypoint(a,b):
	if clear(a,b):return b
	var path=graph.get_id_path(nearest_cell(a),nearest_cell(b))
	for i in range(path.size()-1,-1,-1):
		var q=Vector3(path[i].x,0,path[i].y)
		if clear(a,q):return q
	return a
func disk(p,bot,top,h,m):
	var mesh=CylinderMesh.new();mesh.bottom_radius=bot;mesh.top_radius=top;mesh.height=h;mesh.radial_segments=32;mesh.rings=1;return g.mesh(g,mesh,p,m)
func rod(a,b,r,m):
	var d=b-a;var obj=disk((a+b)/2,r,r,d.length(),m);obj.quaternion=Quaternion(Vector3.UP,d.normalized());return obj
func plaque(text,p,sz,col):
	var l=Label3D.new();l.text=text;l.position=p;l.font_size=52;l.pixel_size=sz;l.outline_size=0;l.modulate=Color(col);g.add_child(l)
func light(p,col,energy,reach):
	var l=OmniLight3D.new();l.position=p;l.light_color=Color(col);l.light_energy=energy;l.omni_range=reach;g.add_child(l);g.lamps.append(l)
func build(game,_asphalt):
	g=game;cube.size=Vector3.ONE;graph.region=Rect2i(-11,-15,23,38);graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;graph.update()
	for x in range(-11,12):
		for z in range(-15,23):graph.set_point_solid(Vector2i(x,z),not street(Vector3(x,0,z)))
	var wall=g.mat("stone",Color("9b998a"));var trim=g.mat("iron",Color("424b47"),.46,.59);var glass=g.mat("panes",Color("304746"),.28,.32);var lamp=g.mat("amber",Color("ffe2aa"),0,.4,1.6);var sky=g.mat("blue",Color("bfd9d7"),0,.4,1.1);var exit=g.mat("exitgreen",Color("72d994"),0,.5,1.3);var wood=g.mat("oak",Color("65594d"));var lime=g.mat("plaster",Color("777f75"));var blade=g.mat("shutter",Color("565c58"));var pool=g.mat("oldwater",Color("426563"),.48,.2)
	var floor_mat=ShaderMaterial.new();floor_mat.shader=preload("res://atrium_floor.gdshader");g.box(g,Vector3(0,-.11,3.4),Vector3(25,.2,37.6),floor_mat)
	# Service corridor, paired doors, wall protection strip, overhead conduits.
	for s in [-1,1]:
		block(Vector3(s*2.65,2.1,15),Vector3(.35,4.2,14),lime);block(Vector3(s*2.45,.69,15),Vector3(.065,1.38,14),glass)
		for z in [10,14,18]:
			block(Vector3(s*2.36,1.32,z),Vector3(.13,2.64,1.52),trim);block(Vector3(s*2.27,1.29,z),Vector3(.07,2.48,1.39),wood);block(Vector3(s*2.2,1.76,z),Vector3(.07,.51,.59),glass);block(Vector3(s*2.16,1.05,z+.43),Vector3(.13,.06,.24),lamp)
		rod(Vector3(s*1.65,3.63,8),Vector3(s*1.65,3.63,21.8),.075,trim)
	block(Vector3(0,4.05,15),Vector3(5.55,.25,14),blade);block(Vector3(0,2,21.85),Vector3(5.5,4,.28),lime)
	for z in [10,15,20]:block(Vector3(0,3.86,z),Vector3(.30,.09,1.55),sky)
	block(Vector3(0,3.23,8.1),Vector3(2.1,.48,.18),trim);plaque("خروج   ◀",Vector3(0,3.23,8.21),.006,"a6ffba");light(Vector3(0,2.85,9),"91d6af",1.1,6);light(Vector3(0,2.9,17),"e3d5b6",1,7)
	# Two-storey galleries flank an open atrium. Upper rails are geometry, not a facade image.
	for s in [-1,1]:
		block(Vector3(s*6.8,3.7,8.32),Vector3(8.55,7.4,.4),wall);block(Vector3(s*12.2,3.7,-3.4),Vector3(.35,7.4,23.6),wall)
		block(Vector3(s*10.87,3.32,-3.45),Vector3(2.9,.32,23.5),wall)
		for y in [3.74,4.25]:rod(Vector3(s*9.44,y,-15),Vector3(s*9.44,y,8.15),.048,trim)
		for z in range(-14,9,2):block(Vector3(s*9.44,3.82,z),Vector3(.08,.98,.08),trim)
		for z in [-12,-7,-2,3,7]:
			block(Vector3(s*11.05,3.68,z),Vector3(.56,7.36,.56),wall)
		for z in [-10,-5,0,5]:
			for y in [1.42,5.23]:
				block(Vector3(s*11.85,y,z),Vector3(.25,2.7,4.3),blade)
				for j in 12:block(Vector3(s*11.69,y-1.22+j*.209,z),Vector3(.08,.045,4.23),trim)
			block(Vector3(s*11.5,2.95,z),Vector3(.42,.17,4.55),wood)
	block(Vector3(0,3.74,-15.15),Vector3(24.7,7.48,.4),wall);block(Vector3(0,2.02,-14.89),Vector3(5.6,4,.24),glass);plaque("بازار باران",Vector3(0,5.05,-14.91),.016,"e4d8b9")
	for s in [-1,1]:
		var roof=g.box(g,Vector3(s*6.12,8.23,-3.46),Vector3(12.36,.14,23.7),g.mat("skylight",Color("819a99"),.08,.67,.22));roof.rotation.z=-s*.13
		for z in [-15,-11,-7,-3,1,5,8]:rod(Vector3(0,8.86,z),Vector3(s*12.3,7.25,z),.094,trim)
		for x in [2.8,6,9.2]:rod(Vector3(s*x,8.85-x*.13,-15),Vector3(s*x,8.85-x*.13,8),.073,trim)
	# Raised stone rim, dark basin and two stepped bowls.
	var c=Vector3(0,0,-3);disk(c+Vector3.UP*.16,2.23,2.36,.32,wall);disk(c+Vector3.UP*.37,2.31,2.31,.14,trim);disk(c+Vector3.UP*.444,2.13,2.13,.018,pool)
	disk(c+Vector3.UP*.86,.52,.26,.85,wall);disk(c+Vector3.UP*1.38,.26,1.09,.35,wall);disk(c+Vector3.UP*1.57,.99,.99,.035,pool);disk(c+Vector3.UP*1.83,.26,.12,.52,wall);disk(c+Vector3.UP*2.13,.13,.53,.18,wall)
	light(Vector3(0,6.8,-3),"e3eee4",3.2,15);light(Vector3(0,4,-13),"ffd9a2",1.15,8)
	for bucket in groups.values():
		for material in bucket:
			var arr=bucket[material];var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=cube;mm.instance_count=arr.size()
			for i in arr.size():mm.set_instance_transform(i,arr[i])
			var n=MultiMeshInstance3D.new();n.multimesh=mm;n.material_override=material;g.add_child(n)
	groups.clear()
