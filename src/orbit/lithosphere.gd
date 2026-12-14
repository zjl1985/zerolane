extends Node3D

# Normalized source meshes are shared. A unit is one mean bounding radius.
const MODELS = [
	preload("res://art/stones/moon_rock_02/moon_rock_02.gltf"),
	preload("res://art/stones/moon_rock_03/moon_rock_03.gltf"),
	preload("res://art/stones/moon_rock_05/moon_rock_05.gltf"),
	preload("res://art/stones/moon_rock_06/moon_rock_06.gltf")
]
const OCCLUSION = [
	preload("res://art/stones/moon_rock_02/textures/moon_rock_02_arm_1k.jpg"),
	preload("res://art/stones/moon_rock_03/textures/moon_rock_03_arm_1k.jpg"),
	preload("res://art/stones/moon_rock_05/textures/moon_rock_05_arm_1k.jpg"),
	preload("res://art/stones/moon_rock_06/textures/moon_rock_06_arm_1k.jpg")
]
var sources: Array[Mesh] = []
var finishes: Array[ShaderMaterial] = []
var transforms: Array[Transform3D] = []
var drift: Array[MeshInstance3D] = []
var rates: Array[Vector3] = []
var limits: Array[float] = []
var stones: Array[MeshInstance3D] = []


func _init() -> void:
	for i in MODELS.size():
		var stone: Node3D = MODELS[i].instantiate()
		var instance: MeshInstance3D = stone.find_children("*", "MeshInstance3D", true, false)[0]
		var m: StandardMaterial3D = instance.mesh.surface_get_material(0)
		var shader := ShaderMaterial.new()
		shader.shader = preload("res://src/orbit/stone.gdshader")
		shader.set_shader_parameter("pigment", m.albedo_texture)
		shader.set_shader_parameter("fissures", preload("res://art/stones/fissures.jpg"))
		shader.set_shader_parameter("detail_scale", 5.9 + i * .861)
		shader.set_shader_parameter("mineral", m.normal_texture)
		shader.set_shader_parameter("cavities", OCCLUSION[i])
		shader.set_shader_parameter("solar", preload("res://src/orbit/cosmos.gd").LIGHT)
		var bounds := instance.mesh.get_aabb()
		var norm := 2.0 / bounds.size[bounds.size.max_axis_index()]
		transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * norm), -bounds.get_center() * norm))
		sources.append(instance.mesh)
		finishes.append(shader)
		stone.free()


func place(
	p: Vector3, r: float, index: int, rotation0: Vector3, tumble: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var i := index % sources.size()
	node.mesh = sources[i]
	node.material_override = finishes[i]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var extent := clampf(185. + r * 72., 316., 1690.)
	node.visibility_range_end = extent
	node.visibility_range_end_margin = 33.
	node.lod_bias = .49
	stones.append(node)
	limits.append(extent)
	add_child(node)
	node.transform = Transform3D(Basis.from_euler(rotation0).scaled(Vector3.ONE * r), p) * transforms[i]
	if not tumble.is_zero_approx():
		drift.append(node)
		rates.append(tumble)
	return node


func quality(economy: bool) -> void:
	for i in stones.size():
		stones[i].visibility_range_end = limits[i] * (.61 if economy else 1.)
		stones[i].lod_bias = .226 if economy else .49
	for finish in finishes:
		finish.set_shader_parameter("economy", economy)


func animate(dt: float) -> void:
	for i in drift.size():
		var m := drift[i]
		var before := m.transform * m.mesh.get_aabb().get_center()
		m.basis = Basis.from_euler(rates[i] * dt) * m.basis
		m.position += before - m.transform * m.mesh.get_aabb().get_center()


# Distant rubble is a single faceted mesh repeated in each sector. Save the
# scanned surfaces for large silhouettes and objects with a close approach.
static func flecks(transforms_: Array[Transform3D]) -> MultiMeshInstance3D:
	var base := SphereMesh.new()
	base.rings = 1
	base.radial_segments = 5
	base.radius = 1.0
	base.height = 1.72
	var arrays := base.get_mesh_arrays()
	var coords: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in coords.size():
		var p := coords[i]
		coords[i] *= .817 + .238 * sin(p.z * 7.14 + p.x * 12.2 + p.y * 5.012)
	arrays[Mesh.ARRAY_VERTEX] = coords
	var rock := ArrayMesh.new()
	rock.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var objects := MultiMesh.new()
	objects.transform_format = MultiMesh.TRANSFORM_3D
	objects.mesh = rock
	objects.instance_count = transforms_.size()
	for i in transforms_.size():
		objects.set_instance_transform(i, transforms_[i])
	var debris := MultiMeshInstance3D.new()
	debris.multimesh = objects
	var material := ShaderMaterial.new()
	material.shader = preload("res://src/orbit/pebble.gdshader")
	debris.material_override = material
	debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return debris
