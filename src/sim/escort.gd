extends RefCounted

## Fixed-tick encounter in the moving reference frame of the convoy.
## +X is port (screen left), +Y is up and +Z is forward. No rendering or Input here.
enum Phase { LAUNCH, INTERCEPT, CHANNEL, AMBUSH, WARDEN, ARRIVAL, CLEARED, LOST }
enum Cue { FIRE, HIT, CRUSH, BLAST, WARN, SHIELD, DEFLECT, RECOVER, SCRAPE, HEAT, BARRIER, EXIT }
const Arsenal = preload("res://src/sim/arsenal.gd")
const STEP := 1.0 / 60.0
const END := 89.0
const BASE_SPEED := 38.0
const BASE_PAY := 900
const CHARGE := 5.5
const PLAYER_BOUNDS := Vector2(18., 10.25)
const CORE_HP := 146
const HOLD := [0., 21.6, 0., 55.8, 78.25]
const OBSTACLES := [
	# Position in the lane, route time at closest approach, effective radius.
	Vector4(-4., -1., 26.7, 6.7),
	Vector4(5., 1.25, 30.9, 6.4),
	Vector4(-2., 4.2, 35.1, 7.4)
]
const CACHES := [Vector3(9., 2., 26.7), Vector3(-8., 3., 30.9), Vector3(9., -4.1, 35.1)]
const WAVES := [
	# Arrival, actor ID, number of contacts. IDs also determine approach and flight pattern.
	Vector3(6.45, 1, 3),
	Vector3(13.25, 4, 2),
	Vector3(37.5, 6, 3),
	Vector3(43.45, 9, 2),
	Vector3(49., 11, 2),
	Vector3(56.5, 13, 3)
]


class Contact:
	var id: int
	var pos := Vector3.ZERO
	var velocity := Vector3.ZERO
	var age := 0.
	var cooldown := 0.
	var flashes := 0.
	var hp: int
	var maximum: int
	var ward := 0
	var ward_max := 0
	var recent_hit := 0.
	var armor_damage := 0
	var shield_damage := 0
	var targets_cargo := false
	var is_warden := false
	var barrier := false
	var barrages := 0
	var roll := 0.

	func _init(number: int) -> void:
		id = number
		is_warden = id == 13
		maximum = CORE_HP if is_warden else (18 if id < 6 else 22)
		hp = maximum
		cooldown = 2.33 + float(id % 3) * .59
		targets_cargo = (id % 2 == 0)
		pos = at_time(0.)

	func at_time(t: float) -> Vector3:
		if is_warden:
			return Vector3(
				10. * sin(t * .43), 5. + 5. * sin(.71 * t), 71. + 13. * cos(t * .38) + 141. * exp(-1.07 * t)
			)
		var side := -1.0 if id in [1, 4, 6, 9, 11, 14, 16] else 1.0
		var high := id in [3, 8, 10, 12, 15, 17]
		var wide := id in [3, 8]
		var a := float(id) * .658
		var speed := .636 + float(id % 4) * .126
		var x := (26. if id >= 14 else (1. if wide else 18.5)) * side
		var y := 12. if high else (4.5 if id % 2 else -3.)
		x += (10. if id >= 14 else 12.6) * sin(t * speed + a)
		y += 6.04 * sin(t * (speed + .43) + a)
		var end := Vector3(x, y, 48. + 12. * cos(t * .84 + a) + (9. if high else 0.))
		var start := Vector3(88. * side, 26. * sin(a), 149. + 30. * cos(a))
		return start.lerp(end, 1. - pow(maxf(0., 1. - t / 2.81), 2.45))

	func move() -> void:
		age += STEP
		var dest := at_time(age)
		velocity = (dest - pos) / STEP
		pos = dest
		roll = clampf(-velocity.x * .021, -.53, .53) + .091 * cos(age * 2.)
		flashes = maxf(0., flashes - STEP)
		recent_hit = maxf(0., recent_hit - STEP)


class Pulse:
	var pos: Vector3
	var velocity: Vector3
	var hostile: bool
	var target: int
	var damage: int
	var ttl: float
	var heavy := false
	var kind := 0
	var start: Vector3
	var end: Vector3
	var duration: float

	func _init(p: Vector3, dest: Vector3, seconds: float, value: int, enemy: bool, id: int) -> void:
		pos = p
		start = p
		end = dest
		duration = seconds
		velocity = (dest - p) / seconds
		ttl = seconds if enemy else .91
		damage = value
		hostile = enemy
		target = id


class Event:
	var kind: Cue
	var position: Vector3
	var value: int

	func _init(action: Cue, where: Vector3, amount: int) -> void:
		kind = action
		position = where
		value = amount


var phase: Phase = Phase.LAUNCH
var ticks := 0
var elapsed := 0.0
var route_time := 0.0
var distance := 0.
var speed := 0.
var wave := 0
var second_guard := false
var player := Vector3.ZERO
var hauler := Vector3.ZERO
var velocity := Vector2.ZERO
var hull := 100
var convoy := 100
var shield := 54.
var max_shield := 54.
var heat := .0
var thermal_gain := 1.
var recharge_rate := 6.2
var guard_rate := 1.
var overheated := false
var shot_delay := 0.
var guard := 0.
var recharge := 0.
var cooldown := .0
var agility := 1.

var cooldown_max := CHARGE
var contacts: Array[Contact] = []
var pulses: Array[Pulse] = []
var arcs: Array[Pulse] = []
var rack := Arsenal.new()
var events: Array[Event] = []
var kills := 0
var blocked := 0
var fired := 0
var hits := 0
var caches := 0
var scraped := 0
var beacons := 0
var collected := 0
var broken := 0
var lost_ship := false
var accepted := false


func _init(modules: Array = [true, true, true], drive_level: int = 0, frame: int = 0) -> void:
	agility = (1.113 if modules[0] else .964) * (.937 if modules[2] else 1.073)
	agility *= 1. + .135 * frame
	max_shield = (62. if modules[2] else 48.) - 8. * frame
	shield = max_shield
	cooldown_max = CHARGE - (.58 if modules[1] else .0) - .19 * drive_level - .47 * frame
	hauler = hauler_at(0.)


static func odometer(p: float) -> float:
	# Match speed continuously while leaving and entering the two slips.
	if p < 4.:
		return BASE_SPEED * p * p / 8.
	if p > END - 4.:
		return BASE_SPEED * (END - 4. - pow(END - p, 2) / 8.)
	return BASE_SPEED * (p - 2.)


static func hauler_at(p: float) -> Vector3:
	var blend := smoothstep(1., 7.6, p) * (1. - smoothstep(76., 85.7, p))
	var evade := smoothstep(21., 25., p) * (1. - smoothstep(35.7, 39.3, p))
	var offset := 18.6 + sin(p * .341) * 4.3 + 7.8 * evade
	var h := 1.4 + 2.17 * sin(.574 * p) + evade * 2.9
	var z := 34. + 4.15 * cos(.36 * p) + 4. * evade
	return Vector3(9., .5, 31.).lerp(Vector3(offset, h, z), blend)


func ended() -> bool:
	return phase in [Phase.CLEARED, Phase.LOST]


func payout() -> int:
	return BASE_PAY + 4 * convoy + caches * 125 if phase == Phase.CLEARED else 0


func grade() -> String:
	if phase != Phase.CLEARED:
		return "–"
	if convoy >= 90 and hull >= 80 and caches >= 2:
		return "S"
	if convoy >= 66 and hull >= 48:
		return "A"
	return "B" if convoy >= 40 else "C"


func contact(id: int) -> Contact:
	for c in contacts:
		if c.id == id:
			return c
	return null


func priority() -> int:
	var best := -1
	var score := INF
	for c in contacts:
		if c.barrier or c.hp <= 0:
			continue
		var rank := c.cooldown - (1.5 if c.targets_cargo else 0.) + c.pos.z * .03
		if rank < score:
			score = rank
			best = c.id
	return best


func spawn(first: int, count: int) -> void:
	for i in count:
		contacts.append(Contact.new(first + i))
	cue(Cue.WARN, Vector3.ZERO, first)


func cue(kind: Cue, where: Vector3 = Vector3.ZERO, value: int = 0) -> void:
	events.append(Event.new(kind, where, value))


func navigate() -> void:
	var prev := distance
	var step := STEP
	if not contacts.is_empty() and phase in [Phase.INTERCEPT, Phase.AMBUSH, Phase.WARDEN]:
		# Stay in formation until this sector is secure. Enemy clocks keep running.
		step *= smoothstep(.0, 1.5, HOLD[phase] - route_time)
	route_time = minf(END, route_time + step)
	distance = odometer(route_time)
	speed = (distance - prev) / STEP
	hauler = hauler_at(route_time)
	while wave < WAVES.size() and route_time >= WAVES[wave].x:
		var group: Vector3 = WAVES[wave]
		spawn(int(group.y), int(group.z))
		wave += 1
	if route_time >= 78.5:
		phase = Phase.ARRIVAL
	elif route_time >= 56.5:
		phase = Phase.WARDEN
	elif route_time >= 37.5:
		phase = Phase.AMBUSH
	elif route_time >= 22.:
		phase = Phase.CHANNEL
	elif route_time >= 6.45:
		phase = Phase.INTERCEPT


func strafe(stick: Vector2) -> void:
	var p := Vector2(player.x, player.y)
	var active := smoothstep(2.4, 5.8, route_time) * (1. - smoothstep(78.5, 82.3, route_time))
	var request := stick.limit_length() * 21.7 * agility * active
	if active < 1.:
		request -= p * (1. - active) * 2.3
	velocity = velocity.lerp(request, 1. - exp(-STEP * 7.95 * agility))
	p += velocity * STEP
	for axis in 2:
		if absf(p[axis]) > PLAYER_BOUNDS[axis]:
			p[axis] = signf(p[axis]) * PLAYER_BOUNDS[axis]
			velocity[axis] = 0.
	player = Vector3(p.x, p.y, 0.)


func obstacles() -> void:
	for i in OBSTACLES.size():
		if beacons & (1 << i):
			continue
		var hazard: Vector4 = OBSTACLES[i]
		if route_time < hazard.z:
			break
		beacons |= 1 << i
		var cache: Vector3 = CACHES[i]
		var p := Vector2(player.x, player.y)
		if p.distance_to(Vector2(hazard.x, hazard.y)) < hazard.w + 2.35:
			broken |= 1 << i
			if guard <= 0.:
				scraped += 1
				impact(false, 41)
				cue(Cue.SCRAPE, player)
			else:
				cue(Cue.DEFLECT, player)
		elif p.distance_to(Vector2(cache.x, cache.y)) < 5.75:
			caches += 1
			collected |= 1 << i
			shield = minf(max_shield, shield + 26.)
			convoy = mini(100, convoy + 12)
			cue(Cue.RECOVER, player, i)


func impact(cargo: bool, amount: int) -> void:
	if guard > 0.:
		blocked += 1
		cue(Cue.DEFLECT, hauler if cargo else player)
		return
	if cargo:
		convoy = maxi(0, convoy - amount)
		cue(Cue.CRUSH, hauler, -amount)
	else:
		recharge = 4.35
		hull = maxi(0, hull - maxi(0, amount - floori(shield)))
		shield = maxf(0., shield - amount)
		cue(Cue.CRUSH, player, amount)


func parry() -> void:
	if cooldown > 0.:
		return
	guard = 1.21
	cooldown = cooldown_max
	cue(Cue.SHIELD, player)
	for i in range(pulses.size() - 1, -1, -1):
		if not pulses[i].hostile:
			continue
		cue(Cue.DEFLECT, pulses[i].pos)
		pulses.remove_at(i)
		blocked += 1


func imminent(shot: Pulse) -> bool:
	return shot.ttl < 1.05


func select_weapon(slot: int) -> bool:
	return rack.equip(slot)


func initialise_rack(ranks: Array, selected: int) -> void:
	rack.levels = ranks.duplicate()
	rack.equip(selected)


func clear_path(_a: Vector3, _b: Vector3) -> bool:
	return true


func fire(target_id: int, point: Vector3, orientation: Basis = Basis.IDENTITY) -> void:
	if shot_delay > 0 or overheated:
		return
	var kind := rack.selected
	var pos := player + orientation * Vector3(3.41 if fired % 2 == 0 else -3.41, .35, 1.59)
	var dest := point
	var c := contact(target_id)
	if c and c.pos.distance_to(player) > rack.reach():
		c = null
		target_id = -1
	var pace := 242. if kind == 0 else 168.
	if c:
		dest = c.pos
		if kind != Arsenal.Slot.PRISM:
			dest += c.velocity * minf(.28, pos.distance_to(c.pos) / (pace - 5.))
	var aim := (dest - pos).normalized()
	if aim.is_zero_approx():
		aim = orientation.z
	var shot := Pulse.new(pos, pos + aim * rack.reach(), rack.reach() / pace, rack.damage(), false, target_id)
	shot.kind = kind
	shot.ttl = shot.duration
	fired += 1
	# Round to physics frames. Heat and recovery are shared across all slots.
	shot_delay = STEP * (Arsenal.INTERVALS[kind] - .01)
	heat += Arsenal.VOLUMES[kind] * thermal_gain
	if heat >= 1.:
		heat = 1.
		overheated = true
		cue(Cue.HEAT)
	cue(Cue.FIRE, pos)
	if kind == Arsenal.Slot.PRISM:
		var victim: Contact
		var d := rack.reach()
		for foe in contacts:
			var closest := Geometry3D.get_closest_point_to_segment(foe.pos, pos, shot.end)
			if closest.distance_to(foe.pos) > (7.3 if foe.is_warden else 3.47):
				continue
			if pos.distance_to(closest) < d:
				d = pos.distance_to(closest)
				victim = foe
		if victim and clear_path(pos, victim.pos):
			shot.pos = victim.pos
			shot.end = victim.pos
			hit(victim, shot)
		elif not clear_path(pos, shot.end):
			# Stop the light ribbon at the first obstruction, even on a miss.
			var a := 0.
			var b := 1.
			for i in 9:
				var centre := (a + b) * .5
				if clear_path(pos, pos.lerp(shot.end, centre)):
					a = centre
				else:
					b = centre
			shot.end = pos.lerp(shot.end, a)
			cue(Cue.SCRAPE, shot.end)
		shot.ttl = .115
		arcs.append(shot)
	else:
		pulses.append(shot)


func opponents() -> void:
	var boss := contact(13)
	if boss:
		if not second_guard and boss.hp <= CORE_HP / 2:
			second_guard = true
			spawn(16, 2)
		var barrier := contacts.size() > 1
		if barrier != boss.barrier:
			boss.barrier = barrier
			cue(Cue.BARRIER, boss.pos, int(barrier))
	for c in contacts:
		c.move()
		c.cooldown -= STEP
		if c.cooldown > 0.:
			continue
		var aim := hauler if c.targets_cargo else player
		var origin := c.pos + Vector3.FORWARD * (5.7 if c.is_warden else 2.18)
		var delay := 1.78 if c.is_warden else 1.38
		var damage := (11 if c.is_warden else 6) if c.targets_cargo else (41 if c.is_warden else 21)
		var shot := Pulse.new(origin, aim, delay, damage, true, 1 if c.targets_cargo else 0)
		shot.heavy = c.is_warden
		pulses.append(shot)
		c.barrages += 1
		c.cooldown = (2.97 if c.is_warden else (3.25 + float(c.id % 3) * .38))
		c.targets_cargo = not c.targets_cargo
		cue(Cue.FIRE, origin, -1 if c.is_warden else 1)


func hit(c: Contact, shot: Pulse) -> void:
	if c.barrier:
		cue(Cue.DEFLECT, shot.pos)
		return
	hits += 1
	var kind := shot.kind
	damage(c, shot.damage, kind, shot.pos)
	if kind == Arsenal.Slot.STREAM:
		return
	var other: Contact
	var limit := 34.
	for foe in contacts.duplicate():
		if foe == c or foe.barrier:
			continue
		var d := c.pos.distance_to(foe.pos)
		if kind == Arsenal.Slot.NOVA and d <= 22. and clear_path(c.pos, foe.pos):
			damage(foe, ceili(shot.damage * .5), kind, foe.pos)
		elif kind == Arsenal.Slot.PRISM and d <= limit and clear_path(c.pos, foe.pos):
			limit = d
			other = foe
	if other:
		var arc := Pulse.new(c.pos, other.pos, .115, ceili(shot.damage * .5), false, other.id)
		arc.kind = kind
		arc.ttl = .115
		arcs.append(arc)
		damage(other, arc.damage, kind, other.pos)
	if kind == Arsenal.Slot.NOVA:
		cue(Cue.BLAST, shot.pos, 0)


func damage(c: Contact, amount: int, kind: int, at: Vector3) -> void:
	c.flashes = .106
	# Track actual health lost, excluding overkill. Fold rapid consecutive
	# hits into one short-lived readout per contact.
	if c.recent_hit <= .18:
		c.shield_damage = 0
		c.armor_damage = 0
	c.recent_hit = .53
	if c.ward > 0:
		var mult := 2 if kind == Arsenal.Slot.PRISM else 1
		var cost := mini(c.ward, mult * amount)
		c.ward -= cost
		c.shield_damage += cost
		amount -= ceili(float(cost) / mult)
		cue(Cue.DEFLECT, at)
	c.armor_damage += mini(c.hp, amount)
	c.hp = maxi(0, c.hp - amount)
	cue(Cue.HIT, at, c.id)
	if c.hp <= 0:
		cue(Cue.BLAST, c.pos, 3 if c.is_warden else 1)
		contacts.erase(c)
		kills += 1
		destroyed(c)


func destroyed(c: Contact) -> void:
	convoy = mini(100, convoy + 2)
	if c.is_warden:
		for shot in pulses:
			if shot.hostile:
				shot.ttl = 0.


func outgoing(shot: Pulse, prev: Vector3) -> bool:
	var aim := contact(shot.target)
	if aim:
		var dir := (aim.pos - shot.pos).normalized()
		if dir.dot(shot.velocity.normalized()) > .81:
			if shot.kind == Arsenal.Slot.STREAM:
				shot.velocity = shot.velocity.lerp(dir * 242., .36)
			else:
				shot.velocity = shot.velocity.lerp(dir * 168., .105)
	shot.pos += shot.velocity * minf(STEP, maxf(0., shot.ttl + STEP))
	if not clear_path(prev, shot.pos):
		cue(Cue.SCRAPE, shot.pos)
		return true
	for c in contacts:
		var closest := Geometry3D.get_closest_point_to_segment(c.pos, prev, shot.pos)
		if closest.distance_to(c.pos) > (7.3 if c.is_warden else 3.47):
			continue
		hit(c, shot)
		return true
	return false


func projectiles() -> void:
	for i in range(pulses.size() - 1, -1, -1):
		var shot := pulses[i]
		if shot.ttl <= 0.:
			pulses.remove_at(i)
			continue
		shot.ttl -= STEP
		var prev := shot.pos
		if shot.hostile:
			if shot.target == 1:
				shot.end = hauler
			var frac := 1. - maxf(0., shot.ttl) / shot.duration
			shot.pos = shot.start.lerp(shot.end, frac)
			shot.pos.y += sin(PI * frac) * (7. if shot.heavy else 3.)
			shot.velocity = (shot.pos - prev) / STEP
			if shot.ttl <= .0001:
				if shot.target == 1 or player.distance_to(shot.end) < 5.3:
					impact(shot.target == 1, shot.damage)
				pulses.remove_at(i)
			continue
		if outgoing(shot, prev):
			pulses.remove_at(i)


func step(
	stick: Vector2, trigger: bool, target_id: int, guard_pressed: bool, point: Vector3 = Vector3(0, 0, 145)
) -> void:
	events.clear()
	if ended():
		return
	ticks += 1
	elapsed = ticks * STEP
	navigate()
	strafe(stick)
	update_systems(trigger)
	if phase != Phase.ARRIVAL and route_time > 3.:
		if guard_pressed:
			parry()
		if trigger:
			fire(target_id, point)
	obstacles()
	opponents()
	projectiles()
	if hull <= 0 or convoy <= 0:
		phase = Phase.LOST
		lost_ship = hull <= 0
		cue(Cue.BLAST, player if lost_ship else hauler, 2)
	elif route_time >= END:
		phase = Phase.CLEARED
		cue(Cue.EXIT)


func update_systems(trigger: bool) -> void:
	for i in range(arcs.size() - 1, -1, -1):
		arcs[i].ttl -= STEP
		if arcs[i].ttl <= 0:
			arcs.remove_at(i)
	guard = maxf(0., guard - STEP)
	cooldown = maxf(0., cooldown - STEP * guard_rate)
	shot_delay = maxf(0., shot_delay - STEP)
	recharge = maxf(0., recharge - STEP)
	if recharge <= 0.:
		shield = minf(max_shield, shield + STEP * recharge_rate)
	if overheated or not trigger or phase == Phase.ARRIVAL:
		heat = maxf(0., heat - STEP * (.56 if overheated else .416))
		if heat <= .06:
			overheated = false
