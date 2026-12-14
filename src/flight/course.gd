extends Node3D

const Builder = preload("res://src/view/ship.gd")
const Pilot = preload("res://src/flight/pilot.gd")
var pilot:Pilot
var port:Node3D
var rocks:Array[Vector4]=[]
var basalt := ShaderMaterial.new()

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
		if hub:
			# Parallel service rails, recessed window decks and projecting docks.
			for sign_y in [-1,1]:
				var rail:float = r+sign_y*width*.38
				b.box(b.BLACK,x*rail,y*rail,-depth*.66,span,width*.16,1.2).rotation.z=-t
				for k in 5:
					if (i*17+k*7)%11<3: continue
					var shift := span*(k-2)*.186
					b.box(b.LIGHT if (i+k)%5 else b.AMBER,x*rail+y*shift,y*rail-x*shift,-depth*.66-.65,span*.107,.29,.15).rotation.z=-t
			if i%4==1:
				b.box(b.ASH,x*r,y*r,-depth*.72,span*1.65,width*1.57,6).rotation.z=-t
				b.box(b.IRON,x*r,y*r,-depth*.72-3.2,span*1.43,width*.87,1).rotation.z=-t
				b.box(b.AMBER,x*r,y*r,-depth*.72-3.76,span*1.06,.47,.16).rotation.z=-t
			if i%8==2:
				b.box(b.IRON,x*(r+8),y*(r+8),0,3,25,6).rotation.z=-t
				b.box(b.AMBER,x*(r+20.6),y*(r+20.6),0,.8,.8,1).rotation.z=-t
		if hub and i%8==0:
			b.box(b.IRON,x*r*.5,y*r*.5,0,3,r,4).rotation.z=-t
			b.box(b.LIGHT,x*r*.57,y*r*.57,-2.1,.32,r*.5,.2).rotation.z=-t
	if hub:
		for i in 9:
			b.drum(b.ASH if i%2==0 else b.BLACK,0,0,-30+i*8,12+sin(i)*4,8)
		for tier in 3:
			b.drum(b.IRON,0,0,-17+tier*17,21-tier*1.7,6)
			b.drum(b.LIGHT,0,0,-17+tier*17,21.1-tier*1.7,.31)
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
			station.box(Builder.BLACK,side*10.9,0,z,1.55,8,.55)
			station.box(Builder.ASH,side*11,3.3,z,.95,.52,4.93)
			station.box(Builder.BLACK,side*10.8,-.3,z+2.4,.14,1.3,3.85)
			for j in 5:
				station.box(Builder.LIGHT,side*10.7,-.29,z+.95+j*.71,.11,.16,.38)
			station.box(Builder.AMBER,side*10.78,2,z,.22,.31,3.8)
			station.box(Builder.LIGHT,side*10.75,-3,z,.22,.17,2.9)
			station.box(Builder.IRON,side*5.5,-5,z,11,.7,4.9)
			station.box(Builder.AMBER,side*6,-4.61,z,.22,.04,4.7)
			station.box(Builder.LIGHT,side*2,-4.61,z,.16,.04,1.6)
	station.bake()
	for goal in pilot.gates:
		var ring := hoop(17,32,2.8,1.5,false)
		ring.position=goal
		gates.append(ring)
	port = hoop(76,64,17,9,true)
	var direction := -1 if pilot.gates[1].x<0 else 1
	port.position=Vector3(-92*direction,13,312)
	port.rotation.y=.87*direction
	var far := hoop(108,64,15,7,true)
	far.position=Vector3(88*direction,27,689)
	far.rotation.y=-.64*direction
	if pilot.freight:
		var pier := station.duplicate()
		add_child(pier)
		pier.position=pilot.berth
		hoop(20,40,5,3,false).position=pilot.berth+Vector3(0,0,-32)
		hoop(34,48,13,7,true).position=pilot.berth+Vector3(0,0,78)
	basalt.shader=preload("res://src/flight/basalt.gdshader")
	for i in 118:
		var z := rng.randf_range(92,484)
		var path_x := direction*(42*smoothstep(75,224,z)-61*smoothstep(224,405,z))
		var p := Vector3(path_x+rng.randf_range(-126,126),rng.randf_range(-57,57),z)
		var r:float = 1.1+pow(rng.randf(),3)*12
		if Vector2(p.x-path_x,p.y).length()<r+21: continue
		rock(p,r)
	debris_belt()

func debris_belt() -> void:
	var dust := MultiMeshInstance3D.new()
	var belt := MultiMesh.new()
	var mesh := SphereMesh.new()
	mesh.rings=3
	mesh.radial_segments=7
	belt.transform_format=MultiMesh.TRANSFORM_3D
	belt.mesh=mesh
	belt.instance_count=2300
	for i in belt.instance_count:
		var p := Vector3(rng.randf_range(-680,680),0,rng.randf_range(120,1230))
		p.y= -.16*p.x-74+rng.randfn(0,17)
		var r := rng.randf_range(.55,4.5)
		belt.set_instance_transform(i,Transform3D(Basis(Vector3.BACK,rng.randf()*TAU).scaled_local(Vector3(r,r*.6,r)),p))
	dust.multimesh=belt
	dust.material_override=station.material(Builder.IRON)
	add_child(dust)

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
	rocks.append(Vector4(p.x,p.y,p.z,r))
	obj.material_override=basalt
	obj.position=p
	add_child(obj)

func update_view(pos:Vector3,dt:float) -> void:
	sky.position=pos
	for gate in gates:
		gate.rotate_z(.085*dt)
	port.rotate_object_local(Vector3.BACK,.12*dt)
