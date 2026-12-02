extends RefCounted
const CELL=42.
const EDGE=88.
const HALF=6.7
var groups={}
var cube=BoxMesh.new()
var rng=RandomNumberGenerator.new()
func elevation(_p):return 0.
func ceiling(_p):return 99.
func sheltered(_p):return false
func street(p):
	return absf(p.x)<=EDGE and absf(p.z)<=EDGE and (absf(p.x-snappedf(p.x,CELL))<=HALF or absf(p.z-snappedf(p.z,CELL))<=HALF)
func slide(p,delta):
	var q=p+Vector3(delta.x,0,0)
	if street(q): p=q
	q=p+Vector3(0,0,delta.z)
	return q if street(q) else p
func clear(a,b):
	var steps=maxi(1,ceili(a.distance_to(b)/1.4))
	for i in range(1,steps+1):
		if not street(a.lerp(b,float(i)/steps)): return false
	return true
func corners(p):
	var c=Vector3(snappedf(p.x,CELL),0,snappedf(p.z,CELL)); var result=[c]
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		var d=(p-c).dot(axis)
		if absf(d)>.15:
			var n=c+axis*signf(d)*CELL
			if street(n) and clear(p,n): result.append(n)
	return result
func waypoint(p,target):
	if clear(p,target): return target
	var best=1e9; var next=p
	for a in corners(p):
		for b in corners(target):
			var score=p.distance_to(a)+absf(a.x-b.x)+absf(a.z-b.z)+b.distance_to(target)
			if score>=best: continue
			best=score; next=a
			if p.distance_to(a)<1.0:
				if absf(b.x-a.x)>1.: next=a+Vector3.RIGHT*signf(b.x-a.x)*CELL
				elif absf(b.z-a.z)>1.: next=a+Vector3.BACK*signf(b.z-a.z)*CELL
				else: next=target
	return next
func block(p,size,material):
	# Batch per city block and material so whole distant blocks can be culled together.
	var key=Vector2i(roundi(p.x/CELL),roundi(p.z/CELL)); var bucket=groups.get_or_add(key,{})
	bucket.get_or_add(material,[]).append(Transform3D(Basis.from_scale(size),p))
func build(game,asphalt):
	rng.seed=893; cube.size=Vector3.ONE
	game.box(game,Vector3(0,-.16,0),Vector3(226,.3,226),asphalt)
	var stone=game.mat("stone",Color("454d52"),.25,.58); var dark=game.mat("panes",Color("344859"),.45,.33); var steel=game.mat("iron",Color("344354"),.7,.31)
	var neon=[game.mat("amber",Color("f3ac79"),0,.5,1.2),game.mat("blue",Color("8ddbd7"),0,.5,1.3),game.mat("red",Color("ec6660"),0,.5,1.2)]
	var brick=game.mat("brickwork",Color("78544a")); var tile=game.mat("market",Color("85765b")); var rust=game.mat("siding",Color("626f68"))
	for x in range(-3,3):
		for z in range(-3,3):
			var c=Vector3((x+.5)*CELL,0,(z+.5)*CELL); block(c,Vector3(28,.28,28),stone)
			if x>=0 and z<0: # Freight yards: single low warehouse, shutters and stacks of containers.
				block(c+Vector3(-3,2.7,0),Vector3(19,5.4,26),rust)
				for k in [-8,0,8]:
					block(c+Vector3(6.56,1.8,k),Vector3(.16,3.5,5),steel)
					block(c+Vector3(10,1.3,k),Vector3(3.5,2.6,6),brick if k==0 else dark)
				block(c+Vector3(-8,6.1,3),Vector3(1,8,1),steel); continue
			if x<0 and z>=0: # Covered market around an open court.
				for i in [-9,0,9]:
					for j in [-8,8]:
						var stall=c+Vector3(i,0,j); block(stall+Vector3.UP*1.1,Vector3(5,2.2,6),tile)
						block(stall+Vector3.UP*3.1,Vector3(7,.35,8),brick if i==0 else rust)
						for side in [-1,1]: block(stall+Vector3(side*2.8,1.55,0),Vector3(.18,3.1,.2),steel)
				continue
			for dx in [-1,1]:
				for dz in [-1,1]:
					var p=c+Vector3(dx*6.7,0,dz*6.7); var h=rng.randi_range(3,8)*2.8; var col=neon[posmod(x+2*z,3)]
					if x<0: h=rng.randi_range(2,4)*2.8
					block(p+Vector3.UP*h*.5,Vector3(12.7,h,12.7),brick if x<0 else stone)
					for level in range(1,int(h/2.8)):
						for offset in [-3.8,0,3.8]:
							block(p+Vector3(dx*6.39,level*2.8,offset),Vector3(.12,1.12,2.4),col if rng.randf()<.19 else dark)
							block(p+Vector3(offset,level*2.8,dz*6.39),Vector3(2.4,1.12,.12),col if rng.randf()<.19 else dark)
					block(p+Vector3(dx*6.4,2.55,0),Vector3(.85,.23,8),steel); block(p+Vector3(0,2.66,dz*6.43),Vector3(7,.24,.2),col)
					block(p+Vector3(1,h+.64,-2),Vector3(3.2,1.28,2.4),steel)
					# Shared rooftop HVAC boxes, parapets and projecting shop awnings.
					block(p+Vector3(-2,h+.35,2),Vector3(2.4,.7,2.1),rust)
					block(p+Vector3(0,h+.78,2),Vector3(2.55,.12,2.2),steel)
					block(p+Vector3(0,h+.15,6.28),Vector3(13,.22,.28),brick)
					if h>=5.6:
						block(p+Vector3(0,2.0,dz*7.18),Vector3(10,.12,1.15),col)
						for post in [-4.7,4.7]: block(p+Vector3(post,1.3,dz*6.75),Vector3(.12,1.4,.12),steel)
	for x in range(-2,3):
		for z in range(-2,3):
			var p=Vector3(x*CELL,0,z*CELL); var col=neon[posmod(x+2*z,3)]
			block(p+Vector3(6.95,2.5,7.1),Vector3(.18,5,.18),steel); block(p+Vector3(6.2,5,7.1),Vector3(1.65,.17,.38),col)
			for s in [-1,1]:
				for k in range(-2,3): block(p+Vector3(k*1.48,.007,s*8.4),Vector3(.7,.016,2.2),stone)
			if (x+z)%2==0:
				var l=OmniLight3D.new(); l.position=p+Vector3(6,4.65,7.1); l.light_color=col.albedo_color; l.light_energy=1.4; l.omni_range=9; game.add_child(l); game.lamps.append(l)
			if x in [-2,2]: block(p+Vector3(sign(x)*5.1,.65,0),Vector3(.8,1.3,13.8),stone)
			if z in [-2,2]: block(p+Vector3(0,.65,sign(z)*5.1),Vector3(13.8,1.3,.8),stone)
	# A legible street landmark in the starting view; leave the central lane open.
	var signboard=game.mat("checkpoint_enamel",Color("303d39"),.12,.79)
	for side in [-1,1]:
		block(Vector3(side*4.8,2.05,3),Vector3(.18,4.1,.22),steel)
		block(Vector3(side*4.8,.37,3),Vector3(.95,.74,1.55),stone)
		block(Vector3(side*4.8,4.95,3),Vector3(.17,.15,.22),neon[0])
	block(Vector3(0,4.29,3),Vector3(9.85,1.06,.2),signboard)
	for row in [["بیمارستان منطقه",4.49,.0078],["بخش قرنطینه   /   دروازهٔ ۰۹",4.05,.0042]]:
		var lettering=Label3D.new(); lettering.text=row[0]; lettering.font_size=48; lettering.pixel_size=row[2]; lettering.position=Vector3(0,row[1],3.115); lettering.modulate=Color("d8ccb6"); lettering.outline_size=0; game.add_child(lettering)
	for bucket in groups.values():
		for material in bucket:
			var arr=bucket[material]; var mm=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.mesh=cube; mm.instance_count=arr.size()
			for i in arr.size(): mm.set_instance_transform(i,arr[i])
			var node=MultiMeshInstance3D.new(); node.multimesh=mm; node.material_override=material; node.visibility_range_end=86; game.add_child(node)
	groups.clear()
