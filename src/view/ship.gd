extends Node3D

const WHITE = 0xdce5e9
const STEEL = 0x718397
const DARK = 0x243345
const BLACK = 0x101c2b
const ORANGE = 0xff6018
const LIGHT = 0x63faff
var materials: Dictionary = {}

func material(c:int) -> StandardMaterial3D:
	if not materials.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.hex((c<<8)+255)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.54
		if c == LIGHT or c == 0xffde91:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[c] = m
	return materials[c]

func part(mesh:Mesh, c:int, p:Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = material(c)
	add_child(n)
	n.position = p
	return n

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

func build(wide:bool,boost:bool,cargo:bool) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	shell(DARK,0,[[-3.45,.82,0,.49],[-2,1.22,0,.7],[1,1.06,0,.58],[4.6,.33,-.09,.22]])
	shell(WHITE,0,[[.38,1,.17,.51],[2.45,.82,.08,.44],[4.48,.37,.01,.21]])
	shell(ORANGE,0,[[4.49,.37,.01,.21],[4.72,.31,0,.16]])
	shell(STEEL,0,[[-3.32,.76,.54,.22],[-1.2,.94,.55,.4],[.42,.93,.36,.33]])
	shell(BLACK,0,[[-.75,.76,.75,.28],[.28,.77,.91,.48],[1.03,.69,.87,.44],[2.73,.46,.43,.09]])
	shell(0x126594,0,[[.34,.78,1.05,.36],[1,.7,1.03,.30],[2.64,.46,.53,.045]])
	shell(WHITE,0,[[-1.5,.67,.84,.19],[.24,.8,1.04,.39],[.31,.8,1.03,.38]])
	shell(DARK,0,[[.91,.727,1.04,.32],[.99,.72,1.03,.32]])
	for i in 9:
		box(BLACK,0,.96,-2.94+i*.16,1,.09,.09)
	for side in [-1,1]:
		var a := float(side)
		box(ORANGE,.31*a,.406,3.25,.11,.026,1.58).rotation.x=.145
		box(LIGHT,.35*a,.04,4.45,.055,.07,.31)
		shell(WHITE,a*1.01,[[-2.98,.35,.21,.44],[.92,.32,.18,.39],[3.43,.13,-.04,.18]],-a*.6)
		box(DARK,a*1.345,.14,-.72,.06,.24,2.75)
		for i in 6:
			box(LIGHT,a*1.38,.19,-.06-i*.19,.02,.05,.115)
		var span := 1.66 if wide else 1.02
		var center := a*(span+1.04)
		var sweep := -.72*a if wide else -.33*a
		shell(DARK,center,[[-2.15,span,-.13,.13],[.24,span,-.13,.18]],sweep)
		shell(WHITE,center,[[-1.84,span,.02,.095],[-.06,span,.03,.14]],sweep)
		shell(ORANGE,center,[[-.48,span,.065,.12],[-.22,span,.065,.12]],sweep)
		var tip := a*(1+2*span)
		var tz := -1+span*sweep*a
		shell(ORANGE,tip,[[tz-1.31,.12,.25,.37],[tz+.86,.11,.01,.14]])
		box(LIGHT,tip,.12,tz+.88,.14,.08,.05)
		var x := a*2.06
		var r := .67 if boost else .49
		shell(DARK,x,[[-3.36,r,.27,r],[-.4,r,.27,r],[1.02,r*.7,.22,r*.62]])
		shell(WHITE,x,[[-2.52,r+.03,.35,r],[-.55,r+.03,.35,r],[.57,r*.85,.28,r*.73]])
		shell(ORANGE,x,[[-2.93,r+.03,.35,r],[-2.57,r+.03,.35,r]])
		for i in 5:
			box(DARK,x,.36+r,-2.18+i*.19,.78*r,.035,.12)
		drum(BLACK,x,.22,1.01,r*.59,.09)
		drum(LIGHT,x,.22,1.07,r*.42,.04)
		drum(DARK,x,.22,1.1,r*.34,.04)
		for i in 4:
			drum(STEEL if i%2 else BLACK,x,.27,-3.36-i*.19,r*(1-i*.055),.19)
		drum(LIGHT,x,.27,-4.05,r*.72,.06)
		drum(0xffffff,x,.27,-4.09,r*.52,.04)
		# Inspection stripes, recessed engine panels and running lights.
		box(DARK,x+a*(r+.04),.38,-1.47,.028,.29,1.66)
		for k in 8:
			box(STEEL,x+a*(r+.062),.38,-2.15+k*.14,.028,.19,.068)
		box(LIGHT,x+a*(r+.062),.38,-.86,.03,.05,.26)
		for k in 3:
			box(ORANGE,x+a*.23,.36+r,-.83-k*.095,.21,.025,.052)
		box(DARK,x,.361+r,-1.31,r*1.32,.022,.045)
		box(DARK,x,.361+r,-2.41,r*1.32,.022,.045)
		box(STEEL,a*1.01,.606,.79,.38,.022,.07)
		box(DARK,a*1.01,.609,.58,.38,.023,.1)
		box(LIGHT,a*1.01,.626,.58,.24,.02,.055)
		for k in 4:
			box(DARK,a*1.22,.19,1.1+k*.18,.09,.075,.08)
		box(WHITE,tip,.19,tz-.72,.255,.065,.21)
		box(0xffde91,tip,.59,tz-1.23,.12,.045,.14)
		if boost:
			drum(DARK,x,-.47,-2.45,.38,2.98)
			drum(LIGHT,x,-.47,-3.96,.29,.05)
		if cargo:
			for i in 3:
				var z := -2.5+i*1.64
				shell(ORANGE,a*1.43,[[z-.77,.73,-.79,.57],[z+.77,.73,-.79,.57]])
				for offset in [-.63,.63]:
					box(DARK,a*1.43,-.79,z+offset,1.5,1.19,.12)
				box(BLACK,a*2.17,-.79,z,.03,.27,.69)
				box(0xffde91,a*2.19,-.79,z,.02,.06,.43)
