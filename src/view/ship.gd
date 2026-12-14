extends Node3D

const Yard = preload("res://src/orbit/industrial.gd")
const SWIFT = preload("res://art/ships/swift.glb")
const KESTREL = preload("res://art/ships/kestrel.glb")
var model := -1
var body: Node3D
var paint: ShaderMaterial
var shadow: MeshInstance3D


func build(wide: bool, boost: bool, cargo: bool, flying: bool = false, frame: int = 0) -> void:
	if model != frame:
		for part in get_children():
			part.free()
		model = frame
		body = null
	if not body:
		paint = Yard.finish(not flying)
		body = Yard.instance(SWIFT if frame == 0 else KESTREL, paint)
		add_child(body)
		if not flying:
			shadow = MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2(15, 14)
			shadow.mesh = plane
			var contact := ShaderMaterial.new()
			contact.shader = preload("res://src/view/contact.gdshader")
			shadow.material_override = contact
			shadow.position.y = -1.818
			add_child(shadow)
			if frame == 0:
				serials()
	body.get_node("Cruise").visible = wide
	body.get_node("Sprint").visible = not wide
	body.get_node("Vector").visible = boost
	body.get_node("Economy").visible = not boost
	body.get_node("Undercarriage").visible = not flying
	body.get_node("Freight").visible = cargo


func serials() -> void:
	for side in [-1, 1]:
		var id_tag := Label3D.new()
		id_tag.text = "ZL-01"
		id_tag.font = preload("res://art/type/BarlowCondensed-SemiBold.ttf")
		id_tag.font_size = 82
		id_tag.pixel_size = .00251
		id_tag.outline_size = 0
		id_tag.shaded = false
		id_tag.modulate = Color("251f19")
		id_tag.rotation.y = side * (PI / 2 - .227)
		id_tag.position = Vector3(side * .97, -.052, 2.87)
		add_child(id_tag)
