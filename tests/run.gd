extends SceneTree

## Reproduce flight controls at different display cadences while stepping the
## same 60 Hz simulation. Also check clearances against the real course layout.
const Pilot = preload("res://src/flight/pilot.gd")
const Fleet = preload("res://src/sim/fleet.gd")
const Course = preload("res://src/flight/course.gd")
const STEP := 1. / 60.
var problems := 0


func check(condition: bool, context: String) -> void:
	if not condition:
		if problems < 8:
			printerr(context)
		problems += 1


func _initialize() -> void:
	call_deferred("verify")


func replay(fps: int) -> Pilot:
	var p := Pilot.new()
	var accumulator := 0
	var tick := 0
	for frame in 9 * fps:
		accumulator += 60
		while accumulator >= fps:
			accumulator -= fps
			p.step(STEP, Vector2(sin(tick * .012), cos(tick * .015)), float(tick >= 60), tick >= 390)
			tick += 1
			if tick == 60:
				check(p.pos == Vector3.ZERO, "idle drift")
			if tick == 82:
				check(p.speed > 0 and p.speed < p.limit, "throttle")
			if tick == 390:
				check(p.speed == p.limit, "cruise limit")
	check(p.speed == 0. and tick == 540, "brake / clock")
	return p


func fly(course: Course, p: Pilot, label: String) -> void:
	for tick in 2900:
		p.assist(STEP)
		if course.clearance.blocks(p.pos) or p.hit_rock(course.rocks):
			check(false, label + " collision at " + str(p.pos))
			return
		if p.freight and p.can_dock():
			return
		if not p.freight and p.next == 3 and p.speed == 0.:
			return
	check(false, label + " missed gate " + str(p.next) + " at " + str(p.pos))


func verify() -> void:
	var reference := replay(60)
	for fps in [24, 30, 75, 120, 144]:
		var p := replay(fps)
		check(reference.pos == p.pos and reference.bank == p.bank, "display-dependent motion at " + str(fps))
	for origin in 2:
		var course := Course.new()
		course.pilot = Pilot.new()
		course.pilot.route(origin)
		root.add_child(course)
		var bounds := course.clearance
		var berth := course.pilot.berth
		check(bounds.blocks(berth + Vector3(0, 0, 31.)), "rear bulkhead")
		check(bounds.blocks(Vector3(18, 0, 0)) and bounds.blocks(Vector3(0, -7, 0)), "slip wall")
		check(bounds.blocks(Vector3(17, 0, 75)) and not bounds.blocks(Vector3(0, 0, 75)), "guidance ring")
		check(bounds.blocks(course.port.position), "station hub")
		check(bounds.camera(Vector3(21, 26, 0), Vector3.ZERO).y < 20., "chase camera")
		for mask in 8:
			for drive in 4:
				for model in 2:
					var modules := [bool(mask & 1), bool(mask & 2), bool(mask & 4)]
					var stats := Fleet.stats(model, modules, drive)
					var p := Pilot.new()
					p.route(origin)
					p.limit = stats[1] / 5.
					p.agility = stats[2] / 64.
					fly(course, p, str([origin, mask, drive, model]))
		var missed := Pilot.new()
		missed.pos = Vector3(22, 0, 98)
		missed.route(origin)
		fly(course, missed, "rejoin")
		if origin == 0:
			fly(course, Pilot.new(), "empty test flight")
		course.free()
	if problems:
		printerr(problems, " failed course checks")
		quit(1)
		return
	print(
		"6 display rates, 128 freight approaches, missed beacons, free flight and structure contacts passed"
	)
	quit()
