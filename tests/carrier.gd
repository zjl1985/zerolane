extends SceneTree

## Exercise the actual scene and control handlers, including a purchase funded
## by a cleared operation. Nothing here writes to the pilot's career file.
const Dock = preload("res://src/view/dock.gd")
const Ledger = preload("res://src/sim/ledger.gd")
const Escort = preload("res://src/sim/escort.gd")
const FlightPlan = preload("res://src/mission/checkride.gd")
var bay := Dock.new()


func _initialize() -> void:
	call_deferred("run")


func press(code: int, down: bool = true, through_input: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.pressed = down
	ev.keycode = code
	if through_input:
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
	else:
		bay._input(ev)


func point(at: Vector2, down: bool = true) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	ev.position = at
	bay._input(ev)


func touch(at: Vector2, idx: int, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.position = at
	ev.index = idx
	ev.pressed = down
	bay._input(ev)


func verify_legacy() -> void:
	var book := Ledger.new()
	book.path = "user://legacy-%d.json" % Time.get_ticks_usec()
	var legacy := {
		"port": 0, "version": 1, "trips": 6, "order": -1, "credits": 5019, "equipment": [false, true, false]
	}
	var file := FileAccess.open(book.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	assert(book.restore() and book.credits == 5019 and book.frame == 0 and book.trips == 6)
	assert(book.escorts == 0 and not book.purchased and book.drive_level == 0)
	legacy.frame = 1
	file = FileAccess.open(book.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	assert(not book.restore())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(book.path))
	book.path = "user://unwritable-missing-dir/shop.json"
	assert(book.change_ship([true, true, true]) != "" and book.frame == 0 and book.credits == 5019)


func run() -> void:
	verify_legacy()
	bay.ledger.path = "user://carrier-test-%d.json" % Time.get_ticks_usec()
	root.add_child(bay)
	bay.config = [true, true, true]
	bay.refresh()
	press(KEY_H)
	assert(bay.manual.visible and not bay.hud.visible)
	press(KEY_TAB)
	assert(bay.manual.page == 1)
	press(KEY_RIGHT)
	assert(bay.manual.page == 2 and not bay.manual.licenses.visible)
	press(KEY_RIGHT)
	assert(bay.manual.licenses.visible and "Godot" in bay.manual.licenses.text)
	press(KEY_ESCAPE)
	assert(not bay.manual.visible and bay.hud.visible)
	press(KEY_B)
	assert(bay.preview_frame() == 1 and not bay.ledger.purchased and bay.ship.model == 1)
	press(KEY_B)
	assert(bay.ledger.credits == 2400 and not bay.ledger.purchased)
	press(KEY_ESCAPE)
	point(bay.hud.section(bay.Page.CONTRACT).get_center())
	point(Vector2(837, 711))
	var job := bay.mission
	job.set_physics_process(false)
	assert(job and not job.test_flight and job.stage.cam.current and not bay.ship.visible)
	for i in 419:
		job.simulate()
	job._process(0.)
	var first := job.run.contacts[0]
	var screen := job.stage.screen(first.pos)
	point(screen, true)
	job.simulate()
	assert(job.run.fired == 1 and job.aim_id == first.id)
	point(screen, false)
	press(KEY_E)
	job.simulate()
	assert(job.run.guard > 0.)
	press(KEY_ESCAPE)
	assert(job.hud.stopped)
	var frozen := job.run.ticks
	job._physics_process(1. / 60.)
	assert(job.run.ticks == frozen)
	press(KEY_ESCAPE)
	touch(Vector2(190, 627), 0, true)
	touch(Vector2(1322, 508), 1, true)
	for i in 14:
		job.simulate()
	assert(job.run.fired > 1 and job.run.player.x < 0.)
	touch(Vector2(190, 627), 0, false)
	touch(Vector2(1322, 508), 1, false)
	assert(job.pad_index < 0 and job.trigger_index < 0)
	for i in 2600:
		job.simulate()
		if job.run.ended() and job.result_delay == 0.:
			break
	assert(job.run.phase == Escort.Phase.LOST and bay.ledger.credits == 2400)
	press(KEY_ENTER)
	job = bay.mission
	job.set_physics_process(false)
	assert(job.run.ticks == 0 and job.run.convoy == 100)
	await process_frame
	var pilot := FlightPlan.new()
	var shooting := false
	while job.run.ticks < 7500 and not job.run.ended():
		pilot.controls(job.run)
		if shooting != pilot.trigger:
			shooting = pilot.trigger
			press(KEY_SPACE, shooting, true)
		if pilot.deflect:
			press(KEY_E)
		# Only the left stick is supplied directly. Aim, fire, priority, route,
		# incoming hits and mission completion all use the playable scene.
		job.pad_index = 0
		job.hud.pad = -pilot.stick
		job.simulate()
		if job.run.ticks % 90 == 0:
			job._process(0.)
			await process_frame
	press(KEY_SPACE, false, true)
	print(
		"Campaign via input ",
		Escort.Phase.keys()[job.run.phase],
		" / ",
		job.run.kills,
		" / ",
		job.run.payout()
	)
	assert(job.run.accepted and job.run.phase == Escort.Phase.CLEARED)
	for i in 24:
		job.simulate()
	press(KEY_ENTER)
	assert(bay.mission == null and bay.ship.visible and bay.camera.current)
	var credits := bay.ledger.credits
	assert(credits > Ledger.Fleet.PRICE and bay.ledger.port == 1)
	press(KEY_B)
	press(KEY_B)
	assert(bay.ledger.frame == 1 and bay.ledger.purchased and bay.ship.model == 1)
	credits -= Ledger.Fleet.PRICE
	for i in 2:
		press(KEY_B)
		press(KEY_B)
		assert(bay.ledger.credits == credits)
	var saved := Ledger.new()
	saved.path = bay.ledger.path
	assert(saved.restore() and saved.frame == 1 and saved.escorts == 1 and saved.credits == credits)
	press(KEY_E)
	assert(bay.mission.stage.ship.model == 1)
	press(KEY_ESCAPE)
	press(KEY_Q)
	press(KEY_ENTER)
	assert(bay.flight.ship.model == 1)
	press(KEY_ESCAPE)
	assert(bay.camera.current and bay.ship.visible)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(bay.ledger.path))
	await process_frame
	print("Pause, flight input, defeat, replay, return, purchase, switching, legacy save and reload passed")
	quit()
