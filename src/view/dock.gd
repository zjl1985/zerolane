extends Node3D

const Ship = preload("res://src/view/ship.gd")
const Ledger = preload("res://src/sim/ledger.gd")
const Patrol = preload("res://src/sector/patrol.gd")
const Mission = preload("res://src/mission/mission.gd")
const Hangar = preload("res://src/ui/hangar.gd")
const Optics = preload("res://src/ui/optics.gd")
const Course = preload("res://src/flight/flight.gd")
const Page = Hangar.Page
const BASE_SIZE := 11.47
var backdrop := ShaderMaterial.new()
var ship := Ship.new()
var hud := Hangar.new()
var optics := Optics.new()
var armory := preload("res://src/ui/armory.gd").new()
var patrol: Patrol
var manual := preload("res://src/ui/manual.gd").new()
var config := [true, true, true]
var camera := Camera3D.new()
var pitch := .303
var zoom := BASE_SIZE
var ledger := Ledger.new()
var selected := 0
var notice := ""
var read_only := false
var flight: Course
var mission: Mission
var closing := false
var demo := false
var replay := false
var ticks := 0
var muted := false
var low := false
var drag := false
var touch_device := DisplayServer.is_touchscreen_available()
var angular_speed := 0.
var timed_notice := 0.
var mix := preload("res://src/audio/mix.gd").new()
var hum := preload("res://src/flight/sound.gd").new()


func _ready() -> void:
	get_tree().auto_accept_quit = false
	var bg := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(101, 70)
	bg.mesh = quad
	backdrop.shader = preload("res://src/view/orbit.gdshader")
	backdrop.set_shader_parameter("hangar", preload("res://src/view/hangar.png"))
	bg.material_override = backdrop
	camera.add_child(bg)
	bg.position.z = -61
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("010305")
	camera.environment = env
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	add_child(ship)
	add_child(optics)
	hud.bay = self
	hud.book = ledger
	add_child(hud)
	add_child(armory)
	armory.hide()
	armory.installed.connect(func(): mix.play("supply"))
	armory.dismissed.connect(close_armory)
	add_child(manual)
	manual.dismissed.connect(toggle_guide)
	add_child(hum)
	add_child(mix)
	mix.score(false)
	hum.pitch_scale = .72
	var args := OS.get_cmdline_user_args()
	low = (
		"--economy" in args
		or (OS.has_feature("web") and (OS.has_feature("mobile") or DisplayServer.screen_get_size().x < 1250))
	)
	apply_display()
	demo = "--demo" in args
	replay = "--checkride" in args
	var capture := "--capture" in args
	if not demo and not capture and not replay:
		read_only = not ledger.restore()
		config = ledger.equipment.duplicate()
		selected = maxi(0, ledger.order)
		if read_only:
			tell("存档异常，交易锁定。护航任务可只读试玩。")
		if ledger.order >= 0:
			hud.tab = Page.CARGO
	if demo:
		config = [false, true, false]
		ship.rotation.y = -.67
		hud.tab = Page.FLIGHT
	refresh()
	aim()
	if replay:
		escort()
	elif capture:
		snapshots()


func snapshots() -> void:
	for mode in ["heavy", "light", "rear", "kestrel", "studio"]:
		if mode == "light":
			config = [false, false, false]
		if mode == "rear":
			config = [true, true, true]
			ship.rotation.y = 2.85
			pitch = .23
		if mode == "kestrel":
			reset_camera()
			hud.tab = Page.SHIPS
		if mode == "studio":
			hud.tab = Page.CONTRACT
			hud.visible = false
			ship.rotation.y = 0.
			pitch = .31
			zoom = 8.54
		refresh()
		aim()
		await RenderingServer.frame_post_draw
		var result := get_viewport().get_texture().get_image().save_png(
			OS.get_environment("ZEROLANE_CAPTURE_DIR").path_join(mode) + ".png"
		)
		assert(result == OK)
	shutdown()


func preview_frame() -> int:
	return 1 - ledger.frame if hud.tab == Page.SHIPS else ledger.frame


func aim() -> void:
	var arm := 23.8
	var frame_size := zoom * (1.084 if preview_frame() == 1 else 1.)
	camera.fov = rad_to_deg(2. * atan(frame_size * .5 / arm))
	camera.h_offset = frame_size * (.216 if preview_frame() == 1 else .257) if hud.visible else 0.
	camera.v_offset = -.849 if hud.visible else -.166
	camera.position = Vector3(.757 * cos(pitch), sin(pitch), .653 * cos(pitch)) * arm
	camera.look_at(Vector3.ZERO)
	optics.adjust(1. if hud.visible else 0.)


func reset_camera() -> void:
	ship.rotation.y = 0.
	pitch = .303
	zoom = BASE_SIZE
	angular_speed = 0.
	aim()


func refresh() -> void:
	backdrop.set_shader_parameter("outpost", ledger.port == 1)
	ship.build(config[0], config[1], config[2], false, preview_frame())
	hud.queue_redraw()


func tell(msg: String) -> void:
	notice = msg
	timed_notice = 4.7
	hud.queue_redraw()


func begin_departure() -> void:
	drag = false
	angular_speed = 0.
	ship.hide()
	hud.hide()
	camera.hide()
	optics.hide()
	mix.silence()
	hum.stop()
	tell("")


func launch() -> void:
	begin_departure()
	mix.play("hatch", -13.)
	flight = Course.new()
	add_child(flight)
	flight.start(
		config, demo, ledger.port if ledger.order >= 0 else -1, ledger.drive_level, ledger.frame, ledger.port
	)
	flight.hud.mobile = touch_device
	apply_display()
	if ledger.order >= 0:
		flight.manifest = (
			"%s   %d t     /     +%d CR"
			% [ledger.GOODS[ledger.port][ledger.order], ledger.quantity(), ledger.profit(ledger.order)]
		)


func open_armory() -> void:
	drag = false
	angular_speed = 0.
	hud.hide()
	armory.open(ledger, config, read_only)
	optics.adjust(0., 0., 0., .56, 1.47)
	mix.play("switch")


func close_armory() -> void:
	hud.show()
	hud.queue_redraw()
	aim()
	mix.play("switch")


func depart() -> void:
	hud.tab = Page.SECTOR
	begin_departure()
	patrol = Patrol.new()
	add_child(patrol)
	patrol.hud.muted = muted
	patrol.hud.low = low
	patrol.hud.touched = touch_device
	patrol.start(ledger, config, read_only)
	patrol.leave.connect(end_patrol)
	patrol.settings.connect(setting)


func end_patrol(restart: bool) -> void:
	var landed := patrol.run.accepted
	var value := patrol.run.payout()
	var delivered := patrol.run.delivered() and landed
	if delivered:
		selected = 0
	return_to_port()
	if restart:
		depart()
	elif delivered:
		tell("已交货，货款已返还    ·    本次净赚 %d CR" % value)
	elif landed:
		tell("已靠泊%s    ·    +%d CR    ·    已存档" % [ledger.PORTS[ledger.port], value])


func escort() -> void:
	if ledger.order >= 0:
		select(Page.CARGO)
		tell("请先交货，或按 T 卸货退款后再护航。")
		return
	hud.tab = Page.CONTRACT
	begin_departure()
	mission = Mission.new()
	add_child(mission)
	mission.hud.muted = muted
	mission.hud.low = low
	mission.hud.touched = touch_device and not replay
	mission.start(ledger, config, read_only, replay)
	mission.leave.connect(on_end)
	mission.settings.connect(setting)


func on_end(restart: bool) -> void:
	var won := mission.run.accepted
	var score := mission.run.payout()
	return_to_port()
	if restart:
		escort()
	elif won:
		tell("护送完成    ·    到达%s    ·    +%d CR" % [ledger.PORTS[ledger.port], score])


func toggle(i: int) -> void:
	if i == 2 and ledger.quantity() > 8:
		tell("货物超过 8 t，不能拆除货舱")
		return
	notice = ""
	mix.play("hatch", -13., 1. + i * .1)
	config[i] = not config[i]
	hud.flash = 1.34
	hud.last_module = i
	refresh()


func _physics_process(dt: float) -> void:
	if closing:
		return
	if replay:
		if mission and mission.finish_time >= 2.64:
			shutdown()
		return
	if not demo:
		return
	ticks += 1
	if ticks < 240:
		ship.rotation.y += dt * .295
		pitch = .28 + .09 * sin(ticks * PI / 240)
		aim()
	if ticks == 63:
		toggle(0)
	if ticks == 132:
		toggle(2)
	if ticks == 240:
		launch()
	if ticks == 1080:
		shutdown()


func _process(dt: float) -> void:
	if flight or mission or patrol:
		return
	hud.clock += dt
	if timed_notice > 0.:
		timed_notice = maxf(0., timed_notice - dt)
		if timed_notice <= 0.:
			notice = ""
			hud.queue_redraw()
	if not drag and absf(angular_speed) > .01:
		ship.rotation.y += dt * angular_speed
		angular_speed *= exp(-dt * 5.95)
	if hud.hover >= 0 or hud.flash > 0.:
		hud.flash = maxf(0., hud.flash - dt)
		hud.queue_redraw()


func return_to_port() -> void:
	if patrol:
		remove_child(patrol)
		patrol.queue_free()
		patrol = null
	if flight:
		remove_child(flight)
		flight.queue_free()
		flight = null
	if mission:
		remove_child(mission)
		mission.queue_free()
		mission = null
	camera.show()
	camera.make_current()
	hud.hover = -1
	hud.flash = 0.
	ship.show()
	hud.show()
	optics.show()
	if hum.stream:
		hum.play()
	mix.score(false)
	refresh()
	aim()


func order_action() -> void:
	if read_only:
		tell("存档异常，交易锁定。")
		return
	select(Page.CARGO)
	if ledger.order < 0:
		tell(ledger.load_order(selected, config))
		if notice == "":
			tell("装货完成。按 F 自由送货，或按 Enter 走航标航道。")
	else:
		tell("已卸货并退回货款。" if ledger.settle(false) else "退款失败，请检查存档。")
	hud.queue_redraw()


func shop() -> void:
	if hud.tab != Page.SHIPS:
		select(Page.SHIPS)
		return
	if read_only:
		tell("存档异常，交易锁定。")
		return
	var msg := ledger.change_ship(config)
	if msg == "":
		mix.play("supply")
		select(Page.SECTOR)
		tell("已换乘%s，飞船已存入机库。" % ledger.Fleet.TITLES[ledger.frame])
	else:
		tell(msg)


func select(page: Page) -> void:
	if hud.tab != page:
		mix.play("switch")
	var changed := (hud.tab == Page.SHIPS) != (page == Page.SHIPS)
	notice = ""
	hud.tab = page
	if changed:
		reset_camera()
	refresh()


func apply_display() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	get_viewport().mesh_lod_threshold = 3.5 if low else 1.2
	get_viewport().scaling_3d_scale = .619 if low else 1.
	if patrol:
		patrol.stage.space.quality(low)
	if mission:
		mission.stage.space.quality(low)
	if flight:
		flight.optics.visible = not low
		flight.course.stones.quality(low)
		flight.course.sky.sky.set_shader_parameter("economy", low)


func setting(key: int) -> void:
	if key == KEY_M:
		muted = not muted
		AudioServer.set_bus_mute(0, muted)
		tell("声音已关闭" if muted else "声音已开启")
	if key == KEY_V:
		low = not low
		apply_display()
		tell("流畅画质" if low else "高画质")
	if patrol:
		patrol.hud.low = low
		patrol.hud.muted = muted
		patrol.dirty = true
	if mission:
		mission.hud.low = low
		mission.hud.muted = muted
		mission.dirty = true


func flight_input(key: int) -> void:
	if key == KEY_F and ledger.order >= 0 and flight.pilot.can_dock():
		var gain := ledger.profit(ledger.order)
		var previous := ledger.equipment
		ledger.equipment = config.duplicate()
		if ledger.settle(true):
			tell("已交货    ·    净赚 %d CR    ·    已存档" % gain)
			selected = 0
			return_to_port()
		else:
			ledger.equipment = previous
			flight.save_error = true
	elif key in [KEY_ESCAPE, KEY_R]:
		return_to_port()
		if key == KEY_R:
			launch()


func order_next() -> void:
	select(Page.CARGO)
	if ledger.order < 0:
		selected = (selected + 1) % 3
		hud.queue_redraw()


func main_action() -> void:
	match hud.tab:
		Page.SECTOR:
			depart()
		Page.CONTRACT:
			escort()
		Page.CARGO:
			if ledger.order >= 0:
				launch()
			else:
				order_action()
		Page.FLIGHT:
			launch()
		Page.SHIPS:
			shop()


func toggle_guide() -> void:
	drag = false
	angular_speed = 0.
	if manual.visible:
		manual.hide()
		hud.show()
		aim()
	else:
		hud.hide()
		manual.show_section(0)
		optics.adjust(0., 0., 0., .47, 1.51)
	mix.play("switch")


func click(at: Vector2) -> void:
	drag = false
	if hud.visible:
		if Hangar.ARMORY.has_point(at):
			open_armory()
			return
		if Hangar.ACTION.has_point(at):
			main_action()
			return
		if Hangar.SWAP.has_point(at) and hud.tab == Page.CARGO:
			if ledger.order < 0:
				order_next()
			else:
				order_action()
			return
		if Hangar.GUIDE.has_point(at):
			toggle_guide()
			return
		if Hangar.SIGHT.has_point(at):
			hud.hide()
			aim()
			return
		if Hangar.DETAIL.has_point(at):
			setting(KEY_V)
			return
		if Hangar.AUDIO.has_point(at):
			setting(KEY_M)
			return
		for i in Page.size():
			if hud.section(i).has_point(at):
				select(i as Page)
				return
		for i in 3:
			if hud.module(i).has_point(at):
				toggle(i)
				return
		if Hangar.UPGRADE.has_point(at):
			upgrade()
			return
		if Hangar.RESET.has_point(at):
			restore_parts()
			return
		if at.x > 1015.:
			return
	drag = true


func upgrade() -> void:
	if read_only:
		tell("存档异常，交易锁定。")
	elif hud.tab == Page.SHIPS:
		tell("请先退出换舰预览。")
	else:
		tell(ledger.upgrade(config))


func restore_parts() -> void:
	mix.play("hatch", -12., .91)
	notice = ""
	config = [true, true, true]
	reset_camera()
	refresh()


func motion(at: Vector2, delta: Vector2) -> void:
	hud.pointer = at
	hud.hover = -1
	if drag:
		ship.rotation.y += delta.x * .009
		angular_speed = clampf(delta.x * .21, -1.8, 1.8)
		pitch = clampf(pitch + delta.y * .006, .09, .98)
		aim()
	elif hud.visible:
		for i in 3:
			if hud.module(i).has_point(at):
				hud.hover = i
	hud.queue_redraw()


func _input(event: InputEvent) -> void:
	if demo or replay:
		return
	if event is InputEventScreenTouch:
		touch_device = true
	if patrol:
		patrol.control(event)
		return
	if mission:
		mission.control(event)
		return
	var key: int = event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
	if armory.visible:
		armory.control(event, key)
		return
	if manual.visible:
		manual.control(event, key)
		return
	if key in [KEY_M, KEY_V]:
		setting(key)
		return
	if flight:
		if (
			(event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)
			or (event is InputEventScreenTouch and event.pressed)
		):
			if flight.hud.GUIDE.has_point(event.position):
				flight.toggle_guidance()
			if flight.hud.REPEAT.has_point(event.position):
				key = KEY_R
			if flight.hud.RETURN.has_point(event.position):
				key = KEY_ESCAPE
			if flight.hud.DOCK.has_point(event.position):
				key = KEY_F
		flight_input(key)
		return
	match key:
		KEY_K:
			open_armory()
		KEY_F:
			depart()
		KEY_H, KEY_F1:
			toggle_guide()
		KEY_SPACE:
			hud.visible = not hud.visible
			aim()
		KEY_ENTER:
			launch()
		KEY_E:
			escort()
		KEY_T:
			order_action()
		KEY_U:
			upgrade()
		KEY_B:
			shop()
		KEY_R:
			restore_parts()
		KEY_TAB:
			order_next()
		KEY_ESCAPE:
			hud.show()
			select(Page.SECTOR)
			aim()
	if event is InputEventMouseMotion:
		motion(event.position, event.relative)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				click(event.position)
			else:
				drag = false
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom + (-.48 if event.button_index == MOUSE_BUTTON_WHEEL_UP else .48), 7.31, 15.91)
			aim()
	if event is InputEventScreenTouch:
		if event.pressed:
			if not hud.visible:
				hud.show()
				aim()
			else:
				click(event.position)
		else:
			drag = false
	if event is InputEventScreenDrag:
		motion(event.position, event.relative)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		shutdown()


func shutdown() -> void:
	if closing:
		return
	closing = true
	mix.silence()
	hum.stop()
	if flight:
		flight.sound.stop()
		flight.mix.silence()
	if patrol:
		patrol.enabled = false
		patrol.ambience.stop()
		patrol.mix.silence()
	if mission:
		mission.enabled = false
		mission.ambience.stop()
		mission.mix.silence()
	# Let AudioServer finish its release ramps before tearing down the scene.
	for i in 4:
		await get_tree().process_frame
	get_tree().quit()
