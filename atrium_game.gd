extends "res://city.gd"
var blackout=false
var night_env=Environment.new()
var dark_lights={}
var glowing=[]
var old_far=4000.
var direct_city=false
var breach_clock=0.
var gate_lift=0.
const TARGETS=[Vector3(7,0,-24),Vector3(-15,0,-39),Vector3(15,0,-54)]
const JOBS=["کیف امداد را از اتوبوس سمت راست بردار","کیف امداد را به درمانگاه خیابان ببر","در مرکز بی‌سیم درخواست نجات بفرست"]
var job=0
var marker=Label3D.new()
func locate():
	marker.visible=job<TARGETS.size()
	if marker.visible:marker.position=TARGETS[job]+Vector3.UP*1.35
func mission():
	if job>=TARGETS.size():return "پیام نجات ارسال شد؛ مأموریت خیابان کامل است"
	var d=Vector2(player.x,player.z).distance_to(Vector2(TARGETS[job].x,TARGETS[job].z))
	if d<.95:
		job+=1;coins+=15;persist();var save=ConfigFile.new();save.set_value("route","next",job);save.save("user://avenue.cfg");locate();return "هدف انجام شد   +۱۵ اعتبار"
	return fa("مأموریت %d: %s   •   %d متر" % [job+1,JOBS[job],ceili(d)])
func _ready():
	direct_city=get_tree().get_meta("valley_start",false)
	district=preload("res://atrium.gd").new();anatomy=preload("res://inkcast.gd").new();crowd_limit=30;spawn_gap=.34;super();rain.hide()
	var saved=ConfigFile.new()
	if saved.load("user://avenue.cfg")==OK:job=clampi(int(saved.get_value("route","next",0)),0,TARGETS.size())
	add_child(marker);marker.text="◆";marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;marker.modulate=Color("ffce68");marker.pixel_size=.009;locate()
	for child in get_children():
		if child is WorldEnvironment:
			var sky_mat=ShaderMaterial.new();sky_mat.shader=preload("res://mall_sky.gdshader");var night=Sky.new();night.sky_material=sky_mat;child.environment.sky=night;child.environment.background_mode=Environment.BG_SKY
			child.environment.fog_density=.013;child.environment.ambient_light_color=Color("b9c9d4");child.environment.ambient_light_energy=.49;child.environment.fog_sky_affect=.06
	night_env.background_mode=Environment.BG_COLOR;night_env.background_color=Color.BLACK
	night_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;night_env.ambient_light_color=Color('889db4');night_env.ambient_light_energy=.22;night_env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	night_env.fog_enabled=true;night_env.fog_density=.028;night_env.fog_light_color=Color('364651');night_env.fog_light_energy=.24
	old_far=cam.far
	for light in find_children("*","Light3D",true,false):
		if not light is SpotLight3D:dark_lights[light]=light.light_cull_mask
	for m in mats.values():
		if m is StandardMaterial3D and m.emission_enabled:glowing.append(m)
	for label in find_children("*","Label3D",true,false):label.shaded=true
	set_outside(player.z < -15. or player.z>22. or district.valley.forest.wild(player))
func set_outside(outside):
	if blackout==outside:return
	blackout=outside;cam.environment=night_env if outside else null;cam.far=46. if outside else old_far
	for l in dark_lights:l.light_cull_mask=0 if outside else dark_lights[l]
	for m in glowing:m.emission_enabled=not outside
	district.valley.road.set_shader_parameter("street_glow",0. if outside else 1.)
func start_wave():
	super();remaining=300;breach_clock=0.;gate_lift=0.;district.gate_open=false;district.gate.position.y=0.;district.rebuild()
	if direct_city:
		player=Vector3(0,1.65,-74.)
		if get_tree().get_meta("wood_start",false):
			player=Vector3(79.,0,-282.)
			while not district.street(player):player.x+=.55
			player.y=district.elevation(player)+1.65
		last_seen=player;gate_lift=3.6;district.gate_open=true;district.gate.position.y=3.6;district.rebuild();district.valley.stream(player);chase.update(self,0,0)
		spawn() # First silhouette now; stagger the rest via the regular spawn timer.
		return
	for i in 12:
		super.spawn();var e=enemies.back();e.at_gate=true;e.node.position=Vector3((i%4-1.5)*1.15,0,-16.5-floori(i/4)*1.43);e.node.rotation.y=.1*sin(i*3.)
func spawn():
	super();var e=enemies.back()
	if district.valley.forest.wild(player):place_outdoor(e)
	if not district.gate_open and not district.valley.forest.wild(e.node.position) and e.node.position.z< -14.4:e.node.position=Vector3(4.6,0,-9.)
func place_outdoor(e):
	for i in 20:
		var spread=.25 if enemy_spawn_count<=3 else 1.35
		var q=player+Vector3.FORWARD.rotated(Vector3.UP,yaw+rng.randf_range(-spread,spread))*rng.randf_range(7.,16.)
		q.y=district.elevation(q)
		if q.y<-.48 or not district.street(q) or not district.clear(player,q):continue
		e.node.position=q;e.route=0.;e.at_gate=false;return
func _process(dt):
	if direct_city:district.build_rows(2)
	if active and district.valley.forest.wild(player) and Engine.get_process_frames()%12==0:
		for e in enemies:
			if not e.dead and e.node.position.distance_squared_to(player)>52.*52.:
				place_outdoor(e);break
	if active:
		set_outside(player.z < -15. or player.z>22. or district.valley.forest.wild(player))
		if player.z< -32. or district.valley.forest.wild(player):district.valley.stream(player)
		breach_clock+=dt
		if player.z< -9. or breach_clock>42. or gate_lift>0.:
			if gate_lift==0.:play_sound("mutant_growl",district.gate.position)
			gate_lift=minf(3.6,gate_lift+dt*1.4);district.gate.position.y=gate_lift
			if not district.gate_open and gate_lift>2.1:district.gate_open=true;district.rebuild()
		if player.z> -63.:mission()
	super(dt)
