extends Control
# Real threaded scene loading: the displayed percentage follows ResourceLoader status.
var request_path="res://city.tscn"
var status=ResourceLoader.THREAD_LOAD_IN_PROGRESS
var scene_res: PackedScene
var bar: ProgressBar
var status_label: Label
var pulse:=0.0
var ready_to_enter:=false
var fading:=false
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new(); bg.color=Color("07090d"); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var vignette=ColorRect.new(); vignette.color=Color(0.12,0.005,0.012,.22); vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(vignette)
	var center=CenterContainer.new(); center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(center)
	var stack=VBoxContainer.new(); stack.alignment=BoxContainer.ALIGNMENT_CENTER; stack.add_theme_constant_override("separation",10); center.add_child(stack)
	var title=Label.new(); title.text="BLACK RAIN"; title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size",78); title.add_theme_color_override("font_color",Color("8d101c")); title.material=ShaderMaterial.new(); title.material.shader=preload("res://boot.gdshader"); stack.add_child(title)
	var sub=Label.new(); sub.text="Q U A R A N T I N E"; sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; sub.add_theme_font_size_override("font_size",22); sub.add_theme_color_override("font_color",Color("bca5a0")); stack.add_child(sub)
	status_label=Label.new(); status_label.text="LOADING  0%"; status_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; status_label.add_theme_font_size_override("font_size",20); status_label.add_theme_color_override("font_color",Color("d2c5c0")); stack.add_child(status_label)
	bar=ProgressBar.new(); bar.custom_minimum_size=Vector2(420,7); bar.max_value=100; bar.show_percentage=false; stack.add_child(bar)
	var ver=Label.new(); ver.text="HORROR UPGRADE  /  MOBILE COMPATIBILITY"; ver.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; ver.add_theme_font_size_override("font_size",14); ver.add_theme_color_override("font_color",Color("76686a")); stack.add_child(ver)
	ResourceLoader.load_threaded_request(request_path,"PackedScene",true)
	await get_tree().process_frame
func _process(dt):
	pulse+=dt
	var progress=[]
	status=ResourceLoader.load_threaded_get_status(request_path,progress)
	var loaded_progress=float(progress[0]) if progress.size()>0 else (1.0 if status==ResourceLoader.THREAD_LOAD_LOADED else 0.0)
	if status==ResourceLoader.THREAD_LOAD_LOADED:
		scene_res=ResourceLoader.load_threaded_get(request_path); ready_to_enter=scene_res!=null
	var shown=clampf(loaded_progress*100.0,0.0,100.0)
	bar.value=shown; status_label.text=("LOADING  %02d%%" % int(shown)) if not ready_to_enter else "ENTERING QUARANTINE"
	if ready_to_enter and not fading:
		fading=true; await get_tree().process_frame; var world=scene_res.instantiate(); get_tree().root.add_child(world); await get_tree().process_frame; var fade=ColorRect.new(); fade.color=Color(0,0,0,1); fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(fade); var tw=create_tween(); tw.tween_property(fade,"modulate:a",0.0,1.0); await tw.finished; queue_free()
