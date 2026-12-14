extends Node3D

const Escort = preload("res://src/sim/escort.gd")
const Drive = preload("res://src/orbit/drive.gd")
const FIRE := Color("ff580f")
const ION := Color("53edff")
const CACHE := Color("5bffda")
const FLASH = preload("res://src/mission/burst.gdshader")
const FIELD = preload("res://src/mission/barrier.gdshader")


class Burst:
	var node: MeshInstance3D
	var duration: float
	var life := 0.
	var velocity: Vector3


class Fragment:
	var p: Vector3
	var v: Vector3
	var life: float
	var shade: Color
	var width: float
	var duration: float


var flashes: Array[Burst] = []
var shards: Array[Fragment] = []
var trails := MeshInstance3D.new()
var tracks := ImmediateMesh.new()
var rng := RandomNumberGenerator.new()
var blue: MeshInstance3D
var shield: MeshInstance3D
var hauler_shield: MeshInstance3D
var camera_pos: Vector3
var strays: Array[Vector3] = []
var screen_shake := .0
var impact := .0
var danger := .0
var hit_time := .0
var recover := .0
var hit_pos := Vector3.ZERO


func _init() -> void:
	rng.seed = 3145
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://src/mission/ribbon.gdshader")
	trails.mesh = tracks
	trails.material_override = shader
	trails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trails.custom_aabb = AABB(Vector3(-210, -150, -80), Vector3(420, 300, 450))
	add_child(trails)
	blue = field(Vector3(1, 1, 1), ION)
	shield = field(Vector3(7.1, 4., 7.4), ION)
	hauler_shield = field(Vector3(8.1, 7.7, 14.6), CACHE)
	for i in 92:
		strays.append(
			Vector3(rng.randf_range(-49., 49.), rng.randf_range(-34., 36.), rng.randf_range(-19., 83.))
		)


func field(dimensions: Vector3, color: Color) -> MeshInstance3D:
	var shell := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.height = 2.
	m.radius = 1.
	m.radial_segments = 40
	m.rings = 22
	shell.mesh = m
	shell.scale = dimensions
	var material := ShaderMaterial.new()
	material.shader = FIELD
	material.set_shader_parameter("hue", color)
	shell.material_override = material
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shell)
	shell.hide()
	return shell


func burst(p: Vector3, r: float, duration: float, cool: bool = false, drift: Vector3 = Vector3.ZERO) -> void:
	var shader := ShaderMaterial.new()
	shader.shader = FLASH
	shader.set_shader_parameter("frost", cool)
	shader.set_shader_parameter("salt", rng.randf_range(0., 200.))
	var flash := Burst.new()
	flash.node = Drive.sprite(self, p, r, r, shader)
	flash.duration = duration
	flash.velocity = drift
	flashes.append(flash)


func spray(p: Vector3, c: Color, count: int, velocity: float, life: float) -> void:
	for i in count:
		var piece := Fragment.new()
		piece.p = p
		piece.v = (
			Vector3(rng.randfn(), rng.randfn(), rng.randfn() - .45).normalized()
			* rng.randf_range(velocity * .26, velocity)
		)
		piece.width = rng.randf_range(.052, .318)
		piece.life = life * rng.randf_range(.46, 1.2)
		piece.duration = piece.life
		piece.shade = c.lerp(Color.WHITE, rng.randf() * .56)
		shards.append(piece)


func react(run: Escort) -> void:
	for e in run.events:
		var p := e.position
		match e.kind:
			Escort.Cue.FIRE:
				var plasma := e.value == 0 and run.rack.selected == Escort.Arsenal.Slot.NOVA
				burst(p, 4.1 if e.value == 0 and not plasma else 8., .115, e.value == 0 and not plasma)
			Escort.Cue.HIT:
				hit_time = .146
				hit_pos = p
				burst(p, 6., .18)
				spray(p, Color("ffc351"), 7, 22., .215)
			Escort.Cue.CRUSH:
				if e.value > 0:
					screen_shake = .359
					impact = .526
				else:
					danger = .57
				spray(p, FIRE, 28, 23., .49)
				burst(p + Vector3.UP, 13., .361, e.value > 0 and run.shield > 0.)
			Escort.Cue.BLAST:
				if e.value == 0:
					burst(p, 18., .39)
					spray(p, Color("ffbe57"), 18, 43., .52)
					continue
				var large := e.value > 1
				screen_shake = maxf(screen_shake, .39 if large else .119)
				var radius := 57. if large else 29.
				burst(p, radius, 1.51 if large else .84, false, Vector3(0, 0, -9.))
				for i in 6 if large else 3:
					var vel := Vector3(rng.randfn(), rng.randfn(), -1.) * 11.9
					burst(p + vel * .194, radius * .38, rng.randf_range(.53, 1.03), false, vel)
				spray(p, FIRE, 96 if large else 42, 52., 1.2)
			Escort.Cue.DEFLECT:
				spray(p, ION, 10, 26., .334)
				burst(p, 10., .31, true)
			Escort.Cue.RECOVER:
				recover = .73
				burst(p, 14., .42, true)
				spray(p, CACHE, 29, 19., .63)
			Escort.Cue.SCRAPE:
				spray(p, Color("f3ac79"), 47, 36., .623)
			Escort.Cue.SHIELD:
				screen_shake = .094
				spray(p, ION, 21, 33., .41)
			Escort.Cue.BARRIER:
				if e.value == 0:
					spray(p, FIRE, 33, 39., .409)


func animate(run: Escort, dt: float) -> void:
	screen_shake = move_toward(screen_shake, 0., dt * 1.24)
	impact = maxf(0., impact - dt)
	danger = maxf(0., danger - dt)
	recover = maxf(0., recover - dt)
	hit_time = maxf(0., hit_time - dt)
	for i in range(flashes.size() - 1, -1, -1):
		var flash := flashes[i]
		flash.life += dt
		if flash.life >= flash.duration:
			flash.node.queue_free()
			flashes.remove_at(i)
			continue
		flash.node.material_override.set_shader_parameter("age", flash.life / flash.duration)
		flash.node.position += flash.velocity * dt
	for i in range(shards.size() - 1, -1, -1):
		var bit := shards[i]
		bit.life -= dt
		bit.p += bit.v * dt
		bit.v *= exp(-dt * 1.08)
		if bit.life <= 0.:
			shards.remove_at(i)
	var active := run.guard > 0.
	blue.visible = active
	shield.visible = active
	hauler_shield.visible = active
	if active:
		var weight := smoothstep(.0, .43, run.guard)
		var radius := 3. + 58. * (1. - run.guard / 1.21)
		blue.position = run.player
		blue.scale = Vector3.ONE * radius
		blue.material_override.set_shader_parameter("energy", .46 * weight)
		shield.position = run.player
		hauler_shield.position = run.hauler
		shield.material_override.set_shader_parameter("energy", weight)
		hauler_shield.material_override.set_shader_parameter("energy", weight)


func line(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var side := ((b - a).cross(camera_pos - a)).normalized() * (width * .5)
	tracks.surface_set_color(color)
	tracks.surface_set_uv(Vector2(0, 0))
	tracks.surface_add_vertex(a - side)
	tracks.surface_set_uv(Vector2(0, 1))
	tracks.surface_add_vertex(a + side)
	tracks.surface_set_uv(Vector2(1, 1))
	tracks.surface_add_vertex(b + side)
	tracks.surface_set_uv(Vector2(0, 0))
	tracks.surface_add_vertex(a - side)
	tracks.surface_set_uv(Vector2(1, 1))
	tracks.surface_add_vertex(b + side)
	tracks.surface_set_uv(Vector2(1, 0))
	tracks.surface_add_vertex(b - side)


func draw_lines(run: Escort, eye: Vector3, heading: Basis = Basis.IDENTITY, roaming: bool = false) -> void:
	if roaming:
		trails.custom_aabb = AABB(eye - Vector3.ONE * 500, Vector3.ONE * 1000)
	camera_pos = eye
	tracks.clear_surfaces()
	tracks.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for shot in run.pulses:
		var color: Color = FIRE if shot.hostile else Escort.Arsenal.COLORS[shot.kind]
		var width := (1.87 if shot.heavy else 1.21) if shot.hostile else .548
		var length0 := 8. if shot.hostile else 12.
		if shot.kind == Escort.Arsenal.Slot.NOVA:
			width = 1.95
			length0 = 18.
			for side in [heading.x, heading.y]:
				line(shot.pos + side * 2.6, shot.pos - side * 2.6, 2.7, color)
		line(
			shot.pos,
			shot.pos - shot.velocity.normalized() * minf(length0, shot.pos.distance_to(shot.start)),
			width,
			color
		)
		if shot.hostile:
			line(shot.pos + heading.x * 1.3, shot.pos - heading.x * 1.3, width, color)
	for beam in run.arcs:
		var tint: Color = Escort.Arsenal.COLORS[beam.kind]
		tint.a = smoothstep(.0, .061, beam.ttl)
		line(beam.start, beam.end, .74, tint)
		tint.a *= .38
		line(beam.start, beam.end, 2.81, tint)
	for bit in shards:
		var color := bit.shade
		color.a = minf(1., bit.life / bit.duration * 1.68)
		line(bit.p, bit.p - bit.v * .088, bit.width, color)
	for i in strays.size():
		var p := strays[i]
		p.z = fposmod(p.z - run.distance, 99.) - 19.
		var length0 := .216 + .74 * run.speed / Escort.BASE_SPEED
		if roaming:
			p = run.player + heading * p
		line(p, p + heading.z * length0, .044, Color(.71, .859, 1., .56))
	tracks.surface_end()
