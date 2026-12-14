extends Node3D

const Pilot = preload("res://src/flight/pilot.gd")
const Ship = preload("res://src/view/ship.gd")
const PanelDisplay = preload("res://src/flight/panel.gd")
const Fleet = preload("res://src/sim/fleet.gd")
const Drive = preload("res://src/orbit/drive.gd")
var pilot := Pilot.new()
var ship := Ship.new()
var cam := Camera3D.new()
var course := preload("res://src/flight/course.gd").new()
var sound := preload("res://src/flight/sound.gd").new()
var mix := preload("res://src/audio/mix.gd").new()
var hud := PanelDisplay.new()
var optics := preload("res://src/ui/optics.gd").new()
var vehicle := 0
var auto := false
var manifest := ""
var destination := ""
var save_error := false
var steer := Vector2.ZERO
var exhaust: Drive
var impact := 0.
var flash := 0.
var timing := true
var clock := 0.
var trail := Vector3.BACK
var mobile_push := 0.
var mobile_brake := false
var stick_index := -1
var throttle_index := -1
var pad_origin := Vector2.ZERO


func start(
	config: Array, automated: bool, origin: int = -1, level: int = 0, frame: int = 0, home_port: int = 0
) -> void:
	auto = automated
	timing = not automated and not "--shots" in OS.get_cmdline_user_args()
	pilot.home_port = home_port
	vehicle = frame
	var stats := Fleet.stats(frame, config, level)
	pilot.limit = stats[1] / 5.0
	pilot.agility = stats[2] / 64.0
	if origin >= 0:
		pilot.route(origin)
		destination = "远岬站" if origin == 0 else "晨星港"
	course.pilot = pilot
	add_child(course)
	add_child(ship)
	ship.build(config[0], config[1], config[2], true, frame)
	exhaust = Drive.new(false, config[1])
	ship.add_child(exhaust)
	add_child(cam)
	cam.far = 2100.
	cam.near = .204
	cam.fov = 52.
	cam.make_current()
	add_child(optics)
	hud.controller = self
	hud.pilot = pilot
	hud.mobile = DisplayServer.is_touchscreen_available()
	add_child(hud)
	add_child(sound)
	add_child(mix)
	mix.score(false)
	track(0.)


func toggle_guidance() -> void:
	auto = not auto
	steer = Vector2.ZERO
	mix.play("switch")


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_G:
		toggle_guidance()
	if event is InputEventMouseMotion:
		hud.pointer = event.position
		if not auto:
			steer += Vector2(-event.relative.x, -event.relative.y) * .009
			steer = steer.limit_length()
	if event is InputEventScreenTouch:
		hud.mobile = true
		if event.pressed:
			var p: Vector2 = event.position
			if (
				PanelDisplay.PUSH.has_point(p)
				or PanelDisplay.BACK.has_point(p)
				or PanelDisplay.STOP.has_point(p)
			):
				throttle_index = event.index
				mobile_brake = PanelDisplay.STOP.has_point(p)
				mobile_push = 1. if PanelDisplay.PUSH.has_point(p) else -1.
				auto = false
			elif p.x < 520 and p.y > 251.:
				pad_origin = p
				stick_index = event.index
				auto = false
		else:
			if event.index == stick_index:
				hud.stick = Vector2.ZERO
				stick_index = -1
			if event.index == throttle_index:
				mobile_push = 0.
				mobile_brake = false
				throttle_index = -1
	if event is InputEventScreenDrag and event.index == stick_index:
		hud.stick = ((event.position - pad_origin) / 71.).limit_length()


func _physics_process(dt: float) -> void:
	clock += dt
	var keys := Vector2(
		int(Input.is_key_pressed(KEY_A)) - int(Input.is_key_pressed(KEY_D)),
		int(Input.is_key_pressed(KEY_UP)) - int(Input.is_key_pressed(KEY_DOWN))
	)
	var thrust := float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S))
	var last := pilot.next
	var previous := pilot.pos
	var brake := Input.is_key_pressed(KEY_SPACE) or mobile_brake
	if brake:
		auto = false
	if auto:
		pilot.assist(dt)
	else:
		pilot.step(dt, keys + steer - hud.stick, thrust + mobile_push, brake)
	steer = steer.move_toward(Vector2.ZERO, dt * 2.)
	impact = maxf(0, impact - dt)
	var blocked := course.clearance.blocks(pilot.pos)
	if blocked:
		pilot.pos = previous
		pilot.next = last
		pilot.speed = 0.
	if blocked or pilot.hit_rock(course.rocks):
		if impact < 1.34:
			mix.play("damage", -6.)
		impact = 2.0
		auto = false
	if last != pilot.next:
		mix.play("supply", -12., .971 + pilot.next * .098)
		flash = 1.15
	flash = maxf(0, flash - dt)
	track(dt)


func track(dt: float) -> void:
	var f := pilot.forward()
	var power := pilot.speed / pilot.limit
	ship.position = pilot.pos
	ship.basis = Basis.looking_at(f, Vector3.UP, true) * Basis(Vector3.BACK, pilot.bank)
	exhaust.set_power(.13 + power * .78, clock)
	trail = trail.lerp(f, 1. - exp(-5. * dt)).normalized()
	var desired := pilot.pos - trail * (21.6 + power * 2.174) + Vector3.UP * 8.28
	cam.position = course.clearance.camera(desired, pilot.pos)
	cam.look_at(pilot.pos + Vector3.UP * 1.55 + f * 23.)
	cam.rotate_object_local(Vector3.BACK, -pilot.bank * .18)
	course.update_view(cam.position, dt)
	sound.pitch_scale = .66 + power * .82
	sound.volume_db = -15. + power * 8.
	optics.adjust(0., maxf(0., impact - 1.58))
	hud.at_port = pilot.can_dock()
	hud.clock = clock
	hud.queue_redraw()
