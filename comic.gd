extends Control
# Fixed-camera illustrated chapter. Stage coordinates are independent of device aspect.
const DIR="res://assets/comic/"
const ROOMS=[
	["safe","پناهگاه","تخته را بخوان و آماده شو",0,640,340],
	["kitchen","آشپزخانه","از در روشن بیرون برو",0,1050,380],
	["dorm","خوابگاه","راهرو را پاک کن",2,930,400],
	["exit","راهروی خروج","راهت را از میان آلوده‌ها باز کن",3,660,398],
	["hall","راهروی خدماتی","از کنار در نیمه‌باز عبور کن",0,750,380],
	["plant","موتورخانه","تا بالا رفتن کرکره دوام بیاور",3,963,388],
	["gate","پشت توری","بی‌صدا از کنار فروشنده رد شو",0,570,412],
	["mall","پاساژ متروکه","کنار آب‌نما را پاک کن",3,757,358],
	["bus","کنار اتوبوس","از شکاف بین ماشین‌ها بگذر",0,690,413],
	["road","بزرگراه","مسیر خروج را باز کن",4,638,354]]
var idx=0
var bg=Sprite2D.new()
var frame=Node2D.new()
var pack=[]
var todo=0
var hp=3
var timer=0.0
var reload_time=0.0
var hud=Label.new()
var advance=Button.new()
var back=Button.new()
var fx=AudioStreamPlayer.new()
var alive=true
var complete=false
var textures=[preload("res://assets/comic/apron.png"),preload("res://assets/comic/commuter.png")]
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(frame); frame.add_child(bg); bg.centered=false
	for c in [hud,advance,back]: add_child(c)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE; hud.add_theme_constant_override("outline_size",6); hud.add_theme_font_size_override("font_size",23)
	advance.custom_minimum_size=Vector2(195,58); advance.add_theme_font_size_override("font_size",22); advance.pressed.connect(_next)
	back.text="منوی اصلی"; back.custom_minimum_size=Vector2(125,48); back.pressed.connect(func():get_tree().change_scene_to_file("res://boot.tscn"))
	add_child(fx); resized.connect(_layout); _layout(); _room(0)
func _layout():
	var s=minf(size.x/1280.,size.y/720.); frame.scale=Vector2.ONE*s; frame.position=(size-Vector2(1280,720)*s)/2.
	hud.position=frame.position+Vector2(22,12)*s; back.position=frame.position+Vector2(1280*s-140,12); advance.position=frame.position+Vector2(1280*s-214,720*s-78)
func _room(i):
	for a in pack:a.node.queue_free()
	pack.clear(); idx=i; var r=ROOMS[i]; bg.texture=load(DIR+r[0]+".jpg"); todo=r[3]; timer=.35; _refresh()
func _refresh():
	var r=ROOMS[idx]; hud.text="%s  |  جان: %s\n%s"%[r[1],str(hp),"برای شلیک روی زامبی متحرک بزن" if todo+pack.size()>0 else r[2]]
	advance.visible=not alive or complete or (todo==0 and pack.is_empty()); advance.text="تلاش دوباره" if not alive else ("شروع دوباره" if complete else ("خروج از شهر" if idx==ROOMS.size()-1 else "ادامهٔ مسیر  ◀"))
	if not alive:hud.text="گرفتارت کردند"
	if complete:hud.text="از شهر جان سالم به در بردی"
func _next():
	if not alive or complete: alive=true; complete=false; hp=3; _room(0)
	elif todo+pack.size()>0:return
	elif idx+1<ROOMS.size():_room(idx+1)
	else:complete=true; _refresh()
func _spawn():
	var sp=Sprite2D.new(); var variant=(todo+idx)%2; sp.texture=textures[variant]; sp.offset=Vector2(0,-sp.texture.get_height()/2.0); frame.add_child(sp)
	var side=1 if todo%2 else -1; var origin=Vector2(ROOMS[idx][4]+randf_range(-65,65),ROOMS[idx][5]); pack.append({"node":sp,"t":0.,"side":side,"from":origin,"phase":randf()*TAU}); sp.position=origin; sp.scale=Vector2.ONE*.11; todo-=1
func _process(dt):
	if not alive or complete:return
	reload_time=maxf(0,reload_time-dt); timer-=dt
	if todo>0 and timer<=0:_spawn(); timer=2.3
	for i in range(pack.size()-1,-1,-1):
		var a=pack[i]; var sp:Sprite2D=a.node; a.t+=dt/7.; var t:float=a.t; var gait=sin(t*29+a.phase); var d=t*t
		sp.scale=Vector2.ONE*(.18+1.11*d); sp.position=a.from+Vector2(a.side*215*d+gait*(2+6*t),298*d-absf(gait)*5*t); sp.rotation=.032*gait; sp.z_index=1+int(t*100)
		if t>=1.:
			sp.queue_free(); pack.remove_at(i); hp-=1; _sound(preload("res://audio/bite_snap.wav")); alive=hp>0; _refresh(); if not alive:break
func _sound(stream):fx.stream=stream; fx.play()
func _gui_input(ev):
	if not alive or complete or reload_time>0:return
	if not ((ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed)):return
	reload_time=.2; _sound(preload("res://audio/shot_sidearm.wav")); var at=ev.position; var best=-1; var nearest=-1.
	for i in pack.size():
		var a=pack[i]; var sp:Sprite2D=a.node; var pt=sp.get_global_transform().affine_inverse()*(get_global_transform()*at)
		if sp.get_rect().grow(7).has_point(pt) and a.t>nearest:best=i; nearest=a.t
	if best>=0:pack[best].node.queue_free(); pack.remove_at(best); _refresh()
	accept_event()
