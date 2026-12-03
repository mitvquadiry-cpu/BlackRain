extends Node2D
var fade:Tween
func mark():
 if fade: fade.kill()
 position=Vector2(get_viewport_rect().size.x*.70,get_viewport_rect().size.y*.47); rotation=randf_range(-.3,.3); modulate.a=1; show(); fade=create_tween(); fade.tween_interval(.42); fade.tween_property(self,"modulate:a",0.,1.05); fade.tween_callback(hide)
func _draw():
 for side in [-1,1]:
  for j in 9:
   var a=.23+j*(PI-.46)/8.; var p=Vector2(69*cos(a),side*41*sin(a)); var axis=Vector2(cos(a),side*sin(a)).normalized(); var edge=axis.orthogonal()*5.2
   draw_colored_polygon(PackedVector2Array([p+edge,p+axis*9,p-edge,p-axis*(18 if j in [1,7] else 9)]),Color("c22531")); draw_circle(p,2.8,Color("ff5d58"))
 for i in 5:
  var x=-44+i*22
  draw_line(Vector2(x,57),Vector2(x+randf_range(-5,5),82+randf_range(0,18)),Color(0.62,.015,.035,.9),4.0,true)
