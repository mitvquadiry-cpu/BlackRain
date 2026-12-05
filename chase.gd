extends RefCounted
var rig=preload("res://inkcast.gd").new()
var body=Node3D.new()
var legs=[]
var hands=Node3D.new()
var lift=0.
var stride=0.
var flashlight=MeshInstance3D.new()
var left_grip=Node3D.new()
func mount(game):
	game.add_child(body);rig.observer(body)
	# The observer's last ten meshes are paired legs, shoes, arms and gloves.
	var pieces=body.get_children().slice(-10)
	for i in 2:
		var joint=Node3D.new();body.add_child(joint);joint.position.y=.72;legs.append(joint)
		for part in pieces.slice(i*5,i*5+2):part.reparent(joint,true)
		var arm=Node3D.new();body.add_child(arm);arm.position.y=1.33
		for part in pieces.slice(i*5+2,i*5+5):part.reparent(arm,true)
		arm.rotation.x=-.85;arm.rotation.z=(.27 if i==1 else -.27)
		if i==0:
			arm.add_child(hands);hands.position=arm.to_local(pieces[4].global_position)
		else:
			arm.add_child(left_grip);left_grip.position=arm.to_local(pieces[9].global_position)
			var casing=CylinderMesh.new();casing.top_radius=.025;casing.bottom_radius=.035;casing.height=.19
			flashlight.mesh=casing;flashlight.position=Vector3(0,-.10,.015);flashlight.rotation.x=PI/2
			var fm=StandardMaterial3D.new();fm.albedo_color=Color("34312b");fm.metallic=.55;fm.roughness=.42;flashlight.material_override=fm;left_grip.add_child(flashlight)
			flashlight.position=Vector3(0,0,-.055)
	game.gun.reparent(hands,false);game.gun.scale=Vector3.ONE*.94
	game.gun.position=Vector3(0,.095,0)
func update(game,amount,dt):
	var heading=game.yaw+PI
	body.rotation.y=heading if dt==0 else lerp_angle(body.rotation.y,heading,1.-exp(-16.*dt))
	stride=fmod(stride+amount*dt*11.,TAU);var swing=sin(stride)*smoothstep(.04,.28,amount)
	lift=0. if dt==0 else lerpf(lift,(1.-cos(stride*2.))*.018*amount,1.-exp(-16.*dt))
	body.position=game.player-Vector3.UP*(1.65-lift);body.rotation.z=.027*swing
	legs[0].rotation.x=swing*.62;legs[1].rotation.x=-legs[0].rotation.x
	if legs.size()>1: legs[0].rotation.z=.018*swing; legs[1].rotation.z=-legs[0].rotation.z
	game.cam.rotation=Vector3(game.pitch,game.yaw,0)
	game.cam.fov=lerpf(game.cam.fov,52. if game.aiming else 70.,1.-exp(-14.*dt))
	var focus=game.player if game.aiming else game.player+Vector3.UP*.18;var offset=game.cam.basis*Vector3(.55,.26,2.85);var end=focus
	for i in range(1,1 if game.aiming else 21):
		var p=focus+offset*i/20.;var floor_y=game.district.elevation(p)
		if not game.district.street(p) or p.y<floor_y+.23 or p.y>game.district.ceiling(p)-.15:break
		end=p
	game.cam.position=end
	body.visible=end.distance_to(focus)>.88;game.cam.near=.06
	left_grip.global_basis=game.cam.global_basis
	game.torch.global_basis=game.cam.global_basis
	game.torch.position=(left_grip.global_position+game.cam.basis*Vector3(0,0,-.16)) if body.visible else (game.player+game.cam.basis*Vector3(-.23,-.17,-.35))
	# Scale the entire model around its grip; sights and flash keep the same proportions.
	var prop_scale=[Vector3(.28,.43,.31),Vector3(.49,.61,.79),Vector3(.62,.7,1.01)]
	game.gun.scale=prop_scale[game.slot]
	if body.visible:
		if game.gun.get_parent()!=hands:game.gun.reparent(hands,false)
		hands.global_basis=Basis(Vector3.UP,game.yaw)*Basis(Vector3.RIGHT,game.pitch)
		game.gun.position=Vector3(0,.16*game.gun.scale.y,-.09*game.gun.scale.z)
	else:
		if game.gun.get_parent()!=game.cam:game.gun.reparent(game.cam,false)
		game.gun.position=Vector3(0,-.145*game.gun.scale.y,-.32) if game.aiming else Vector3(.145,-.135,-.30)
	game.gun.rotation=Vector3.ZERO
