extends RefCounted

var anchor:Vector3
var eye:Vector3
var end:Vector3
var initial_focus:Vector3
var elapsed:=0.
var frame:VBoxContainer
var title:Label
var retry:Button
var pool:MeshInstance3D
var fill:OmniLight3D
var diners:Array=[]
var drip_time:=0.
var chewing:AudioStreamPlayer3D
var scream:AudioStreamPlayer
var drip_columns:Array=[]
var glyph_view:SubViewport
var glyph_label:Label
var glyph_dirty:=true
var glyph_baking:=false
var drip_nodes:Array=[]

func begin(g):
	elapsed=0.; drip_time=0.; anchor=g.player-Vector3.UP*1.65
	eye=g.cam.position; initial_focus=eye-g.cam.basis.z*1.8
	var focus=anchor+Vector3.UP*.65
	end=focus+Vector3.UP*.8
	for angle in [0.,.7,-.7,1.57,-1.57,PI]:
		var ray=Vector3(0,2.2,5.0).rotated(Vector3.UP,g.yaw+angle)
		var candidate=focus
		for j in range(1,25):
			var p=focus+ray*j/24.
			if not g.district.street(p) or p.y<g.district.elevation(p)+.18 or p.y>g.district.ceiling(p)-.2:break
			candidate=p
		if candidate.distance_squared_to(focus)>end.distance_squared_to(focus):end=candidate
		if candidate.distance_to(focus)>5.:break
	g.chase.body.visible=true; g.chase.body.position=anchor; g.chase.body.rotation=Vector3(0,g.yaw+PI,0)
	var power_cut=g.get("blackout")==true
	g.gun.hide(); g.torch.visible=power_cut; g.cam.make_current()
	for joint in g.chase.legs:joint.rotation.x=0.
	pool=MeshInstance3D.new(); var disk=CylinderMesh.new(); disk.top_radius=.85; disk.bottom_radius=.85; disk.height=.009; pool.mesh=disk; pool.material_override=g.mat('death_pool',Color('671019'),0,.65); g.add_child(pool); pool.position=anchor+Vector3.UP*.026
	if not power_cut:
		fill=OmniLight3D.new(); g.add_child(fill); fill.position=anchor+Vector3.UP*2.3; fill.omni_range=6.; fill.light_color=Color('e6c6b7'); fill.light_energy=1.2
	g.spawn_blood(anchor+Vector3.UP*.8,Vector3.UP)
	diners.clear()
	for e in g.enemies:
		if not e.dead:diners.append(e)
	diners.sort_custom(func(a,b):return a.node.position.distance_squared_to(anchor)<b.node.position.distance_squared_to(anchor))
	diners=diners.slice(0,5)
	chewing=AudioStreamPlayer3D.new(); chewing.stream=preload('res://audio/chewing.wav'); g.add_child(chewing); chewing.position=anchor; chewing.unit_size=6.; chewing.max_distance=20.; chewing.volume_db=-1.
	scream=AudioStreamPlayer.new(); scream.stream=preload('res://audio/death_scream_synthetic.res'); scream.volume_db=3.; g.add_child(scream); scream.play()
	g.controls.hide(); g.overlay.show(); g.overlay.color=Color.TRANSPARENT
	for child in g.overlay.get_children():g.overlay.remove_child(child); child.queue_free()
	var center=CenterContainer.new(); g.overlay.add_child(center); center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); center.offset_top=12
	frame=VBoxContainer.new(); center.add_child(frame); frame.add_theme_constant_override('separation',16); frame.modulate.a=0
	title=Label.new(); frame.add_child(title); title.text='تو مردی'; title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override('font_size',148); title.add_theme_font_override('font',preload('res://assets/fa/DejaVuSans.ttf')); title.size_flags_horizontal=Control.SIZE_EXPAND_FILL; title.autowrap_mode=TextServer.AUTOWRAP_OFF; title.add_theme_constant_override('outline_size',7); title.add_theme_color_override('font_color',Color('ea4148')); title.add_theme_constant_override('outline_size',5)
	title.resized.connect(_on_title_resized)
	retry=Button.new(); frame.add_child(retry); retry.text='تلاش مجدد'; retry.custom_minimum_size=Vector2(180,54); retry.size_flags_horizontal=Control.SIZE_SHRINK_CENTER; retry.disabled=true; retry.pressed.connect(func():g.start_wave(); g.overlay.hide(); g.controls.show(); g.active=true)

func _on_title_resized():
	if not is_instance_valid(title): return
	var font=title.get_theme_font('font')
	var base=font.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,100).x
	if base>0: title.add_theme_font_size_override('font_size',clampi(int(148.*title.size.x/base),34,420))
	glyph_dirty=true
	if not glyph_baking: _capture_glyph_edges.call_deferred()

func _capture_glyph_edges():
	if glyph_baking or not is_instance_valid(title): return
	glyph_baking=true
	await title.get_tree().process_frame
	await title.get_tree().process_frame
	if not is_instance_valid(title) or title.size.x<1 or title.size.y<1:
		glyph_baking=false; return
	if is_instance_valid(glyph_view): glyph_view.queue_free()
	glyph_view=SubViewport.new(); glyph_view.size=Vector2i(maxi(1,ceili(title.size.x)),maxi(1,ceili(title.size.y))); glyph_view.transparent_bg=true; glyph_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	var root=Control.new(); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); glyph_view.add_child(root)
	glyph_label=Label.new(); root.add_child(glyph_label); glyph_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); glyph_label.text=title.text; glyph_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; glyph_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; glyph_label.add_theme_font_override('font',title.get_theme_font('font')); glyph_label.add_theme_font_size_override('font_size',title.get_theme_font_size('font_size')); glyph_label.add_theme_color_override('font_color',Color.WHITE); glyph_label.add_theme_constant_override('outline_size',0); glyph_label.add_theme_constant_override('shadow_size',0)
	title.get_tree().root.add_child(glyph_view)
	await title.get_tree().process_frame
	var image=glyph_view.get_texture().get_image(); drip_columns.clear()
	if image!=null and not image.is_empty():
		var step=maxi(1,int(image.get_width()/180))
		for x in range(0,image.get_width(),step):
			var bottom=-1
			for y in range(image.get_height()-1,-1,-1):
				if image.get_pixel(x,y).a>.18: bottom=y; break
			if bottom>=0: drip_columns.append(Vector2(float(x)/image.get_width(),float(bottom)/image.get_height()))
	glyph_view.queue_free(); glyph_view=null; glyph_baking=false; glyph_dirty=false

func update(g,dt):
	elapsed+=dt
	var fall=smoothstep(0.,1.15,elapsed); g.chase.body.rotation.x=1.51*fall; g.chase.body.position.y=anchor.y+.18*fall
	pool.scale=Vector3(.06+.94*fall,1,.06+.65*fall)
	var t=smoothstep(0.,2.5,elapsed); g.cam.position=eye.lerp(end,t)
	var focus=initial_focus.lerp(anchor+Vector3.UP*.58,t)
	if focus.distance_squared_to(g.cam.position)>.001:g.cam.look_at(focus,Vector3.UP)
	g.cam.fov=lerpf(g.cam.fov,67.,1.-exp(-dt*2.))
	g._update_blood(dt)
	for i in diners.size():
		var e=diners[i]; var n=e.node; var delta=anchor-n.position; delta.y=0
		if delta.length()>.8+i*.09:
			var way=g.district.waypoint(n.position,anchor)-n.position; way.y=0; n.position=g.district.slide(n.position,way.normalized()*minf(dt,.08)*e.move_speed); n.position.y=g.district.elevation(n.position)
		else:
			e.body.rotation.x=lerpf(e.body.rotation.x,.94+.12*sin(elapsed*7.+i),minf(dt*5.,1.)); e.head.rotation.x=.32; e.arms[0].rotation.x=-1.1; e.arms[1].rotation.x=-1.1
			if elapsed>1. and not chewing.playing:chewing.play()
		if delta.length_squared()>.001:n.rotation.y=g.face_forward(delta)
	frame.modulate.a=smoothstep(2.1,2.8,elapsed); retry.disabled=elapsed<2.8
	if elapsed<2.5:return
	if glyph_dirty and not glyph_baking: _capture_glyph_edges.call_deferred()
	drip_time-=dt
	if drip_time<=0 and not drip_columns.is_empty():
		drip_time=.16; var point:Vector2=drip_columns[g.rng.randi_range(0,drip_columns.size()-1)]; var d=ColorRect.new(); title.add_child(d); d.mouse_filter=Control.MOUSE_FILTER_IGNORE; d.color=Color('a51a27'); d.size=Vector2(4,8); d.position=Vector2(point.x*title.size.x-2.,point.y*title.size.y-1.); drip_nodes.append(d)
		var tw=d.create_tween(); tw.set_parallel(true); tw.tween_property(d,'position:y',minf(title.size.y+12,d.position.y+g.rng.randf_range(24.,64.)),.65); tw.tween_property(d,'modulate:a',0.,.65); tw.chain().tween_callback(func(): drip_nodes.erase(d); d.queue_free())

func reset(g):
	for d in drip_nodes: if is_instance_valid(d): d.queue_free()
	drip_nodes.clear(); drip_columns.clear(); glyph_dirty=true
	for n in [pool,fill,chewing,scream]:
		if is_instance_valid(n):n.queue_free()
	diners.clear(); g.torch.show(); g.overlay.color=Color(.025,.045,.065,.92)
