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

func build(body,female):
	var v=randi()%4; var id=("f" if female else "m")+str(v); var shoulder=.192 if female else .219; var hip=.166 if female else .155
	if stain_bag.is_empty():
		stain_bag=range(stains.size()); stain_bag.shuffle()
		if stain_bag.back()==previous_stain: stain_bag.reverse()
	var spot=stain_bag.pop_back(); previous_stain=spot; var area=stains[spot][0]; var sm=spot if area=="shirt" else ""
	var skin=["a59887","9a8979","877767","b1a190"][v]; var cloth=cloth_patterns[(v+randi_range(0,2))%cloth_patterns.size()]; var trouser="54545a"; var hair="342b29"; var whiskers=not female and randf()<.52
	var hair_style=randi()%4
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
	profile(head,"face"+str(v),Vector3.ZERO,[[.002,.016,.034,.026],[.014,.033+.007*v,.061,.022],[.048,.058+.005*v,.077,.008],[.083,.078,.091,.003],[.119,.082,.093,0],[.163,.083,.093,-.004],[.197,.077,.084,-.008],[.223,.054,.061,-.009],[.237,.002,.002,-.009]],skin,"face",48)
	if (not female and hair_style!=0) or female:
		profile(head,"scalp"+id+str(hair_style),Vector3(0,0,-.006),[[.153,.085,.094,-.004],[.181,.086,.094,-.006],[.207,.074,.084,-.008],[.228,.052,.059,-.01],[.24,.018,.022,-.01]],hair)
	if hair_style==2 or female and v%2==0: oval(head,"bun",Vector3(0,.15,-.096),.054,.063,.043,hair)
	if female and hair_style%2==1:
		for side in [-1,1]:
			var lock=oval(head,"lock",Vector3(side*.075,.045,-.015),.023,.13,.025,hair); lock.rotation.z=-side*.12
	profile(head,"nose"+str(v),Vector3(0,0,.08),[[.075,.009,.009,.015],[.082,.014+.004*v,.014,.02],[.09,.015,.019,.023],[.102,.011,.017,.017],[.14,.008,.008,.003]],skin)
	oval(head,"lip",Vector3(0,.056,.087),.034,.008,.006,"682e31")
	oval(head,"mouth",Vector3(0,.057,.092),.025,.003,.002,"382322")
	for s in [-1,1]:
		oval(head,"ear"+str(v),Vector3(s*.078,.102,-.007),.013,.026,.015,skin)
		var socket=oval(head,"socket",Vector3(s*.032,.12,.078),.023,.014,.010,"292522"); socket.rotation.y=s*.31
		# Recessed, small sclera with lids and offset irises avoid the toy-like stare.
		var eye=oval(head,"eye",Vector3(s*.032,.12,.086),.013,.0055,.0025,"aaa39a"); eye.rotation.y=s*.31
		oval(head,"iris",Vector3(s*.032+s*.002,.12,.089),.0042,.0042,.0018,"51473e")
		oval(head,"pupil",Vector3(s*.032+s*.002,.12,.091),.0016,.0018,.001,"171619")
		var lid=oval(head,"upper_lid",Vector3(s*.033,.132,.087),.022,.004,.003,"4c3935"); lid.rotation.z=s*.12
		var lower=oval(head,"lower_lid",Vector3(s*.032,.109,.087),.018,.003,.002,"74524d"); lower.rotation.z=-s*.08
		oval(head,"brow",Vector3(s*.034,.145,.083),.028,.0055,.005,hair).rotation.z=s*.10
		if whiskers:
			# Swept, tapering handlebar strands follow the cheeks and turn up at the tips.
			var curl=profile(head,"curl"+str(s),Vector3.ZERO,[[0,.005,.004,0],[.013,.007,.006,0],[.034,.006,.005,0],[.052,.005,.004,0],[.071,.003,.003,0],[.083,.0003,.0003,0]],hair)
			# Bend the mesh centerline around the cheek and lift the pointed end.
			var k="bent"+str(s)
			if not cache.has(k):
				var arrays=curl.mesh.surface_get_arrays(0); var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]; var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
				for j in points.size():
					var q=points[j]; var t=q.y/.083; var tangent=Vector3(s*.083,-.016*PI*cos(PI*t)+.084*t*t,-.108*t).normalized(); var up=(Vector3.UP-tangent*tangent.y).normalized(); var side=tangent.cross(up); var n=normals[j]
					points[j]=Vector3(s*(.005+.083*t),.067-.016*sin(t*PI)+.028*t*t*t,.097-.054*t*t)+up*q.x+side*q.z; normals[j]=(up*n.x+tangent*n.y+side*n.z).normalized()
				arrays[Mesh.ARRAY_VERTEX]=points; arrays[Mesh.ARRAY_NORMAL]=normals
				var am=ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays); cache[k]=am
			curl.mesh=cache[k]
	var arms=[]; var elbows=[]; var legs=[]; var knees=[]; var hands=[]
	for s in [-1,1]:
		var arm=joint(body,Vector3(s*shoulder,1.415,0)); arm.rotation.z=s*.083; arms.append(arm)
		var sleeve=spot if area=="sleeve"+str(s) else ""; var thigh=spot if area=="thigh"+str(s) else ""; var calf=spot if area=="calf"+str(s) else ""
		profile(arm,"sleeve"+id+str(sleeve),Vector3.ZERO,[[-.286,.046,.049,0],[-.252,.055,.056,0],[-.18,.061,.064,0],[-.10,.069,.073,0],[-.035,.075,.077,0],[.01,.066,.069,0],[.047,.039,.04,0],[.055,.002,.002,0]],cloth,sleeve)
		var el=joint(arm,Vector3(0,-.265,0)); elbows.append(el)
		profile(el,"forearm"+str(v),Vector3.ZERO,[[-.247,.031,.025,0],[-.21,.034,.029,0],[-.12,.042,.039,0],[-.057,.051,.047,0],[-.012,.047,.045,0],[.028,.033,.032,0]],skin)
		var hand=joint(el,Vector3(0,-.238,0)); hands.append(hand); oval(hand,"palm"+str(v),Vector3(0,-.054,.003),.031,.073,.022,skin)
		oval(hand,"thumb"+str(v),Vector3(-s*.028,-.054,.013),.012,.038,.013,skin).rotation.z=-s*.24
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
