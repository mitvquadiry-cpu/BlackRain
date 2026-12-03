extends "res://city.gd"
var blackout=false
var night_env=Environment.new()
var dark_lights={}
var glowing=[]
var old_far=4000.
var direct_city=false
var hint_tick=0.
var breach_clock=0.
var gate_lift=0.
var hint=Label.new()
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
	district=preload("res://atrium.gd").new();anatomy=preload("res://inkcast.gd").new();crowd_limit=18;spawn_gap=.65;super();rain.hide();controls.add_child(hint);hint.position=Vector2(26,103);hint.add_theme_font_size_override("font_size",21);hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var saved=ConfigFile.new()
	if saved.load("user://avenue.cfg")==OK:job=clampi(int(saved.get_value("route","next",0)),0,TARGETS.size())
	add_child(marker);marker.text="◆";marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;marker.modulate=Color("ffce68");marker.pixel_size=.009;locate()
	for child in get_children():
		if child is WorldEnvironment:
			var sky_mat=ShaderMaterial.new();sky_mat.shader=preload("res://mall_sky.gdshader");var night=Sky.new();night.sky_material=sky_mat;child.environment.sky=night;child.environment.background_mode=Environment.BG_SKY
			child.environment.fog_density=.013;child.environment.ambient_light_color=Color("b9c9d4");child.environment.ambient_light_energy=.49;child.environment.fog_sky_affect=.06
	night_env.background_mode=Environment.BG_COLOR;night_env.background_color=Color.BLACK
	night_env.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED;night_env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	night_env.fog_enabled=true;night_env.fog_density=.028;night_env.fog_light_color=Color.BLACK;night_env.fog_light_energy=0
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
	super();remaining+=10;breach_clock=0.;gate_lift=0.;district.gate_open=false;district.gate.position.y=0.;district.rebuild()
	if direct_city:
		player=Vector3(0,1.65,-74.)
		if get_tree().get_meta("wood_start",false):
			player=Vector3(79.,0,-282.);district.valley.stream(player)
			while not district.street(player):player.x+=.55
			player.y=district.elevation(player)+1.65
		last_seen=player;gate_lift=3.6;district.gate_open=true;district.gate.position.y=3.6;district.rebuild();district.valley.stream(player);chase.update(self,0,0)
		remaining+=60
		for i in 10:spawn()
		return
	for i in 12:
		super.spawn();var e=enemies.back();e.at_gate=true;e.node.position=Vector3((i%4-1.5)*1.15,0,-16.5-floori(i/4)*1.43);e.node.rotation.y=.1*sin(i*3.)
func spawn():
	super();var e=enemies.back()
	if district.valley.forest.wild(player) and absf(player.x)>29.:
		# Place reinforcements at a nearby treeline rather than in sight on the road.
		var wood=district.valley.forest
		for attempt in 16:
			var seed_pos=player+Vector3.FORWARD.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(15.,26.);var list=wood.trunks.get(wood.cell_at(seed_pos),[])
			if list.is_empty():continue
			var q=list[0]+Vector3(.9,0,.6);q.y=district.elevation(q)
			if district.street(q):e.node.position=q;break
	if not district.gate_open and not district.valley.forest.wild(e.node.position) and e.node.position.z< -14.4:e.node.position=Vector3(4.6,0,-9.)
func _process(dt):
	if active:
		set_outside(player.z < -15. or player.z>22. or district.valley.forest.wild(player))
		if player.z< -32. or district.valley.forest.wild(player):district.valley.stream(player)
		if district.valley.forest.wild(player):
			crowd_limit=26;spawn_gap=.34;remaining=maxi(remaining,32)
			for e in enemies.duplicate():
				if not e.dead and e.node.position.distance_to(player)>52.:enemies.erase(e);e.node.queue_free()
		else:crowd_limit=18;spawn_gap=.65
		breach_clock+=dt
		if player.z< -9. or breach_clock>42. or gate_lift>0.:
			if gate_lift==0.:play_sound("mutant_growl",district.gate.position)
			gate_lift=minf(3.6,gate_lift+dt*1.4);district.gate.position.y=gate_lift
			if not district.gate_open and gate_lift>2.1:district.gate_open=true;district.rebuild()
		hint_tick-=dt
		if hint_tick<=0.:
			hint_tick=.10
			update_region_hint()
	super(dt)
func update_region_hint():
		hint.text=("خیابان باران" if player.z< -29. else "محوطهٔ اتوبوس‌ها") if player.z< -15. else ("کرکره بالا می‌رود!" if gate_lift>0. and gate_lift<3.6 else ("بالکن بازار" if district.elevation(player)>3.3 else ("پشت پیشخوان پناه بگیر؛ شلیک مخفیگاهت را لو می‌دهد" if player.z>8 and absf(player.x)>3 else "بازار باران   •   پله‌ها در دو سوی آب‌نما")))
		if player.z>22.:hint.text="حیاط پشتی   •   خروج اضطراری بازار"
		elif player.z>14.6 and absf(player.x)>3.:hint.text="اتاق نگهبانی" if player.x>0 else "بایگانی بازار"
		if district.valley.forest.wild(player) and (absf(player.x)>26. or player.z>=36.):
			hint.text="رودباران   •   "+("گذرگاه رود" if player.y<1.13 else ("خط‌الرأس جنگل" if player.y>11. else "جنگل آزاد"))+"\nبازگشت به جاده: "+fa("%d متر" % roundi(absf(player.x)))
		elif player.z<= -63.:
			var section=district.valley.zone(district.valley.index(player.z));hint.text="رودباران   •   "+(["خیابان سینما","محلهٔ مهمانخانه","بازار ساحل","پل رودخانه","جادهٔ کاج‌ها","گردنهٔ مه","جنگل شمالی"][section])+"\nجاده را دنبال کن؛ آلوده‌ها از راه می‌رسند"
		else:hint.text+="\n"+mission()
