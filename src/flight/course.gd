extends Node3D

const Port = preload("res://src/orbit/port.gd")
const Pilot = preload("res://src/flight/pilot.gd")
const Field = preload("res://src/orbit/lithosphere.gd")
var pilot: Pilot
var clearance := preload("res://src/flight/clearance.gd").new()
var port: Port
var rocks: Array[Vector4] = []
var stones := Field.new()
var sky := preload("res://src/orbit/cosmos.gd").new()
var gates: Array[Node3D] = []
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 1639
	add_child(stones)
	add_child(sky)
	add_child(Port.bay(5, "04" if pilot.home_port == 1 else "07"))
	clearance.bay(Vector3.ZERO, false)
	for goal in pilot.gates:
		var ring := Port.beacon()
		add_child(ring)
		ring.position = goal
		gates.append(ring)
		clearance.beacon(goal, 17.)
	port = Port.new()
	add_child(port)
	var direction := -1 if pilot.gates[1].x < 0 else 1
	port.position = Vector3(-159 * direction, 30, 308)
	port.rotation = Vector3(.21, .617 * direction, -1.37)
	var far := Port.new()
	add_child(far)
	far.position = Vector3(173 * direction, 61, 698)
	far.rotation = Vector3(.32, -.54 * direction, 1.26)
	clearance.habitats.append(port.transform.affine_inverse())
	clearance.habitats.append(far.transform.affine_inverse())
	if pilot.freight:
		var pier := Port.bay(4, "07" if pilot.home_port == 1 else "04", true)
		clearance.bay(pilot.berth, true)
		add_child(pier)
		pier.position = pilot.berth
		var arrival := Port.beacon(22)
		add_child(arrival)
		arrival.position = pilot.berth + Vector3(0, 0, -58)
		clearance.beacon(arrival.position, 22.)
	for i in 118:
		var z := rng.randf_range(92, 484)
		var path_x := direction * (42 * smoothstep(75, 224, z) - 61 * smoothstep(224, 405, z))
		var p := Vector3(path_x + rng.randf_range(-126, 126), rng.randf_range(-57, 57), z)
		var r: float = 1.1 + pow(rng.randf(), 3) * 12
		if Vector2(p.x - path_x, p.y).length() < r + 21:
			continue
		rock(p, r)
	debris_belt()


func debris_belt() -> void:
	var chunks: Array[Transform3D] = []
	for i in 1600:
		var p := Vector3(rng.randf_range(-680, 680), 0, rng.randf_range(120, 1230))
		p.y = -.16 * p.x - 86 + rng.randfn(0, 14)
		var r := rng.randf_range(.3, 2.75)
		chunks.append(
			Transform3D(Basis(Vector3.BACK, rng.randf() * TAU).scaled_local(Vector3(r, r * .6, r)), p)
		)
	add_child(Field.flecks(chunks))


func rock(p: Vector3, r: float) -> void:
	rocks.append(Vector4(p.x, p.y, p.z, r))
	var i := rocks.size()
	var orientation := Vector3(i * .71, i * 1.81, i * 2.04)
	var tumble := Vector3(.017, .035 * sin(float(i)), .022) if r > 4 else Vector3.ZERO
	stones.place(p, r, i, orientation, tumble)


func update_view(pos: Vector3, dt: float) -> void:
	sky.position = pos
	sky.set_time(pilot.elapsed)
	stones.animate(dt)
	for gate in gates:
		gate.rotate_z(.085 * dt)
	port.wheel.rotate_z(.045 * dt)
