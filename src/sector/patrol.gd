extends Node3D
## Free flight controller. The simulator consumes only fixed-tick controls.
const Sector = preload("res://src/sim/sector.gd")
const Ledger = preload("res://src/sim/ledger.gd")
const Stage = preload("res://src/sector/stage.gd")
const Display = preload("res://src/sector/hud.gd")
const Chart = preload("res://src/sector/chart.gd")
signal leave(restart: bool)
signal settings(key: int)
var run: Sector
var ledger: Ledger
var config: Array
var stage := Stage.new()
var hud := Display.new()
var chart := Chart.new()
var mix := preload("res://src/audio/mix.gd").new()
var ambience := preload("res://src/flight/sound.gd").new()
var optics := preload("res://src/ui/optics.gd").new()
var read_only := false
var returning := false
var enabled := false
var dirty := true
var click_fire := false
var guard := false
var dock := false
var drawn_tick := -1
var result_delay := 0.
var touches: Dictionary = {}


func start(book: Ledger, modules: Array, locked: bool) -> void:
	ledger = book
	config = modules.duplicate()
	read_only = locked
	run = Sector.new(config, ledger.drive_level, ledger.frame, ledger.port)
	run.initialise_rack(ledger.ranks, ledger.weapon)
	ledger.manifest(run)
	hud.run = run
	hud.nameplate = ledger.Fleet.CALLSIGNS[ledger.frame]
	hud.stage = stage
	add_child(stage)
	stage.setup(run, config, ledger.frame)
	stage.space.quality(hud.low)
	stage.display(run)
	add_child(optics)
	add_child(hud)
	add_child(chart)
	chart.hide()
	chart.picked.connect(pick)
	add_child(ambience)
	add_child(mix)
	mix.score(true)
	enabled = true
	cursor()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func cursor() -> void:
	var visible0 := chart.visible or hud.stopped or run.ended() or panel_at(hud.pointer)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible0 else Input.MOUSE_MODE_HIDDEN


func clear_controls() -> void:
	touches.clear()
	click_fire = false
	guard = false
	dock = false
	hud.marker = Display.CENTER
	hud.pointer = Vector2(-1, -1)
	hud.pad = Vector2.ZERO
	hud.stick_mode = false
	hud.tracker = false
	dirty = true


func pause_flight(value: bool, map: bool = false) -> void:
	if run.ended():
		return
	clear_controls()
	hud.stopped = value and not map
	if value and map:
		chart.open(run)
	else:
		chart.hide()
	hud.visible = not chart.visible
	ambience.stream_paused = value
	mix.hold(value)
	cursor()


func pick(site: int, auto: bool) -> void:
	pause_flight(false)
	if site < 0:
		return
	run.location = site as Sector.NodeId
	if auto:
		run.guide_to(site)
	else:
		run.guidance = false
		run.show_message("航点已设置    /    " + Sector.LABELS[site])
	mix.play("switch")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and enabled and not chart.visible:
		pause_flight(true)


func settle() -> void:
	if run.phase == Sector.Phase.LOST:
		hud.prompt = "未结算的收益已丢失，原有信用点和装备保留。"
	elif read_only:
		hud.prompt = "只读模式    /    本次收益未保存"
	elif ledger.dock_sector(run, config):
		hud.saving = false
		if run.delivered():
			hud.prompt = "已交货    /    另返还货款 %d CR    ·    余额 %d CR" % [run.deposit, ledger.credits]
		elif run.order >= 0:
			hud.prompt = "已返航，货物仍在船上    ·    余额 %d CR" % ledger.credits
		else:
			hud.prompt = "已入账    /    余额  %d CR    ·    最高收益  %d CR" % [ledger.credits, ledger.best_sector]
	else:
		hud.saving = true
		hud.prompt = "存档失败。可重试，或按 Q 放弃收益，返回出发港。"
	dirty = true


func finish(restart: bool) -> void:
	if returning:
		return
	returning = true
	ambience.stop()
	mix.silence()
	leave.emit(restart)


func panel_at(p: Vector2) -> bool:
	if (
		Display.ENERGY.has_point(p)
		or Display.PAUSE.has_point(p)
		or Display.CHART.has_point(p)
		or Display.GUIDE.has_point(p)
	):
		return true
	if Display.DOCK.has_point(p) and run.can_dock():
		return true
	if Display.PARRY.has_point(p):
		return true
	for i in 3:
		if hud.slot(i).has_point(p):
			return true
	return false


func change_weapon(slot: int) -> void:
	if slot < 0 or slot >= 3:
		return
	if run.select_weapon(slot):
		mix.play("switch")
		run.show_message(
			(
				"%s    /    Lv.%d    ·    %d m"
				% [Sector.Arsenal.TITLES[slot], run.rack.levels[slot], Sector.Arsenal.DISTANCES[slot]]
			),
			1.45
		)
	else:
		run.show_message("尚未解锁    /    靠港后前往武器工坊")
	dirty = true


func control(event: InputEvent) -> void:
	if not enabled or returning:
		return
	var key := 0
	var press := Vector2(-1000, -1000)
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.keycode
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		press = event.position
	if event is InputEventScreenTouch:
		hud.touched = true
		if event.pressed:
			press = event.position
	if event is InputEventMouseMotion:
		hud.pointer = event.position
		dirty = true
	if key in [KEY_M, KEY_V]:
		settings.emit(key)
		return
	if chart.visible:
		chart.control(event, key, press)
		return
	if run.ended():
		if result_delay > 0.:
			return
		if key == KEY_ENTER or Display.CONTINUE.has_point(press):
			if hud.saving:
				settle()
			else:
				finish(run.phase == Sector.Phase.LOST)
		elif key in [KEY_Q, KEY_ESCAPE]:
			finish(false)
		elif Display.OTHER.has_point(press):
			finish(not hud.saving and run.phase == Sector.Phase.CLEARED)
		elif key == KEY_R and not hud.saving:
			finish(true)
		return
	if hud.stopped:
		if key in [KEY_ESCAPE, KEY_P, KEY_ENTER] or Display.RESUME.has_point(press):
			pause_flight(false)
		elif key == KEY_Q or Display.LEAVE.has_point(press):
			finish(false)
		elif key == KEY_R or Display.RETRY.has_point(press):
			finish(true)
		elif Display.AUDIO.has_point(press):
			settings.emit(KEY_M)
		elif Display.VIDEO.has_point(press):
			settings.emit(KEY_V)
		return
	if key in [KEY_ESCAPE, KEY_P] or Display.PAUSE.has_point(press):
		pause_flight(true)
		return
	if key == KEY_C or Display.CHART.has_point(press):
		pause_flight(true, true)
		return
	if key == KEY_G or Display.GUIDE.has_point(press):
		clear_controls()
		if run.guidance:
			run.guidance = false
			run.show_message("已切换为手动驾驶")
		else:
			run.guide_to(run.location)
		return
	if key == KEY_R or Display.ENERGY.has_point(press):
		run.distribute(((run.mode + 1) % Sector.MODES.size()) as Sector.Power)
		mix.play("switch")
		return
	if key == KEY_N:
		var count := Sector.LOCATIONS.size() + int(run.pin.is_finite())
		run.location = ((run.location + 1) % count) as Sector.NodeId
		run.guidance = false
		run.show_message("航点    /    " + Sector.LABELS[run.location])
	if key == KEY_TAB:
		run.cycle_lock()
	if key == KEY_E or Display.PARRY.has_point(press):
		guard = true
		return
	if key == KEY_F or (run.can_dock() and Display.DOCK.has_point(press)):
		dock = true
		return
	for i in 3:
		if key == KEY_1 + i or hud.slot(i).has_point(press):
			change_weapon(i)
			return
	if key in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE, KEY_Q]:
		hud.stick_mode = false
		hud.marker = Display.CENTER
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		touch(event)
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			guard = true
		if event.button_index == MOUSE_BUTTON_LEFT:
			click_fire = event.pressed
			if click_fire:
				hud.marker = event.position
				hud.stick_mode = true
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			run.rack.cycle(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			change_weapon(run.rack.selected)
	if event is InputEventMouseMotion:
		cursor()
		if panel_at(event.position) or not Display.CANVAS.has_point(event.position):
			hud.stick_mode = false
		elif not run.guidance or click_fire:
			hud.stick_mode = true
			hud.marker = event.position


func touch(event: InputEvent) -> void:
	var p: Vector2 = event.position
	if event is InputEventScreenTouch:
		if not event.pressed:
			if touches.get(event.index) == "stick":
				hud.pad = Vector2.ZERO
			if touches.get(event.index) == "aim":
				hud.stick_mode = false
			touches.erase(event.index)
			return
		if Display.STICK.distance_to(p) < 100.:
			touches[event.index] = "stick"
		elif Display.TRACK.distance_to(p) < 86.:
			touches[event.index] = "tracking"
		elif Display.BOOST.has_point(p):
			touches[event.index] = "boost"
		elif Display.GAS.has_point(p):
			touches[event.index] = "throttle"
		elif Display.BRAKE.has_point(p):
			touches[event.index] = "brake"
		else:
			touches[event.index] = "aim"
	match touches.get(event.index):
		"aim":
			hud.marker = p
			hud.stick_mode = true
		"stick":
			hud.pad = ((p - Display.STICK) / 62.).limit_length()


func controls() -> Sector.Controls:
	var input := Sector.Controls.new()
	var pressed := touches.values()
	input.steer = Vector2(
		float(Input.is_key_pressed(KEY_LEFT)) - float(Input.is_key_pressed(KEY_RIGHT)),
		float(Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_DOWN))
	)
	if "stick" in pressed:
		input.steer = -hud.pad
	elif hud.stick_mode and input.steer.is_zero_approx() and not hud.touched:
		var delta := Display.CENTER - hud.marker
		input.steer = delta.normalized() * smoothstep(26., 319., delta.length())
	input.throttle = (
		float(Input.is_key_pressed(KEY_W) or "throttle" in pressed) - float(Input.is_key_pressed(KEY_S))
	)
	input.lateral = float(Input.is_key_pressed(KEY_A)) - float(Input.is_key_pressed(KEY_D))
	input.roll = float(Input.is_key_pressed(KEY_Z)) - float(Input.is_key_pressed(KEY_X))
	input.boost = Input.is_key_pressed(KEY_SHIFT) or "boost" in pressed
	input.brake = Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_CTRL) or "brake" in pressed
	input.tracking = Input.is_key_pressed(KEY_SPACE) or "tracking" in pressed
	input.dock = dock
	input.guard = guard
	input.fire = click_fire or "aim" in pressed
	if input.fire:
		input.point = (
			stage.cam.project_ray_origin(hud.marker)
			+ stage.cam.project_ray_normal(hud.marker) * run.rack.reach()
		)
		input.aim_id = stage.sight(run, hud.marker)
	guard = false
	dock = false
	return input


func simulate(input: Sector.Controls = null) -> void:
	if run.ended():
		if result_delay > 0.:
			stage.fx.animate(run, Sector.STEP)
			result_delay = maxf(0., result_delay - Sector.STEP)
			dirty = true
			if result_delay <= 0.:
				cursor()
		return
	if not input:
		input = controls()
	hud.tracker = input.tracking
	run.advance(input)
	stage.tick(run)
	mix.cues(run, -1)
	var thrust := run.speed / run.cruise
	ambience.pitch_scale = .75 + .49 * thrust
	ambience.volume_db = -16. + 6. * thrust
	if run.ended():
		settle()
		clear_controls()
		result_delay = .8 if run.phase == Sector.Phase.LOST else .24
		ambience.volume_db = -19.


func _physics_process(_dt: float) -> void:
	if enabled and not returning and not hud.stopped and not chart.visible:
		simulate()


func _process(_dt: float) -> void:
	if not enabled or returning:
		return
	if dirty or drawn_tick != run.ticks:
		if not hud.stopped and not chart.visible:
			stage.display(run)
			drawn_tick = run.ticks
		var modal := hud.stopped or chart.visible or (run.ended() and result_delay <= 0.)
		hud.visible = result_delay <= 0. and not chart.visible
		optics.visible = not hud.low or modal
		if optics.visible:
			optics.adjust(0., stage.fx.impact, stage.fx.recover, .34 if modal else 0., 1.17 if modal else 0.)
		hud.queue_redraw()
		dirty = false
