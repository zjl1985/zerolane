extends MeshInstance3D

const LIGHT := Vector3(-.84, .55, .24)
const EARTH := preload("res://art/sky/august.jpg")
const CLOUDS := preload("res://art/sky/weather.jpg")
var sky := ShaderMaterial.new()


func _init() -> void:
	var dome := SphereMesh.new()
	dome.radius = 1700
	dome.height = 3400
	dome.radial_segments = 40
	dome.rings = 20
	mesh = dome
	sky.shader = preload("res://src/flight/sky.gdshader")
	sky.set_shader_parameter("continents", EARTH)
	sky.set_shader_parameter("cities", preload("res://art/sky/night.jpg"))
	sky.set_shader_parameter("cirrus", CLOUDS)
	sky.set_shader_parameter("lunar_albedo", preload("res://art/sky/lroc_color_2k.jpg"))
	sky.set_shader_parameter("lunar_relief", preload("res://art/sky/ldem_3_8bit.jpg"))
	sky.set_shader_parameter("sunlight", LIGHT.normalized())
	material_override = sky
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_time(seconds: float) -> void:
	sky.set_shader_parameter("spin", seconds * .000019)
