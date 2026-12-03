extends "res://infected.gd"
# Hand-painted cylindrical UVs: the middle of each portrait faces +Z.
const PORTRAITS=[preload("res://assets/inkcast/clerk.jpg"),preload("res://assets/inkcast/driver.jpg"),preload("res://assets/inkcast/observer.jpg")]
func face(parent,role):
	var key="portrait%d"%role
	if not cache.has(key):
		var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 21:
			for i in 33:
				var u=i/32.;var v=j/20.;var a=(u-.5)*TAU;var b=v*PI
				var n=Vector3(sin(a)*sin(b),cos(b),cos(a)*sin(b));st.set_normal(n);st.set_uv(Vector2(u,v));st.add_vertex(n)
		for j in 20:
			for i in 32:
				var k=j*33+i
				for h in [k,k+1,k+33,k+1,k+34,k+33]:st.add_index(h)
		cache[key]=st.commit();var m=StandardMaterial3D.new();m.albedo_texture=PORTRAITS[role];m.roughness=1.;cache[key+"mat"]=m
	var o=MeshInstance3D.new();o.mesh=cache[key];o.material_override=cache[key+"mat"];parent.add_child(o);o.scale=[Vector3(.119,.158,.112),Vector3(.132,.148,.126),Vector3(.21,.22,.196)][role]
func stroke(p,a,b,r,c):
	var o=oval(p,"line"+str(c),(a+b)*.5,1,1,1,c);o.scale=Vector3(r,a.distance_to(b)*.5+r*.55,r);o.quaternion=Quaternion(Vector3.UP,(b-a).normalized());return o
func batch_rigid(root:Node3D,tag:String):
	# Only merge painted pieces attached to the SAME joint. Portrait UVs and moving joints stay independent.
	var pieces=[];var branch=0
	for child in root.get_children():
		if child is MeshInstance3D:
			if child.material_override==paint:pieces.append(child)
		elif child is Node3D:
			batch_rigid(child,tag+"/"+str(branch));branch+=1
	if pieces.size()<2:return
	if not cache.has(tag):
		var st=SurfaceTool.new()
		for part in pieces:st.append_from(part.mesh,0,part.transform)
		cache[tag]=st.commit()
	var merged=MeshInstance3D.new();merged.mesh=cache[tag];merged.material_override=paint;root.add_child(merged)
	for part in pieces:part.free()
func build(body,female):
	var role=0 if female else 1;var tag=str(role);var cloth="464641" if female else "b4ae97";var skin="aaa992";var dark="303234"
	var arms=[];var legs=[];var knees=[];var elbows=[];var hands=[]
	profile(body,"top"+tag,Vector3.ZERO,[[.86,.145,.098,0],[.94,.158,.118,0],[1.09,.139,.102,0],[1.31,.17,.121,0],[1.43,.19,.109,0],[1.47,.074,.065,0]],cloth)
	stroke(body,Vector3(0,1.43,0),Vector3(0,1.57,.008),.053,skin)
	var head=joint(body,Vector3(0,1.52,.012));var tilt=joint(head,Vector3.ZERO);tilt.rotation.z=.39 if female else .26;var skull=joint(tilt,Vector3(0,.131,0));face(skull,role)
	if female:
		for i in 19:
			var a=.99+i*.239;var pos=Vector3(sin(a)*.11,.012+sin(i*9.)*.016,cos(a)*.105);stroke(skull,pos+Vector3(0,.075,0),pos+Vector3(.018*sin(i),-.16-.028*cos(i),-.012),.016,"373530")
		profile(body,"apron",Vector3.ZERO,[[.48,.195,.14,0],[.52,.195,.14,0],[.84,.175,.13,0],[1.03,.157,.119,.004],[1.16,.153,.125,.006],[1.32,.14,.126,.008]],"a49677")
		for s in [-1,1]:
			stroke(body,Vector3(s*.108,1.30,.093),Vector3(s*.089,1.47,.049),.016,"ac9e80");var emblem=oval(body,"loop",Vector3(s*.027,1.21,.134),.028,.038,.007,"4d4538");emblem.rotation.z=-s*.35;oval(body,"loopin",Vector3(s*.027,1.215,.14),.012,.021,.003,"a29475")
		profile(body,"apocket",Vector3(0,.77,.136),[[0,.058,.004,0],[.021,.084,.006,0],[.133,.087,.008,0],[.14,.085,.004,0]],"94886d")
		for y in [.73,.93,1.02]:stroke(body,Vector3(-.099,y,.122),Vector3(.064,y+.015,.125),.004,"7c735e")
	else:
		for s in [-1,1]:stroke(body,Vector3(s*.065,1.46,.047),Vector3(s*.042,1.37,.116),.017,"817e70")
		for i in 5:oval(body,"stud",Vector3(0,1.34-i*.096,.122),.007,.008,.003,dark)
		stroke(body,Vector3(.054,1.30,.117),Vector3(.124,1.30,.092),.006,"636154")
	for s in [-1,1]:
		var arm=joint(body,Vector3(s*.166,1.407,0));arms.append(arm);arm.rotation.z=s*.095
		stroke(arm,Vector3.ZERO,Vector3(0,-.26,0),.060,cloth);var el=joint(arm,Vector3(0,-.254,0));elbows.append(el);stroke(el,Vector3.ZERO,Vector3(0,-.232,.013),.039,skin if female else cloth)
		var hand=joint(el,Vector3(0,-.238,.012));hands.append(hand);oval(hand,"palm",Vector3(0,-.044,0),.034,.065,.024,skin);stroke(hand,Vector3(-s*.023,-.018,.008),Vector3(-s*.038,-.066,.022),.012,skin)
		var leg=joint(body,Vector3(s*.087,.91,0));legs.append(leg);profile(leg,"denim_thigh",Vector3.ZERO,[[-.451,.055,.062,.006],[-.398,.064,.066,0],[-.23,.072,.077,0],[-.10,.084,.092,0],[.028,.08,.088,0]],dark);var knee=joint(leg,Vector3(0,-.42,0));knees.append(knee);profile(knee,"denim_calf",Vector3.ZERO,[[-.422,.061,.062,0],[-.39,.068,.068,.002],[-.36,.056,.06,0],[-.16,.062,.071,-.009],[-.051,.065,.069,0],[.026,.053,.06,0]],dark);oval(knee,"shoe",Vector3(0,-.43,.041),.069,.061,.127,"302e2c")
	batch_rigid(body,"rigid/"+tag)
	return {"arms":arms,"legs":legs,"knees":knees,"elbows":elbows,"hands":hands,"head":head,"roll":.055,"stride":1.,"gait":.94,"hip":0.}
func observer(p):
	var ink="252525";var h=joint(p,Vector3(0,1.53,0));face(h,2)
	for q in [[.169,.272,.028,"232322"],[.245,.182,.156,"292929"],[.196,.185,.044,"bdb694"]]:
		var y=q[0];var r=q[1];var hh=q[2];profile(h,"hat"+str(y),Vector3.ZERO,[[y-hh*.5,.001,.001,0],[y-hh*.49,r,r*.89,0],[y+hh*.48,r*.94,r*.83,0],[y+hh*.5,.001,.001,0]],q[3])
	stroke(p,Vector3(0,.69,0),Vector3(0,1.34,0),.022,ink)
	for s in [-1,1]:
		var foot=Vector3(s*.13,.08,.026);stroke(p,Vector3(0,.72,0),foot,.021,ink);oval(p,"oshoe",foot+Vector3(0,-.022,.04),.077,.052,.122,ink)
		var elbow=Vector3(s*.203,1.02,.017);var wrist=Vector3(s*.235,1.14,.167);stroke(p,Vector3(0,1.33,0),elbow,.019,ink);stroke(p,elbow,wrist,.017,ink);oval(p,"glove",wrist,.052,.066,.044,"615b49")
