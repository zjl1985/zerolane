extends SceneTree
const Dock = preload("res://src/view/dock.gd")
const Sector = preload("res://src/sim/sector.gd")
const Ledger = preload("res://src/sim/ledger.gd")
var bay := Dock.new()


func _initialize() -> void:
	call_deferred("scenario")


func press(code: int, down: bool = true, held: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	if held:
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	else:
		bay._input(event)


func click(p: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = p
		event.pressed = down
		bay._input(event)


func touch(p: Vector2, idx: int = 0, down: bool = true) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = down
	event.position = p
	event.index = idx
	bay._input(event)


func scenario() -> void:
	bay.ledger.path = "user://patrol-%d.json" % Time.get_ticks_usec()
	root.add_child(bay)
	assert(bay.hud.tab == bay.Page.SECTOR)
	click(bay.hud.ARMORY.get_center())
	assert(bay.armory.visible and not bay.hud.visible)
	click(bay.armory.row(1).get_center())
	click(bay.armory.EQUIP.get_center())
	assert(bay.ledger.weapon == 1 and bay.ledger.credits == 1450)
	press(KEY_ESCAPE)
	click(bay.hud.ACTION.get_center())
	var job := bay.patrol
	job.set_physics_process(false)
	assert(job.run.rack.selected == 1 and job.stage.cam.current)
	press(KEY_3)
	assert(job.run.rack.selected == 1)
	press(KEY_1)
	assert(job.run.rack.selected == 0)
	press(KEY_R)
	assert(job.run.mode == Sector.Power.ATTACK)
	press(KEY_V)
	assert(job.hud.low == bay.low)
	press(KEY_V)
	press(KEY_P)
	assert(job.hud.stopped)
	job._physics_process(Sector.STEP)
	assert(job.run.ticks == 0)
	press(KEY_P)
	press(KEY_C)
	job._physics_process(Sector.STEP)
	assert(job.chart.visible and job.run.ticks == 0)
	click(Vector2(561., 609.))
	assert(job.chart.selected == Sector.NodeId.PIN)
	touch(job.chart.RAISE.get_center())
	touch(job.chart.RAISE.get_center(), 0, false)
	assert(job.chart.pin.y == 20. and job.chart.preview.via)
	assert(job.run.pin == Vector3.INF and job.run.navigator.bends.is_empty())
	press(KEY_N)
	var old := job.run.pin
	assert(job.run.location == Sector.NodeId.PIN and job.run.destination().is_equal_approx(old))
	assert(not job.run.guidance)
	press(KEY_G)
	assert(job.run.guidance and job.run.navigator.via)
	press(KEY_C)
	press(KEY_PAGEDOWN)
	assert(job.chart.pin.y == 0.)
	press(KEY_ESCAPE)
	assert(job.run.guidance and job.run.pin == old)
	press(KEY_C)
	var rock := job.run.rocks[0]
	job.chart.pin = Vector3(rock.x, rock.y, rock.z)
	press(KEY_G)
	assert(job.chart.visible and job.run.pin == old)
	press(KEY_2)
	press(KEY_N)
	assert(job.run.location == Sector.NodeId.WRECK and not job.run.guidance)
	click(job.hud.GUIDE.get_center())
	for i in 1600:
		job.simulate()
		if job.run.caches == 4:
			break
	assert(job.run.caches == 4 and job.run.fired == 0 and bay.ledger.credits == 1450)
	click(job.hud.CHART.get_center())
	click(job.chart.row(5).get_center())
	click(job.chart.GUIDE.get_center())
	for i in 1600:
		job.simulate()
		if job.run.can_dock():
			break
	assert(job.run.can_dock())
	click(job.hud.DOCK.get_center())
	for i in 30:
		job.simulate()
	assert(job.run.accepted and bay.ledger.port == 1 and bay.ledger.credits == 2150)
	press(KEY_ENTER)
	assert(not bay.patrol and bay.camera.current)
	press(KEY_K)
	press(KEY_U)
	assert(bay.ledger.ranks == [1, 2, 0] and bay.ledger.credits == 550)
	press(KEY_K)
	press(KEY_F)
	job = bay.patrol
	job.set_physics_process(false)
	touch(job.hud.STICK + Vector2(66., 0.), 2)
	touch(job.hud.GAS.get_center(), 3)
	touch(job.hud.PARRY.get_center(), 4)
	for i in 26:
		job.simulate()
	assert(job.run.orientation.z.x > .31 and job.run.guard > 0. and job.run.speed > 28.)
	for i in [2, 3, 4]:
		touch(Vector2.ZERO, i, false)
	touch(job.hud.slot(0).get_center())
	assert(job.touches.is_empty() and job.run.rack.selected == 0 and job.run.fired == 0)
	touch(job.hud.PAUSE.get_center())
	touch(job.hud.RETRY.get_center())
	job = bay.patrol
	job.set_physics_process(false)
	assert(job.run.ticks == 0 and job.run.rack.selected == 1)
	press(KEY_C)
	press(KEY_1)
	press(KEY_ENTER)
	for i in 1300:
		job.simulate()
		if job.run.lock_id >= 0:
			break
	assert(job.run.lock_id >= 0)
	press(KEY_SPACE, true, true)
	for i in 1200:
		job.simulate()
		if job.run.kills >= 2:
			break
	press(KEY_SPACE, false, true)
	assert(job.run.kills >= 2 and job.run.fired > 0 and job.run.bounty >= 330)
	press(KEY_ESCAPE)
	press(KEY_Q)
	assert(not bay.patrol and bay.ledger.credits == 550)
	press(KEY_E)
	assert(bay.mission.run.rack.selected == 1 and bay.mission.run.rack.damage() == 6)
	press(KEY_1)
	assert(bay.mission.run.rack.selected == 0)
	press(KEY_ESCAPE)
	press(KEY_Q)
	press(KEY_T)
	press(KEY_F)
	job = bay.patrol
	job.set_physics_process(false)
	assert(job.run.order == 0 and job.run.location == 0 and bay.ledger.credits == 244)
	press(KEY_G)
	for i in 2100:
		job.simulate()
		if job.run.can_dock():
			break
	assert(job.run.can_dock())
	press(KEY_F)
	for i in 30:
		job.simulate()
	assert(job.run.delivered() and job.run.accepted)
	press(KEY_ENTER)
	assert(bay.ledger.order == -1 and bay.ledger.credits == 694 and bay.ledger.trips == 1)
	var saved := Ledger.new()
	saved.path = bay.ledger.path
	assert(
		(
			saved.restore()
			and saved.patrols == 2
			and saved.takedowns == 0
			and saved.credits == 694
			and saved.weapon == 1
		)
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saved.path))
	await process_frame
	print("Dock and sector controls, shop, chart, touch, guidance, salvage, payment, replay and abort passed")
	quit()
