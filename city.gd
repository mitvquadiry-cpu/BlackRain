extends Node3D

var holder:Node3D
var voice_delay:=0.0
var rng = RandomNumberGenerator.new()
var cam = Camera3D.new()
var chase=preload("res://chase.gd").new()
var crowd_limit=300
var spawn_gap=.74
var noise_until=-1.
var last_seen=Vector3.ZERO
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
var pad=preload("res://move_pad.gd").new()
var aiming=false
var aim_btn=Button.new()
var torch=SpotLight3D.new()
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
var names = ["ولت؛ سلاح کمری","اکو؛ رگبار","هالو؛ سلاح سنگین"]
var teeth=preload("res://bite_mark.gd").new()
var alley_timer=8.
var sound_bank={}
var hud_state=""
var death_time=0.0
var death_label:Label
var death_sound:AudioStreamPlayer
var death_anchor=Vector3.ZERO
func fa(t:String)->String:
	for i in 10: t=t.replace(str(i),"۰۱۲۳۴۵۶۷۸۹"[i])
	return t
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
var audio_pool=[]
var ambient_player: AudioStreamPlayer
var ambient_clock:=0.0
var moan_clock:=4.0
var enemy_spawn_count=0
var death_drips:Array=[]
var death_drip_clock:=0.0
var weapon_capacity=[15,36,8]
var weapon_damage=[3,2,8]
var weapon_delay=[.34,.115,.78]
var reloading=false
var walking=Vector2.ZERO
var weapon_parts: Array = []
# All infected meshes define their face along local +Z. Keep movement and mesh orientation in one contract.
func face_forward(v:Vector3) -> float:
	return atan2(v.x, v.z)

func mat(key:String, color:Color, metallic=0.0, rough=.6, emission=0.0):
	if mats.has(key): return mats[key]
	var m = StandardMaterial3D.new()
	m.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode=BaseMaterial3D.SPECULAR_TOON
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

var district=preload("res://district.gd").new()
var anatomy=preload("res://infected.gd").new()
# district.gd is the only environment builder; infected.gd is the only enemy mesh builder.

func _ready():
	rng.randomize()
	# Synthesized layers are authored as original in-project ambience: low wind plus sparse positional calls.
	ambient_player=AudioStreamPlayer.new(); ambient_player.stream=load("res://audio/ambient_wind_rumble.wav"); ambient_player.volume_db=-18; ambient_player.autoplay=true; ambient_player.finished.connect(func(): ambient_player.play()); add_child(ambient_player); ambient_player.play()
	for i in 8:
		var a=AudioStreamPlayer3D.new(); a.max_distance=58; a.unit_size=8; a.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; a.volume_db=-6; add_child(a); audio_pool.append(a)
	read_save()
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("263749")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b1cbe3")
	env.ambient_light_energy=.38
	env.fog_enabled=true
	env.fog_light_color=Color("354b5c")
	env.fog_density=.031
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
	moon.light_energy=.58
	moon.shadow_enabled=false # Keep the moving torch shadow; avoid a second city-wide shadow pass.
	moon.directional_shadow_max_distance=38
	add_child(moon)
	var asphalt=ShaderMaterial.new()
	asphalt.shader=preload("res://road.gdshader")
	asphalt.set_shader_parameter("surface_tex",preload("res://assets/textures/wet.res"))
	asphalt.set_shader_parameter("surface_normal",preload("res://assets/textures/road_relief.res"))
	district.build(self,asphalt)
	var concrete=mats.stone
	concrete.albedo_texture=preload("res://assets/textures/masonry.res"); concrete.uv1_triplanar=true; concrete.uv1_world_triplanar=true; concrete.uv1_scale=Vector3.ONE*.24
	var iron=mats.iron
	var glass=mats.panes
	var warm=mats.amber
	var ice=mats.blue
	add_child(cam)
	cam.fov=70
	torch.position=Vector3(.23,-.17,-.20); torch.light_color=Color("fff1da"); torch.light_energy=5.3; torch.spot_range=55; torch.spot_angle=55; torch.spot_angle_attenuation=1.5; torch.shadow_enabled=true; add_child(torch)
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
	weapon_parts = [gun.get_child(0), gun.get_child(1), gun.get_child(2), gun.get_child(3), gun.get_child(4), gun.get_child(5), gun.get_child(6), gun.get_child(7)]
	var rubber=mat("grip_rubber",Color("333a3a"),.05,.86)
	for j in 4:box(gun,Vector3(0,-.11-j*.033,.085),Vector3(.14,.016,.165),rubber)
	for side in [-1,1]:
		box(gun,Vector3(side*.036,.132,-.06),Vector3(.018,.034,.037),rubber)
	box(gun,Vector3(0,-.105,-.105),Vector3(.045,.025,.19),iron);box(gun,Vector3(0,-.066,-.19),Vector3(.045,.097,.024),iron)
	gun.add_child(muzzle)
	muzzle.position=Vector3(0,.01,-.57)
	muzzle.omni_range=4
	muzzle.omni_range=7
	muzzle.light_color=Color("ffbd78")
	chase.mount(self)
	make_rain()
	var ui=CanvasLayer.new()
	add_child(ui)
	ui.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter=Control.MOUSE_FILTER_IGNORE
	controls.add_child(teeth); teeth.hide()
	controls.add_child(hud)
	hud.position=Vector2(26,17)
	hud.add_theme_font_size_override("font_size",30)
	controls.add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	notice.text="+"
	notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shop_btn=Button.new()
	controls.add_child(shop_btn)
	shop_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	shop_btn.position+=Vector2(-175,22)
	shop_btn.size=Vector2(160,64)
	shop_btn.add_theme_font_size_override("font_size",24)
	shop_btn.text="تدارکات"
	shop_btn.pressed.connect(menu)
	controls.add_child(pad);pad.mouse_filter=Control.MOUSE_FILTER_IGNORE;pad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT);pad.offset_left=32;pad.offset_top=-209;pad.offset_right=192;pad.offset_bottom=-49
	controls.add_child(aim_btn);aim_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);aim_btn.position+=Vector2(-218,-276);aim_btn.size=Vector2(196,62);aim_btn.text="نشانه‌گیری";aim_btn.pressed.connect(toggle_aim)
	var reload_btn=Button.new();controls.add_child(reload_btn);reload_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT);reload_btn.position+=Vector2(-218,-202);reload_btn.size=Vector2(196,62);reload_btn.text="خشاب‌گذاری";reload_btn.pressed.connect(reload_gun)
	var fire=Button.new()
	controls.add_child(fire)
	fire.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fire.position+=Vector2(-218,-128)
	fire.size=Vector2(196,104)
	fire.add_theme_font_size_override("font_size",28)
	fire.text="شلیک"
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
	var rain_mat=ShaderMaterial.new(); rain_mat.shader=preload("res://rain.gdshader"); rain.material_override=rain_mat
	rain.custom_aabb=AABB(Vector3(-11,-1,-12),Vector3(22,13,24))
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	for i in mm.instance_count: mm.set_instance_transform(i,Transform3D(Basis(Vector3.FORWARD,.12),Vector3(rng.randf_range(-9,9),rng.randf_range(0,10),rng.randf_range(-11,11))))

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
	if is_instance_valid(death_sound): death_sound.stop(); death_sound.queue_free()
	death_sound=null
	if is_instance_valid(death_label): death_label=null
	gun.visible=true
	chase.body.visible=true
	chase.body.rotation=Vector3.ZERO
	for child in blood_fx:
		if is_instance_valid(child): child.queue_free()
	blood_fx.clear()
	holder=null
	for e in enemies: e.node.queue_free()
	enemies.clear(); corpses.clear()
	remaining=300
	enemy_spawn_count=0
	kills=0
	delay=0
	hp=100
	dead=false
	player=Vector3(0,1.65,16)
	yaw=0
	pitch=0
	ammo=maxi(ammo,weapon_capacity[slot])
	last_seen=player;noise_until=-1.
	chase.update(self,0,0)
	configure_weapon()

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
	walking=Vector2.ZERO
	stick=Vector2.ZERO;pad.set_axis(stick)
	overlay.show()
	for child in overlay.get_children(): overlay.remove_child(child); child.queue_free()
	var center=CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v=VBoxContainer.new()
	center.add_child(v)
	var title=Label.new()
	v.add_child(title)
	title.text="تدارکات"
	title.add_theme_font_size_override("font_size",36)
	var s=Label.new()
	v.add_child(s)
	s.text=fa("منطقهٔ %d   |   اعتبار: %d   |   فشنگ: %d" % [stage,coins,ammo])
	option(v,"تلاش دوباره" if dead else "ورود به منطقه",func():
		if dead: start_wave()
		overlay.hide(); controls.show(); active=true)
	for i in 3:
		var cost=[0,65,130][i] if tiers[i]==0 else (20*tiers[i] if slot==i else 0)
		var verb="آزادسازی" if tiers[i]==0 else ("ارتقا" if i==slot else "تجهیز")
		option(v,fa("%s   ·   %s   |   %d اعتبار" % [names[i],verb,cost]),buy.bind(i,cost),coins<cost or (slot==i and tiers[i]>=6))
	option(v,"۳۰ فشنگ   /   ۱۰ اعتبار",func(): coins-=10; ammo+=30; persist(); menu(),coins<10)

func buy(i,cost):
	coins-=cost
	if tiers[i]==0 or slot==i: tiers[i]+=1
	slot=i
	configure_weapon()
	persist()
	menu()

func configure_weapon():
	# Distinct silhouettes and accents for sidearm, burst carbine and heavy scattergun.
	var scales = [Vector3(.82,.92,.82), Vector3(1.18,.78,1.12), Vector3(1.32,1.12,1.42)]
	var colors = [Color("aebac0"), Color("6bc0b8"), Color("d58a5c")]
	for i in weapon_parts.size():
		var part: MeshInstance3D = weapon_parts[i]
		part.scale = scales[slot]
		if i in [0,2,3,4]: part.material_override = mat("weapon_"+str(slot),colors[slot],.65,.3)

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
	var p=Vector3(player.x,0,player.z)
	for i in 48:
		var q=p+Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(12,24)
		if district.street(q): n.position=q; break
	if n.position==Vector3.ZERO: n.position=district.corners(p)[0]
	var body=Node3D.new(); n.add_child(body);n.position.y=district.elevation(n.position)
	var kind=-1
	# All waves use infected civilians; a tougher enemy doesn't need giant limbs.
	var e=anatomy.build(body,rng.randf()<.42)
	var life=(3+mini(stage/4,8)+(18 if boss else 0)) if kind<0 else [5,25,15][kind]+stage/3
	e.merge({"node":n,"body":body,"hp":life,"boss":boss,"phase":rng.randf()*6,"stun":0.,"dead":false,"death":0.,"route":0.,"goal":p,"kind":kind,"move_speed":([2.45,1.05,1.55][kind] if kind>=0 else (1.28+minf(stage*.07,.8)) )})
	if kind>=0 or rng.randf()<.20: play_sound("mutant_growl" if kind>=0 else "zombie_growl",n.global_position)
	e.merge({"attack":0.,"rest":0.,"bit":false,"limp":rng.randf_range(.18,.49),"weak":rng.randi_range(0,1),"voice":rng.randf_range(0.2,2.2)})
	enemies.append(e); remaining-=1; enemy_spawn_count+=1

func play_sound(key:String, at:Vector3):
	if not sound_bank.has(key): sound_bank[key]=load("res://audio/"+key+".wav")
	var stream=sound_bank[key]
	if stream==null: return
	for a in audio_pool:
		if not a.playing:
			a.stream=stream; a.global_position=at; a.play(); return

func shoot():
	noise_until=clock+4.
	var melee=ammo<=0
	cd=1.0 if melee else weapon_delay[slot]
	if not melee: ammo-=1
	if not melee: play_sound(["shot_sidearm","shot_burst","shot_heavy"][slot],cam.global_position)
	muzzle.light_energy=0 if melee else 2.4
	gun.get_meta("flash").visible=not melee
	gun.position.z+=.035
	gun.rotation.x=-.055
	hit_flash=-.018
	var best=null
	var best_d=1000.
	var headshot=false
	for e in enemies:
		if e.dead or not district.clear(player,e.node.position): continue
		for head in [true,false]:
			var pos=e.node.position+Vector3.UP*(1.65 if head else 1.23)*e.node.scale.y
			var offset=pos-cam.global_position
			var forward=-cam.global_basis.z
			var dist=offset.dot(forward)
			var radius=(.15 if head else .32)*e.node.scale.x
			if dist>0 and dist<best_d and (not melee or player.distance_to(pos)<2.2) and (offset-forward*dist).length()<radius:
				best=e; best_d=dist; headshot=head
	if best!=null:
		best.hp-=(2 if melee else (weapon_damage[slot]+tiers[slot]-1))*(2 if headshot else 1)
		play_sound("enemy_hit",best.node.global_position)
		best.stun=.2; best.attack=0.; best.rest=.62
		if holder==best.node: holder=null
		spawn_blood(best.node.position+Vector3.UP*(1.35 if headshot else 1.0),cam.global_basis.z)
		if best.hp<=0 and not best.dead:
			coins+=32 if best.boss else 7
			best.dead=true; best.death=0.0; play_sound("enemy_death",best.node.global_position); best.node.set_meta("corpse",true); corpses.append(best.node); kills+=1
			persist()

func spawn_blood(origin:Vector3, direction:Vector3):
	# Tiny capped mesh droplets; intentionally avoids expensive GPUParticles on mobile.
	for i in 24:
		var drop=MeshInstance3D.new()
		var sm=SphereMesh.new(); sm.radial_segments=5; sm.rings=3; sm.radius=.035; sm.height=.07
		drop.mesh=sm; drop.material_override=mat("blood",Color("6d1018"),0,.72)
		add_child(drop); drop.global_position=origin
		var v=direction.normalized()*rng.randf_range(1.0,3.2)+Vector3(rng.randf_range(-1.6,1.6),rng.randf_range(.4,3.4),rng.randf_range(-1.6,1.6))
		blood_fx.append({"node":drop,"vel":v,"life":rng.randf_range(.8,1.45)})
	while blood_fx.size()>180:
		var old=blood_fx.pop_front(); old.node.queue_free()

func _update_blood(dt):
	for i in range(blood_fx.size()-1,-1,-1):
		var b=blood_fx[i]; b.life-=dt; b.vel.y-=9.8*dt; b.node.position+=b.vel*dt; b.node.scale*=1.0-dt*.35
		if b.life<=0 or b.node.position.y<.04:
			if is_instance_valid(b.node): b.node.queue_free()
			blood_fx.remove_at(i)

func toggle_aim():
	if not active:return
	aiming=not aiming;aim_btn.text="نمای سوم‌شخص" if aiming else "نشانه‌گیری"
	chase.update(self,walking.length(),0.)
func _input(e):
	if not active:return
	if e is InputEventKey and e.keycode==KEY_Q and e.pressed and not e.echo:toggle_aim()
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag):return
	var center=pad.get_global_rect().get_center()
	if e is InputEventScreenTouch and e.pressed and move_id==-1 and e.position.distance_to(center)<=80.:move_id=e.index
	if e.index!=move_id:return
	if e is InputEventScreenTouch and not e.pressed:move_id=-1;stick=Vector2.ZERO
	else:
		var v=((e.position-center)/58.).limit_length(1.);stick=v.normalized()*maxf(0.,(v.length()-.09)/.91)
	pad.set_axis(stick);get_viewport().set_input_as_handled()
func _unhandled_input(e):
	if not active: return
	if e is InputEventScreenTouch:
		if e.pressed:
			if look_id==-1: look_id=e.index
		else:
			if move_id==e.index: move_id=-1; stick=Vector2.ZERO
			if look_id==e.index: look_id=-1
	if e is InputEventScreenDrag:
		if e.index==move_id: stick=((e.position-anchor)/80.).limit_length(1.)
		if e.index==look_id: yaw-=e.relative.x*.004; pitch=clampf(pitch-e.relative.y*.004,-1.2,1.2)

func reload_gun():
	if not active or reloading or ammo>=weapon_capacity[slot]:return
	reloading=true;cd=maxf(cd,1.05);get_tree().create_timer(1.05).timeout.connect(func():ammo=weapon_capacity[slot];reloading=false)

func _begin_death():
	if dead:return
	dead=true; active=false; aiming=false; fire_id=-1; move_id=-1; look_id=-1; stick=Vector2.ZERO; death_time=0.0; death_anchor=player
	controls.hide(); overlay.show()
	for child in overlay.get_children(): overlay.remove_child(child); child.queue_free()
	var shade=ColorRect.new(); overlay.add_child(shade); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); shade.color=Color(0.015,0.005,0.012,0.78)
	death_label=Label.new(); overlay.add_child(death_label); death_label.text="تو مردی"; death_label.add_theme_font_size_override("font_size",104); death_label.add_theme_color_override("font_color",Color("a40012")); death_label.add_theme_color_override("font_shadow_color",Color("100000")); death_label.add_theme_constant_override("shadow_offset_x",5); death_label.add_theme_constant_override("shadow_offset_y",8); death_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER); death_label.position.y=-100; death_label.pivot_offset=Vector2(220,60); death_label.add_theme_font_override("font",load("res://assets/fa/DejaVuSans.ttf"))
	death_drips.clear(); death_drip_clock=0.0
	var button=Button.new(); overlay.add_child(button); button.text="تلاش دوباره"; button.add_theme_font_size_override("font_size",28); button.set_anchors_and_offsets_preset(Control.PRESET_CENTER); button.position=Vector2(-110,95); button.pressed.connect(func(): start_wave(); overlay.hide(); controls.show(); active=true)
	body_death_pose()
	death_sound=AudioStreamPlayer.new(); death_sound.stream=load("res://audio/chewing.wav") if ResourceLoader.exists("res://audio/chewing.wav") else load("res://audio/ambient_wind_rumble.wav"); death_sound.volume_db=-7; add_child(death_sound); death_sound.play()
	# Player controls stay disabled; the dedicated death updater moves nearby enemies.
	active=false
	for e in enemies:
		if not e.dead: e.attack=0.; e.rest=0.

func body_death_pose():
	chase.body.visible=true
	chase.body.rotation.x=0.; chase.body.rotation.z=0.0
	chase.body.position=player-Vector3.UP*1.65
	chase.body.rotation.y=yaw+PI
	for joint in chase.legs: joint.rotation.x=0.0
	spawn_blood(player+Vector3.UP*.8,Vector3.UP)

func _update_death(dt:float):
	dt=minf(dt,.06); death_time+=dt; clock+=dt
	# Dramatic pullback from first-person view to the fallen avatar.
	var wanted=death_anchor+Vector3(0,2.1,5.8)
	cam.position=cam.position.lerp(wanted,1.-exp(-dt*1.4)); cam.look_at(death_anchor+Vector3.UP*.55,Vector3.UP); cam.fov=lerpf(cam.fov,76.,1.-exp(-dt*1.2))
	chase.body.rotation.z=lerpf(chase.body.rotation.z,.24,dt*1.4)
	chase.body.rotation.x=lerpf(chase.body.rotation.x,1.15,dt*1.2)
	chase.body.position.y=lerpf(chase.body.position.y,death_anchor.y-1.25,dt*1.1)
	_update_blood(dt)
	# Blood drips descend from the lettering as the title pulses.
	if is_instance_valid(death_label):
		death_drip_clock-=dt
		if death_drip_clock<=0.0:
			death_drip_clock=.16
			var drip=ColorRect.new(); overlay.add_child(drip); drip.color=Color("8e0010"); drip.size=Vector2(rng.randf_range(3,7),rng.randf_range(9,21)); drip.position=death_label.position+Vector2(rng.randf_range(85,350),rng.randf_range(-5,32)); drip.z_index=3; death_drips.append({"node":drip,"life":rng.randf_range(.8,1.5)})
		for i in range(death_drips.size()-1,-1,-1):
			var drop=death_drips[i]; drop.life-=dt; drop.node.position.y+=dt*72.; drop.node.modulate.a=clampf(drop.life/.35,0,1)
			if drop.life<=0: drop.node.queue_free(); death_drips.remove_at(i)
		var pulse=1.+.035*sin(death_time*3.2); death_label.scale=Vector2.ONE*pulse; death_label.modulate=Color(1.,.55+.22*sin(death_time*4.),.55+.2*sin(death_time*4.),1.)
	if death_time>1.0 and death_time<1.08:
		for e in enemies:
			if not e.dead:e.goal=death_anchor
	# Do not run combat or damage after death; enemies advance toward the corpse with biting motions.
	var feeders=[]
	for e in enemies:
		if not e.dead: feeders.append(e)
	feeders.sort_custom(func(a,b): return a.node.position.distance_squared_to(death_anchor)<b.node.position.distance_squared_to(death_anchor))
	for idx in feeders.size():
		var e=feeders[idx]
		if idx>=20: continue
		var delta=death_anchor-e.node.position; delta.y=0
		if delta.length()>.72:
			e.node.position=district.slide(e.node.position,delta.normalized()*dt*e.move_speed*.72)
			e.node.rotation.y=face_forward(delta)
		else:
			e.attack+=dt*2.; e.body.rotation.x=.24+.2*sin(death_time*8.+e.phase)
			if e.attack>1.4:e.attack=0.; play_sound("bite_snap",e.node.global_position)
		e.node.position.y=district.elevation(e.node.position)
	_update_blood(dt)

func _process(dt):
	if dead:
		_update_death(dt)
		return
	if not active: return
	dt=minf(.06,dt)
	clock+=dt
	alley_timer-=dt
	if alley_timer<=0:
		alley_timer=rng.randf_range(18,39)
		var angle=rng.randf_range(-.65,.65) if rng.randf()<.55 else rng.randf_range(-PI,PI)
		play_sound("alley_"+str(rng.randi_range(0,1)),player+Vector3.BACK.rotated(Vector3.UP,yaw+angle)*rng.randf_range(8,19))
	ambient_clock+=dt; moan_clock-=dt
	if moan_clock<=0.0:
		moan_clock=rng.randf_range(7.0,13.0)
		var bearing=Vector3.BACK.rotated(Vector3.UP,yaw+rng.randf_range(-PI,PI))
		play_sound("distant_moan_"+str(rng.randi_range(1,3)),player+bearing*rng.randf_range(12.0,32.0))
	cd-=dt
	delay-=dt
	pain-=dt
	if Input.is_key_pressed(KEY_R):reload_gun()
	var axis=stick+Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	yaw+=(int(Input.is_key_pressed(KEY_LEFT))-int(Input.is_key_pressed(KEY_RIGHT)))*dt*2.2
	pitch=clampf(pitch+(int(Input.is_key_pressed(KEY_UP))-int(Input.is_key_pressed(KEY_DOWN)))*dt*1.5,-1.2,1.2)
	axis=axis.limit_length(1.)
	walking=walking.lerp(axis,1.-exp(-dt*(18. if axis==Vector2.ZERO else 12.)))
	if walking.length_squared()<.00001:walking=Vector2.ZERO
	var before_step=player
	voice_delay-=dt
	player=district.slide(player,Vector3(walking.x,0,walking.y).rotated(Vector3.UP,yaw)*dt*(.28 if holder!=null else 4.0))
	player.y=district.elevation(player)+1.65
	chase.update(self,clampf(Vector2(player.x-before_step.x,player.z-before_step.z).length()/maxf(.0001,dt*4.),0.,1.),dt)
	var hiding=district.sheltered(player) and noise_until<clock and holder==null
	if not hiding:last_seen=player
	# The chase rig places the weapon at the glove or the close-camera anchor.
	muzzle.light_energy=maxf(0,muzzle.light_energy-dt*23)
	if muzzle.light_energy<=0: gun.get_meta("flash").visible=false
	if delay<=0 and remaining>0 and enemies.size()<crowd_limit: spawn(); delay=spawn_gap
	if cd<=0 and (fire_id!=-1 or Input.is_key_pressed(KEY_SPACE)): shoot()
	var target=last_seen if hiding else player
	target.y=district.elevation(target)
	for e in enemies:
		var n=e.node
		var far_ai=n.position.distance_squared_to(player)>34.*34.
		if far_ai and Engine.get_process_frames()%3!=0: continue
		if not e.dead and n.position.distance_to(player)>48: e.route=minf(e.route,.55)
		if e.dead:
			e.death+=dt
			e.body.rotation.x=lerpf(e.body.rotation.x,1.48,minf(dt*3.4,1.0))
			e.body.position.y=lerpf(e.body.position.y,-.52,minf(dt*3.0,1.0))
			if e.death>12.0: n.queue_free(); enemies.erase(e); corpses.erase(n)
			continue
		var d=target-n.position
		if e.get("at_gate",false) and not district.get("gate_open"):continue
		e.route-=dt
		if e.route<=0:
			e.goal=district.waypoint(n.position,target); e.route=.45+rng.randf()*.24
		var travel=(e.goal-n.position).normalized()
		var spacing=Vector3.ZERO
		for other in enemies:
			if other.node==n or other.dead:continue
			var diff=n.position-other.node.position;var sq=diff.length_squared()
			if sq>.0001 and sq<.45:spacing+=diff.normalized()*(1.-sqrt(sq)/.68)
		travel=(travel+1.65*spacing).limit_length(1.)
		var start_pos=n.position
		if travel.length_squared()>.01:
			# +Z is the authored face axis for both infected.gd builders.
			n.rotation.y=lerp_angle(n.rotation.y,face_forward(travel),minf(1.,dt*9.))
		e.stun-=dt; e.rest-=dt; e.voice-=dt
		var near=d.length(); var clear=not hiding and near<1.25 and district.clear(player,n.position)
		if near<9 and e.voice<=0 and voice_delay<=0 and e.attack==0:
			play_sound("ragged_inhale" if near<4 else "throat_call",n.position+Vector3.UP*1.5); e.voice=rng.randf_range(3.5,7.); voice_delay=1.35
		if e.attack==0 and clear and e.rest<=0 and holder==null and e.stun<=0: e.attack=.001; e.bit=false
		var reach=0.; var bite=0.
		if e.attack>0:
			e.attack+=dt
			if not clear or (holder!=null and holder!=n): e.attack=0.; e.rest=.65
			else:
				n.rotation.y=lerp_angle(n.rotation.y,face_forward(d),minf(dt*14,1))
				if near>.46: n.position=district.slide(n.position,d.normalized()*minf(near-.46,2.1*dt))
				reach=smoothstep(0,.36,e.attack)*(1.-smoothstep(1.04,1.4,e.attack)); bite=smoothstep(.45,.75,e.attack)*(1.-smoothstep(.83,1.1,e.attack))
				if e.attack>=.4 and e.attack<1.05 and near<.69: holder=n
				if holder==n and e.attack>=.74 and not e.bit:
					e.bit=true; hp-=20 if e.boss else 9; pain=.8; teeth.mark(); spawn_blood(player-cam.global_basis.z*.32+cam.global_basis.x*.48-cam.global_basis.y*.20,-cam.global_basis.z); play_sound("bite_snap",player)
				if e.attack>=1.05 and holder==n: holder=null
				if e.attack>=1.4: e.attack=0.; e.rest=1.2
		elif near>.62 and e.stun<=0:
			var hitch=1.-e.limp*maxf(0.,sin(e.phase+(PI if e.weak==0 else 0.)))
			n.position=district.slide(n.position,travel*dt*e.move_speed*hitch)
		n.position.y=district.elevation(n.position)
		var dist=start_pos.distance_to(n.position); var weight=clampf(dist/maxf(dt,.0001),0,1)*(1.-reach)
		e.phase+=dist*5.3*e.stride
		var gait=float(e.get("gait",1.0)); var a=sin(e.phase)*weight; var wobble=sin(e.phase*.43+e.get("hip",0.0))*e.roll*weight
		# Uneven stride timing, planted knee bends and counter-swinging shoulders sell weight.
		for i in 2:
			var phase=(a if i==0 else -a*gait)+sin(e.phase*.5+i*1.7)*.08*weight
			var drag=1.-e.limp if i==e.weak else 1.
			# Solve the hip and knee together: a low, long stance followed by a short lifted recovery.
			var cycle=fposmod(e.phase/TAU+.5*i,1.); var swing=clampf((cycle-.60)/.40,0,1)
			var foot_z=(lerpf(.21,-.21,cycle/.60) if cycle<.60 else lerpf(-.21,.21,smoothstep(0,1,swing)))*weight*drag
			var drop=.788-.108*sin(PI*swing)*weight*drag+.010*cos(e.phase*2.)*weight
			var knee_angle=acos(clampf((foot_z*foot_z+drop*drop-.422*.422-.417*.417)/(2.*.422*.417),-1,1))
			e.legs[i].rotation.x=-atan2(foot_z,drop)-atan2(.417*sin(knee_angle),.422+.417*cos(knee_angle))
			e.knees[i].rotation.x=knee_angle
			e.arms[i].rotation.x=lerpf(-.24-phase*.39,-1.64,reach)
			e.arms[i].rotation.z=(1 if i==1 else -1)*(.09+.24*reach-.31*bite)
			e.elbows[i].rotation.x=lerpf(-.27-.3*maxf(-phase,0.),-.36-.56*bite,reach)
			e.hands[i].rotation.x=.25*reach
		e.head.rotation.z=-wobble*.72+.16*bite; e.head.rotation.x=.09+.045*cos(e.phase*.91)*weight+.29*bite
		e.body.position=Vector3(.026*a,-.008-.019*absf(a)-.032*bite,.16*bite)
		e.body.rotation.x=.045+.045*weight-.12*bite
		e.body.rotation.z=.035*a+wobble+.24*maxf(0,e.stun)
	rain.position=Vector3(player.x,0,player.z)
	for l in lamps: l.visible=l.position.distance_squared_to(player)<520
	_update_blood(dt)
	gun.rotation.x=sin(clock*1.9)*.003+hit_flash
	hit_flash=lerpf(hit_flash,0.0,dt*8.0)
	var state="منطقهٔ %d    جان: %d    %s\nفشنگ: %d    اعتبار: %d    آلوده‌ها: %d" % [stage,maxi(hp,0),names[slot],ammo,coins,remaining+enemies.size()-corpses.size()]
	if hiding:state+="    |    مخفی"
	if state!=hud_state: hud_state=state; hud.text=fa(state)
	hud.modulate=Color("ff6e68") if pain>.5 else Color("d1e3e9")
	if hp<=0: _begin_death()
	elif remaining==0 and enemies.is_empty(): stage+=1; coins+=25; start_wave(); persist(); menu()
