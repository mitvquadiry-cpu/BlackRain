extends RefCounted
# Flat-shaded, reusable silhouettes. Tapered wood follows the bent leader.
static func tri(s,a,b,c):
	s.add_vertex(a);s.add_vertex(b);s.add_vertex(c)
static func limb(s,a,b,r,t):
	var up=(b-a).normalized();var u=up.cross(Vector3.FORWARD).normalized();var v=u.cross(up)
	for i in 5:
		var w=u*cos(i*TAU/5)+v*sin(i*TAU/5);var q=u*cos((i+1)*TAU/5)+v*sin((i+1)*TAU/5)
		tri(s,a+w*r,a+q*r,b+w*t);tri(s,a+q*r,b+q*t,b+w*t)
static func wood():
	var s=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES);s.set_smooth_group(-1)
	var bend=Vector3(.018,.41,-.012);var fork=Vector3(-.012,.67,.022)
	limb(s,Vector3.ZERO,bend,.037,.024);limb(s,bend,fork,.024,.015);limb(s,fork,Vector3(.025,.94,.01),.015,.004)
	# Buttressed roots pick up the low edge of the flashlight beam.
	for j in 4:
		var radial=Vector3(cos(j*1.61),0,sin(j*1.61));limb(s,Vector3.UP*.12,radial*(.09+j*.008)+Vector3.DOWN*.008,.031,.012)
	for j in 6:
		var dir=Vector3(cos(j*2.4),0,sin(j*2.4));var a=bend.lerp(fork,j/6.0);var b=a+dir*(.16-.012*j)+Vector3.UP*.09
		limb(s,a,b,.013,.008);limb(s,b,b+dir*.046+Vector3.UP*.13,.008,.002)
	s.generate_normals();return s.commit()
static func needles():
	var s=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES);s.set_smooth_group(-1)
	for j in 9:
		var d=Vector3(cos(j*TAU/9),0,sin(j*TAU/9));var side=Vector3(-d.z,0,d.x);var tip=d*(.43+.08*sin(j*5.1))+Vector3.DOWN*(.31+.13*cos(j*3.1));var ridge=d*.24+Vector3.UP*.03;var l=d*.25+side*.15-Vector3.UP*.19;var r=d*.25-side*.15-Vector3.UP*.19;var apex=Vector3.UP*.45
		tri(s,apex,ridge,l);tri(s,apex,r,ridge);tri(s,ridge,tip,l);tri(s,ridge,r,tip);tri(s,l,tip,r)
	s.generate_normals();return s.commit()
