extends Node3D

var rng = RandomNumberGenerator.new()
var cam = Camera3D.new()
var gun = Node3D.new()
var muzzle = OmniLight3D.new()
var player = Vector3(0,1.65,16)
var yaw = 0.0
var pitch = 0.0
var enemies: Array = []
var lamps: Array = []
var mats = {}
var texture_cache = {}
var hud = Label.new()
var notice = Label.new()
var overlay = ColorRect.new()
var controls = Control.new()
var stick = Vector2.ZERO
var anchor = Vector2.ZERO
var move_id = -1
var look_id = -1
var fire_id = -1
var stage = 1
var coins = 0
var ammo = 48
var hp = 100
var slot = 0
var tiers = [1,0,0]
var names = ["VOLT / sidearm","ECHO / burst","HALO / heavy"]
var remaining = 0
var kills = 0
var cd = 0.0
var delay = 0.0
var pain = 0.0
var clock = 0.0
var active = false
var dead = false
var rain = MultiMeshInstance3D.new()
var drops: Array = []
var blood_fx: Array = []
var corpses: Array = []
var hit_flash = 0.0
var gun_home = Vector3(.30,-.30,-.54)
var shot_fx: Array = []

func mat(key:String, color:Color, metallic=0.0, rough=.6, emission=0.0):
	if mats.has(key): return mats[key]
	var m = StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metallic
	m.roughness=rough
	if emission>0:
		m.emission_enabled=true
		m.emission=color
		m.emission_energy_multiplier=emission
	mats[key]=m
	return m

func mesh(parent, shape, pos, material):
	var obj=MeshInstance3D.new()
	obj.mesh=shape
	obj.position=pos
	obj.material_override=material
	parent.add_child(obj)
	return obj

func box(parent,pos,size,color):
	var m=BoxMesh.new()
	m.size=size
	return mesh(parent,m,pos,color)

func flesh(parent,pos,size,color):
	var m=SphereMesh.new()
	m.radial_segments=12
	m.rings=7
	var obj=mesh(parent,m,pos,color)
	obj.scale=size
	return obj

func _ready():
	rng.seed=372
	read_save()
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("263749")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b1cbe3")
	env.ambient_light_energy=.54
	env.fog_enabled=true
	env.fog_light_color=Color("354b5c")
	env.fog_density=.024
	env.fog_sky_affect=.28
	env.glow_enabled=true
	env.glow_intensity=.38
	env.glow_bloom=.08
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	world.environment=env
	add_child(world)
	var moon=DirectionalLight3D.new()
	moon.rotation_degrees=Vector3(-48,-32,0)
	moon.light_color=Color("97cafa")
	moon.light_energy=.72
	moon.shadow_enabled=true
	moon.directional_shadow_max_distance=38
	add_child(moon)
	var asphalt=ShaderMaterial.new()
	asphalt.shader=preload("res://road.gdshader")
	asphalt.set_shader_parameter("surface_tex",load("res://assets/textures/asphalt_albedo.png"))
	asphalt.set_shader_parameter("surface_normal",load("res://assets/textures/asphalt_normal.png"))
	box(self,Vector3(0,-.16,0),Vector3(85,.3,126),asphalt)
	var concrete=mat("stone",Color("454d52"),.25,.58)
	var curb=mat("curb",Color("62676a"),.05,.88)
	var iron=mat("iron",Color("344354"),.7,.31)
	var warm=mat("warm",Color("ff995f"),.1,.3,2.3)
	var ice=mat("ice",Color("7dddff"),.1,.2,2.4)
	var glass=mat("glass",Color("384851"),.64,.23)
	for side in [-1,1]:
		box(self,Vector3(side*10,.09,0),Vector3(6,.18,115),concrete)
		for k in range(-18,19):
			box(self,Vector3(side*6.98,.22,k*3.1),Vector3(.55,.16,2.8),curb)
		for j in range(-4,5):
			var z=j*12.0
			var height=rng.randf_range(9,23)
			box(self,Vector3(side*13,height/2,z),Vector3(7,height,11.8),mat("fac"+str(j),Color.from_hsv(.59,.14,rng.randf_range(.24,.48))))
			for floor_id in range(1,int(height/3)):
				box(self,Vector3(side*9.45,floor_id*3-.7,z),Vector3(.27,.19,11.7),concrete)
				for col in [-1,0,1]:
					var pane=glass if rng.randf()>.24 else (warm if side<0 else ice)
					box(self,Vector3(side*9.46,floor_id*3,z+3.2*col),Vector3(.16,1.1,2.15),pane)
			box(self,Vector3(side*8.8,3.3,z),Vector3(1.5,.22,7.5),iron)
			box(self,Vector3(side*8.05,3.28,z),Vector3(.07,.11,7.4),ice if side>0 else warm)
			box(self,Vector3(side*6.85,2.4,z),Vector3(.13,4.8,.13),iron)
			box(self,Vector3(side*6.28,4.8,z),Vector3(1.3,.12,.38),warm if side<0 else ice)
			if j%4==0:
				var lamp=OmniLight3D.new()
				lamp.light_color=Color("ff9455") if side<0 else Color("76dbff")
				lamp.light_energy=1.1
				lamp.omni_range=7
				lamp.position=Vector3(side*5.9,4.4,z)
				add_child(lamp)
				lamps.append(lamp)
	for edge in [-1,1]:
		for k in range(-2,3):
			box(self,Vector3(k*3.3,.8,edge*44),Vector3(3,1.6,1.4),concrete)
			box(self,Vector3(k*3.3,1.2,edge*44-edge*.72),Vector3(2.9,.14,.08),warm)
	add_child(cam)
	cam.fov=74
	cam.add_child(gun)
	gun.position=gun_home
	# Detailed low-poly first-person firearm: receiver, barrel, slide, grip, sights and muzzle.
	box(gun,Vector3(0,0,0),Vector3(.19,.17,.39),iron)
	box(gun,Vector3(0,.105,-.14),Vector3(.16,.055,.28),glass)
	box(gun,Vector3(0,.015,-.33),Vector3(.075,.075,.42),concrete)
	box(gun,Vector3(0,.015,-.55),Vector3(.095,.095,.035),iron)
	box(gun,Vector3(0,-.16,.09),Vector3(.13,.27,.16),concrete).rotation.x=-.22
	box(gun,Vector3(0,-.055,.10),Vector3(.045,.10,.11),warm)
	box(gun,Vector3(0,.12,-.06),Vector3(.035,.035,.055),ice)
	box(gun,Vector3(0,.12,-.32),Vector3(.045,.035,.055),ice)
	var flash=mat("muzzle_flash",Color("fff0a2"),0,.2,5.0)
	var flash_mesh=SphereMesh.new(); flash_mesh.radius=.10; flash_mesh.height=.20
	var flash_obj=mesh(gun,flash_mesh,Vector3(0,.01,-.59),flash); flash_obj.scale=Vector3(.8,.8,1.9); flash_obj.visible=false
	gun.set_meta("flash",flash_obj)
	gun.add_child(muzzle)
	muzzle.position=Vector3(0,.01,-.57)
	muzzle.omni_range=4
	muzzle.omni_range=7
	muzzle.light_color=Color("ffbd78")
	make_rain()
	var ui=CanvasLayer.new()
	add_child(ui)
	ui.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter=Control.MOUSE_FILTER_IGNORE
	controls.add_child(hud)
	hud.position=Vector2(26,17)
	hud.add_theme_font_size_override("font_size",30)
	controls.add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	notice.text="+"
	notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var hint=Label.new()
	controls.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position+=Vector2(24,-53)
	hint.text="LEFT: MOVE     RIGHT: LOOK"
	hint.add_theme_font_size_override("font_size",22)
	var shop_btn=Button.new()
	controls.add_child(shop_btn)
	shop_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	shop_btn.position+=Vector2(-175,22)
	shop_btn.size=Vector2(160,64)
	shop_btn.add_theme_font_size_override("font_size",24)
	shop_btn.text="SUPPLY"
	shop_btn.pressed.connect(menu)
	var fire=Button.new()
	controls.add_child(fire)
	fire.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fire.position+=Vector2(-218,-128)
	fire.size=Vector2(196,104)
	fire.add_theme_font_size_override("font_size",28)
	fire.text="FIRE"
	fire.button_down.connect(func(): fire_id=10)
	fire.button_up.connect(func(): fire_id=-1)
	ui.add_child(overlay)
	overlay.color=Color(.025,.045,.065,.92)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	start_wave()
	menu()

func make_rain():
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	var m=BoxMesh.new()
	m.size=Vector3(.012,.24,.012)
	mm.mesh=m
	mm.instance_count=190
	rain.multimesh=mm
	rain.material_override=mat("rain",Color("76939c"),.1,.5,.18)
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	for i in mm.instance_count: drops.append(Vector3(rng.randf_range(-9,9),rng.randf_range(0,10),rng.randf_range(-11,11)))

func read_save():
	var cfg=ConfigFile.new()
	if cfg.load("user://district.cfg")==OK:
		stage=cfg.get_value("run","stage",1)
		coins=cfg.get_value("run","coins",0)
		tiers=cfg.get_value("run","tiers",[1,0,0])
		slot=cfg.get_value("run","slot",0)
		ammo=cfg.get_value("run","ammo",48)

func persist():
	var cfg=ConfigFile.new()
	for key in ["stage","coins","tiers","slot","ammo"]: cfg.set_value("run",key,get(key))
	cfg.save("user://district.cfg")

func start_wave():
	for e in enemies: e.node.queue_free()
	enemies.clear(); corpses.clear()
	remaining=5+mini(stage,19)
	kills=0
	delay=0
	hp=100
	dead=false
	player=Vector3(0,1.65,16)
	yaw=0
	pitch=0
	ammo=maxi(ammo,22)
	cam.position=player

func option(v,title,action,disabled=false):
	var b=Button.new()
	v.add_child(b)
	b.text=title
	b.custom_minimum_size=Vector2(480,60)
	b.add_theme_font_size_override("font_size",24)
	b.disabled=disabled
	b.pressed.connect(action)

func menu():
	active=false
	controls.hide()
	fire_id=-1
	move_id=-1
	look_id=-1
	stick=Vector2.ZERO
	overlay.show()
	for child in overlay.get_children(): overlay.remove_child(child); child.queue_free()
	var center=CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v=VBoxContainer.new()
	center.add_child(v)
	var title=Label.new()
	v.add_child(title)
	title.text="B L A C K   R A I N   /   Q U A R A N T I N E"
	title.add_theme_font_size_override("font_size",36)
	var s=Label.new()
	v.add_child(s)
	s.text="SECTOR %02d   /   %d CREDITS   /   %d ROUNDS" % [stage,coins,ammo]
	option(v,"REDEPLOY" if dead else "ENTER DISTRICT",func():
		if dead: start_wave()
		overlay.hide(); controls.show(); active=true)
	for i in 3:
		var cost=[0,65,130][i] if tiers[i]==0 else (20*tiers[i] if slot==i else 0)
		var verb="UNLOCK" if tiers[i]==0 else ("UPGRADE" if i==slot else "EQUIP")
		option(v,"%s   ·   %s   %d CR" % [names[i],verb,cost],buy.bind(i,cost),coins<cost or (slot==i and tiers[i]>=6))
	option(v,"30 ROUNDS   /   10 CR",func(): coins-=10; ammo+=30; persist(); menu(),coins<10)

func buy(i,cost):
	coins-=cost
	if tiers[i]==0 or slot==i: tiers[i]+=1
	slot=i
	persist()
	menu()

func _capsule(parent: Node3D, pos: Vector3, height: float, radius: float, material: Material) -> MeshInstance3D:
	var shape = CapsuleMesh.new()
	shape.radius = radius
	shape.height = height
	shape.radial_segments = 10
	shape.rings = 4
	return mesh(parent, shape, pos, material)

func _segment(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mid = (a + b) * 0.5
	var obj = _capsule(parent, mid, a.distance_to(b) + radius * 1.5, radius, material)
	obj.look_at_from_position(mid, b, Vector3.FORWARD)
	return obj

func spawn():
	var boss=stage%5==0 and remaining==1
	var n=Node3D.new()
	add_child(n)
	var z=clampf(player.z+(rng.randf_range(11,19) if player.z<0 else -rng.randf_range(11,19)),-41,41)
	n.position=Vector3(rng.randf_range(-5.8,5.8),0,z)
	var female=rng.randf()<.42
	var mustache=rng.randf()<.32
	var skin=mat("skin",Color("998d7b"),0,.88)
	var coat=mat("coat",Color("343b39"),.04,.91)
	var pants=mat("pants",Color("232e35"),.05,.86)
	var hair=mat("hair",Color("302b27"),0,.95)
	var socket=mat("socket",Color("292622"),0,.95)
	var iris=mat("iris",Color("4b382c"),0,.55)
	var lip=mat("lip",Color("684c42"),0,.82)
	var body=Node3D.new(); n.add_child(body)
	# Human scale: crown ~2.02m; torso and limbs form one continuous silhouette.
	var torso_w=.43 if female else .46
	var torso=_capsule(body,Vector3(0,1.25,0),.92,torso_w,coat)
	torso.scale=Vector3(.88,1,.72)
	if female: flesh(body,Vector3(0,1.42,.12),Vector3(.39,.18,.12),coat)
	# Neck overlaps chest and skull; tapered head with jaw integrated into the same shell.
	_capsule(body,Vector3(0,1.78,0),.31,.145,skin)
	var skull=_capsule(body,Vector3(0,1.99,.015),.43,.235,skin)
	skull.scale=Vector3(.91,1,.83)
	# Slightly tapered lower face/jaw is embedded in the skull volume.
	flesh(body,Vector3(0,1.84,.055),Vector3(.175,.145,.16),skin)
	for side in [-1,1]:
		# Ears at temple height, shallow and attached to head sides.
		flesh(body,Vector3(side*.224,1.96,0),Vector3(.043,.078,.055),skin)
		# Eyes remain dark, subdued and embedded on front plane.
		flesh(body,Vector3(side*.086,2.005,.198),Vector3(.057,.032,.018),socket)
		flesh(body,Vector3(side*.086,2.005,.213),Vector3(.019,.019,.009),iris)
		# Brow follows the eye line; nose bridge and tip sit on the facial centerline.
		flesh(body,Vector3(side*.086,2.055,.188),Vector3(.071,.018,.018),hair)
	# Nose bridge is tucked into facial surface; nostrils are tiny subdued accents.
	flesh(body,Vector3(0,1.967,.222),Vector3(.034,.067,.032),skin)
	flesh(body,Vector3(0,1.925,.239),Vector3(.043,.027,.028),skin)
	for side in [-1,1]: flesh(body,Vector3(side*.022,1.916,.254),Vector3(.008,.006,.004),socket)
	# Closed mouth sits directly below nose; facial parts overlap the head shell.
	flesh(body,Vector3(0,1.875,.207),Vector3(.052,.012,.012),lip)
	if mustache:
		for side in [-1,1]:
			var curl=flesh(body,Vector3(side*.037,1.892,.222),Vector3(.048,.017,.014),hair)
			curl.rotation.z=side*-.18
	# Four limbs, rooted at shoulder and pelvis; each arm has upper/lower segment and one hand.
	var arms=[]; var legs=[]; var hands=[]
	for side in [-1,1]:
		var shoulder=Node3D.new(); body.add_child(shoulder)
		shoulder.position=Vector3(side*(torso_w*.79),1.61,0)
		_capsule(shoulder,Vector3(side*.045,-.205,0),.46,.105,coat)
		var elbow=Node3D.new(); shoulder.add_child(elbow); elbow.position=Vector3(side*.06,-.43,.015)
		_capsule(elbow,Vector3(side*.012,-.19,.025),.43,.076,skin)
		var hand=Node3D.new(); elbow.add_child(hand); hand.position=Vector3(side*.01,-.405,.055)
		flesh(hand,Vector3.ZERO,Vector3(.058,.075,.033),skin)
		for finger in range(4): _capsule(hand,Vector3(side*.02+(finger-1.5)*.022,-.073,.005),.075,.009,skin)
		arms.append(shoulder); hands.append(hand)
		var hip=Node3D.new(); body.add_child(hip); hip.position=Vector3(side*.17,.91,0)
		_capsule(hip,Vector3(0,-.36,0),.76,.135,pants)
		_capsule(hip,Vector3(0,-.78,.065),.29,.08,pants)
		box(hip,Vector3(0,-.91,.12),Vector3(.18,.105,.30),pants)
		legs.append(hip)
	# Structural checks guard against accidental duplicates/regressions.
	assert(arms.size()==2 and hands.size()==2 and legs.size()==2)
	assert(skull.position.distance_to(Vector3(0,1.99,.015)) < .001)
	assert(body.get_child_count() > 0)
	if boss:
		n.scale=Vector3(1.55,1.45,1.5)
		for i in 4: flesh(body,Vector3(-.24+i*.16,1.48,.28),Vector3(.055,.055,.035),iris)
	var life=3+mini(stage/4,8)+(18 if boss else 0)
	enemies.append({"node":n,"body":body,"legs":legs,"arms":arms,"hands":hands,"hp":life,"boss":boss,"phase":rng.randf()*6,"stun":0.0,"dead":false,"death":0.0,"health_max":life})
	remaining-=1

func shoot():
	var melee=ammo<=0
	cd=1.0 if melee else [.34,.14,.83][slot]
	if not melee: ammo-=1
	muzzle.light_energy=0 if melee else 2.4
	gun.get_meta("flash").visible=not melee
	gun.position.z=-.39
	gun.rotation.x=-.055
	hit_flash=-.018
	var best=null
	var best_d=1000.
	var headshot=false
	for e in enemies:
		for head in [true,false]:
			var pos=e.node.position+Vector3.UP*(1.82 if head else 1.12)*e.node.scale.y
			var offset=pos-cam.global_position
			var forward=-cam.global_basis.z
			var dist=offset.dot(forward)
			var radius=(.26 if head else .5)*e.node.scale.x
			if dist>0 and dist<best_d and (not melee or dist<2.2) and (offset-forward*dist).length()<radius:
				best=e; best_d=dist; headshot=head
	if best!=null:
		best.hp-=(2 if melee else ([2,1,6][slot]+tiers[slot]-1))*(2 if headshot else 1)
		best.stun=.2
		spawn_blood(best.node.position+Vector3.UP*(1.35 if headshot else 1.0),cam.global_basis.z)
		if best.hp<=0 and not best.dead:
			coins+=32 if best.boss else 7
			best.dead=true; best.death=0.0; best.node.set_meta("corpse",true); corpses.append(best.node); kills+=1
			persist()

func spawn_blood(origin:Vector3, direction:Vector3):
	# Tiny capped mesh droplets; intentionally avoids expensive GPUParticles on mobile.
	for i in 9:
		var drop=MeshInstance3D.new()
		var sm=SphereMesh.new(); sm.radial_segments=5; sm.rings=3; sm.radius=.035; sm.height=.07
		drop.mesh=sm; drop.material_override=mat("blood",Color("6d1018"),0,.72)
		add_child(drop); drop.global_position=origin
		var v=direction.normalized()*rng.randf_range(1.0,3.2)+Vector3(rng.randf_range(-1.6,1.6),rng.randf_range(.4,3.4),rng.randf_range(-1.6,1.6))
		blood_fx.append({"node":drop,"vel":v,"life":rng.randf_range(.45,.9)})
	while blood_fx.size()>70:
		var old=blood_fx.pop_front(); old.node.queue_free()

func _update_blood(dt):
	for i in range(blood_fx.size()-1,-1,-1):
		var b=blood_fx[i]; b.life-=dt; b.vel.y-=9.8*dt; b.node.position+=b.vel*dt; b.node.scale*=1.0-dt*.35
		if b.life<=0 or b.node.position.y<.04:
			if is_instance_valid(b.node): b.node.queue_free()
			blood_fx.remove_at(i)

func _unhandled_input(e):
	if not active: return
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.x<get_viewport().get_visible_rect().size.x*.45 and move_id==-1:
				move_id=e.index; anchor=e.position
			elif look_id==-1: look_id=e.index
		else:
			if move_id==e.index: move_id=-1; stick=Vector2.ZERO
			if look_id==e.index: look_id=-1
	if e is InputEventScreenDrag:
		if e.index==move_id: stick=((e.position-anchor)/80.).limit_length(1.)
		if e.index==look_id: yaw-=e.relative.x*.004; pitch=clampf(pitch-e.relative.y*.004,-1.2,1.2)

func _process(dt):
	if not active: return
	dt=minf(.06,dt)
	clock+=dt
	cd-=dt
	delay-=dt
	pain-=dt
	var axis=stick+Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	yaw+=(int(Input.is_key_pressed(KEY_LEFT))-int(Input.is_key_pressed(KEY_RIGHT)))*dt*2.2
	pitch=clampf(pitch+(int(Input.is_key_pressed(KEY_UP))-int(Input.is_key_pressed(KEY_DOWN)))*dt*1.5,-1.2,1.2)
	axis=axis.limit_length(1.)
	player+=Vector3(axis.x,0,axis.y).rotated(Vector3.UP,yaw)*dt*4
	player.x=clampf(player.x,-6.2,6.2); player.z=clampf(player.z,-42,42)
	cam.position=player+Vector3.UP*sin(clock*11)*.035*axis.length()
	cam.rotation=Vector3(pitch,yaw,0)
	gun.position.z=lerpf(gun.position.z,-.46,minf(dt*13,1))
	muzzle.light_energy=maxf(0,muzzle.light_energy-dt*23)
	if muzzle.light_energy<=0: gun.get_meta("flash").visible=false
	if delay<=0 and remaining>0 and enemies.size()<7: spawn(); delay=1.25
	if cd<=0 and (fire_id!=-1 or Input.is_key_pressed(KEY_SPACE)): shoot()
	for e in enemies:
		var n=e.node
		if not e.dead and n.position.distance_to(player)>48: continue
		if e.dead:
			e.death+=dt
			e.body.rotation.x=lerpf(e.body.rotation.x,1.48,minf(dt*3.4,1.0))
			e.body.position.y=lerpf(e.body.position.y,-.52,minf(dt*3.0,1.0))
			if e.death>12.0: n.queue_free(); enemies.erase(e); corpses.erase(n)
			continue
		var d=Vector3(player.x,0,player.z)-n.position
		n.rotation.y=atan2(d.x,d.z)
		e.stun-=dt
		if d.length()>1.15 and e.stun<=0: n.position+=d.normalized()*dt*(1.28+minf(stage*.07,.8))
		elif d.length()<1.5 and pain<=0: hp-=20 if e.boss else 9; pain=.8
		var a=sin(clock*6+e.phase)
		e.legs[0].rotation.x=a*.43; e.legs[1].rotation.x=-a*.43
		e.arms[0].rotation.x=-.28-a*.26; e.arms[1].rotation.x=-.55+a*.2
		e.hands[0].rotation.x=-.12+a*.08; e.hands[1].rotation.x=-.12-a*.08
		e.body.position.y=absf(a)*.048
		e.body.rotation.z=.065*a+.24*maxf(0,e.stun)
		if e.stun>0: e.node.scale=Vector3.ONE* (1.0+sin(clock*55.)*.025)
	var basis=Basis(Vector3.FORWARD,.12)
	rain.position=Vector3(player.x,0,player.z)
	for i in drops.size():
		var p:Vector3=drops[i]; p.y=fposmod(p.y-dt*11,10.); drops[i]=p
		rain.multimesh.set_instance_transform(i,Transform3D(basis,p))
	for l in lamps: l.visible=absf(l.position.z-player.z)<21
	_update_blood(dt)
	gun.rotation.x=sin(clock*18.0)*.012+hit_flash
	hit_flash=lerpf(hit_flash,0.0,dt*8.0)
	hud.text="SECTOR %02d    HP %03d    %s    %d RDS    %d CR\nHOSTILES   %02d" % [stage,maxi(hp,0),names[slot],ammo,coins,remaining+enemies.size()]
	hud.modulate=Color("ff6e68") if pain>.5 else Color("d1e3e9")
	if hp<=0: dead=true; menu()
	elif remaining==0 and enemies.is_empty(): stage+=1; coins+=25; start_wave(); persist(); menu()
