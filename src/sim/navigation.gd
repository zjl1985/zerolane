extends RefCounted
## Plan on a destination change, not per frame. All six landmarks have direct
## line of sight to each other. A custom route can require a detour at each end.
const Clearance = preload("res://src/flight/clearance.gd")
const PADDING := 10.
var terrain: Array[Vector4]
var facilities: Clearance
var requested := Vector3.INF
var reachable := true
var bends: Array[Vector3] = []
var via: bool:
	get:
		return not bends.is_empty()


func setup(rocks: Array[Vector4], buildings: Clearance) -> void:
	terrain = rocks
	facilities = buildings


# A positive radius marks the nearest blocking object along the segment.
func first(a: Vector3, b: Vector3) -> Vector4:
	var hit := Vector4.ZERO
	var length := a.distance_to(b)
	var best := length + 1.
	for rock in terrain:
		var centre := Vector3(rock.x, rock.y, rock.z)
		var near := Geometry3D.get_closest_point_to_segment(centre, a, b)
		var depth := a.distance_to(near)
		var extra := clampf(depth * .21, 2.5, 14.)
		if near.distance_squared_to(centre) < (rock.w + extra) * (rock.w + extra) and depth - rock.w < best:
			hit = rock
			best = maxf(0., depth - rock.w)
	# The station rings and spokes use the same collision checks as free flight.
	var count := maxi(1, ceili(length / 3.5))
	for i in count:
		var point := a.lerp(b, float(i + 1) / count)
		var depth := point.distance_to(a)
		if depth > best:
			break
		if facilities.blocks(point, minf(PADDING, depth * .2)):
			return Vector4(point.x, point.y, point.z, 32.)
	return hit


func candidates(a: Vector3, b: Vector3, hit: Vector4) -> Array[Vector3]:
	var points: Array[Vector3] = []
	if hit.w <= 0.:
		return points
	var centre := Vector3(hit.x, hit.y, hit.z)
	var axis := (b - a).normalized()
	if axis.is_zero_approx():
		return points
	# Facility hits are sampled on the segment. Tiny floating-point residuals
	# here must not be normalized into a direction parallel to that segment.
	var shift := (a - centre).slide(axis)
	if shift.length_squared() < .01:
		shift = axis.cross(Vector3.RIGHT if absf(axis.y) > .9 else Vector3.UP)
	shift = shift.normalized()
	for ring in [1.32, 2.15, 3.8, 6.2]:
		for i in 12:
			var dir := shift.rotated(axis, i * TAU / 12.)
			points.append(centre + dir * (hit.w * ring + 24.))
	return points


func plot(a: Vector3, b: Vector3) -> void:
	requested = b
	bends.clear()
	reachable = true
	var hit := first(a, b)
	if hit.w <= 0.:
		return
	var cost := INF
	var near: Array[Vector3] = []
	for v in candidates(a, b, hit):
		var distance := a.distance_to(v) + b.distance_to(v)
		if distance >= cost or a.distance_to(v) < 14.:
			continue
		if first(a, v).w != 0.:
			continue
		if first(v, b).w != 0.:
			near.append(v)
			continue
		bends.assign([v])
		cost = distance
	if via and cost <= a.distance_to(b) * 1.3:
		return
	# A second obstacle near the far end can hide the destination from every
	# candidate. Connect visible tangents from opposite ends of the route.
	for end in candidates(b, a, first(b, a)):
		var tail := end.distance_to(b)
		if tail < 14. or first(end, b).w != 0.:
			continue
		if first(a, end).w == 0. and a.distance_to(end) + tail < cost:
			cost = a.distance_to(end) + tail
			bends.assign([end])
		for start in near:
			var distance := a.distance_to(start) + start.distance_to(end) + tail
			if distance >= cost or start.distance_to(end) < 14.:
				continue
			if first(start, end).w == 0.:
				bends.assign([start, end])
				cost = distance
	reachable = via


func next(p: Vector3, goal: Vector3) -> Vector3:
	if requested.distance_to(goal) > 24.:
		plot(p, goal)
	if via and p.distance_to(bends[0]) < 8.:
		bends.pop_front()
	return bends[0] if via else goal
