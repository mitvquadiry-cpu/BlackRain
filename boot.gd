extends Control
const CITY="res://city.tscn"
var bar=ProgressBar.new()
var enter=Button.new()
var city:Node
var target:=0.0
var loading:=true
func _ready():
	var layer=CanvasLayer.new(); add_child(layer); layer.layer=99
	var art=TextureRect.new(); layer.add_child(art); art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); art.texture=preload("res://assets/ward_title.png"); art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var panel=VBoxContainer.new(); art.add_child(panel); panel.anchor_left=.24; panel.anchor_right=.76; panel.anchor_top=.71; panel.anchor_bottom=.71; panel.add_theme_constant_override("separation",16)
	panel.add_child(bar); bar.show_percentage=false; bar.custom_minimum_size.y=8
	for key in ["background","fill"]:
		var style=StyleBoxFlat.new(); style.bg_color=Color("453337" if key=="background" else "c64337"); bar.add_theme_stylebox_override(key,style)
	panel.add_child(enter); enter.text="ورود به شهر"; enter.custom_minimum_size.y=54; enter.hide(); enter.pressed.connect(_enter)
	var audio=AudioStreamPlayer.new(); add_child(audio); audio.stream=preload("res://audio/night_signal.wav"); audio.volume_db=-5; audio.finished.connect(audio.play); audio.play()
	target=8
	if ResourceLoader.load_threaded_request(CITY)!=OK: failed(); return
	while true:
		await get_tree().process_frame
		var progress=[]; var state=ResourceLoader.load_threaded_get_status(CITY,progress)
		if state==ResourceLoader.THREAD_LOAD_LOADED: break
		if state!=ResourceLoader.THREAD_LOAD_IN_PROGRESS: failed(); return
		if not progress.is_empty(): target=maxf(target,8+72*float(progress[0]))
	target=84
	while bar.value<83: await get_tree().process_frame
	city=ResourceLoader.load_threaded_get(CITY).instantiate(); city.process_mode=Node.PROCESS_MODE_DISABLED; get_tree().root.add_child(city)
	target=100
	while bar.value<100: await get_tree().process_frame
	enter.show(); enter.grab_focus(); loading=false
func failed():
	loading=false; enter.text="خطا در بارگذاری شهر"; enter.disabled=true; enter.show()
func _process(dt):
	if loading: bar.value=move_toward(bar.value,target,dt*80)
func _enter():
	if not is_instance_valid(city): return
	city.process_mode=Node.PROCESS_MODE_INHERIT; get_tree().current_scene=city; queue_free()
