extends RefCounted
var rig=preload("res://inkcast.gd").new()
var body=Node3D.new()
var legs=[]
var hands=Node3D.new()
var stride=0.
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
		if i==1:arm.add_child(hands);hands.position=arm.to_local(pieces[9].global_position)
	game.gun.reparent(hands,false);game.gun.scale=Vector3.ONE*.55
	game.gun.position=Vector3.ZERO;game.gun.rotation=Vector3(.85,PI,0)
func update(game,amount,dt):
	body.position=game.player-Vector3.UP*1.65;body.rotation.y=game.yaw+PI
	stride+=amount*dt*10.;legs[0].rotation.x=sin(stride)*.55*amount;legs[1].rotation.x=-legs[0].rotation.x
	game.cam.rotation=Vector3(game.pitch,game.yaw,0)
	var focus=game.player+Vector3.UP*.18;var offset=game.cam.basis*Vector3(.55,.26,2.85);var end=focus
	for i in range(1,21):
		var p=focus+offset*i/20.;var floor_y=game.district.elevation(p)
		if not game.district.street(p) or p.y<floor_y+.23 or p.y>game.district.ceiling(p)-.15:break
		end=p
	game.cam.position=end
	body.visible=end.distance_to(focus)>.48;game.cam.near=.06
