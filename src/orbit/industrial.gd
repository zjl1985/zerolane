extends RefCounted

const Cosmos = preload("res://src/orbit/cosmos.gd")
const PAINT = preload("res://art/ships/patina.jpg")
const METAL = preload("res://src/orbit/hull.gdshader")


static func finish(docked: bool = false, panel_scale: float = 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = METAL
	m.set_shader_parameter("lacquer", PAINT)
	m.set_shader_parameter("surface_scale", panel_scale)
	m.set_shader_parameter("grain", preload("res://art/ships/grain.jpg"))
	m.set_shader_parameter("interior", preload("res://src/view/hangar.png"))
	if docked:
		m.set_shader_parameter("sun_dir", Vector3(-.45, .82, .28).normalized())
		m.set_shader_parameter("dock_light", 1.0)
	else:
		m.set_shader_parameter("sun_dir", Cosmos.LIGHT.normalized())
	return m


static func instance(model: PackedScene, coat: Material) -> Node3D:
	var node: Node3D = model.instantiate()
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		part.material_override = coat
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


# Repeat a single-module glTF in one draw, with one transform for each pressure frame.
static func batch(model: PackedScene, coat: Material, poses: Array[Transform3D]) -> MultiMeshInstance3D:
	var reference: Node3D = model.instantiate()
	var source: MeshInstance3D = reference.find_children("*", "MeshInstance3D", true, false)[0]
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = source.mesh
	many.instance_count = poses.size()
	for i in poses.size():
		many.set_instance_transform(i, poses[i] * source.transform)
	var result := MultiMeshInstance3D.new()
	result.multimesh = many
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	result.material_override = coat
	reference.free()
	return result
