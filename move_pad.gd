extends Control
var axis=Vector2.ZERO
func set_axis(v):
	if axis!=v:axis=v;queue_redraw()
func _draw():
	var c=size*.5
	draw_circle(c,72,Color(.035,.06,.08,.62))
	draw_arc(c,70,0,TAU,56,Color(.78,.88,.9,.65),3,true)
	for i in 4:
		var d=Vector2.UP.rotated(i*PI*.5);draw_line(c+d*54,c+d*63,Color(.9,.94,.95,.76),3,true)
	draw_circle(c+axis*48,23,Color(.65,.76,.78,.86));draw_arc(c+axis*48,22,0,TAU,28,Color(.9,.96,1,.9),2,true)
