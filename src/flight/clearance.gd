extends RefCounted

## Ship-centre clearance volumes in course units. Check against the same transforms
## used for drawing. Even the fastest loadout travels <1.4 units in one physics step.
const BAY_MIN := Vector3(-16.8, -5.6, -34.)
const BAY_MAX := Vector3(16.8, 17.9, 34.)
var walls: Array[AABB] = []
var rings: Array[Vector4] = []
var habitats: Array[Transform3D] = []
var slips: Array[Vector4] = []


func bay(origin: Vector3, inbound: bool) -> void:
	var half_depth := 36. if inbound else 45.
	var extent := 44. if inbound else 31.
	var front := -half_depth - (11. if inbound else 3.)
	var back := half_depth + 3.
	var depth := back - front
	slips.append(Vector4(origin.x, origin.y, origin.z, half_depth if inbound else -half_depth))
	for s in [-1., 1.]:
		var x := BAY_MAX.x if s > 0 else -extent
		walls.append(AABB(origin + Vector3(x, -14., front), Vector3(extent - BAY_MAX.x, 43., depth)))
	walls.append(AABB(origin + Vector3(-extent, -19., front), Vector3(2. * extent, 19. + BAY_MIN.y, depth)))
	walls.append(
		AABB(origin + Vector3(-extent, BAY_MAX.y, front), Vector3(2. * extent, 32. - BAY_MAX.y, depth))
	)
	var door := half_depth - 10. if inbound else -half_depth - 4.
	walls.append(AABB(origin + Vector3(-extent, -14., door), Vector3(2. * extent, 43., 14.)))


func beacon(origin: Vector3, radius: float) -> void:
	rings.append(Vector4(origin.x, origin.y, origin.z, radius))


func blocks(p: Vector3) -> bool:
	for wall in walls:
		if wall.has_point(p):
			return true
	for ring in rings:
		if absf(p.z - ring.z) > 4.5:
			continue
		var d := Vector2(p.x - ring.x, p.y - ring.y).length()
		if absf(d - ring.w) <= 4.:
			return true
	for inverse in habitats:
		var q := inverse * p
		var z := absf(q.z)
		if z > 81.:
			continue
		var r := Vector2(q.x, q.y).length()
		if r < 14. or (r < 23. and z < 44.) or (r < 27. and z < 22.):
			return true
		if z < 15. and r > 75. and r < 100.:
			return true
	return false


func camera(desired: Vector3, ship: Vector3) -> Vector3:
	# Keep the chase camera on the same side of the bulkhead as the ship.
	for slip in slips:
		var center := Vector3(slip.x, slip.y, slip.z)
		var local := ship - center
		var arm := desired - center
		if absf(local.z) > absf(slip.w) + 26. or absf(arm.z) > absf(slip.w) + 27.:
			continue
		if absf(local.x) > BAY_MAX.x or local.y < BAY_MIN.y or local.y > BAY_MAX.y:
			continue
		if absf(arm.z) > absf(slip.w) and arm.z * slip.w < 0.:
			continue
		arm.x = clampf(arm.x, -18.2, 18.2)
		arm.y = clampf(arm.y, -6.5, 19.4)
		arm.z = minf(arm.z, slip.w - 6.) if slip.w > 0 else maxf(arm.z, slip.w + 6.)
		return center + arm
	return desired
