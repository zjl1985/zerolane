extends ColorRect

var lens := ShaderMaterial.new()


func _init() -> void:
	lens.shader = preload("res://src/ui/optics.gdshader")
	material = lens
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1440, 810)
	z_index = -120


func adjust(
	berth: float,
	damage: float = 0.,
	recovery: float = 0.,
	dim: float = 0.,
	blur: float = 0.,
	shutter: float = 0.
) -> void:
	lens.set_shader_parameter("berth", berth)
	lens.set_shader_parameter("impact", damage)
	lens.set_shader_parameter("recovery", recovery)
	lens.set_shader_parameter("dim", dim)
	lens.set_shader_parameter("blur", blur)
	lens.set_shader_parameter("shutter", shutter)
