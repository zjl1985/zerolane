extends Node3D

const Escort = preload("res://src/sim/escort.gd")
const Port = preload("res://src/orbit/port.gd")
const Field = preload("res://src/orbit/lithosphere.gd")
const Drive = preload("res://src/orbit/drive.gd")
const Yard = preload("res://src/orbit/industrial.gd")
const Cosmos = preload("res://src/orbit/cosmos.gd")
var sky := Cosmos.new()
var stones := Field.new()
var gates: Array[Node3D] = []
var terminals: Array[Port] = []
var salvage: Array[Node3D] = []
var zones: Array[Node3D] = []
var belts: Array[MultiMeshInstance3D] = []
var hazards: Array[MeshInstance3D] = []
var rng := RandomNumberGenerator.new()


# Time along the scheduled route is different from real time when the formation
# holds for an interception. Use distance here so all landmarks remain stationary.
static func centre(distance: float) -> Vector3:
	var t := distance / Escort.BASE_SPEED + 2.
	var x := 107. * smoothstep(4., 16., t) - 217. * smoothstep(16., 32., t)
	x += 178. * smoothstep(32., 48., t) - 209. * smoothstep(48., 67., t) + 165. * smoothstep(67., 81., t)
	var y := 13. * smoothstep(6., 19., t) - 43. * smoothstep(19., 34., t)
	y += 60. * smoothstep(34., 55., t) - 29. * smoothstep(58., 75., t)
	return Vector3(x, y, distance)


static func frame(distance: float) -> Transform3D:
	var front := centre(distance + 11.) - centre(distance - 11.)
	return Transform3D(Basis.looking_at(front.normalized(), Vector3.UP, true), centre(distance))


static func mark(t: float, offset: Vector3 = Vector3.ZERO) -> Transform3D:
	return frame(Escort.odometer(t)).translated_local(offset)


func build(origin: int) -> void:
	rng.seed = 170397
	add_child(sky)
	add_child(stones)
	for side in 2:
		var bay := Port.bay(7, "07" if side == origin else "04", side == 1)
		add_child(bay)
		bay.transform = mark(0. if side == 0 else Escort.END)
		zones.append(bay)
	station(9.1, Vector3(-158., 23., 0.), Vector3(-.21, .548, -1.397), 1.18)
	station(81.6, Vector3(183., 38., 0.), Vector3(.16, -.86, 1.213), 1.19)
	station(88.9, Vector3(-186., -49., 237.), Vector3(.37, .57, -1.19), 1.45)
	beacon(5.7, 36.)
	beacon(81.42, 35.)
	for i in Escort.OBSTACLES.size():
		var r: Vector4 = Escort.OBSTACLES[i]
		var f := mark(r.z, Vector3(r.x, r.y, 0.))
		hazards.append(
			stones.place(
				f.origin, r.w * 1.19, i + 2, Vector3(1.74 * i, .57 + i, 2.11), Vector3(.042, .07, .095)
			)
		)
		var cache: Vector3 = Escort.CACHES[i]
		var box := supply()
		add_child(box)
		box.transform = mark(cache.z, Vector3(cache.x, cache.y, 0.))
		salvage.append(box)
	populate()


func station(t: float, offset: Vector3, rotation0: Vector3, scale0: float) -> void:
	var port := Port.new()
	add_child(port)
	port.transform = (
		mark(t, offset) * Transform3D(Basis.from_euler(rotation0).scaled(Vector3.ONE * scale0), Vector3.ZERO)
	)
	terminals.append(port)


func beacon(t: float, r: float) -> void:
	var ring := Port.beacon(r)
	add_child(ring)
	ring.transform = mark(t, Vector3(0, 3., 0))
	gates.append(ring)


func supply() -> Node3D:
	var n := Node3D.new()
	var core := MeshInstance3D.new()
	var pack := BoxMesh.new()
	pack.size = Vector3(2.2, 2.2, 2.2)
	core.mesh = pack
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("a2ffef")
	core.material_override = m
	n.add_child(core)
	var mat := Drive.light(Color("39ffea"), 1.17, 1.23, .45)
	Drive.sprite(n, Vector3.ZERO, 23, 12, mat)
	for i in 3:
		var rim := MeshInstance3D.new()
		var hoop := TorusMesh.new()
		hoop.outer_radius = 2.562
		hoop.inner_radius = 2.409
		hoop.rings = 12
		hoop.ring_segments = 5
		rim.mesh = hoop
		rim.rotation = Vector3(i * PI / 2., i * .734, 0.)
		rim.material_override = m
		n.add_child(rim)
	return n


func angles() -> Vector3:
	return Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)


func populate() -> void:
	# A few composed landforms interrupt the rubble. The quiet end of the flight
	# has long sight lines to the wheels and the arriving convoy.
	var masses := [
		Vector4(103, 55, 13.7, 49),
		Vector4(-95, -64, 16., 46),
		Vector4(104, -54, 20.2, 46),
		Vector4(-188, 118, 24., 111),
		Vector4(12, -111, 25.3, 71),
		Vector4(-75, 39, 26.8, 47),
		Vector4(87, -27, 28.3, 47),
		Vector4(-119, 78, 29.7, 77),
		Vector4(38, 112, 31., 69),
		Vector4(-78, -41, 32.5, 43),
		Vector4(122, -32, 34.5, 86),
		Vector4(-102, 74, 36.2, 59),
		Vector4(74, 52, 39., 38),
		Vector4(-128, -52, 41., 88),
		Vector4(208, 90, 44., 91),
		Vector4(64, -124, 47., 79),
		Vector4(-84, 5, 49.4, 46),
		Vector4(116, 49, 52., 70),
		Vector4(-164, -89, 55.1, 68),
		Vector4(46, 112, 57.7, 69),
		Vector4(-117, 66, 61., 76),
		Vector4(214, -107, 65., 141),
		Vector4(-152, 68, 70., 68),
		Vector4(88, 92, 73., 51),
		Vector4(-104, -94, 76., 39)
	]
	for i in masses.size():
		var a: Vector4 = masses[i]
		var position0 := mark(a.z, Vector3(a.x, a.y, 0)).origin
		var spin := Vector3(.005, .012, .003) * (1 if i % 2 else -1)
		stones.place(position0, a.w, i + 1, angles(), spin)
	for j in 9:
		var z := 315. + j * 285.
		var area := Node3D.new()
		add_child(area)
		area.position = centre(z)
		zones.append(area)
		var flotsam: Array[Transform3D] = []
		var density := 1.45 if j in [2, 3] else (.52 if j >= 7 else .84)
		for i in int(54 * density):
			var a := rng.randf() * TAU
			var r := 2.02 + pow(rng.randf(), 2.7) * 26.
			var spread := 52. + r + rng.randf_range(0., 149.)
			var pos := Vector3(cos(a) * spread, sin(a) * spread * .796, 0.)
			var p := frame(z + rng.randf_range(-100., 185.)) * pos
			var tumble := Vector3(.024, .061, .038) * cos(float(i)) if r > 7. else Vector3.ZERO
			stones.place(p, r, i + 2 * j, angles(), tumble)
		for i in int(1190 * density):
			var d := z + rng.randf_range(-104., 185.)
			var x := rng.randf_range(-504., 504.)
			var h := -.31 * x - 83. + rng.randfn(0, 25.)
			if i % 3 == 1:
				h = sin(float(i) + d * .001) * 151.
			if absf(x) < 45. and absf(h) < 37.:
				continue
			var radius := .17 + pow(rng.randf(), 3.) * 3.51
			var p := frame(d) * Vector3(x, h, 0) - area.position
			var scale0 := Vector3(radius, radius * rng.randf_range(.49, 1.13), radius * .84)
			flotsam.append(Transform3D(Basis.from_euler(angles()).scaled_local(scale0), p))
		var belt := Field.flecks(flotsam)
		area.add_child(belt)
		belts.append(belt)


func quality(economy: bool) -> void:
	sky.sky.set_shader_parameter("economy", economy)
	stones.quality(economy)
	for belt in belts:
		belt.multimesh.visible_instance_count = int(belt.multimesh.instance_count * .39) if economy else -1


func advance(run: Escort, cam: Camera3D, dt: float) -> void:
	sky.position = cam.global_position
	sky.set_time(run.elapsed)
	stones.animate(dt)
	for part in zones:
		var delta := part.position.z - run.distance
		part.visible = delta >= -238. and delta < 1020.
	for ring in gates:
		var delta := ring.position.z - run.distance
		ring.visible = delta >= -60. and delta < 1100.
		ring.rotation.z = run.elapsed * .092
	for port in terminals:
		var delta := port.position.z - run.distance
		port.visible = delta >= -250. and delta < 1520.
		port.wheel.rotation.z = run.elapsed * .048
	for i in salvage.size():
		# Once hit, an obstacle breaks up in the player's wake instead of
		# passing through the trailing camera a fraction of a second later.
		hazards[i].visible = (run.broken & (1 << i)) == 0
		var pickup := salvage[i]
		pickup.visible = not (run.collected & (1 << i)) and absf(pickup.position.z - run.distance) < 280.
		pickup.rotation = Vector3(run.elapsed * .71, run.elapsed * 1.41, i + run.elapsed * .565)
