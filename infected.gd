extends RefCounted
# Profiles: height, horizontal radius, depth radius, forward offset. +Z is the face.
var cache={}
var paint=StandardMaterial3D.new()
var stains=[["shirt",-.09,1.33,.13,.18],["shirt",.08,1.02,.12,.16],["shirt",.13,1.39,.10,.12],["sleeve-1",0.,-.18,.065,.12],["sleeve1",.01,-.08,.07,.15],["thigh-1",-.02,-.24,.09,.18],["thigh1",.025,-.12,.08,.16],["calf1",0.,-.18,.075,.17],["calf-1",0.,-.08,.07,.16]]
var stain_bag=[]
var previous_stain=-1
var cloth_patterns=[Color("776053"),Color("556961"),Color("69667a"),Color("70674e"),Color("66504e"),Color("4b5b56")]
func _init():
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.roughness=.84

func joint(parent,p):
	var n=Node3D.new(); parent.add_child(n); n.position=p; return n

func shell(parent,key,p,rings,tint,mode:Variant="",slices=28):
	if not cache.has(key):
		var st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var noise=FastNoiseLite.new(); noise.seed=742; noise.frequency=1
		var rows=[]
		for k in range(rings.size()-1):
			var a:Vector4=rings[k]; var b:Vector4=rings[k+1]
			var steps=maxi(1,ceili((b.x-a.x)*65)) if str(mode)!="" else 1
			for j in steps: rows.append(a.lerp(b,float(j)/steps))
		rows.append(rings.back())
		for row in rows:
			for i in slices:
				var t=TAU*i/slices; var x=sin(t)*row.y; var y=row.x; var z=cos(t)*row.z+row.w
				var grain=noise.get_noise_2d(x*96+y*19,y*95+z*52); var c=Color(tint).darkened(.08+.07*grain)
				if str(mode)=="face" and cos(t)>.2:
					var orbit=exp(-pow((abs(x)-.033)/.025,2)-pow((y-.12)/.017,2)); z-=.011*orbit; c=c.darkened(.43*orbit)
					z+=.012*exp(-pow((abs(x)-.048)/.029,2)-pow((y-.094)/.02,2))
					var stain=clampf(1.-sqrt(pow((x-.01)/.061,2)+pow((y-.054)/.045,2))+.48*grain,0,1); c=c.lerp(Color("69272b"),stain)
				if typeof(mode)==TYPE_INT:
					var spot=stains[mode]; var stain=clampf(1.15-sqrt(pow((x-spot[1])/spot[3],2)+pow((y-spot[2])/spot[4],2))+.65*grain,0,1)*smoothstep(-.25,.58,cos(t)); c=c.lerp(Color("782c27"),stain)
				st.set_color(c); st.add_vertex(Vector3(x,y,z))
		for j in rows.size()-1:
			for i in slices:
				var a=j*slices+i; var b=j*slices+(i+1)%slices
				for idx in [a,a+slices,b,b,a+slices,b+slices]: st.add_index(idx)
		st.generate_normals(); cache[key]=st.commit()
	var m=MeshInstance3D.new(); m.mesh=cache[key]; m.material_override=paint; parent.add_child(m); m.position=p; return m

func profile(parent,key,p,data,col,mode:Variant="",n=28):
	var rows=[]
	for r in data: rows.append(Vector4(r[0],r[1],r[2],r[3]))
	return shell(parent,key,p,rows,col,mode,n)

func oval(parent,key,p,w,h,d,col):
	var rows=[]
	for j in 11:
		var t=PI*j/10; rows.append(Vector4(-cos(t)*h,maxf(.0001,sin(t)*w),maxf(.0001,sin(t)*d),0))
	return shell(parent,key,p,rows,col,"",16)

func hair_layers(head,style,tone):
	# One cached mesh of overlapping tapered locks, following the skull toward the nape.
	var key="locks%d_%d"%[style,tone]
	if not cache.has(key):
		var st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var strand_rng=RandomNumberGenerator.new(); strand_rng.seed=603+style
		var base=[Color("332823"),Color("4d392b"),Color("514b47"),Color("282626")][tone]
		for j in 56:
			var ang=j*2.39996; var front=maxf(0,cos(ang)); var start=strand_rng.randf_range(.19,.89); var tip=1.92-.70*front+strand_rng.randf_range(-.13,.13); var width=strand_rng.randf_range(.08,.19)
			var rows=[]; var col=base.lightened(strand_rng.randf_range(0,.12))
			for k in 6:
				var t=k/5.; var lat=lerpf(start,tip,t); var lon=ang+t*[.24,-.48,.15,.52][style]; var row=[]
				for b in [-1,0,1]:
					var theta=lon+b*width*(1.-.96*t*t); var ridge=.004 if b==0 else 0.; var tail=maxf(0,t-.52)*(1.-front)
					row.append(Vector3(sin(theta)*(.094+ridge)*sin(lat),.124+.127*cos(lat)-tail*[.018,.075,.19,.05][style],-.008+cos(theta)*(.107+ridge)*sin(lat)))
				rows.append(row)
			for k in 5:
				for b in 2:
					for idx in [[k,b],[k,b+1],[k+1,b],[k+1,b],[k,b+1],[k+1,b+1]]:
						st.set_color(col if idx[1]==1 else col.darkened(.26)); st.add_vertex(rows[idx[0]][idx[1]])
		st.generate_normals(); cache[key]=st.commit()
	if not cache.has("lockmat"):
		var m=paint.duplicate(); m.cull_mode=BaseMaterial3D.CULL_DISABLED; cache.lockmat=m
	var locks=MeshInstance3D.new(); locks.mesh=cache[key]; locks.material_override=cache.lockmat; head.add_child(locks)

var faces=[preload("res://assets/patient/patient.obj"),preload("res://assets/patient/angular.obj"),preload("res://assets/patient/hollow.obj"),preload("res://assets/patient/round.obj")]
var face_index=0
func build(body,female):
	var v=randi()%4; var id=("f" if female else "m")+str(v); var shoulder=.192 if female else .219; var hip=.166 if female else .155
	if stain_bag.is_empty():
		stain_bag=range(stains.size()); stain_bag.shuffle()
		if stain_bag.back()==previous_stain: stain_bag.reverse()
	var spot=stain_bag.pop_back(); previous_stain=spot; var area=stains[spot][0]; var sm=spot if area=="shirt" else ""
	var skin=["a59887","9a8979","877767","b1a190"][v]; var cloth=cloth_patterns[(v+randi_range(0,2))%cloth_patterns.size()]; var trouser="54545a"; var hair="342b29"; var whiskers=not female and randf()<.52
	var hair_style=randi()%4
	body.scale=Vector3(randf_range(.91,1.12),randf_range(.94,1.06),randf_range(.92,1.14))
	# Distinct uniforms: belted ward gown or utility shirt with breast pockets.
	if v%2==0:
		profile(body,"gown"+id,Vector3.ZERO,[[.64,.191,.128,.002],[.69,.19,.127,.002],[.88,.184,.124,.001],[1.045,.155,.121,0]],cloth)
		profile(body,"tie"+id,Vector3.ZERO,[[1.035,.159,.123,0],[1.064,.158,.123,0]],Color(cloth).darkened(.34))
	else:
		for side in [-1,1]:
			var pocket=BoxMesh.new(); pocket.size=Vector3(.077,.079,.012); var piece=MeshInstance3D.new(); piece.mesh=pocket; body.add_child(piece); piece.position=Vector3(side*.091,1.31,.133); piece.rotation.y=side*.33
			if not cache.has("canvas"): var m=StandardMaterial3D.new(); m.albedo_color=Color("514941"); m.roughness=.96; cache.canvas=m
			piece.material_override=cache.canvas
	profile(body,"shirt"+id+str(sm),Vector3.ZERO,[[.81,.12,.087,0],[.86,hip,.112,0],[.97,hip+.01,.122,0],[1.07,hip-.02,.11,0],[1.20,shoulder-.026,.126,.004],[1.34,shoulder,.135,.009],[1.425,shoulder+.008,.115,.003],[1.455,shoulder-.025,.093,0],[1.49,.078,.082,0]],cloth,sm,44)
	# Low-cost garment construction details: hem, shoulder seams and two irregular tears.
	for side in [-1,1]:
		var seam=oval(body,"seam"+str(side),Vector3(side*shoulder*.78,1.30,.116),.006,.16,.004,Color(cloth).darkened(.22)); seam.rotation.z=side*.08
	for tear in range(2):
		var patch=oval(body,"tear"+str(tear),Vector3(randf_range(-.10,.10),randf_range(.92,1.22),.128),.012+randf()*.012,.035+randf()*.025,.003,Color(cloth).darkened(.32)); patch.rotation.z=randf_range(-.5,.5)
	# Folded collar flanks the neck without swallowing its outline.
	for s in [-1,1]:
		var fold=oval(body,"collar"+id,Vector3(s*.054,1.445,.065),.027,.063,.015,Color(cloth).lightened(.12)); fold.rotation.z=-s*.55
	oval(body,"placket"+id,Vector3(.001,1.27,.137),.008,.117,.005,Color(cloth).darkened(.19))
	for j in 3: oval(body,"button",Vector3(.002,1.21+j*.058,.142),.005,.005,.003,"393832")
	profile(body,"neck"+str(v),Vector3.ZERO,[[1.45,.08,.078,0],[1.49,.066,.067,.004],[1.55,.054,.059,.014],[1.60,.061,.062,.02]],skin)
	var head=joint(body,Vector3(0,1.535,.018)); head.rotation.x=.085
	head.scale=Vector3(randf_range(.86,1.14),randf_range(.92,1.12),randf_range(.94,1.09))
	var face=MeshInstance3D.new(); face.mesh=faces[face_index%faces.size()]; face_index+=1; head.add_child(face)
	if not cache.has("skin_mat"+str(v)):
		var skin_mat=StandardMaterial3D.new(); skin_mat.albedo_texture=preload("res://assets/patient/patient.jpg"); skin_mat.albedo_color=[Color.WHITE,Color("d5c7bb"),Color("c0ad9d"),Color("ebd2c3")][v]; skin_mat.roughness=.92; cache["skin_mat"+str(v)]=skin_mat
	face.material_override=cache["skin_mat"+str(v)]
	if hair_style!=0 or not whiskers:
		hair_layers(head,hair_style,v)
		var cap=MeshInstance3D.new(); cap.mesh=preload("res://assets/patient/hair.obj"); head.add_child(cap)
		if not cache.has("hair_mat"):
			var hm=StandardMaterial3D.new(); hm.albedo_color=Color("352d27"); hm.roughness=.91; hm.cull_mode=BaseMaterial3D.CULL_DISABLED; cache["hair_mat"]=hm
		cap.material_override=cache.hair_mat
		if female and hair_style%2==1: oval(head,"tied_hair",Vector3(0,.128,-.094),.047,.055,.042,hair)
	for s in [-1,1]:
		oval(head,"patient_eye",Vector3(s*.032,.117,.076),.014,.009,.014,"88796d")
		oval(head,"patient_iris",Vector3(s*.032,.117,.0895),.005,.005,.0015,"362e2b")
		if whiskers: oval(head,"cropped_stache",Vector3(s*.012,.059,.100),.014,.0038,.003,hair).rotation.z=-s*.12
	var arms=[]; var elbows=[]; var legs=[]; var knees=[]; var hands=[]
	for s in [-1,1]:
		# Fixed acromion bridges the clavicle to an inset ball pivot. The rounded
		# sleeve rotates inside this overlap instead of hinging at the outside edge.
		var pivot=Vector3(s*(shoulder-.018),1.401,.007)
		oval(body,"yoke"+id,pivot-Vector3(s*.024,0,0),.083,.063,.089,cloth)
		var arm=joint(body,pivot); arm.rotation.z=s*.083; arms.append(arm)
		var sleeve=spot if area=="sleeve"+str(s) else ""; var thigh=spot if area=="thigh"+str(s) else ""; var calf=spot if area=="calf"+str(s) else ""
		profile(arm,"sleeve"+id+str(sleeve),Vector3.ZERO,[[-.286,.046,.049,0],[-.252,.055,.056,0],[-.18,.061,.064,0],[-.10,.069,.073,0],[-.035,.075,.077,0],[.01,.066,.069,0],[.047,.039,.04,0],[.055,.002,.002,0]],cloth,sleeve)
		var el=joint(arm,Vector3(0,-.265,0)); elbows.append(el)
		profile(el,"forearm"+str(v),Vector3.ZERO,[[-.247,.031,.025,0],[-.21,.034,.029,0],[-.12,.042,.039,0],[-.057,.051,.047,0],[-.012,.047,.045,0],[.028,.033,.032,0]],skin)
		var hand=joint(el,Vector3(0,-.238,0)); hands.append(hand); oval(hand,"palm"+str(v),Vector3(0,-.054,.003),.031,.073,.022,skin)
		oval(hand,"thumb"+str(v),Vector3(-s*.028,-.054,.013),.012,.038,.013,skin).rotation.z=-s*.24
		for finger in 4:
			var digit=oval(hand,"digit%d_%d"%[v,finger],Vector3((finger-1.5)*.013,-.116,.010),.007,.032-absf(finger-1)*.004,.008,skin); digit.rotation.x=-.32
		var leg=joint(body,Vector3(s*.088,.91,0)); legs.append(leg)
		profile(leg,"thigh"+str(thigh),Vector3.ZERO,[[-.449,.055,.064,0],[-.39,.061,.065,0],[-.24,.077,.079,0],[-.11,.087,.094,0],[.026,.084,.094,0]],trouser,thigh)
		var knee=joint(leg,Vector3(0,-.422,0)); knees.append(knee)
		profile(knee,"calf"+str(calf),Vector3.ZERO,[[-.405,.044,.049,-.007],[-.27,.047,.055,-.012],[-.15,.062,.071,-.015],[-.065,.061,.065,-.005],[.018,.054,.061,0]],trouser,calf)
		oval(knee,"boot",Vector3(0,-.417,.039),.06,.061,.128,"353130")
	return {"stride":randf_range(.89,1.12),"roll":randf_range(.035,.073),"gait":randf_range(.82,1.18),"hip":randf_range(-.04,.04),"arms":arms,"elbows":elbows,"knees":knees,"legs":legs,"hands":hands,"head":head}

func build_mutant(body, kind:int):
	# Mutants use the same contract as regular infected: local +Z is the face,
	# and the returned head is a child joint so walk animation cannot rotate the torso.
	var flesh=StandardMaterial3D.new(); flesh.albedo_color=Color("713b38"); flesh.roughness=.96
	var flesh_dark=StandardMaterial3D.new(); flesh_dark.albedo_color=Color("4b292b"); flesh_dark.roughness=.97
	var skin=StandardMaterial3D.new(); skin.albedo_color=Color("8f7665"); skin.roughness=.9
	var bone=StandardMaterial3D.new(); bone.albedo_color=Color("aaa18b"); bone.roughness=.88
	var socket=StandardMaterial3D.new(); socket.albedo_color=Color("211b1d"); socket.roughness=1.0
	var iris=StandardMaterial3D.new(); iris.albedo_color=Color("5b665b"); iris.roughness=.8
	var arms=[]; var legs=[]; var elbows=[]; var knees=[]
	var shoulders=[]
	var height=1.88
	# The old red oval was a single oversized profile with no facial geometry.
	# This profile keeps the mutant broad but gives it a waist, pelvis and neck.
	if kind==0:
		height=1.32
		profile(body,"mutant_crawler_core",Vector3(0,.62,0),[[.18,.13,.11,0],[.32,.21,.15,0],[.58,.24,.16,0],[.82,.19,.14,0]],flesh)
		for side in [-1,1]:
			var a=joint(body,Vector3(side*.19,.78,0)); arms.append(a); elbows.append(joint(a,Vector3(0,-.28,.03)))
			oval(a,"crawler_claw",Vector3(side*.02,-.52,.08),.065,.12,.11,bone)
			var l=joint(body,Vector3(side*.14,.46,0)); legs.append(l); knees.append(joint(l,Vector3(0,-.25,0)))
		return {"arms":arms,"elbows":elbows,"legs":legs,"knees":knees,"head":body,"stride":1.0,"roll":.05,"gait":.72,"hip":.0,"mutant":kind,"height":height}

	# Kind 1/2 is the red humanoid mutant seen in the report.
	var torso_height=1.06 if kind==1 else 1.12
	profile(body,"mutant_humanoid_torso"+str(kind),Vector3(0,0,0),[[.34,.15,.11,0],[.50,.23,.15,0],[.72,.29,.18,0],[.98,.27,.17,0],[1.19,.23,.15,0],[1.27,.18,.12,0]],flesh)
	# Pelvis and a short neck visibly connect the torso to the limbs and head.
	profile(body,"mutant_pelvis"+str(kind),Vector3(0,.30,0),[[.16,.18,.12,0],[.28,.25,.15,0],[.43,.22,.14,0],[.52,.15,.11,0]],flesh_dark)
	var neck=joint(body,Vector3(0,1.30,0)); profile(neck,"mutant_neck"+str(kind),Vector3.ZERO,[[0,.095,.085,0],[.16,.11,.095,0],[.24,.09,.08,0]],skin)
	var head=joint(body,Vector3(0,1.57,.015))
	profile(head,"mutant_face"+str(kind),Vector3.ZERO,[[.02,.13,.10,.005],[.10,.18,.135,.01],[.24,.20,.15,.015],[.39,.18,.135,.01],[.50,.10,.09,.0],[.56,.02,.02,0]],flesh_dark,"",24)
	# Matte sockets, muted irises and brow ridges make the face readable without emissive white eyes.
	for side in [-1,1]:
		oval(head,"mutant_socket"+str(side),Vector3(side*.073,.235,.145),.037,.026,.012,socket)
		oval(head,"mutant_iris"+str(side),Vector3(side*.073,.235,.158),.014,.012,.006,iris)
		var brow=oval(head,"mutant_brow"+str(side),Vector3(side*.075,.292,.143),.052,.014,.012,bone); brow.rotation.z=side*.10
	# Broad shoulder joints and two-part arms keep hands attached during the walk.
	for side in [-1,1]:
		var shoulder=joint(body,Vector3(side*.275,1.10,0)); shoulders.append(shoulder)
		var arm=joint(shoulder,Vector3(0,-.05,0)); arms.append(arm)
		profile(arm,"mutant_upper_arm"+str(side)+str(kind),Vector3.ZERO,[[-.30,.075,.07,0],[-.20,.09,.085,0],[-.06,.10,.09,0],[.02,.075,.07,0]],flesh)
		var elbow=joint(arm,Vector3(0,-.30,0)); elbows.append(elbow)
		profile(elbow,"mutant_forearm"+str(side)+str(kind),Vector3.ZERO,[[-.25,.055,.05,0],[-.13,.065,.06,0],[-.02,.055,.05,0]],skin)
		oval(elbow,"mutant_hand"+str(side),Vector3(0,-.28,.01),.065,.09,.055,skin)
		var leg=joint(body,Vector3(side*.13,.39,0)); legs.append(leg)
		profile(leg,"mutant_thigh"+str(side)+str(kind),Vector3.ZERO,[[-.40,.08,.08,0],[-.25,.105,.10,0],[-.08,.09,.09,0],[.02,.07,.07,0]],flesh_dark)
		var knee=joint(leg,Vector3(0,-.40,0)); knees.append(knee)
		profile(knee,"mutant_shin"+str(side)+str(kind),Vector3.ZERO,[[-.38,.06,.06,0],[-.20,.07,.07,0],[-.03,.055,.06,0]],skin)
		oval(knee,"mutant_boot"+str(side),Vector3(0,-.38,.055),.075,.07,.13,bone)
	if kind==1:
		for side in [-1,1]:
			var spike=oval(body,"shoulder_spike"+str(side),Vector3(side*.31,1.25,.03),.055,.16,.055,bone); spike.rotation.z=side*.55
	return {"arms":arms,"elbows":elbows,"legs":legs,"knees":knees,"head":head,"stride":.82 if kind==1 else .72,"gait":.68 if kind==1 else .91,"hip":.0,"roll":.045,"mutant":kind,"height":height}
