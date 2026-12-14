extends SceneTree
## Godot Movie Maker captures 540 rendered frames for this flight, all in
## order. --shots takes samples of the same flight and both other interfaces.
const Dock = preload("res://src/view/dock.gd")
const Pilot = preload("res://tests/sector_pilot.gd")
const Sector = preload("res://src/sim/sector.gd")
const STAMPS := [
	5,
	88,
	157,
	174,
	213,
	240,
	258,
	295,
	307,
	368,
	399,
	426,
	467,
	550,
	631,
	673,
	699,
	719,
	733,
	745,
	805,
	857,
	940,
	968,
	1027,
	1079
]
var bay := Dock.new()
var pilot := Pilot.new()
var photos := false
var ready := false


func _initialize() -> void:
	photos = "--shots" in OS.get_cmdline_user_args()
	call_deferred("begin")


func take(label: String) -> void:
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_jpg("res://build/" + label + ".jpg", .965)
	assert(result == OK)
	print("Captured ", label)


func begin() -> void:
	bay.ledger.path = "user://preview-sector-%d.json" % Time.get_ticks_usec()
	root.add_child(bay)
	bay.set_process_input(false)
	bay.set_physics_process(false)
	if photos:
		await take("dock")
		bay.open_armory()
		bay.armory.choose(1)
		await take("workshop")
		bay.armory.hide()
		bay.close_armory()
	# This pilot has bought the second hull and two extra weapons. No save file
	# is read or created. The simulation and controls are unchanged.
	bay.config = Pilot.MODULES.duplicate()
	bay.ledger.ranks = Pilot.RANKS.duplicate()
	bay.ledger.frame = Pilot.FRAME
	bay.ledger.purchased = true
	bay.ledger.drive_level = Pilot.LEVEL
	bay.depart()
	var job := bay.patrol
	job.set_physics_process(false)
	job.set_process(false)
	job.hud.touched = false
	job._process(0.)
	ready = true
	if photos:
		await stills()


func advance() -> void:
	var job := bay.patrol
	job.simulate(pilot.controls(job.run))


func _process(_dt: float) -> bool:
	if photos or not ready:
		return false
	var job := bay.patrol
	if job.run.ticks >= 1080:
		assert(job.run.kills == 5 and job.run.fired > 0)
		assert(not FileAccess.file_exists(bay.ledger.path))
		print("Recorded ", job.run.elapsed, " s / ", job.run.kills, " kills / ", job.run.fired, " shots")
		ready = false
		bay.shutdown()
		return false
	for i in 2:
		advance()
	job._process(1. / 30.)
	return false


func stills() -> void:
	var job := bay.patrol
	job.pause_flight(true, true)
	job._process(0.)
	await take("chart")
	job.chart.choose_pin(Vector2(561., 609.))
	job.chart.control(InputEventKey.new(), KEY_PAGEUP, Vector2(-1., -1.))
	await take("waypoint")
	job.chart.choose_pin(Vector2(638., 357.))
	job.chart.queue_redraw()
	await take("waypoint-blocked")
	job.pick(-1, false)
	for tick in STAMPS:
		while job.run.ticks < tick:
			advance()
		job._process(0.)
		await take("patrol-%04d" % tick)
	assert(job.run.kills == 5 and not FileAccess.file_exists(bay.ledger.path))
	job.pause_flight(true)
	job._process(0.)
	await take("patrol-pause")
	job.pause_flight(false)
	job.hud.touched = true
	job._process(0.)
	await take("patrol-touch")
	bay.return_to_port()
	bay.ledger.port = 1
	bay.depart()
	job = bay.patrol
	job.set_physics_process(false)
	job.set_process(false)
	job._process(0.)
	await take("lunar")
	job.run.guide_to(Sector.NodeId.WRECK)
	while job.run.caches == 0 and job.run.ticks < 1100:
		job.simulate(Sector.Controls.new())
	job._process(0.)
	await take("salvage")
	bay.return_to_port()
	await process_frame
	quit()
