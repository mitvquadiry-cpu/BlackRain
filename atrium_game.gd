extends "res://city.gd"
func _ready():
	district=preload("res://atrium.gd").new();anatomy=preload("res://inkcast.gd").new();super();rain.hide();survivor()
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.fog_density=.015;child.environment.ambient_light_color=Color("d8d6bd");child.environment.ambient_light_energy=.54
func survivor():
	var p=Node3D.new();add_child(p);p.position=Vector3(-11.0,0,4.0);p.rotation.y=1.16;anatomy.observer(p)
