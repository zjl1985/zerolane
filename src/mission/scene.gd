extends Node3D

const Escort = preload("res://src/sim/escort.gd")
const Corridor = preload("res://src/mission/corridor.gd")
const Effects = preload("res://src/mission/effects.gd")
const Drive = preload("res://src/orbit/drive.gd")
const Yard = preload("res://src/orbit/industrial.gd")
const Ship = preload("res://src/view/ship.gd")
const FREIGHTER = preload("res://art/ships/osprey.glb")
const RAIDER = preload("res://art/ships/thorn.glb")
const BOSS = preload("res://art/ships/warden.glb")
var space := Corridor.new()
var formation := Node3D.new()
var fx := Effects.new()
var cam := Camera3D.new()
var ship := Ship.new()
var npc_paint := Yard.finish(false, .69)
var hauler := Yard.instance(FREIGHTER, npc_paint)
var main_drive: Drive
var transport_drive := Drive.new(true)
var targets: Dictionary = {}
var elapsed := .0


class Drone:
	var vessel: Node3D
	var armor: ShaderMaterial
	var eye: ShaderMaterial
	var shield: MeshInstance3D
	var cover: Node3D
	var fin: Node3D


func build(modules: Array, origin: int, frame: int = 0) -> void:
	add_child(space)
	space.build(origin)
	prepare(modules, frame)


func prepare(modules: Array, frame: int) -> void:
	add_child(formation)
	formation.add_child(cam)
	cam.far = 2050.
	cam.near = .225
	cam.make_current()
	formation.add_child(fx)
	formation.add_child(ship)
	ship.build(modules[0], modules[1], modules[2], true, frame)
	main_drive = Drive.new(false, modules[1])
	ship.add_child(main_drive)
	formation.add_child(hauler)
	hauler.add_child(transport_drive)


func create_drone(c: Escort.Contact) -> Drone:
	var actor := Drone.new()
	actor.armor = Yard.finish(false, .57 if c.is_warden else 1.)
	actor.vessel = Yard.instance(BOSS if c.is_warden else RAIDER, actor.armor)
	formation.add_child(actor.vessel)
	actor.eye = Drive.light(Color("ff450f"), 1.16, 1.06)
	if c.is_warden:
		actor.cover = actor.vessel.get_node("Port")
		actor.fin = actor.vessel.get_node("Starboard")
		actor.shield = fx.field(Vector3(17.2, 11.1, 11.4), Color("ff5537"))
		Drive.sprite(actor.vessel, Vector3(0, 0, 5.873), 39, 17, actor.eye)
		for side in [-1, 1]:
			for h in [-1, 1]:
				Drive.sprite(
					actor.cover if side > 0 else actor.fin,
					Vector3(side * 9.61, 1.931 * h, 4.),
					8.,
					4.,
					actor.eye
				)
	else:
		if c.ward_max > 0:
			actor.shield = fx.field(Vector3(5.45, 3.27, 4.7), Color("958aff"))
		Drive.sprite(actor.vessel, Vector3(0, .086, 2.246), 14., 6., actor.eye)
	targets[c.id] = actor
	return actor


func actors(run: Escort, roaming: bool = false) -> void:
	for id in targets.keys():
		if not run.contact(id):
			var actor: Drone = targets[id]
			if actor.shield:
				actor.shield.queue_free()
			actor.vessel.queue_free()
			targets.erase(id)
	for c in run.contacts:
		var drone: Drone = targets.get(c.id)
		if not drone:
			drone = create_drone(c)
		var model := drone.vessel
		model.position = c.pos
		var dir := (run.player if not c.targets_cargo else run.hauler) - c.pos
		var face := dir.normalized().lerp(Vector3.FORWARD, .51) + c.velocity * .0045
		if roaming:
			face = dir.normalized() if dir.length() < 213. else c.velocity.normalized()
			if face.is_zero_approx():
				face = Vector3.FORWARD
			model.visible = dir.length() < 608.
		var up := Vector3.UP if absf(face.normalized().y) < .996 else Vector3.RIGHT
		model.basis = Basis.looking_at(face, up, true) * Basis(Vector3.BACK, c.roll)
		var charging := 1. - smoothstep(.0, .77, c.cooldown)
		drone.armor.set_shader_parameter("warning", c.flashes * 7.1)
		drone.eye.set_shader_parameter("energy", .92 + charging * 2.)
		if drone.shield:
			drone.shield.position = c.pos
			drone.shield.visible = model.visible and (c.barrier or c.ward > 0)
			drone.shield.basis = model.basis.scaled_local(
				Vector3(17.2, 11.1, 11.4) if c.is_warden else Vector3(5.45, 3.27, 4.7)
			)
			drone.shield.material_override.set_shader_parameter("energy", .77 if c.barrier else .53)
			drone.shield.material_override.set_shader_parameter("flash", c.flashes * 4.)
		if c.is_warden:
			var open := -.087 + .146 * sin(c.age * 1.719) + charging * .18
			drone.cover.rotation.z = open
			drone.fin.rotation.z = -open


func steer(run: Escort) -> void:
	var time := run.elapsed
	var p := run.player
	var entry := smoothstep(.12, 3.94, run.route_time)
	var exit := smoothstep(84.5, Escort.END, run.route_time)
	var angle := (1. - entry) * 2.59 + exit * 1.07
	var power := run.speed / Escort.BASE_SPEED
	var speed := Vector2(run.velocity.x / 21.7, run.velocity.y / 21.7)
	var arc := sin(run.distance * .005) * .163
	var yaw := speed.x * .271 + arc * .26
	var pitch := -speed.y * .186 + .016 * sin(time * 1.7)
	ship.position = p + Vector3(0., .13 * sin(time * 1.681), 0.)
	ship.rotation = Vector3(pitch, yaw, speed.x * .447 + arc)
	ship.visible = not run.lost_ship
	hauler.position = run.hauler + Vector3(0., .19 * sin(time * 1.624), 0.)
	hauler.rotation = Vector3(
		.029 * cos(time * .579), -.115 * entry * (1. - exit) + .149 * cos(time * .422), arc * .814
	)
	hauler.visible = run.convoy > 0
	main_drive.set_power(.159 + .72 * power + .195 * speed.length(), time)
	transport_drive.set_power(.131 + .64 * power, time)
	ship.paint.set_shader_parameter("warning", fx.impact * .77)
	npc_paint.set_shader_parameter("warning", fx.danger * .95)
	var pier := 1. - smoothstep(1., 5.16, run.route_time) + smoothstep(83.49, 88., run.route_time)
	ship.paint.set_shader_parameter("dock_light", pier * .835)
	npc_paint.set_shader_parameter("dock_light", pier * .86)
	var boom := 19.5 + entry * (5.21 + power * 1.81) - exit * 7.16
	var lift := 3.46 + 6.48 * entry - 6.74 * exit + .167 * cos(time * .65)
	var lock := entry * (1. - exit)
	var eye := Vector3(-16.16 * sin(angle) + p.x * .86, lift + p.y * .767, -boom * cos(angle))
	var aim := Vector3(p.x * .564, 1.14 * lock + p.y * .457, 30. * lock * lock * lock)
	var shake := Vector3(sin(time * 112.6), cos(time * 152.3), 0.) * fx.screen_shake
	cam.position = eye + shake
	cam.basis = Basis.looking_at(aim - eye, Vector3.UP) * Basis(Vector3.BACK, -.103 * speed.x - .39 * arc)
	cam.fov = 44.5 + lock * (3.89 + power * 2.87)


# Tick effects at 60 Hz, project the current scene once per displayed frame.
func tick(run: Escort) -> void:
	fx.animate(run, Escort.STEP)
	fx.react(run)


func render(run: Escort) -> void:
	var dt := maxf(0., run.elapsed - elapsed)
	elapsed = run.elapsed
	formation.transform = Corridor.frame(run.distance)
	steer(run)
	actors(run)
	space.advance(run, cam, dt)
	fx.draw_lines(run, cam.position)


func screen(p: Vector3) -> Vector2:
	return cam.unproject_position(formation.to_global(p))


func aim_point(xy: Vector2) -> Vector3:
	var dir := formation.global_basis.inverse() * cam.project_ray_normal(xy)
	return cam.position + dir * (135. - cam.position.z) / maxf(.05, dir.z)


func in_sights(run: Escort, xy: Vector2, assist: float = 1.) -> int:
	var result := -1
	var best := INF
	for c in run.contacts:
		if c.barrier:
			continue
		var radius := clampf(3180. / maxf(8., c.pos.z - cam.position.z), 20., 88.)
		if c.is_warden:
			radius *= 2.55
		var d := screen(c.pos).distance_to(xy)
		if d < best and d < radius * assist + 25.:
			result = c.id
			best = d
	return result
