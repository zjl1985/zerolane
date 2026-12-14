extends Node3D

const BONE = 0xd2c8b7
const ASH = 0x908c83
const IRON = 0x484848
const BLACK = 0x17191c
const GLASS = 0x162333
const RED = 0xa3412d
const CARGO = 0xb56633
const LIGHT = 0xffebc0
const AMBER = 0xff9436

# Bake fittings into one mesh per finish, keeping draw calls independent of detail count.
var batches: Dictionary = {}
var materials: Dictionary = {}

func material(c:int) -> Material:
	if not materials.has(c):
		var color := Color.hex((c<<8)+255)
		if c in [LIGHT,AMBER,GLASS]:
			var m := StandardMaterial3D.new()
			m.albedo_color = color
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = .16
			if c != GLASS:
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			materials[c]=m
		else:
			var m := ShaderMaterial.new()
			m.shader=preload("res://src/view/alloy.gdshader")
			m.set_shader_parameter("paint",color)
			m.set_shader_parameter("armor",c in [BONE,ASH,RED,CARGO])
			materials[c]=m
	return materials[c]

func part(mesh:Mesh,c:int,p:Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh=mesh
	n.position=p
	if not batches.has(c):
		batches[c]=[]
	batches[c].append(n)
	return n

func bake() -> void:
	for c in batches:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n in batches[c]:
			var piece:Mesh=n.mesh
			# Shells are non-indexed, while BoxMesh and CylinderMesh use indices.
			if piece.surface_get_arrays(0)[Mesh.ARRAY_INDEX]==null:
				var indexed := SurfaceTool.new()
				indexed.create_from(piece,0)
				indexed.index()
				piece=indexed.commit()
			st.append_from(piece,0,n.transform)
			n.free()
		var group := MeshInstance3D.new()
		group.mesh=st.commit()
		group.material_override=material(c)
		add_child(group)
	batches.clear()

func box(c:int,x:float,y:float,z:float,w:float,h:float,d:float) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = Vector3(w,h,d)
	return part(b,c,Vector3(x,y,z))

# Cross sections run aft to fore. Each carries z, half-width, center height and half-height.
func shell(c:int, x:float, sections:Array, rake:float=0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	for s in sections:
		var ring := PackedVector3Array()
		for v in [Vector2(-.65,1),Vector2(.65,1),Vector2(1,.42),Vector2(1,-.5),Vector2(.64,-1),Vector2(-.64,-1),Vector2(-1,-.5),Vector2(-1,.42)]:
			ring.append(Vector3(v.x*s[1],s[2]+v.y*s[3],s[0]+rake*v.x*s[1]))
		if previous.is_empty():
			cap(st,ring,false)
		else:
			for i in 8:
				var j := (i+1)%8
				for pt in [previous[i],ring[i],ring[j],previous[i],ring[j],previous[j]]:
					st.add_vertex(pt)
		previous = ring
	cap(st,previous,true)
	st.set_smooth_group(-1)
	st.generate_normals()
	part(st.commit(),c,Vector3(x,0,0))

func cap(st:SurfaceTool,r:PackedVector3Array,front:bool) -> void:
	for i in range(1,7):
		for p in [r[0],r[i+1 if front else i],r[i if front else i+1]]:
			st.add_vertex(p)

func drum(c:int,x:float,y:float,z:float,r:float,d:float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = d
	mesh.radial_segments = 16
	part(mesh,c,Vector3(x,y,z)).rotation.x = PI/2

func gear(x:float,z:float) -> void:
	box(BLACK,x,-1.73,z,.53,.14,.65)
	box(IRON,x,-1.61,z,.41,.14,.44)
	box(ASH,x,-1.16,z-.13,.15,.98,.14).rotation.x=-.3
	for a in [-.14,.14]:
		box(IRON,x+a,-1.13,z+.16,.08,1.12,.11).rotation.x=.39
		box(BLACK,x+a,-1.19,z-.19,.09,1,.11).rotation.x=-.42
		box(ASH,x+a,-1.32,z+.09,.09,.18,.13).rotation.x=.39
		box(AMBER,x+a,-1.6,z+.23,.065,.033,.014)
	box(IRON,x,-.71,z,.53,.26,.52)
	box(ASH,x,-.84,z+.23,.39,.43,.056).rotation.x=.38

func build(wide:bool,boost:bool,cargo:bool,flying:bool=false) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	# Keel, wedge nose, recessed bridge and spine.
	shell(IRON,0,[[-4,.63,0,.35],[-2,1.46,0,.69],[1.82,1.02,-.09,.51],[3.6,.67,-.13,.37],[5.54,.107,-.33,.066]])
	shell(BONE,0,[[1.21,1.2,.04,.51],[3.72,.78,-.06,.36],[5.69,.12,-.31,.068]])
	shell(ASH,0,[[3.63,.54,.27,.08],[5.12,.23,-.13,.048]])
	shell(GLASS,0,[[1.15,.76,.62,.42],[2.46,.67,.61,.34],[3.81,.44,.29,.045]])
	shell(ASH,0,[[-3.83,.48,.49,.2],[-1.1,.89,.62,.43],[1.97,.76,.74,.37],[2.38,.69,.83,.17]])
	shell(IRON,0,[[-3.42,.39,.78,.085],[1.57,.48,1.06,.107],[2.07,.47,1.04,.05]])
	for i in 16:
		box(BLACK,0,.918+.008*i,-2.65+.13*i,.64,.04,.079)
	for z in [2.51,3.08]:
		var t:float=(z-2.46)/1.35
		shell(IRON,0,[[z,.69-.23*t,.61-.32*t,.36-.295*t],[z+.046,.69-.23*t,.60-.32*t,.35-.295*t]])
	box(IRON,0,.64,3.14,.047,.047,1.46).rotation.x=.427
	if not flying: gear(0,3.02)
	for side in [-1,1]:
		var a := float(side)
		if not flying: gear(a*1.54,-2.18)
		shell(BONE,a*.96,[[-3.5,.29,.19,.34],[-1.7,.64,.27,.5],[.72,.55,.27,.41],[2.28,.127,.18,.208]],-.56*a)
		box(IRON,a*1.18,.783,-1.54,.33,.039,.76)
		for i in 7:
			box(BLACK,a*1.18,.811,-1.84+i*.1,.27,.032,.052)
		# Painted stripe following the bow chine.
		box(RED,.981*a,.122,2.6,.023,.088,2.22).rotation.y=-a*.166
		box(LIGHT,.634*a,-.123,4.18,.028,.042,.18).rotation.y=-a*.32
		for i in 5:
			box(BLACK,a*(.815-.019*i),.025,3.52+.113*i,.023,.09,.048).rotation.y=-a*.17
		box(IRON,a*1.52,.37,-.124,.192,.095,1.25)
		for i in 3:
			box(LIGHT,a*1.61,.38,.36-i*.105,.047,.026,.057)
		wing(a,wide)
		engine(a,boost)
		box(IRON,1.19*a,-.43,-.64,.65,.19,4.1)
		if cargo:
			for i in 3:
				container(a,.89-i*1.2)
	bake()
	for side in [-1,1]:
		var serial := Label3D.new()
		serial.text="ZL-01"
		serial.font_size=64
		serial.pixel_size=.0024
		serial.modulate=Color("241f1a")
		serial.rotation.y=side*(PI/2-.166)
		serial.position=Vector3(side*.976,-.031,2.61)
		add_child(serial)
	if flying: return
	var shadow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size=Vector2(13,14)
	shadow.mesh=plane
	var contact := ShaderMaterial.new()
	contact.shader=preload("res://src/view/contact.gdshader")
	shadow.material_override=contact
	shadow.position.y=-1.803
	add_child(shadow)

func wing(a:float,wide:bool) -> void:
	var w := 1.85 if wide else 1.21
	var x := a*(1.05+w)
	var rake := -.69*a if wide else -.28*a
	shell(IRON,x,[[-2.42,w,.12,.12],[.38,w,.12,.15]],rake)
	shell(BONE,x,[[-2.19,w,.2,.14],[.28,w,.21,.139]],rake)
	shell(ASH,x,[[-2.48,w,.14,.09],[-2.24,w,.2,.132]],rake)
	var tip := a*(1.05+2*w)
	var tz := -1.04+absf(rake)*-w
	shell(IRON,tip,[[tz-1.43,.09,.23,.16],[tz+1.35,.075,.13,.085]])
	box(AMBER,tip,.179,tz+1.356,.103,.038,.02)
	for i in 4:
		var inset := .24+i*.09
		box(LIGHT,tip-a*inset,.15,tz+1.428+inset*absf(rake),.077,.031,.038).rotation.y=-atan(rake)
	var offset := .39*w
	shell(RED,x+a*offset,[[-2.17+offset*rake*a,.104,.34,.01],[.23+offset*rake*a,.104,.349,.01]],rake)
	for i in 4:
		box(IRON,x+a*.27,.359,-1.51+i*.09,.32,.02,.05)

func engine(a:float,boost:bool) -> void:
	var x := a*1.73
	var r := .57 if boost else .41
	shell(IRON,x,[[-4.98,r*.63,.88,.27],[-2.36,r,.57,.58],[.35,r,.53,.29]])
	shell(ASH,x,[[-5.26,r*.46,1.25,.122],[-3.38,r,.85,.42],[-1,r,.84,.41],[.13,r,.78,.32]])
	shell(BONE,x,[[-2.69,r+.028,.89,.39],[-.2,r+.021,.86,.36],[.22,r,.8,.29]])
	shell(BLACK,x,[[.21,r*.84,.79,.245],[.26,r*.84,.79,.245]])
	for i in 5:
		box(IRON,x,.625+i*.078,.28,r*1.4,.023,.052)
	for i in 14:
		box(BLACK,x,1.265,-4.61+i*.129,r*1.07,.061,.08)
	var out := x+a*(r+.03)
	box(IRON,out,.85,-1.85,.036,.21,1.29)
	for i in 11:
		box(BLACK,out+a*.022,.85,-2.37+.084*i,.022,.17,.048).rotation.x=.25
	for i in 3:
		box(AMBER,out+a*.027,.863,-1.44+i*.064,.028,.032,.037)
	box(RED,out,.877,-.49,.021,.245,.109)
	box(RED,out,.877,-.67,.021,.245,.049)
	box(IRON,x,1.258,-1.4,r*.77,.055,.78)
	for i in 8:
		box(BLACK,x,1.29,-1.71+.09*i,r*.68,.03,.062)
	box(RED,x,1.283,-2.33,r*1.33,.026,.18)
	box(AMBER,x,1.263,-.71,.055,.077,.096)
	for j in range(2 if boost else 1):
		var y := .81-j*.56
		for i in 5:
			drum(IRON if i%2 else BLACK,x,y,-4.58-i*.14,r*.75-i*.025,.16)
		drum(AMBER,x,y,-5.24,r*.45,.03)
		drum(BLACK,x,y,-5.26,r*.37,.03)

func container(a:float,z:float) -> void:
	var x := a*1.25
	shell(CARGO,x,[[z-.56,.43,-.78,.35],[z+.56,.43,-.78,.35]])
	for k in [-1,1]:
		box(IRON,x,-.75,z+k*.522,.93,.81,.091)
		box(IRON,x+a*.434,-.78+k*.218,z,.043,.05,1)
		box(ASH,x+a*.471,-.76,z+k*.522,.021,.22,.083)
	for i in 6:
		box(CARGO,x+a*.437,-.783,z-.34+i*.137,.034,.32,.05)
	box(BLACK,x+a*.46,-.72,z+.22,.021,.11,.26)
	box(LIGHT,x+a*.477,-.72,z+.22,.01,.019,.15)
