extends RefCounted
# Profiles: height, horizontal radius, depth radius, forward offset. +Z is the face.
var cache={}
var paint=StandardMaterial3D.new()
var stains=[["shirt",-.09,1.33,.13,.18],["shirt",.08,1.02,.12,.16],["shirt",.13,1.39,.10,.12],["sleeve-1",0.,-.18,.065,.12],["sleeve1",.01,-.08,.07,.15],["thigh-1",-.02,-.24,.09,.18],["thigh1",.025,-.12,.08,.16],["calf1",0.,-.18,.075,.17],["calf-1",0.,-.08,.07,.16]]
var stain_bag=[]
var previous_stain=-1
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
	var skin=["a59887","9a8979","877767","b1a190"][v]; var cloth=["776053","556961","69667a","70674e"][v]; var trouser="54545a"; var hair="342b29"; var whiskers=not female and randf()<.52
	var hair_style=randi()%4
	profile(body,"shirt"+id+str(sm),Vector3.ZERO,[[.81,.12,.087,0],[.86,hip,.112,0],[.97,hip+.01,.122,0],[1.07,hip-.02,.11,0],[1.20,shoulder-.026,.126,.004],[1.34,shoulder,.135,.009],[1.425,shoulder+.008,.115,.003],[1.455,shoulder-.025,.093,0],[1.49,.078,.082,0]],cloth,sm,44)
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
		var socket=oval(head,"socket",Vector3(s*.032,.12,.078),.021,.012,.009,"292522"); socket.rotation.y=s*.31
		var eye=oval(head,"eye",Vector3(s*.032,.12,.085),.011,.004,.002,"706d62"); eye.rotation.y=s*.31
		oval(head,"iris",Vector3(s*.032,.12,.087),.0035,.0035,.0015,"463c33")
		oval(head,"brow",Vector3(s*.034,.136,.083),.026,.005,.005,hair).rotation.z=s*.10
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
	return {"stride":randf_range(.89,1.12),"roll":randf_range(.035,.073),"arms":arms,"elbows":elbows,"knees":knees,"legs":legs,"hands":hands,"head":head}

func build_mutant(body, kind:int):
	# Umbrella-inspired original low-poly enemy silhouettes, assembled from reused primitives.
	var flesh=StandardMaterial3D.new(); flesh.albedo_color=Color("713b38"); flesh.roughness=.96
	var dark=StandardMaterial3D.new(); dark.albedo_color=Color("302d2d"); dark.roughness=.9
	var bone=StandardMaterial3D.new(); bone.albedo_color=Color("aaa18b"); bone.roughness=.88
	var arms=[]; var legs=[]; var elbows=[]; var knees=[]
	var height=1.82
	if kind==0: # exposed-muscle crawler: low, fast, four-limbed gait
		height=1.25
		profile(body,"mutant_core",Vector3.ZERO,[[.35,.15,.12,0],[.55,.22,.16,0],[.8,.24,.16,0],[1.02,.14,.12,0]],"713b38")
		for side in [-1,1]:
			var a=joint(body,Vector3(side*.20,.83,0)); arms.append(a); elbows.append(joint(a,Vector3(0,-.3,.02)))
			oval(a,"claw",Vector3(side*.02,-.58,.08),.065,.12,.11,"aaa18b")
			var l=joint(body,Vector3(side*.16,.52,0)); legs.append(l); knees.append(joint(l,Vector3(0,-.28,0)))
			oval(body,"rib",Vector3(side*.11,.77,.146),.025,.16,.022,"aaa18b")
	else:
		var scale=1.0 if kind==1 else 1.12
		profile(body,"mutant_torso",Vector3.ZERO,[[.78,.16,.12,0],[.91,.28,.17,0],[1.2,.33,.19,0],[1.48,.30,.16,0],[1.58,.20,.13,0]],"713b38")
		profile(body,"mutant_head",Vector3(0,0,.02),[[1.57,.12,.10,0],[1.68,.15,.12,0],[1.82,.13,.10,0],[1.87,.02,.02,0]],"302d2d")
		for side in [-1,1]:
			var a=joint(body,Vector3(side*.29,1.4,0)); arms.append(a); elbows.append(joint(a,Vector3(0,-.36,0)))
			oval(body,"bone",Vector3(side*.34,1.09,.06),.085,.28,.08,"aaa18b")
			var l=joint(body,Vector3(side*.14,.88,0)); legs.append(l); knees.append(joint(l,Vector3(0,-.42,0)))
			if kind==1: oval(body,"spike",Vector3(side*.30,1.33,.17),.07,.24,.07,bone).rotation.z=side*.55
	return {"arms":arms,"elbows":elbows,"legs":legs,"knees":knees,"head":body,"stride":1.0 if kind==0 else .75,"roll":.05,"mutant":kind,"height":height}
