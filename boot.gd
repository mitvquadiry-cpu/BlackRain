extends Control
const CITY="res://city.tscn"
var status=Label.new()
var enter=Button.new()
var city:Node
var layer=CanvasLayer.new()
var audio=AudioStreamPlayer.new()
func _ready():
	add_child(layer); layer.layer=99
	var art=TextureRect.new(); layer.add_child(art); art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); art.texture=preload("res://assets/nightwatch.png"); art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var panel=VBoxContainer.new(); art.add_child(panel); panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); panel.anchor_top=.72; panel.anchor_bottom=.72; panel.offset_left=-210; panel.offset_right=210; panel.add_theme_constant_override("separation",10)
	panel.add_child(status); status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; status.add_theme_font_size_override("font_size",20); status.text="01   /   RECEIVING SIGNAL"
	panel.add_child(enter); enter.text="ENTER DISTRICT  09"; enter.custom_minimum_size.y=56; enter.hide(); enter.pressed.connect(_enter)
	add_child(audio); audio.stream=preload("res://audio/night_signal.wav"); audio.volume_db=-5; audio.finished.connect(audio.play); audio.play()
	await get_tree().process_frame
	if ResourceLoader.load_threaded_request(CITY)!=OK: status.text="CITY LOAD FAILED"; return
	while true:
		await get_tree().process_frame
		var state=ResourceLoader.load_threaded_get_status(CITY)
		if state==ResourceLoader.THREAD_LOAD_LOADED: break
		if state!=ResourceLoader.THREAD_LOAD_IN_PROGRESS: status.text="CITY LOAD FAILED"; return
	status.text="02   /   OPENING CHECKPOINT"; await get_tree().create_timer(.4).timeout
	city=ResourceLoader.load_threaded_get(CITY).instantiate(); get_tree().root.add_child(city); city.process_mode=Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(.7).timeout
	status.text="03   /   CHECKPOINT READY"; enter.show(); enter.grab_focus()
func _enter():
	if not is_instance_valid(city): return
	city.process_mode=Node.PROCESS_MODE_INHERIT; get_tree().current_scene=city; queue_free()
