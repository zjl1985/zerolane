extends Node3D

const Builder = preload("res://src/view/ship.gd")
const Pilot = preload("res://src/flight/pilot.gd")
var port:Node3D
var station := Builder.new()
var sky := MeshInstance3D.new()
var gates: Array[Node3D]=[]
var rng := RandomNumberGenerator.new()

func hoop(r:float, count:int, depth:float, width:float, hub:bool) -> Node3D:
	var b := Builder.new()
	add_child(b)
	for i in count:
		var t := TAU*i/count
		var x := sin(t)
		var y := cos(t)
		var span := r*TAU/count
		b.box(b.IRON,x*r,y*r,0,span*1.03,width,depth).rotation.z=-t
		b.box(b.ASH if i%4 else b.BONE,x*r,y*r,-depth*.53,span*.94,width*.81,depth*.14).rotation.z=-t
		b.box(b.AMBER if not hub else b.LIGHT,x*r,y*r,-depth*.62,span*.78,width*.19,.15).rotation.z=-t
		if i%4==0:
			b.box(b.BLACK,x*r,y*r,0,span*.36,width*1.54,depth*1.46).rotation.z=-t
			b.box(b.AMBER,x*r,y*r,-depth*.745,span*.23,width*.77,.14).rotation.z=-t
		if hub and i%8==0:
			b.box(b.IRON,x*r*.5,y*r*.5,0,3,r,4).rotation.z=-t
			b.box(b.LIGHT,x*r*.57,y*r*.57,-2.1,.32,r*.5,.2).rotation.z=-t
	if hub:
		for i in 9:
			b.drum(b.ASH if i%2==0 else b.BLACK,0,0,-30+i*8,12+sin(i)*4,8)
		b.drum(b.AMBER,0,0,-34.1,7,.4)
		b.drum(b.BLACK,0,0,-34.5,6.2,.5)
	b.bake()
	return b

func _ready() -> void:
	rng.seed=1639
	var ball := SphereMesh.new()
	ball.radius=1700
	ball.height=3400
	sky.mesh=ball
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://src/flight/sky.gdshader")
	sky.material_override=mat
	sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	add_child(station)
	for side in [-1,1]:
		for i in 14:
			var z := -20+i*5.0
			station.box(Builder.IRON,side*13,-3,z,4,11,4.95)
			station.box(Builder.IRON,side*12,-1,z,2.3,9,4.4)
			station.box(Builder.AMBER,side*10.78,2,z,.22,.31,3.8)
			station.box(Builder.LIGHT,side*10.75,-3,z,.22,.17,2.9)
			station.box(Builder.IRON,side*5.5,-5,z,11,.7,4.9)
			station.box(Builder.AMBER,side*6,-4.61,z,.22,.04,4.7)
			station.box(Builder.LIGHT,side*2,-4.61,z,.16,.04,1.6)
	station.bake()
	for goal in Pilot.GATES:
		var ring := hoop(17,32,2.8,1.5,false)
		ring.position=goal
		gates.append(ring)
	port = hoop(76,64,17,9,true)
	port.position=Vector3(-75,13,312)
	port.rotation.y=.87
	var far := hoop(108,64,15,7,true)
	far.position=Vector3(88,27,689)
	far.rotation.y=-.64
	for i in 125:
		var z := rng.randf_range(72,560)
		var near_path := 42*smoothstep(75,224,z)-61*smoothstep(224,405,z)
		var p := Vector3(near_path+rng.randf_range(-105,105),rng.randf_range(-75,75),z)
		if Vector2(p.x-near_path,p.y).length()<35: continue
		rock(p,rng.randf_range(1.1,8))

func rock(p:Vector3,r:float) -> void:
	var base := SphereMesh.new()
	base.radial_segments=13
	base.rings=8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed=rng.randi_range(1,50000)
	noise.frequency=3
	for v in base.get_faces():
		st.add_vertex(v*Vector3(2,1.7,2.2)*r*(1+.53*noise.get_noise_3dv(v)))
	st.set_smooth_group(-1)
	st.generate_normals()
	var obj := MeshInstance3D.new()
	obj.mesh=st.commit()
	var basalt := ShaderMaterial.new()
	basalt.shader=preload("res://src/flight/basalt.gdshader")
	obj.material_override=basalt
	obj.position=p
	add_child(obj)

func update_view(pos:Vector3,dt:float) -> void:
	sky.position=pos
	for gate in gates:
		gate.rotate_z(.085*dt)
	port.rotate_object_local(Vector3.BACK,.12*dt)
