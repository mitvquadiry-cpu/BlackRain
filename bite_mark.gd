extends Node2D
var fade:Tween
func mark():
	if fade: fade.kill()
	position=get_viewport_rect().size*Vector2(.51,.61); rotation=randf_range(-.39,.39); modulate.a=1; show(); fade=create_tween(); fade.tween_interval(.36); fade.tween_property(self,"modulate:a",0.,.72); fade.tween_callback(hide)
func _draw():
	for side in [-1,1]:
		for j in 8:
			var a=.23+j*(PI-.46)/7.; var p=Vector2(48*cos(a),side*28*sin(a)); var axis=Vector2(cos(a),side*sin(a)).normalized(); var edge=axis.orthogonal()*3.6
			draw_colored_polygon(PackedVector2Array([p+edge,p+axis*5,p-edge,p-axis*(12 if j in [1,6] else 6)]),Color("c22531")); draw_circle(p,1.8,Color("ff5d58"))
