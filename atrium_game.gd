extends "res://city.gd"
var breach_clock=0.
var gate_lift=0.
var hint=Label.new()
func _ready():
	district=preload("res://atrium.gd").new();anatomy=preload("res://inkcast.gd").new();crowd_limit=18;spawn_gap=.65;super();rain.hide();controls.add_child(hint);hint.position=Vector2(26,103);hint.add_theme_font_size_override("font_size",21);hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.fog_density=.015;child.environment.ambient_light_color=Color("d8d6bd");child.environment.ambient_light_energy=.54
func start_wave():
	super();remaining+=10;breach_clock=0.;gate_lift=0.;district.gate_open=false;district.gate.position.y=0.;district.rebuild()
	for i in 12:
		super.spawn();var e=enemies.back();e.at_gate=true;e.node.position=Vector3((i%4-1.5)*1.15,0,-16.5-floori(i/4)*1.43);e.node.rotation.y=.1*sin(i*3.)
func spawn():
	super();var e=enemies.back()
	if not district.gate_open and e.node.position.z< -14.4:e.node.position=Vector3(4.6,0,-9.)
func _process(dt):
	if active:
		breach_clock+=dt
		if player.z< -9. or breach_clock>42. or gate_lift>0.:
			if gate_lift==0.:play_sound("mutant_growl",district.gate.position)
			gate_lift=minf(3.6,gate_lift+dt*1.4);district.gate.position.y=gate_lift
			if not district.gate_open and gate_lift>2.1:district.gate_open=true;district.rebuild()
		hint.text="محوطهٔ اتوبوس‌ها" if player.z< -15. else ("کرکره بالا می‌رود!" if gate_lift>0. and gate_lift<3.6 else ("بالکن بازار" if district.elevation(player)>3.3 else ("پشت پیشخوان پناه بگیر؛ شلیک مخفیگاهت را لو می‌دهد" if player.z>8 and absf(player.x)>3 else "بازار باران   •   پله‌ها در دو سوی آب‌نما")))
	super(dt)
