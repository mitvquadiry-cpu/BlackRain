extends "res://district.gd"
# Distances in metres. The same footprint drives touch movement, pursuit and occlusion.
var valley=preload("res://valley.gd").new()
var graph=AStar3D.new()
var g
var gate=Node3D.new()
var gate_open=false
func ceiling(p):return elevation(p)+50. if valley.forest.wild(p) else (16. if p.z>22. or p.z< -15. else (3.85 if p.z>8 else 8.))
func elevation(p):
	if valley.forest.wild(p):return valley.height_at(p)
	var x=absf(p.x)
	if p.z>=7.9 or p.z< -14.4:return 0.
	if x>=8.6:return 3.48
	if x>=6.3 and x<8.6 and p.z<=4.:return clampf((4.-p.z)/8.,0,1)*3.48 if p.z>=-4. else (3.48 if p.z>=-6. else 0.)
	return 0.
func sheltered(p):return not valley.forest.wild(p) and p.z>11.6 and absf(p.x)>3.6
func street(p):
	if valley.forest.wild(p):return valley.walk(p)
	var x=absf(p.x);var z=p.z
	if z< -15.65:return outside_walk(p)
	if z< -14.4:return gate_open and x<2.85
	if z>8.1:
		if z>=22.:return (x<1.02 if z<22.35 else x<7.6) and z<30.45
		if x<2.12:return z<21.5 or x<1.02
		if z>14.65:return (absf(z-18.)<.89 if x<3.15 else (x<9.16 and z<21.1 and (x<7.65 or absf(z-18.)<1.2)))
		return x>3.55 and x<9.65 and z<13.8 and (z>8.85 or absf(x-6.5)<1.18) and not (absf(x-6.6)<1.56 and absf(z-10.9)<.63)
	return x<10.62 and Vector2(p.x,z+3).length()>2.55 and not (x>8.45 and z>=7.72)
func walk_edge(a,b):
	var n=maxi(1,ceili(a.distance_to(b)*5));var prev=a
	for i in range(1,n+1):
		var q=a.lerp(b,float(i)/n)
		if not street(q) or absf(elevation(q)-elevation(prev))>.18:return false
		prev=q
	return true
func slide(p,d):
	for v in [Vector3(d.x,0,0),Vector3(0,0,d.z)]:
		if walk_edge(p,p+v):p+=v
	return p
func clear(a,b):
	var n=maxi(1,ceili(a.distance_to(b)*5));var ya=elevation(a)+1.3;var yb=elevation(b)+1.3
	for i in range(1,n+1):
		var t=float(i)/n;var p=a.lerp(b,t)
		if not street(p) or lerpf(ya,yb,t)<elevation(p)+.12:return false
	return true
func corners(_p):return [Vector3(4,0,-7)]
var gate_ids=PackedInt32Array()
var pool=ShaderMaterial.new()
var graph_row=-63
func rebuild():
	for id in gate_ids:graph.set_point_disabled(id,not gate_open)
	if not g.direct_city:
		while graph_row<31:build_rows(12)
func build_rows(count):
	if graph_row>=31:return
	var was_open=gate_open
	gate_open=true
	var stop=mini(31,graph_row+count)
	for z in range(graph_row,stop):
		for x in range(-18,19):
			var p=Vector3(x,0,z);p.y=elevation(p)
			if not street(p):continue
			var id=(z+63)*37+x+18;graph.add_point(id,p)
			if z==-15:gate_ids.append(id)
			for off in [1,37,36,38]:
				if graph.has_point(id-off) and p.distance_to(graph.get_point_position(id-off))<1.65 and walk_edge(p,graph.get_point_position(id-off)):graph.connect_points(id,id-off)
	graph_row=stop
	gate_open=was_open
	for id in gate_ids:graph.set_point_disabled(id,not gate_open)
func waypoint(a,b):
	if valley.forest.wild(a) and valley.forest.wild(b):
		var dir=Vector3(b.x-a.x,0,b.z-a.z).normalized()
		for turn in [0.,.52,-.52,1.,-1.,1.52,-1.52]:
			var q=a+dir.rotated(Vector3.UP,turn)*minf(2.4,a.distance_to(b));q.y=elevation(q)
			if walk_edge(a,q):return q
		return a
	if walk_edge(a,b):return b
	if a.z<=-63. or b.z<=-63.:
		if a.z<=-63. and absf(a.x)>7.:return Vector3(0,0,a.z)
		if a.z<=-63. and b.z<=-63.:return Vector3(0,0,b.z)
		if a.z<=-63.:return Vector3(0,0,-61.)
		return waypoint(a,Vector3(0,0,-62.))
	if graph_row<31:return a
	var path=graph.get_point_path(graph.get_closest_point(a),graph.get_closest_point(b));var best=a
	for q in path:
		if not walk_edge(a,q):break
		best=q
	return best
func disk(p,bot,top,h,m):
	var mesh=CylinderMesh.new();mesh.bottom_radius=bot;mesh.top_radius=top;mesh.height=h;mesh.radial_segments=32;mesh.rings=1;return g.mesh(g,mesh,p,m)
func rod(a,b,r,m):
	var d=b-a;var obj=disk((a+b)/2,r,r,d.length(),m);obj.quaternion=Quaternion(Vector3.UP,d.normalized());return obj
func plaque(text,p,sz,col):
	var l=Label3D.new();l.text=text;l.position=p;l.font_size=52;l.pixel_size=sz;l.outline_size=0;l.modulate=Color(col);g.add_child(l)
func light(p,col,energy,reach):
	var l=OmniLight3D.new();l.position=p;l.light_color=Color(col);l.light_energy=energy;l.omni_range=reach;g.add_child(l);g.lamps.append(l)
func shop(s,wall,iron,wood,glass,lit):
	var x=s*6.6
	block(Vector3(x,1.85,14.12),Vector3(7,3.7,.22),wall);block(Vector3(x,3.72,11.1),Vector3(7,.2,6.3),wall)
	for j in [-1,1]:
		block(Vector3(x+j*3.42,1.85,11.2),Vector3(.18,3.7,6),wall);block(Vector3(x+j*2.34,1.45,8.29),Vector3(2.16,2.9,.15),glass)
	block(Vector3(x,3.05,8.29),Vector3(6.9,.58,.24),wood);var sign_label=Label3D.new();g.add_child(sign_label);sign_label.rotation.y=PI;sign_label.position=Vector3(x,3.04,8.14);sign_label.text="داروخانه" if s>0 else "کتاب‌فروشی";sign_label.pixel_size=.006
	block(Vector3(x,.53,10.9),Vector3(2.85,1.06,.89),wood);block(Vector3(x,1.09,10.9),Vector3(2.96,.075,.99),iron)
	for y in [.68,1.4,2.12]:
		block(Vector3(x,y,13.74),Vector3(5.5,.09,.49),wood)
		for i in 15:block(Vector3(x-2.5+i*.35,y+.19,13.73),Vector3(.2,.3+.04*(i%3),.25),[glass,wall,wood][(i+int(y*5))%3])
	block(Vector3(x,3.54,11.4),Vector3(1.5,.1,.29),lit);light(Vector3(x,2.79,11.3),"edd8a2" if s<0 else "a8ddb8",1.5,6.)
func forecourt(wall,iron,glass,lamp):
	g.add_child(gate);gate.position.z=-15.15
	for i in range(-10,11):g.box(gate,Vector3(i*.30,1.58,0),Vector3(.045,3.16,.075),iron)
	for y in [.12,1.12,2.3,3.15]:g.box(gate,Vector3(0,y,0),Vector3(6.34,.09,.09),iron)
	block(Vector3(0,-.11,-22),Vector3(21,.22,14.8),wall);build_avenue(wall,iron,glass,lamp)
	for s in [-1,1]:
		block(Vector3(s*10,1.7,-22),Vector3(.25,3.4,14),iron)
		# Abandoned buses face the gate; panelwork, rubber tyres and separate window mullions.
		var x=s*7.25;var z=-24.;var paint=g.mat("old_bus",Color("ab956a"))
		block(Vector3(x,.04,z),Vector3(3.6,.08,9.4),paint);block(Vector3(x,2.95,z),Vector3(3.6,.13,9.4),paint)
		bus_finish(x,s,z,paint,iron,glass,lamp)
		for end in [-1,1]:block(Vector3(x,1.45,z+end*4.65),Vector3(3.6,2.86,.12),glass)
		block(Vector3(x+s*1.75,1.44,z),Vector3(.12,2.88,9.4),paint)
		block(Vector3(x-s*1.75,.58,z-.98),Vector3(.12,1.16,7.4),paint)
		for i in 6:block(Vector3(x-s*1.75,2.02,z-4.1+i*1.19),Vector3(.12,1.73,.15),iron)
		for i in 4:
			block(Vector3(x+s*1.09,.49,z-3.7+i*1.72),Vector3(.84,.22,.7),iron);block(Vector3(x+s*1.09,.9,z-4.+i*1.72),Vector3(.84,.84,.13),glass)
		for j in [-1,1]:
			block(Vector3(x+j*1.3,.93,z+4.73),Vector3(.46,.23,.1),lamp)
			var wheel=disk(Vector3(x-s*1.74,.53,z+j*2.86),.53,.53,.29,iron);wheel.rotation.z=PI/2
	light(Vector3(0,4,-18),"d5c998",2.0,14.)
func service_room(s,wall,iron,glass,wood,lamp):
	var x=s*6.15
	for z in [14.34,21.5]:block(Vector3(x,1.9,z),Vector3(7,3.8,.2),wall)
	block(Vector3(s*9.58,1.9,18),Vector3(.2,3.8,7.25),wall);block(Vector3(x,3.85,18),Vector3(7.1,.16,7.3),wall)
	block(Vector3(s*2.63,3.44,18),Vector3(.38,1.08,2.45),wall)
	for z in [15.85,20.16]:
		block(Vector3(s*8.7,.48,z),Vector3(1.42,.96,2.1),iron)
		if s>0:
			block(Vector3(s*8.35,1.04,z),Vector3(1.65,.10,2.22),wood)
			for j in [-.48,.48]:block(Vector3(s*8.7,1.47,z+j),Vector3(.13,.57,.88),glass);block(Vector3(s*8.6,1.47,z+j),Vector3(.035,.42,.69),lamp)
		else:
			for y in [1.28,1.94,2.6]:
				block(Vector3(s*8.7,y,z),Vector3(1.4,.08,2.18),iron)
				for j in [-.54,.32]:block(Vector3(s*8.65,y+.24,z+j),Vector3(.89,.38,.69),wood)
	block(Vector3(x,3.64,18),Vector3(.26,.12,2),lamp);light(Vector3(x,2.9,18),"bfced5" if s>0 else "e8c69e",1.7,7)
	plaque("اتاق نگهبانی" if s>0 else "بایگانی",Vector3(x,2.55,14.48),.006,"dbcfb6")
func rear_court(wall,iron,exit):
	for s in [-1,1]:
		block(Vector3(s*2.02,2,21.88),Vector3(1.55,4,.25),wall);block(Vector3(s*8,1.1,26.4),Vector3(.25,2.2,9),wall)
	block(Vector3(0,3.52,21.88),Vector3(2.5,1,.25),wall);block(Vector3(1.35,1.46,23.05),Vector3(.13,2.92,2.3),iron);block(Vector3(1.24,1.03,23.05),Vector3(.12,.09,1.56),exit)
	block(Vector3(0,-.14,26.4),Vector3(16,.28,9.4),wall);block(Vector3(0,1.24,30.85),Vector3(16,2.48,.28),iron)
	var label=Label3D.new();g.add_child(label);label.text="خروج اضطراری";label.rotation.y=PI;label.position=Vector3(0,3.38,21.7);label.pixel_size=.004;label.modulate=Color("aeefc1")
func bus_finish(x,s,z,paint,iron,glass,lamp):
	var rubber=g.mat("tire",Color("202122"),0,.94);var enamel=g.mat("transit_livery",Color("315955"),.28,.46)
	for j in [-1,1]:
		var end=z+j*4.75
		block(Vector3(x,.58,end),Vector3(3.48,.98,.15),paint);block(Vector3(x,.24,end+j*.10),Vector3(3.6,.21,.2),rubber);block(Vector3(x,2.68,end),Vector3(3.43,.5,.16),enamel);block(Vector3(x,1.78,end),Vector3(.06,1.48,.13),iron)
		for i in 4:block(Vector3(x,.46+i*.11,end+j*.1),Vector3(1.48,.045,.04),iron)
		var hub=disk(Vector3(x-s*1.94,.53,z+j*2.86),.28,.28,.09,paint);hub.rotation.z=PI/2
		rod(Vector3(x+j*1.68,2.47,z+4.35),Vector3(x+j*1.99,2.34,z+4.63),.037,iron);block(Vector3(x+j*1.99,2.14,z+4.63),Vector3(.17,.39,.16),rubber)
	block(Vector3(x-s*1.83,.78,z-.99),Vector3(.08,.26,7.34),enamel);block(Vector3(x-s*1.8,2.77,z),Vector3(.14,.24,9.4),paint)
	for i in 5:block(Vector3(x-s*1.74,1.98,z-3.51+i*1.19),Vector3(.065,1.45,1.05),glass)
	block(Vector3(x,3.1,z-.85),Vector3(1.65,.25,2.6),iron);plaque("پایانه   •   ۲۷",Vector3(x,2.69,z+4.86),.004,"ffc977")
func outside_walk(p):
	var x=absf(p.x);var z=p.z
	if z> -29.4:
		if x>=9.65:return false
		if x<5.12 or z> -19.02 or z< -28.99:return true
		if x<5.94:return z> -20.98 and z< -19.74
		return x<7.53 and z> -28.32 and z< -19.74
	if z<= -63.:return valley.walk(p)
	if x<10.2:return true
	var mid=-39. if p.x<0 else -54.
	return x<17.6 and absf(z-mid)<3.63 and (x>11.05 or absf(z-mid)<1.16) and not (x>15.6 and absf(z-mid)>1.65)
func build_avenue(wall,iron,glass,lamp):
	var road=g.mat("avenue",Color("404849"));block(Vector3(0,-.16,-46),Vector3(21,.3,34),road)
	for z in range(-60,-29,4):block(Vector3(0,.006,z),Vector3(.16,.014,1.8),lamp)
	for s in [-1,1]:
		var mid=-39. if s<0 else -54.
		for z in range(-60,-30,5):
			if absf(z-mid)<6.5:continue
			block(Vector3(s*12,3,z),Vector3(3,6,4.8),wall);block(Vector3(s*10.45,3.6,z),Vector3(.12,1.5,3.2),glass)
		block(Vector3(s*14.4,-.1,mid),Vector3(8,.2,8),wall);block(Vector3(s*14.4,3.6,mid),Vector3(8,.2,8),iron);block(Vector3(s*18,1.8,mid),Vector3(.18,3.6,8),wall)
		for k in [-1,1]:
			block(Vector3(s*14.4,1.8,mid+k*4),Vector3(8,3.6,.18),wall);block(Vector3(s*10.6,1.6,mid+k*2.77),Vector3(.18,3.2,2.48),glass)
			block(Vector3(s*16.9,.66,mid+k*2.7),Vector3(2.2,1.28,1.65),glass)
			if s<0:block(Vector3(s*16.9,1.37,mid+k*2.7),Vector3(2.24,.14,1.7),wall)
			else:block(Vector3(s*17.6,1.86,mid+k*2.7),Vector3(.3,1.03,1.35),lamp)
		plaque("درمانگاه" if s<0 else "مرکز بی‌سیم",Vector3(s*14.5,3,mid+4.14),.013,"ffe5ac");light(Vector3(s*14,2.9,mid),"b1ddb9" if s<0 else "f8bf83",1.6,8.)
	plaque("خروج   ↑",Vector3(4.9,3.3,-62.8),.012,"ffd6a1")
func build(game,_asphalt):
	g=game;valley.prepare(game,_asphalt);cube.size=Vector3.ONE;rebuild()
	var wall=g.mat("stone",Color("9b998a"));var trim=g.mat("iron",Color("424b47"),.46,.59);var glass=g.mat("panes",Color("304746"),.28,.32);var lamp=g.mat("amber",Color("ffe2aa"),0,.4,1.6);var sky=g.mat("blue",Color("bfd9d7"),0,.4,1.1);var exit=g.mat("exitgreen",Color("72d994"),0,.5,1.3);var wood=g.mat("oak",Color("65594d"));var lime=g.mat("plaster",Color("777f75"));var blade=g.mat("shutter",Color("565c58"));pool.shader=preload("res://fountain.gdshader")
	var floor_mat=ShaderMaterial.new();floor_mat.shader=preload("res://atrium_floor.gdshader");g.box(g,Vector3(0,-.11,3.4),Vector3(25,.2,37.6),floor_mat)
	# Service corridor, paired doors, wall protection strip, overhead conduits.
	for s in [-1,1]:
		for span in [[8.,16.78],[19.22,22.]]:
			var mid=(span[0]+span[1])*.5;var length=span[1]-span[0]
			block(Vector3(s*2.65,2.1,mid),Vector3(.35,4.2,length),lime);block(Vector3(s*2.45,.69,mid),Vector3(.065,1.38,length),glass)
		service_room(s,wall,trim,glass,wood,lamp)
		for z in [10,14]:
			block(Vector3(s*2.36,1.32,z),Vector3(.13,2.64,1.52),trim);block(Vector3(s*2.27,1.29,z),Vector3(.07,2.48,1.39),wood);block(Vector3(s*2.2,1.76,z),Vector3(.07,.51,.59),glass);block(Vector3(s*2.16,1.05,z+.43),Vector3(.13,.06,.24),lamp)
		rod(Vector3(s*1.65,3.63,8),Vector3(s*1.65,3.63,21.8),.075,trim)
	block(Vector3(0,4.05,15),Vector3(5.55,.25,14),blade);rear_court(lime,trim,exit)
	for z in [10,15,20]:block(Vector3(0,3.86,z),Vector3(.30,.09,1.55),sky)
	block(Vector3(0,3.23,8.1),Vector3(2.1,.48,.18),trim);plaque("خروج   ◀",Vector3(0,3.23,8.21),.006,"a6ffba");light(Vector3(0,2.85,9),"91d6af",1.1,6);light(Vector3(0,2.9,17),"e3d5b6",1,7)
	# Two-storey galleries flank an open atrium. Upper rails are geometry, not a facade image.
	for s in [-1,1]:
		block(Vector3(s*6.8,5.4,8.32),Vector3(8.55,4,.4),wall);block(Vector3(s*12.2,3.7,-3.4),Vector3(.35,7.4,23.6),wall)
		block(Vector3(s*10.4,3.32,-3.45),Vector3(3.6,.32,23.5),wall)
		for y in [3.74,4.25]:
			for pair in [[-15,-6],[-4,8]]:rod(Vector3(s*8.58,y,pair[0]),Vector3(s*8.58,y,pair[1]),.048,trim)
		for z in range(-14,9,2):block(Vector3(s*8.58,3.82,z),Vector3(.08,.98,.08),trim)
		for j in 28:
			var h=3.48*(j+1)/28.;block(Vector3(s*7.45,h/2,4.-(j+.5)*8/28.),Vector3(2.3,h,8./28.),wall)
		block(Vector3(s*7.45,3.32,-5),Vector3(2.3,.32,2),wall);rod(Vector3(s*6.32,.83,4),Vector3(s*6.32,4.34,-4),.05,trim)
		for j in 8:block(Vector3(s*6.32,.41+3.48*j/8.,4.-j),Vector3(.06,.82,.06),trim)
		shop(s,wall,trim,wood,glass,sky)
		for z in [-12,-7,-2,3,7]:
			block(Vector3(s*11.05,3.68,z),Vector3(.56,7.36,.56),wall)
		for z in [-10,-5,0,5]:
			for y in [1.42,5.23]:
				block(Vector3(s*11.85,y,z),Vector3(.25,2.7,4.3),blade)
				for j in 12:block(Vector3(s*11.69,y-1.22+j*.209,z),Vector3(.08,.045,4.23),trim)
			block(Vector3(s*11.5,2.95,z),Vector3(.42,.17,4.55),wood)
	for s in [-1,1]:block(Vector3(s*7.83,3.74,-15.15),Vector3(9.25,7.48,.4),wall)
	block(Vector3(0,5.54,-15.15),Vector3(6.5,3.88,.4),wall);plaque("بازار باران",Vector3(0,4.65,-14.9),.014,"e4d8b9");forecourt(wall,trim,glass,lamp)
	for s in [-1,1]:
		var roof=g.box(g,Vector3(s*8.15,7.96,-3.46),Vector3(8.32,.14,23.7),g.mat("skylight",Color("819a99"),.08,.67,.22));roof.rotation.z=-s*.13
		for z in [-15,-11,-7,-3,1,5,8]:rod(Vector3(0,8.86,z),Vector3(s*12.3,7.25,z),.094,trim)
		for x in [2.8,6,9.2]:rod(Vector3(s*x,8.85-x*.13,-15),Vector3(s*x,8.85-x*.13,8),.073,trim)
	# Suspended wayfinding lights and aged bronze fascias frame the skylight.
	var brass=g.mat("aged_bronze",Color("85745b"),.65,.42)
	for s in [-1,1]:
		block(Vector3(s*8.66,3.27,-3.45),Vector3(.16,.28,23.5),brass)
		for z in [-11,-4,3]:
			var x=s*4.65
			rod(Vector3(x,8.21,z),Vector3(x,6.07,z),.022,trim);disk(Vector3(x,5.98,z),.49,.14,.21,brass);disk(Vector3(x,5.866,z),.42,.42,.025,lamp)
		for z in [-12,-7,-2,3,7]:
			block(Vector3(s*11.05,.65,z),Vector3(.69,1.3,.69),glass);block(Vector3(s*11.05,1.32,z),Vector3(.72,.06,.72),brass)
			block(Vector3(s*10.74,5.35,z),Vector3(.08,1.15,.13),lamp)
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
