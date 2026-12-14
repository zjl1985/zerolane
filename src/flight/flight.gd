extends Node3D

const Pilot = preload("res://src/flight/pilot.gd")
const Ship = preload("res://src/view/ship.gd")
var pilot := Pilot.new()
var ship := Ship.new()
var cam := Camera3D.new()
var course := preload("res://src/flight/course.gd").new()
var sound := preload("res://src/flight/sound.gd").new()
var hud := Control.new()
var font:Font
var auto := false
var steer := Vector2.ZERO
var jets: Array[MeshInstance3D]=[]
var flash := 0.0
var trail := Vector3.BACK

func start(config:Array,face:Font,automated:bool) -> void:
	font=face
	auto=automated
	pilot.limit=(220+90*int(config[1])-70*int(config[2]))/5.0
	pilot.agility=(68+22*int(config[0])-26*int(config[2]))/64.0
	add_child(course)
	add_child(ship)
	ship.build(config[0],config[1],config[2],true)
	for a in [-1,1]:
		for j in range(2 if config[1] else 1):
			var jet := MeshInstance3D.new()
			var tube := CylinderMesh.new()
			tube.height=1
			tube.top_radius=.23 if config[1] else .17
			tube.bottom_radius=.02
			tube.cap_top=false
			tube.cap_bottom=false
			jet.mesh=tube
			var plume := ShaderMaterial.new()
			plume.shader=preload("res://src/flight/plume.gdshader")
			jet.material_override=plume
			ship.add_child(jet)
			jet.rotation.x=PI/2
			jet.position=Vector3(a*1.73,.81-j*.56,-5.27)
			jets.append(jet)
	add_child(cam)
	cam.environment=get_viewport().get_camera_3d().environment
	cam.far=2100
	cam.fov=58
	cam.make_current()
	add_child(hud)
	hud.draw.connect(draw_flight)
	add_child(sound)
	track(0.0)

func _input(event:InputEvent) -> void:
	if event is InputEventMouseMotion and not auto:
		steer+=Vector2(-event.relative.x,-event.relative.y)*.009
		steer=steer.limit_length()

func _physics_process(dt:float) -> void:
	var keys := Vector2(int(Input.is_key_pressed(KEY_A))-int(Input.is_key_pressed(KEY_D)),int(Input.is_key_pressed(KEY_UP))-int(Input.is_key_pressed(KEY_DOWN)))
	var thrust := float(Input.is_key_pressed(KEY_W))-float(Input.is_key_pressed(KEY_S))
	var last := pilot.next
	pilot.step(dt,pilot.guidance() if auto else keys+steer,1.0 if auto else thrust,not auto and Input.is_key_pressed(KEY_SPACE))
	steer=steer.move_toward(Vector2.ZERO,dt*2)
	if last!=pilot.next:
		print("Gate ",pilot.next," at ",pilot.elapsed)
		flash=1.15
	flash=maxf(0,flash-dt)
	track(dt)

func track(dt:float) -> void:
	var f := pilot.forward()
	var power := pilot.speed/pilot.limit
	ship.position=pilot.pos
	ship.basis=Basis.looking_at(f,Vector3.UP,true)*Basis(Vector3.BACK,pilot.bank)
	for jet in jets:
		jet.scale.y=.72+power*(2.4+.21*sin(pilot.pos.z*1.5))
		jet.position.z=-5.27-jet.scale.y*.5
	trail=trail.lerp(f,1-exp(-5*dt)).normalized()
	cam.position=pilot.pos-trail*(15+power*2)+Vector3.UP*4.7
	cam.look_at(pilot.pos+Vector3.UP*1.85+f*7)
	cam.rotate_object_local(Vector3.BACK,-pilot.bank*.18)
	course.update_view(cam.position,dt)
	sound.pitch_scale=.66+power*.82
	sound.volume_db=-12+power*9
	hud.queue_redraw()

func text_at(x:float,y:float,s:String,size:int,color:Color=Color.WHITE) -> void:
	hud.draw_string_outline(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("000000aa"))
	hud.draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func draw_flight() -> void:
	var amber := Color("ffcc85")
	var blue := Color("a1f7ff")
	text_at(51,58,"Z E R O L A N E     /     雨燕号    ZL–01",20)
	text_at(1155,58,"航标   %d / 3     %05.2f s" % [pilot.next,pilot.elapsed],19,amber)
	text_at(52,725,"%03d" % roundi(pilot.speed*5),46)
	text_at(149,722,"m/s",18)
	hud.draw_rect(Rect2(54,744,228,4),Color("3c444a"))
	hud.draw_rect(Rect2(54,744,228*pilot.speed/pilot.limit,4),blue)
	text_at(1125,750,"自动试飞    /    07 号航道" if auto else "W 加速   S 减速   空格刹车   Esc 返港",16)
	if pilot.next<3:
		var goal:Vector3=Pilot.GATES[pilot.next]
		var m := roundi(pilot.pos.distance_to(goal)*5)
		var at := cam.unproject_position(goal).clamp(Vector2(100,140),Vector2(1300,615))
		if cam.is_position_behind(goal): at=Vector2(100,405)
		text_at(at.x-62,at.y-64,"◇  0%d    %d m" % [pilot.next+1,m],18,amber)
	if flash>0 or pilot.next==3:
		text_at(615,124,"✓   航标通过   0%d"%pilot.next if pilot.next<3 else "✓   试飞完成   %.2f s"%pilot.elapsed,23,blue)
