extends Node3D

# All glows are depth-tested. A hidden nozzle cannot bleed through the fuselage.
const GLARE = preload("res://src/orbit/glare.gdshader")
const PLUME = preload("res://src/flight/plume.gdshader")
var bells: Array[MeshInstance3D] = []
var glows: Array[MeshInstance3D] = []
var radii: Array[float] = []
var plume := ShaderMaterial.new()
var halos := ShaderMaterial.new()


static func light(
	color: Color, strength: float = 1.0, flare: float = .0, core: float = 1.0
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = GLARE
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("energy", strength)
	mat.set_shader_parameter("streak", flare)
	mat.set_shader_parameter("nucleus", core)
	return mat


static func sprite(
	parent: Node3D, at: Vector3, width: float, height: float, material: Material
) -> MeshInstance3D:
	var glow := MeshInstance3D.new()
	glow.mesh = QuadMesh.new()
	glow.material_override = material
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(glow)
	glow.position = at
	glow.scale = Vector3(width, height, 1)
	return glow


func _init(hauler: bool = false, boost: bool = true) -> void:
	var blue := Color("42baff") if not hauler else Color("59e3ee")
	plume.shader = PLUME
	plume.set_shader_parameter("tint", blue)
	halos = light(blue, .8, .95)
	for s in [-1, 1]:
		if hauler:
			nozzle(Vector3(2.82 * s, 1.108, -12.598), 1.202)
			nozzle(Vector3(2.82 * s, -1.007, -12.332), .818)
		else:
			nozzle(Vector3(1.982 * s, .621, -4.994), .611)
			if boost:
				nozzle(Vector3(1.982 * s, -.364, -4.719), .376)
	set_power(.17, 0)


func nozzle(at: Vector3, r: float) -> void:
	var jet := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.height = 1
	tube.top_radius = r * .89
	tube.bottom_radius = r * .744
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 16
	jet.mesh = tube
	jet.material_override = plume
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(jet)
	jet.rotation.x = -PI / 2
	jet.position = at
	bells.append(jet)
	glows.append(sprite(self, at - Vector3.BACK * r * .21, r * 16, r * 7.7, halos))
	radii.append(r)


func set_power(power: float, time: float) -> void:
	plume.set_shader_parameter("flow", power)
	halos.set_shader_parameter("energy", .59 + .47 * power + .035 * sin(time * 42.))
	for i in bells.size():
		var span := radii[i] * (.5 + power * (6.6 + .31 * sin(time * 33.72 + i)))
		var jet := bells[i]
		jet.scale.y = span
		jet.position.z = glows[i].position.z + radii[i] * .21 - span * .5
