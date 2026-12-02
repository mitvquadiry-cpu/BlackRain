extends Control
func enter(scene,city,forest):
	get_tree().set_meta("wood_start",forest);get_tree().set_meta("valley_start",city or forest);get_tree().change_scene_to_file(scene)
func _ready():
	var art=TextureRect.new(); add_child(art); art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); art.texture=preload("res://assets/ward_title.png"); art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var panel=VBoxContainer.new(); add_child(panel); panel.anchor_left=.08; panel.anchor_right=.39; panel.anchor_top=.37; panel.add_theme_constant_override("separation",9)
	var title=Label.new(); panel.add_child(title); title.text="ممد در شهر زامبی‌ها"; title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_constant_override("outline_size",6); title.add_theme_font_size_override("font_size",32)
	for entry in [["ورود به جنگل آزاد","res://atrium.tscn"],["ورود به شهر رودباران","res://atrium.tscn"],["ورود به پاساژ سه‌بعدی","res://atrium.tscn"],["شوتر شهر قبلی","res://city.tscn"]]:
		var b=Button.new(); panel.add_child(b); b.text=entry[0]; b.custom_minimum_size.y=54; b.add_theme_font_size_override("font_size",22); b.pressed.connect(enter.bind(entry[1],entry[0]=="ورود به شهر رودباران",entry[0]=="ورود به جنگل آزاد"))
	var audio=AudioStreamPlayer.new(); add_child(audio); audio.stream=preload("res://audio/night_signal.wav"); audio.volume_db=-5; audio.finished.connect(audio.play); audio.play()
