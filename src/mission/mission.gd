extends Node3D

## Owns input translation and the mission lifetime. The checkride replaces only
## the controller; mission state, effects, camera and instruments are identical.
const Ledger = preload("res://src/sim/ledger.gd")
const Escort = preload("res://src/sim/escort.gd")
const Checkride = preload("res://src/mission/checkride.gd")
const Stage = preload("res://src/mission/scene.gd")
const Display = preload("res://src/mission/hud.gd")
const Lens = preload("res://src/ui/optics.gd")
signal leave(restart: bool)
signal settings(key: int)
var stage := Stage.new()
var hud := Display.new()
var optics := Lens.new()
var run: Escort
var ledger: Ledger
var config: Array
var test_flight: Checkride
var read_only := false
var button := false
var pending := false
var aim_id := -1
var focus_id := -1
var pad_index := -1
var tap_index := -1
var trigger_index := -1
var drawn_tick := -1
var result_delay := 0.
var dirty := true
var returning := false
var finish_time := 0.
var enabled := false
var mix := preload("res://src/audio/mix.gd").new()
var ambience := preload("res://src/flight/sound.gd").new()


func start(book: Ledger, modules: Array, locked: bool, autoplay: bool = false) -> void:
	ledger = book
	config = modules.duplicate()
	read_only = locked
	run = Escort.new(config, ledger.drive_level, ledger.frame)
	run.initialise_rack(ledger.ranks, ledger.weapon)
	hud.pilot_name = ledger.Fleet.CALLSIGNS[ledger.frame]
	hud.stage = stage
	hud.run = run
	hud.origin = ledger.PORTS[ledger.port]
	hud.destination = ledger.PORTS[1 - ledger.port]
	if autoplay:
		test_flight = Checkride.new()
	add_child(stage)
	stage.build(config, ledger.port, ledger.frame)
	stage.space.quality(hud.low)
	stage.render(run)
	add_child(optics)
	add_child(hud)
	add_child(ambience)
	add_child(mix)
	mix.score(true)
	enabled = true
	cursor()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func cursor() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if hud.stopped or run.ended() else Input.MOUSE_MODE_HIDDEN


func release_controls() -> void:
	button = false
	pending = false
	hud.pad = Vector2.ZERO
	pad_index = -1
	tap_index = -1
	trigger_index = -1


func pause_mission(value: bool) -> void:
	if run.ended():
		return
	hud.stopped = value
	release_controls()
	ambience.stream_paused = value
	mix.hold(value)
	dirty = true
	cursor()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and enabled and not test_flight:
		pause_mission(true)


func settle() -> void:
	if run.phase == Escort.Phase.LOST:
		hud.prompt = "未扣除信用点，重新出击可再次挑战。"
	elif test_flight:
		hud.prompt = "自动试飞    /    未写入生涯存档"
	elif read_only:
		hud.prompt = "只读模式    /    本次报酬未保存"
	elif ledger.deliver(run, config):
		hud.saving = false
		hud.prompt = "已入账    /    余额  %d CR    ·    最高报酬  %d CR" % [ledger.credits, ledger.best]
	else:
		hud.saving = true
		hud.prompt = "保存失败。可重试，或按 Q 放弃本次报酬。"
	dirty = true


func finish(restart: bool) -> void:
	if returning:
		return
	returning = true
	leave.emit(restart)


func cycle() -> void:
	var ids: Array[int] = []
	for c in run.contacts:
		if not c.barrier:
			ids.append(c.id)
	if ids.is_empty():
		return
	focus_id = ids[(ids.find(hud.target) + 1) % ids.size()]
	hud.manual = false


func touch(event: InputEvent) -> void:
	hud.touched = true
	if event is InputEventScreenTouch:
		if event.pressed:
			var p: Vector2 = event.position
			if Display.BURST.has_point(p):
				pending = true
			elif Display.HOLD.distance_to(p) < 85.:
				trigger_index = event.index
				hud.manual = false
			elif p.x < 440 and p.y > 390:
				pad_index = event.index
				hud.pad = ((p - Display.STICK) / 64.).limit_length()
			else:
				tap_index = event.index
				hud.pointer = p
				hud.manual = true
		else:
			if event.index == pad_index:
				pad_index = -1
				hud.pad = Vector2.ZERO
			if event.index == tap_index:
				tap_index = -1
			if event.index == trigger_index:
				trigger_index = -1
	elif event is InputEventScreenDrag:
		if event.index == pad_index:
			hud.pad = ((event.position - Display.STICK) / 64.).limit_length()
		if event.index == tap_index:
			hud.pointer = event.position


func control(event: InputEvent) -> void:
	if not enabled or returning or test_flight:
		return
	var key := 0
	var press := Vector2(-1000., -1000.)
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.keycode
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		press = event.position
	if event is InputEventScreenTouch and event.pressed:
		press = event.position
	if event is InputEventMouseMotion:
		hud.pointer = event.position
		dirty = true
	if key in [KEY_M, KEY_V]:
		settings.emit(key)
		return
	if run.ended():
		if result_delay > 0.:
			return
		if key == KEY_ENTER or Display.CONTINUE.has_point(press):
			if hud.saving:
				settle()
			else:
				finish(run.phase == Escort.Phase.LOST)
		elif (
			key in [KEY_ESCAPE, KEY_Q]
			or (Display.REPLAY.has_point(press) and (hud.saving or run.phase == Escort.Phase.LOST))
		):
			finish(false)
		elif not hud.saving and (key == KEY_R or Display.REPLAY.has_point(press)):
			finish(true)
		return
	if hud.stopped:
		if key in [KEY_ESCAPE, KEY_P, KEY_ENTER] or Display.RESUME.has_point(press):
			pause_mission(false)
		elif key == KEY_R or Display.RETRY.has_point(press):
			finish(true)
		elif key == KEY_Q or Display.LEAVE.has_point(press):
			finish(false)
		elif Rect2(483, 613, 180, 52).has_point(press):
			settings.emit(KEY_M)
		elif Rect2(736, 613, 219, 52).has_point(press):
			settings.emit(KEY_V)
		return
	if key in [KEY_P, KEY_ESCAPE] or Display.PAUSE.has_point(press):
		pause_mission(true)
		return
	var scroll := 0
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll = 1
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll = -1
	if key in [KEY_1, KEY_2, KEY_3] or scroll != 0 or Display.ARM.has_point(press):
		var prev := run.rack.selected
		if key != 0:
			run.select_weapon(key - KEY_1)
		else:
			run.rack.cycle(scroll if scroll else 1)
		if prev != run.rack.selected:
			mix.play("switch")
		return
	if key == KEY_TAB:
		cycle()
	if key == KEY_E:
		pending = true
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		touch(event)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			pending = true
		if event.button_index == MOUSE_BUTTON_LEFT:
			button = event.pressed
			hud.manual = true
			hud.pointer = event.position
	elif event is InputEventMouseMotion:
		hud.manual = true


func player_controls() -> void:
	var direction := Vector2(
		(
			float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
			- float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
		),
		(
			float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
			- float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		)
	)
	if pad_index >= 0:
		direction = -hud.pad
	var assisted := Input.is_key_pressed(KEY_SPACE) or trigger_index >= 0
	if assisted:
		hud.manual = false
	var held := button or tap_index >= 0 or assisted
	var point := Vector3(0, 0, 135)
	if hud.manual:
		point = stage.aim_point(hud.pointer)
		aim_id = stage.in_sights(run, hud.pointer, 1.85 if hud.touched else 1.27)
	else:
		var lock := run.contact(focus_id)
		if not lock or lock.barrier:
			focus_id = run.priority()
		aim_id = focus_id
	run.step(direction, held, aim_id, pending, point)
	pending = false


func simulate() -> void:
	if run.ended():
		if result_delay > 0.:
			stage.fx.animate(run, Escort.STEP)
			result_delay = maxf(0., result_delay - Escort.STEP)
			if result_delay <= 0.:
				cursor()
			dirty = true
		else:
			finish_time += Escort.STEP
		return
	if test_flight:
		test_flight.controls(run)
		aim_id = test_flight.target
		run.step(test_flight.stick, test_flight.trigger, aim_id, test_flight.deflect)
	else:
		player_controls()
	stage.tick(run)
	hud.target = aim_id
	hud.event_messages()
	mix.cues(run, hud.comms)
	ambience.pitch_scale = .77 + .59 * run.speed / Escort.BASE_SPEED
	ambience.volume_db = -15. + run.speed * .139
	if run.ended():
		settle()
		release_controls()
		result_delay = .74 if run.phase == Escort.Phase.LOST else .28
		ambience.volume_db = -19


func _physics_process(_dt: float) -> void:
	if not enabled or returning or hud.stopped:
		return
	simulate()


func _process(_dt: float) -> void:
	if not enabled or returning:
		return
	if dirty or drawn_tick != run.ticks:
		if not hud.stopped:
			stage.render(run)
			drawn_tick = run.ticks
		var modal := hud.stopped or (run.ended() and result_delay <= 0.)
		hud.visible = result_delay <= 0.
		optics.visible = not hud.low or modal
		if optics.visible:
			optics.adjust(0., stage.fx.impact, stage.fx.recover, .34 if modal else 0., 1.17 if modal else 0.)
		hud.queue_redraw()
		dirty = false
