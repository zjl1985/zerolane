extends Node3D

const Yard = preload("res://src/orbit/industrial.gd")
const Drive = preload("res://src/orbit/drive.gd")
const RING = preload("res://art/ports/sector.glb")
const BEACON = preload("res://art/ports/beacon.glb")
const SHAFT = preload("res://art/ports/spindle.glb")
const SLIP = preload("res://art/ports/slip.glb")
var wheel: Node3D


static func polar(count: int) -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	for i in count:
		poses.append(Transform3D(Basis(Vector3.BACK, i * TAU / count), Vector3.ZERO))
	return poses


# Rotor and spindle remain separate so traffic can berth on a stationary axis.
func _init() -> void:
	var coat := Yard.finish(false, .148)
	add_child(Yard.instance(SHAFT, coat))
	wheel = Yard.batch(RING, coat, polar(12))
	add_child(wheel)
	var warm := Drive.light(Color("ff823b"), .81, .84)
	for i in 6:
		var lamp := Drive.sprite(
			wheel, Vector3(88, 0, -18.3).rotated(Vector3.BACK, i * TAU / 6), 28, 14, warm
		)
		lamp.visibility_range_end = 720
	Drive.sprite(self, Vector3(0, 0, -77.71), 52, 27, Drive.light(Color("6edaef"), 1.03, 1.1))


static func beacon(radius: float = 17.) -> Node3D:
	var ring := Yard.batch(BEACON, Yard.finish(false, .58), polar(16))
	ring.scale = Vector3.ONE * radius / 17.
	var amber := Drive.light(Color("ff9024"), .83, .35)
	for i in 8:
		Drive.sprite(ring, Vector3(0, 16.55, -2).rotated(Vector3.BACK, i * PI / 4), 7.85, 4.5, amber)
	return ring


static func bay(count: int = 5, number: String = "07", inbound: bool = false) -> Node3D:
	var n := Node3D.new()
	var poses: Array[Transform3D] = []
	var lamp := Drive.light(Color("ff9536"), .74, .67)
	var white := Drive.light(Color("cbe2ff"), .61, .72)
	for i in count:
		var z := 18. * (i - (count - 1) * .5)
		for s in [-1, 1]:
			poses.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, 1, 1)), Vector3(0, 0, z)))
			Drive.sprite(n, Vector3(21.052 * s, 1.29, z - 4.437), 10, 5, lamp)
			Drive.sprite(n, Vector3(19.517 * s, 6.514, z), 9, 5, white)
			if i % 2 == 0:
				var text := Label3D.new()
				text.font = preload("res://art/type/BarlowCondensed-SemiBold.ttf")
				text.text = number
				text.font_size = 92
				text.pixel_size = .052
				text.modulate = Color("ffdca1")
				text.shaded = false
				text.outline_size = 0
				text.position = Vector3(s * 21.297, 12.976, z - 4.437)
				text.rotation.y = -s * PI / 2
				n.add_child(text)
	var coat := Yard.finish(true, .39)
	coat.set_shader_parameter("sun_dir", Vector3(-.22, -.49, .816).normalized())
	n.add_child(Yard.batch(SLIP, coat, poses))
	var end := Yard.instance(preload("res://art/ports/doors.glb"), coat)
	n.add_child(end)
	end.position.z = count * (9. if inbound else -9.)
	end.rotation.y = 0. if inbound else PI
	sign_plate(end, "BAY   /   " + number, Vector3(0, 7.15, -4.446), 6.39)
	if inbound:
		var entrance := Yard.instance(preload("res://art/ports/terminal.glb"), Yard.finish(false, .18))
		n.add_child(entrance)
		entrance.position.z = count * -9.
		sign_plate(entrance, number, Vector3(0, 31.61, -9.98), 10.61)
		for s in [-1, 1]:
			for j in 3:
				Drive.sprite(entrance, Vector3(s * 37, 5.38, -21. - 21.72 * j), 16, 9, lamp)
			Drive.sprite(entrance, Vector3(s * 54., 66., 5.), 12, 8, Drive.light(Color("ff4648"), 1., .61))
	return n


static func sign_plate(leaf: Node3D, caption: String, at: Vector3, height: float) -> void:
	var text := Label3D.new()
	text.font = preload("res://art/type/BarlowCondensed-SemiBold.ttf")
	text.text = caption
	text.font_size = 108
	text.pixel_size = height / 108.
	text.modulate = Color("fff2d5")
	text.shaded = false
	text.outline_size = 0
	text.position = at
	text.rotation.y = PI
	leaf.add_child(text)
