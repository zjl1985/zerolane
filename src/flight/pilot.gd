extends RefCounted

# Five metres per scene unit. The ship faces local +Z.
const GATES := [Vector3(0, 0, 75), Vector3(42, 11, 224), Vector3(-19, -4, 405)]
var gates := GATES.duplicate()
var berth := Vector3(-28, -5, 555)
var freight := false
var home_port := 0
var recovering := false


func route(origin: int) -> void:
	freight = true
	home_port = origin
	if origin == 1:
		for i in gates.size():
			gates[i].x *= -1
			gates[i].y *= -1
		berth.x *= -1
		berth.y *= -1


var pos := Vector3.ZERO
var yaw := 0.0
var elevation := 0.0
var bank := 0.0
var speed := 0.0
var elapsed := 0.0
var next := 0
var limit := 48.0
var agility := 1.0


func forward() -> Vector3:
	return Vector3(sin(yaw) * cos(elevation), sin(elevation), cos(yaw) * cos(elevation))


func guidance() -> Vector2:
	if next == gates.size() and not freight:
		return Vector2(.38, .15)
	var delta: Vector3 = target() - pos
	var heading := wrapf(atan2(delta.x, delta.z) - yaw, -PI, PI)
	return Vector2(heading, asin(delta.normalized().y) - elevation) * 3.2


func step(dt: float, steering: Vector2, throttle: float, brake: bool) -> void:
	var turn := clampf(steering.x, -1, 1)
	yaw += turn * .77 * agility * dt
	elevation = clampf(elevation + clampf(steering.y, -1, 1) * .57 * dt, -1.22, 1.22)
	bank = lerpf(bank, turn * .87, 1 - exp(-4.0 * dt))
	speed = move_toward(speed, 0, dt * 32) if brake else clampf(speed + dt * throttle * 14, 0, limit)
	var previous := pos
	pos += forward() * dt * speed
	if next < gates.size():
		elapsed += dt
		var gate: Vector3 = gates[next]
		if previous.z < gate.z and pos.z >= gate.z:
			var fraction := (gate.z - previous.z) / (pos.z - previous.z)
			var crossing := previous.lerp(pos, fraction)
			if crossing.distance_to(gate) < 13:
				next += 1


func target() -> Vector3:
	return gates[next] if next < gates.size() else berth


func docking_range() -> float:
	return pos.distance_to(berth)


func can_dock() -> bool:
	return next == gates.size() and docking_range() <= 12 and speed <= 2.0


func assist(dt: float) -> void:
	if next == gates.size() and not freight:
		step(dt, Vector2.ZERO, 0., true)
		return
	var distance := pos.distance_to(target())
	# Get back onto the approach side after a missed gate.
	if next < gates.size():
		var gate: Vector3 = gates[next]
		if pos.z >= gate.z or (pos.z > gate.z - 14. and distance > 19.):
			recovering = true
	if recovering and next < gates.size():
		var behind: Vector3 = gates[next] - Vector3.BACK * 45
		var delta: Vector3 = pos - gates[next]
		if delta.z > 4.5 and Vector2(delta.x, delta.y).length() > 10.:
			behind = gates[next] + Vector3.BACK * 24.
		var offset := behind - pos
		if offset.length() < 8:
			recovering = false
		var turn := wrapf(atan2(offset.x, offset.z) - yaw, -PI, PI)
		step(
			dt, Vector2(turn, asin(offset.normalized().y) - elevation) * 3, 1, absf(turn) > .65 or speed > 10
		)
		return
	var desired := limit
	# Leave enough room to turn towards the berth after the last beacon.
	if next == gates.size() - 1:
		var approach := minf(limit, 48. * agility)
		desired = lerpf(approach, limit, smoothstep(18., 92., distance))
	if next == gates.size():
		desired = minf(limit, sqrt(52 * maxf(0, distance - 6)))
	var controls := guidance()
	if absf(controls.x) > 2 or absf(controls.y) > 1.6:
		desired = minf(desired, 5)
	step(dt, controls, 1.0 if speed < desired else 0.0, speed > desired + .1)


func hit_rock(rocks: Array[Vector4]) -> bool:
	for rock in rocks:
		if absf(rock.z - pos.z) > rock.w + 2.5:
			continue
		var center := Vector3(rock.x, rock.y, rock.z)
		var offset := pos - center
		var radius := rock.w + 2.5
		if offset.length_squared() >= radius * radius:
			continue
		var normal := offset.normalized() if offset.length_squared() > 0.001 else -forward()
		pos = center + normal * (radius + .5)
		speed = 0
		return true
	return false
