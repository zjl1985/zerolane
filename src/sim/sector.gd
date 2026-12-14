extends "res://src/sim/escort.gd"
## Unbounded flight in a stationary reference frame. Distances are five metres
## per unit. No camera, input device, save path or mission clock in this model.
const Fleet = preload("res://src/sim/fleet.gd")
const Clearance = preload("res://src/flight/clearance.gd")
enum Power { BALANCED, ATTACK, DEFENSE, FLIGHT }
const MODES := ["均衡", "火力", "防护", "机动"]
const TRADEOFFS := [
	"均衡    /    各系统恢复标准输出",
	"火力    /    每发热量 −30%    ·    暂停回盾",
	"防护    /    回盾 +80%    ·    脉冲充能 +40%    ·    航速 −25%",
	"机动    /    航速 +25%    ·    转向 +20%    ·    每发热量 +45%"
]
enum NodeId { DAWN, CAPE, RELAY, WRECK, RIFT, CROWN, PIN }
const LABELS := ["晨星港", "远岬站", "废弃中继站", "白沙残骸", "裂谷深处", "王冠哨所", "自定航点"]
const LOCATIONS := [
	Vector3.ZERO,
	Vector3(265, -26, 1080),
	Vector3(0, 14, 320),
	Vector3(427, 73, 535),
	Vector3(-327, -41, 547),
	Vector3(-105, 69, 950)
]
const BRIEFS := [
	"靠港修复飞船，结算全部战利品。",
	"可在此结算、换装和接返程货运。",
	"两架游猎机，适合试试新装备。",
	"没有守卫，靠近发光的补给箱即可回收。",
	"三架带护盾的精英机，注意交叉火力。",
	"击落两架护卫，解除守望者的屏障。"
]
const GARRISONS := {2: [1, 2], 4: [6, 7, 8], 5: [14, 15, 13]}
var stations := [
	Transform3D(Basis.from_euler(Vector3(-.24, .43, -1.25)), Vector3(-158, 25, 65)),
	Transform3D(Basis.from_euler(Vector3(.28, -.93, 1.19)), Vector3(406, -6, 1021))
]
var relays := [
	Transform3D(Basis.from_euler(Vector3(.31, .49, -.61)), Vector3(51., 43., 339.)),
	Transform3D(Basis.from_euler(Vector3(-.49, -.61, .92)), Vector3(-59., 115., 982.)),
	Transform3D(Basis.from_euler(Vector3(.21, -.84, -1.27)), Vector3(-163., 125., 1009.)),
	Transform3D(Basis.from_euler(Vector3(.73, .28, .12)), Vector3(-99., 7., 1002.))
]
var wreck_pose := Transform3D(
	Basis.from_euler(Vector3(.548, -.35, .85)), LOCATIONS[NodeId.WRECK] + Vector3(-12, -32, 17)
)
const MAGNET := 21.
const DOCK_DISTANCE := 32.
const DOCK_SPEED := 6.
const BOOST_MAX := 4.
const WRECK_PRICE := 175
const DROP_PRICE := 45
const LOCK_RANGE := 340.


class Controls:
	var steer := Vector2.ZERO
	var throttle := 0.
	var lateral := 0.
	var roll := 0.
	var brake := false
	var boost := false
	var fire := false
	var tracking := false
	var guard := false
	var dock := false
	var point := Vector3.ZERO
	var aim_id := -1


class Cache:
	var pos: Vector3
	var value: int
	var field: bool

	func _init(p: Vector3, worth: int, cargo: bool = false) -> void:
		pos = p
		value = worth
		field = cargo


var location := NodeId.RELAY
var pin := Vector3.INF
var start_port := 0
var landed := -1
var order := -1
var cargo_name := ""
var deposit := 0
var margin := 0
var guidance := false
var lock_id := -1
var manual_lock := false
var navigator := preload("res://src/sim/navigation.gd").new()
var orientation := Basis.IDENTITY
var bank := 0.
var turn := Vector2.ZERO
var mode := Power.BALANCED
var rated_cruise := 44.
var cruise := 44.
var response := 1.
var power := 0.
var boost := BOOST_MAX
var boost_delay := 0.
var boosting := false
var motion := Vector3.ZERO
var crash_delay := 0.
var obstacle := false
var bounty := 0
var recovered := 0
var loot: Array[Cache] = []
var rocks: Array[Vector4] = []
var buildings := Clearance.new()
var areas: Dictionary = {}
var engaged: Dictionary = {}
var message := ""
var display_time := 0.


func _init(modules: Array = [true, true, true], drive_level: int = 0, frame: int = 0, port: int = 0) -> void:
	super(modules, drive_level, frame)
	start_port = port
	player = LOCATIONS[port]
	phase = Phase.INTERCEPT
	if port == 1:
		orientation = Basis(Vector3.UP, PI)
		location = NodeId.WRECK
	var stats := Fleet.stats(frame, modules, drive_level)
	rated_cruise = stats[1] / 5.
	cruise = rated_cruise
	response = stats[2] / 64.
	speed = 19.
	power = speed / cruise
	motion = orientation.z * speed
	for i in 2:
		buildings.habitats.append(stations[i].affine_inverse())
		# Mooring rings stand beyond the berth, leaving all direct approaches open.
		buildings.beacon(ring(i), 26.)
	for transform in relays:
		buildings.relays.append(transform.affine_inverse())
	buildings.wrecks.append(wreck_pose.affine_inverse())
	for site in GARRISONS:
		for id in GARRISONS[site]:
			var c := Contact.new(id)
			c.targets_cargo = false
			areas[id] = site
			c.maximum = 158 if c.is_warden else (26 if site == NodeId.RELAY else 38)
			c.hp = c.maximum
			c.ward_max = 42 if c.is_warden else (16 if site != NodeId.RELAY else 0)
			c.ward = c.ward_max
			c.barrier = c.is_warden
			c.cooldown = .84 + .47 * (id % 3)
			c.pos = orbit(c)
			contacts.append(c)
	for p in [Vector3.ZERO, Vector3(39, 7, 21), Vector3(-29, -8, -38), Vector3(-38, 21, 34)]:
		loot.append(Cache.new(LOCATIONS[NodeId.WRECK] + p, WRECK_PRICE, true))
	terrain()
	navigator.setup(rocks, buildings)


static func ring(site: int) -> Vector3:
	return LOCATIONS[site] + Vector3(0., 0., -43. if site == 0 else 43.)


static func reward(id: int) -> int:
	return 920 if id == 13 else (165 if id < 6 else 255)


func terrain() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 417284
	# Large silhouettes serve as cover. Small visual fragments have no colliders.
	for p in [
		Vector4(-116, -60, 249, 28),
		Vector4(87, 58, 298, 36),
		Vector4(164, -101, 467, 48),
		Vector4(-189, 37, 686, 92),
		Vector4(392, -64, 421, 67),
		Vector4(-467, -38, 498, 93)
	]:
		if away_from_routes(p):
			rocks.append(p)
	for i in 300:
		var centre: Vector3 = LOCATIONS[2 + i % 4]
		var a := rng.randf() * TAU
		var r := rng.randf_range(69., 320.)
		var p := centre + Vector3(r * cos(a), rng.randfn(0., 65.) - r * cos(a) * .24, r * sin(a))
		var radius := 3.7 + pow(rng.randf(), 3.4) * 45.
		var rock := Vector4(p.x, p.y, p.z, radius)
		if away_from_routes(rock):
			rocks.append(rock)


func away_from_routes(rock: Vector4) -> bool:
	var p := Vector3(rock.x, rock.y, rock.z)
	if p.z < 210. and absf(p.x) < 94. + rock.w and absf(p.y) < 99. + rock.w:
		return false
	if p.z > 870. and absf(p.x - 265.) < 87. + rock.w and absf(p.y + 26.) < 99. + rock.w:
		return false
	var outbound := p - LOCATIONS[NodeId.CAPE]
	if (
		outbound.z < 0.
		and outbound.length() > 60.
		and outbound.normalized().dot(Vector3(.317, .028, -1.).normalized()) > .976
	):
		return false
	if p.z > 60. and absf(p.x) < .19 * p.z and absf(p.y) < .25 * p.z and rock.w / p.z > .049:
		return false
	for relay in relays:
		if p.distance_to(relay.origin) < rock.w + 38.:
			return false
	for t in stations:
		if p.distance_to(t.origin) < rock.w + 121.:
			return false
	for i in LOCATIONS.size():
		if p.distance_to(LOCATIONS[i]) < rock.w + 76.:
			return false
		for j in i:
			var q := Geometry3D.get_closest_point_to_segment(p, LOCATIONS[i], LOCATIONS[j])
			if p.distance_to(q) < rock.w + 31.:
				return false
	for r in rocks:
		if p.distance_squared_to(Vector3(r.x, r.y, r.z)) < pow(rock.w + r.w, 2):
			return false
	return true


func blocked_at(p: Vector3, skin: float = 2.45) -> bool:
	if buildings.blocks(p):
		return true
	for r in rocks:
		if absf(p.z - r.z) > r.w + skin:
			continue
		if p.distance_squared_to(Vector3(r.x, r.y, r.z)) < (r.w + skin) * (r.w + skin):
			return true
	return false


func clear_path(a: Vector3, b: Vector3) -> bool:
	var low := minf(a.z, b.z)
	var high := maxf(a.z, b.z)
	for r in rocks:
		if r.z + r.w < low or r.z - r.w > high:
			continue
		var centre := Vector3(r.x, r.y, r.z)
		if centre.distance_squared_to(Geometry3D.get_closest_point_to_segment(centre, a, b)) <= r.w * r.w:
			return false
	var n := maxi(1, ceili(a.distance_to(b) / 4.))
	for i in n:
		if buildings.blocks(a.lerp(b, float(i + 1) / n)):
			return false
	return true


func show_message(s: String, seconds: float = 2.4) -> void:
	message = s
	display_time = seconds


func delivered() -> bool:
	return order >= 0 and landed == 1 - start_port and phase == Phase.CLEARED


func payout() -> int:
	return bounty + recovered + (margin if delivered() else 0) if phase == Phase.CLEARED else 0


func remaining(site: int) -> int:
	var count := 0
	if site == NodeId.WRECK:
		for box in loot:
			if box.field:
				count += 1
		return count
	for c in contacts:
		if areas[c.id] == site:
			count += 1
	return count


func worth(site: int) -> int:
	if site == NodeId.WRECK:
		return remaining(site) * WRECK_PRICE
	var total := 0
	for c in contacts:
		if areas[c.id] == site:
			total += reward(c.id)
	return total


func nearby_port() -> int:
	for i in 2:
		if player.distance_to(LOCATIONS[i]) <= DOCK_DISTANCE:
			return i
	return -1


func can_dock() -> bool:
	return nearby_port() >= 0 and motion.length() <= DOCK_SPEED


func pin_available(point: Vector3) -> bool:
	# Give guidance some clearance to decelerate at an off-lane destination.
	return point.is_finite() and not blocked_at(point, 14.) and not buildings.blocks(point, navigator.PADDING)


func destination() -> Vector3:
	if location == NodeId.PIN:
		return pin
	if location == NodeId.WRECK:
		var best := INF
		var result: Cache
		for box in loot:
			if box.field and player.distance_to(box.pos) < best:
				result = box
				best = player.distance_to(box.pos)
		if result:
			return result.pos
	return LOCATIONS[location]


func distribute(profile: Power) -> void:
	mode = profile
	thermal_gain = .7 if profile == Power.ATTACK else (1.45 if profile == Power.FLIGHT else 1.)
	guard_rate = 1.4 if profile == Power.DEFENSE else 1.
	recharge_rate = 6.2 * (1.8 if profile == Power.DEFENSE else (0. if profile == Power.ATTACK else 1.))
	cruise = rated_cruise * (.75 if profile == Power.DEFENSE else (1.25 if profile == Power.FLIGHT else 1.))
	show_message(TRADEOFFS[mode], 3.5)


func guide_to(site: int) -> void:
	if site == NodeId.PIN:
		if not pin_available(pin):
			return
	elif site < 0 or site >= LOCATIONS.size():
		return
	location = site as NodeId
	guidance = true
	navigator.plot(player, destination())
	if not navigator.reachable:
		cancel_route()
		return
	show_message("领航开启    /    " + LABELS[location])


func cancel_route() -> void:
	guidance = false
	power = 0.
	show_message("航线受阻    /    请先手动驶离障碍或另选航点")


func cycle_lock() -> void:
	var options: Array[int] = []
	for c in contacts:
		if not c.barrier and player.distance_to(c.pos) <= LOCK_RANGE:
			options.append(c.id)
	if options.is_empty():
		show_message("附近没有可锁定的敌机")
		return
	lock_id = options[(options.find(lock_id) + 1) % options.size()]
	manual_lock = true


func acquire() -> void:
	var found := contact(lock_id)
	if (
		found
		and guidance
		and not manual_lock
		and areas[found.id] != location
		and found.pos.distance_to(player) > 195.
	):
		found = null
	if found and not found.barrier and found.pos.distance_to(player) < LOCK_RANGE:
		if manual_lock or (found.pos - player).normalized().dot(orientation.z) > .55:
			return
	manual_lock = false
	lock_id = -1
	var score := INF
	for c in contacts:
		var offset := c.pos - player
		if c.barrier or offset.length() > LOCK_RANGE:
			continue
		if guidance and offset.length() > 195. and areas[c.id] != location:
			continue
		var weight := offset.length() + 127. * (1. - orientation.z.dot(offset.normalized()))
		if weight < score:
			score = weight
			lock_id = c.id


func bearing(to: Vector3) -> Vector2:
	var d := orientation.inverse() * (to - player).normalized()
	if d.length_squared() < .01:
		return Vector2.ZERO
	return Vector2(atan2(d.x, d.z), asin(clampf(d.y, -1., 1.)))


func fly(input: Controls) -> void:
	var stick := input.steer
	var rolling := input.roll
	var target := contact(lock_id)
	var tracking := input.tracking and target != null
	if (
		not stick.is_zero_approx()
		or input.throttle != 0.
		or input.brake
		or input.lateral != 0.
		or tracking
		or input.boost
	):
		guidance = false
	if tracking:
		var offset := bearing(target.pos)
		stick = offset * 3.2
		if input.throttle == 0. and not input.brake and not input.boost:
			var desired := clampf((player.distance_to(target.pos) - 71.) * 1.13, 0., cruise)
			power = desired / cruise * (1. - smoothstep(.08, 1.05, offset.length()))
	elif guidance:
		var goal := navigator.next(player, destination())
		var delta := goal - player
		var offset := bearing(goal)
		stick = offset * 2.72
		# Guidance leads to the edge of a hostile formation. Keep closing the
		# distance only when the player takes the controls or starts tracking.
		var hostile := not navigator.via and location in GARRISONS and remaining(location) > 0
		var standoff := 104. if hostile else 5.
		var approach := clampf((delta.length() - standoff) * 1.42, 0., cruise)
		power = approach / cruise * (1. - smoothstep(.08, 1.15, offset.length()))
		if not navigator.reachable:
			cancel_route()
		elif not navigator.via and delta.length() < standoff + 5. and motion.length() <= DOCK_SPEED:
			guidance = false
			power = 0.
			show_message("已到达    /    " + LABELS[location])
	turn = turn.lerp(stick.limit_length(), 1. - exp(-STEP * 10.4))
	var steer_rate := STEP * 1.59 * response * (.74 if boosting else 1.)
	if mode == Power.FLIGHT:
		steer_rate *= 1.2
	var yaw := Basis(Vector3.UP, turn.x * steer_rate)
	var pitch := Basis(Vector3.RIGHT, -turn.y * steer_rate)
	orientation = (orientation * yaw * pitch * Basis(Vector3.BACK, rolling * STEP * 1.87)).orthonormalized()
	bank = lerpf(bank, clampf(turn.x * .55 + input.lateral * .31, -.72, .72), STEP * 4.8)
	power = clampf(power + STEP * input.throttle * .937, 0., 1.)
	if input.brake:
		power = 0.
	boost_delay = maxf(0., boost_delay - STEP)
	boosting = input.boost and boost > 0. and not input.brake and boost_delay <= 0.
	if boosting:
		boost = maxf(0., boost - STEP)
		if boost <= 0.:
			boost_delay = 2.
	else:
		boost = minf(BOOST_MAX, boost + STEP * .57)
	var desired_speed := cruise * (1.93 if boosting else power)
	speed = move_toward(speed, desired_speed, STEP * cruise * (3.2 if input.brake else 1.67))
	var desired_motion := orientation * Vector3(21. * agility * input.lateral, 0., speed)
	motion = motion.lerp(desired_motion, 1. - exp(-STEP * (16. if input.brake else 7.5)))
	var next := player + motion * STEP
	crash_delay = maxf(0., crash_delay - STEP)
	obstacle = blocked_at(player + motion * .69)
	if blocked_at(next):
		if crash_delay <= 0. and motion.length() > 4.:
			scraped += 1
			impact(false, clampi(roundi(motion.length() * .56), 6, 45))
			cue(Cue.SCRAPE, player)
			crash_delay = 1.1
		power = 0.
		speed = 0.
		motion = -motion * .55
		guidance = false
		show_message("前方有障碍    /    转向或侧移脱离")
	else:
		player = next
		distance += motion.length() * STEP


func orbit(c: Contact) -> Vector3:
	var t := c.age * (.26 if c.is_warden else .49) + 2.23 * c.id
	var radius := 12. if c.is_warden else 29.
	return LOCATIONS[areas[c.id]] + Vector3(sin(t) * radius, 8. * cos(.79 * t), cos(t) * radius)


func avoid_overlap(c: Contact) -> Vector3:
	var away := Vector3.ZERO
	# Steer clear of the pilot's projected path. A nudge sideways keeps
	# head-on contacts out of the chase camera during a close pass.
	var future := player + motion * .46
	var near := Geometry3D.get_closest_point_to_segment(c.pos, player, future)
	var space := 28. if c.is_warden else 16.
	if c.pos.distance_to(near) < space:
		var side := orientation.x * (1. if c.id % 2 == 0 else -1.)
		away += (c.pos - near + side * 3.).normalized() * (space - c.pos.distance_to(near)) * 3.
	for other in contacts:
		if other == c or areas[other.id] != areas[c.id]:
			continue
		var gap := 23. if other.is_warden or c.is_warden else 11.
		var delta := c.pos - other.pos
		if delta.length() < gap:
			away += delta.normalized() * (gap - delta.length()) * 2.5
	return away.limit_length(48.)


func opponents() -> void:
	var boss := contact(13)
	if boss and boss.barrier and remaining(NodeId.CROWN) == 1:
		boss.barrier = false
		cue(Cue.BARRIER, boss.pos)
		show_message("护卫已清除    /    守望者屏障解除")
	for c in contacts:
		c.age += STEP
		c.flashes = maxf(0., c.flashes - STEP)
		c.recent_hit = maxf(0., c.recent_hit - STEP)
		var site: int = areas[c.id]
		var home: Vector3 = LOCATIONS[site]
		var d := player.distance_to(c.pos)
		if d < 195. or c.flashes > 0.:
			if not engaged.has(site):
				engaged[site] = true
				cue(Cue.WARN, c.pos)
				show_message("遭遇敌机    /    " + LABELS[site])
		if player.distance_to(home) > 336.:
			engaged.erase(site)
		var goal := orbit(c)
		var active := engaged.has(site)
		if active:
			var axis := (player - home).normalized()
			if axis.is_zero_approx():
				axis = Vector3.FORWARD
			var angle := .68 * c.age + c.id * 2.09
			var radial := axis.cross(Vector3.UP).normalized()
			if radial.is_zero_approx():
				radial = Vector3.RIGHT
			goal = player - axis * (90. if c.is_warden else 54.)
			if site == NodeId.CROWN:
				var flank := 0. if c.is_warden else (35. if c.id == 14 else -35.)
				goal += radial * (flank + 10. * sin(angle)) + axis.cross(radial) * 14. * cos(angle)
			else:
				goal += radial * 29. * sin(angle) + axis.cross(radial) * 14. * cos(angle)
			goal = home + (goal - home).limit_length(143.)
		var move := (goal - c.pos).limit_length(15. if c.is_warden else 23.)
		if active:
			move += avoid_overlap(c)
		c.velocity = c.velocity.lerp(move, STEP * 2.7)
		var next := c.pos + c.velocity * STEP
		if blocked_at(next, 4.):
			c.velocity = (home - c.pos).normalized() * 16.
		else:
			c.pos = next
		c.roll = c.velocity.x * .021
		if not active or d > 188.:
			continue
		c.cooldown = maxf(0., c.cooldown - STEP)
		if c.cooldown > 0. or not clear_path(c.pos, player):
			continue
		var pace := 104. if c.is_warden else 88.
		var anticipation := .63 if c.id < 6 else (.94 if c.barrages % 3 == 1 else .57)
		var aim := player + motion * minf(1.55, d / pace * anticipation)
		c.barrages += 1
		var delta := (aim - c.pos).normalized()
		var shot := Pulse.new(
			c.pos, c.pos + delta * pace * 3., 3., 32 if c.is_warden else (12 if c.id < 6 else 17), true, 0
		)
		shot.heavy = c.is_warden
		pulses.append(shot)
		c.cooldown = (
			([1.79, .68, 2.83][c.barrages % 3])
			if c.is_warden
			else (2.8 if c.id < 6 else 2.23) + .15 * (c.id % 3)
		)
		cue(Cue.FIRE, c.pos, -1 if c.is_warden else 1)


func destroyed(c: Contact) -> void:
	var pay := reward(c.id)
	bounty += pay
	var site: int = areas[c.id]
	loot.append(Cache.new(c.pos, DROP_PRICE))
	show_message(("%s 已肃清" % LABELS[site] if remaining(site) == 0 else "击毁敌机") + "    /    +%d CR" % pay)


func imminent(shot: Pulse) -> bool:
	var delta := player - shot.pos
	return delta.length() < 82. and delta.normalized().dot(shot.velocity.normalized()) > .92


func projectiles() -> void:
	for i in range(pulses.size() - 1, -1, -1):
		var shot := pulses[i]
		var prev := shot.pos
		shot.ttl -= STEP
		var remove := false
		if shot.hostile:
			shot.pos += shot.velocity * STEP
			if not clear_path(prev, shot.pos):
				remove = true
				cue(Cue.SCRAPE, shot.pos)
			elif player.distance_to(Geometry3D.get_closest_point_to_segment(player, prev, shot.pos)) < 3.8:
				remove = true
				impact(false, shot.damage)
		else:
			remove = outgoing(shot, prev)
		if remove or shot.ttl <= 0.:
			pulses.remove_at(i)


func recover() -> void:
	for i in range(loot.size() - 1, -1, -1):
		var box := loot[i]
		var d := box.pos.distance_to(player)
		if d > MAGNET:
			continue
		box.pos = box.pos.move_toward(player, STEP * 135.)
		if d > 5.:
			continue
		caches += 1
		recovered += box.value
		hull = mini(100, hull + 12)
		shield = minf(max_shield, shield + 27.)
		cue(Cue.RECOVER, player, box.value)
		loot.remove_at(i)
		show_message("已回收    /    +%d CR    ·    维修补给" % box.value)
		if box.field and remaining(NodeId.WRECK) == 0 and location == NodeId.WRECK:
			guidance = false
			power = 0.
			show_message("白沙残骸已回收    /    打开星图选择航点", 4.)


func advance(input: Controls) -> void:
	events.clear()
	if ended():
		return
	ticks += 1
	elapsed = ticks * STEP
	display_time = maxf(0., display_time - STEP)
	acquire()
	fly(input)
	opponents()
	acquire()
	var firing := input.fire
	var id := input.aim_id
	var goal := input.point if input.point != Vector3.ZERO else player + orientation.z * rack.reach()
	if input.tracking:
		id = lock_id
		var target := contact(lock_id)
		firing = target != null and player.distance_to(target.pos) <= rack.reach()
		if firing:
			firing = (
				orientation.z.dot((target.pos - player).normalized()) > .93 and clear_path(player, target.pos)
			)
			goal = target.pos
	update_systems(firing)
	if input.guard:
		parry()
	if firing:
		fire(id, goal, orientation)
	projectiles()
	if not contact(lock_id):
		acquire()
	if hull <= 0:
		phase = Phase.LOST
		lost_ship = true
		cue(Cue.BLAST, player, 2)
		return
	recover()
	if input.dock:
		if can_dock():
			landed = nearby_port()
			phase = Phase.CLEARED
			cue(Cue.EXIT)
		elif nearby_port() >= 0:
			show_message("靠泊请先减速至 30 m/s 以下")
		else:
			show_message("请靠近港口，或在星图上选择港口领航")
