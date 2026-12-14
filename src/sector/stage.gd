extends "res://src/mission/scene.gd"
## The stage and physics share the same positions for stations, rocks and pickups.
const Sector = preload("res://src/sim/sector.gd")
const Port = preload("res://src/orbit/port.gd")
const RELAY = preload("res://art/ports/relay.glb")
const CAPSULE = preload("res://art/ports/capsule.glb")
var salvage_paint := Yard.finish(false, 2.6)
var boxes: Dictionary = {}
var tugs: Array[Node3D] = []
var wreck: Node3D
var zoom := 0.


func setup(run: Sector, modules: Array, frame: int) -> void:
	add_child(space)
	space.add_child(space.sky)
	space.add_child(space.stones)
	space.rng.seed = 47993
	for site in 2:
		var wheel := Port.new()
		space.add_child(wheel)
		wheel.transform = run.stations[site]
		space.terminals.append(wheel)
		var berth := Port.beacon(26.)
		space.add_child(berth)
		berth.position = Sector.ring(site)
		space.gates.append(berth)
		var lamp := Drive.light(Color("61cfe8"), .95, 1.16)
		Drive.sprite(berth, Vector3(0, 26., 0), 29., 11., lamp)
		var ferry := Yard.instance(FREIGHTER, npc_paint)
		space.add_child(ferry)
		tugs.append(ferry)
	for i in run.rocks.size():
		var r := run.rocks[i]
		var spin := Vector3(.051, .027, .013) * cos(float(i)) if r.w < 24. and i % 3 == 0 else Vector3.ZERO
		space.stones.place(Vector3(r.x, r.y, r.z), r.w * 1.09, i, space.angles(), spin)
	for site in [2, 3, 4, 5]:
		debris(site)
	prepare(modules, frame)
	cam.fov = 50.
	# A broken freight train marks the location of the four salvage caches.
	wreck = Yard.instance(FREIGHTER, Yard.finish(false, .507))
	space.add_child(wreck)
	wreck.transform = run.wreck_pose
	var panel := Yard.finish(false, .46)
	for transform in run.relays:
		var antenna := Yard.instance(RELAY, panel)
		space.add_child(antenna)
		antenna.transform = transform
		var signal_light := Drive.light(Color("ff7040"), .97, .88)
		for side in [-1, 1]:
			Drive.sprite(antenna, Vector3(side * 32.84, 0., 2.4), 9., 5., signal_light)
		Drive.sprite(antenna, Vector3(0, 0, -9.5), 19., 9., signal_light)
	Drive.sprite(wreck, Vector3(0, 3., 2.), 7., 4., Drive.light(Color("ff870d"), .58, .34))


func debris(site: int) -> void:
	var rng := space.rng
	var cluster: Array[Transform3D] = []
	var area := Node3D.new()
	space.add_child(area)
	area.position = Sector.LOCATIONS[site]
	for i in 1520:
		var x := rng.randf_range(-359., 359.)
		var z := rng.randf_range(-315., 315.)
		var h: float = rng.randfn(0., 23.) - x * .24 + (-81. if i % 3 else 113.) + .115 * z
		if absf(h) < 34. and absf(x) < 132.:
			continue
		var size := .13 + pow(rng.randf(), 3.7) * 3.8
		var shape := Vector3(size, size * rng.randf_range(.44, 1.21), size * .8)
		cluster.append(Transform3D(Basis.from_euler(space.angles()).scaled_local(shape), Vector3(x, h, z)))
	var fragments := Corridor.Field.flecks(cluster)
	area.add_child(fragments)
	space.belts.append(fragments)


func update_boxes(run: Sector) -> void:
	for item in boxes.keys():
		if item not in run.loot:
			boxes[item].queue_free()
			boxes.erase(item)
	for item in run.loot:
		if not boxes.has(item):
			var box := Yard.instance(CAPSULE, salvage_paint)
			var halo := Drive.light(Color("4cffde"), .69, .84, .29)
			for side in [-1, 1]:
				Drive.sprite(box, Vector3(0., 0., side * 1.88), 13., 9., halo)
			space.add_child(box)
			boxes[item] = box
		var n: Node3D = boxes[item]
		n.position = item.pos
		n.rotation = Vector3(run.elapsed * .36, run.elapsed * .56, run.elapsed * .215)
		n.visible = run.player.distance_to(item.pos) < 395.


func follow(run: Sector, dt: float) -> void:
	var p := run.player
	var basis := run.orientation
	var time := run.elapsed
	var power := run.speed / run.cruise
	zoom = lerpf(zoom, power, 1. - exp(-dt * 4.1))
	ship.position = p + basis.y * .08 * sin(time * 1.9)
	ship.basis = basis * Basis(Vector3.BACK, run.bank)
	ship.visible = not run.lost_ship
	main_drive.set_power(.157 + .76 * power, time)
	ship.paint.set_shader_parameter("warning", fx.impact * .77)
	ship.paint.set_shader_parameter("dock_light", .34 if run.nearby_port() >= 0 else 0.)
	var desired := Vector3(0, 8.76 + .47 * zoom, -23.4 - 2.53 * zoom)
	var eye := p + basis * desired
	# Pull the camera ahead of nearby geometry when turning away from cover.
	for j in range(3, 16):
		var test := p.lerp(eye, j / 15.)
		var crossed := false
		for c in run.contacts:
			if test.distance_to(c.pos) < (13. if c.is_warden else 5.):
				crossed = true
				break
		if crossed or run.blocked_at(test, .67):
			eye = p.lerp(eye, (j - 1) / 15.)
			break
	if p.distance_to(eye) < 8.7:
		ship.visible = false
		eye = p + basis * Vector3(0, 1.85, 2.53)
	var aim := p + basis * Vector3(0, 1.39, 35)
	var shake := Vector3(sin(time * 112.6), cos(time * 152.3), 0.) * fx.screen_shake
	cam.position = eye + basis * shake
	cam.basis = Basis.looking_at(aim - eye, basis.y) * Basis(Vector3.BACK, -run.bank * .147)
	cam.fov = 47.7 + zoom * 4.9
	fx.shield.basis = ship.basis.scaled_local(Vector3(7.1, 4., 7.4))
	fx.hauler_shield.hide()


func traffic(time: float) -> void:
	# The outbound liner and two harbour tugs have their own local orbits.
	var travel := time * .061
	hauler.position = Vector3(
		131. - 97. * cos(travel), 15. + 10. * sin(2. * travel), 78. + 248. * sin(travel)
	)
	hauler.basis = Basis.looking_at(
		Vector3(97. * sin(travel), 20. * cos(2. * travel), 248. * cos(travel)), Vector3.UP, true
	)
	transport_drive.set_power(.62, time)
	for i in 2:
		var a := time * .113 + PI * i
		tugs[i].position = space.terminals[i].transform * Vector3(57. * sin(a), 57. * cos(a), -47.)
		tugs[i].basis = (
			space.terminals[i].basis * Basis.looking_at(Vector3(cos(a), -sin(a), 0.), Vector3.BACK, true)
		)


func display(run: Sector) -> void:
	var dt := maxf(0., run.elapsed - elapsed)
	elapsed = run.elapsed
	follow(run, dt)
	actors(run, true)
	for c in run.contacts:
		var actor: Drone = targets[c.id]
		if cam.position.distance_to(c.pos) < (14. if c.is_warden else 4.8):
			actor.vessel.hide()
			if actor.shield:
				actor.shield.hide()
	traffic(run.elapsed)
	update_boxes(run)
	space.sky.position = cam.position
	space.sky.set_time(run.elapsed)
	space.stones.animate(dt)
	for i in 2:
		space.gates[i].rotation.z = run.elapsed * .086
		space.terminals[i].wheel.rotation.z = run.elapsed * .036
		space.terminals[i].visible = cam.position.distance_to(space.terminals[i].position) < 1480.
		tugs[i].visible = space.terminals[i].visible
	fx.draw_lines(run, cam.position, run.orientation, true)


func sight(run: Sector, at: Vector2) -> int:
	var best := INF
	var candidate := -1
	for c in run.contacts:
		if c.barrier or cam.is_position_behind(c.pos):
			continue
		var span := run.player.distance_to(c.pos)
		if span > run.rack.reach():
			continue
		var radius := clampf(3500. / maxf(10., span), 27., 93.) * (2. if c.is_warden else 1.)
		var d := screen(c.pos).distance_to(at)
		if d < radius + 24. and d < best:
			candidate = c.id
			best = d
	return candidate
