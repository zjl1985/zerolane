extends "res://src/ui/instruments.gd"

const Sector = preload("res://src/sim/sector.gd")
const Stage = preload("res://src/sector/stage.gd")
const Arsenal = preload("res://src/sim/arsenal.gd")
const CHART := Rect2(36, 30, 230, 73)
const GUIDE := Rect2(272, 30, 137, 73)
const ENERGY := Rect2(36, 111, 230, 49)
const PAUSE := Rect2(1344, 30, 60, 60)
const STICK := Vector2(151, 498)
const TRACK := Vector2(1311, 514)
const PARRY := Rect2(1225, 674, 176, 101)
const DOCK := Rect2(573, 472, 294, 59)
const BOOST := Rect2(234, 399, 116, 58)
const BRAKE := Rect2(234, 537, 116, 58)
const GAS := Rect2(234, 468, 116, 58)
const RESUME := Rect2(425, 490, 590, 61)
const RETRY := Rect2(425, 565, 284, 58)
const LEAVE := Rect2(731, 565, 284, 58)
const AUDIO := Rect2(425, 641, 284, 46)
const VIDEO := Rect2(731, 641, 284, 46)
const CONTINUE := Rect2(427, 573, 335, 64)
const OTHER := Rect2(779, 573, 237, 64)
var stage: Stage
var run: Sector
var touched := false
var low := false
var muted := false
var stopped := false
var pad := Vector2.ZERO
var stick_mode := false
var tracker := false
var saving := false
var prompt := ""
var nameplate := ""
var danger := false
var marker := Vector2(720, 405)


func slot(i: int) -> Rect2:
	return Rect2(969 + 146 * i, 611, 140, 53)


func _draw() -> void:
	if not run:
		return
	if stopped:
		pause_screen()
		return
	if run.ended():
		report()
		return
	guide_marker()
	boxes()
	foes()
	reticle()
	status()
	nav()
	alerts()
	if touched:
		touch_pad()


func to_edge(p: Vector3) -> Vector2:
	var relative := stage.cam.global_transform.affine_inverse() * p
	var offset := Vector2(relative.x, -relative.y)
	if offset.is_zero_approx():
		offset = Vector2.DOWN
	offset /= maxf(absf(offset.x) / 655., absf(offset.y) / 256.)
	return CENTER + offset


func projects(p: Vector3) -> bool:
	return not stage.cam.is_position_behind(p) and Rect2(45, 122, 1350, 517).has_point(stage.screen(p))


func guide_marker() -> void:
	var goal := run.destination()
	var d := goal.distance_to(run.player)
	if d < 12. or (d < 228. and run.location in Sector.GARRISONS and run.remaining(run.location) > 0):
		return
	var inside := projects(goal)
	var pos := stage.screen(goal) if inside else to_edge(goal)
	var tone := MINT if run.guidance else ORANGE
	diamond(pos, 15., SHADOW, 4.)
	diamond(pos, 15., tone, 1.9)
	if inside:
		draw_circle(pos, 3., tone)
	else:
		draw_line(pos, pos + (CENTER - pos).normalized() * 22., tone, 2., true)
	if run.lock_id < 0:
		data(pos.x, pos.y - 24, "%d M" % roundi(d * 5.), 19, tone, .5, true)


func boxes() -> void:
	for box in run.loot:
		var d := run.player.distance_to(box.pos)
		if d > 186. or not projects(box.pos):
			continue
		var pos := stage.screen(box.pos)
		diamond(pos, 13, MINT, 1.7)
		if d < 122. or run.lock_id < 0:
			data(pos.x, pos.y + 33, "+%d CR" % box.value, 17, MINT, .5, true)


func foes() -> void:
	var lock := run.contact(run.lock_id)
	for c in run.contacts:
		var d := run.player.distance_to(c.pos)
		if d > Sector.LOCK_RANGE:
			continue
		var hot := c == lock
		if not projects(c.pos):
			var pos := to_edge(c.pos)
			var normal := (pos - CENTER).normalized()
			var side := normal.orthogonal() * 7.
			draw_polyline(PackedVector2Array([pos + side, pos + normal * 12., pos - side]), RED, 2., true)
			if hot:
				diamond(pos - normal * 10, 6., ORANGE)
			continue
		var p := stage.screen(c.pos)
		var r := clampf((8600. if c.is_warden else 3530.) / maxf(d, 1.), 16., 108.)
		var tint := RED if not c.barrier else DIM
		var focus := ORANGE if hot else tint
		frame(p, Vector2(r, r * .67), 10., ink(SHADOW, .6), 4.)
		frame(p, Vector2(r, r * .67), 10., focus, 1.9)
		if hot:
			arc(p, r + 8., -2.18, -.96, ORANGE, 1.7)
		if c.recent_hit > 0.:
			hit_readout(c, p + Vector2(r + 10., -r * .67 - 10.))
		if d < 235.:
			var y := p.y + r * .67 + 7.
			var span := clampf(r * 2., 48., 128.)
			meter(p.x - span * .5, y, span, 4., float(c.hp) / c.maximum, tint)
			if c.ward > 0:
				meter(p.x - span * .5, y + 6, span, 3., float(c.ward) / c.ward_max, Color("bc9fef"))
			if c.barrier:
				text(p.x, y + 31, "屏障", 15, PALE, .5, true)
			elif hot:
				data(p.x, y + 31, "%d M" % roundi(d * 5.), 18, SNOW, .5, true)
	if not lock:
		return
	var dist := run.player.distance_to(lock.pos)
	var title0 := "守望者" if lock.is_warden else ("游猎机" if lock.id < 6 else ("护卫" if lock.id > 13 else "精英机"))
	plate(514, 30, 412, 78, DEEP, 13., GRID)
	bar(514, 30, 4, 78, RED)
	title(536, 60, "%s  %02d" % [title0, lock.id], 19, SNOW)
	data(902, 61, "%d  /  %d   HP" % [lock.hp, lock.maximum], 21, SNOW, 1.)
	meter(536, 75, 365, 5, float(lock.hp) / lock.maximum, RED, 10)
	if lock.ward > 0:
		meter(536, 88, 365, 4, float(lock.ward) / lock.ward_max, Color("bc9fef"), 10)
		text(741, 59, "护盾   %d" % lock.ward, 15, Color("d2c6ff"), .5)
	else:
		var label := "射程外" if dist > run.rack.reach() else ("追踪" if tracker else "已锁定")
		text(741, 59, label, 15, MINT if dist <= run.rack.reach() else ORANGE, .5)


func hit_readout(c: Sector.Contact, p: Vector2) -> void:
	var life := smoothstep(.01, .19, c.recent_hit)
	var y := p.y - 21. * (.53 - c.recent_hit)
	if c.shield_damage > 0:
		data(p.x, y, "-%d" % c.shield_damage, 22, ink(Color("cdafff"), life), 0., true)
		y -= 21.
	if c.armor_damage > 0:
		data(p.x, y, "-%d" % c.armor_damage, 23, ink(SNOW, life), 0., true)


func reticle() -> void:
	var p := marker if stick_mode and not tracker else CENTER
	if tracker and run.contact(run.lock_id):
		var foe := run.contact(run.lock_id)
		if projects(foe.pos):
			p = stage.screen(foe.pos)
	if stick_mode and not tracker and p.distance_to(CENTER) > 39.:
		draw_dashed_line(CENTER, p, ink(PALE, .54), 1., 5.)
		arc(CENTER, 23., 0., TAU, ink(PALE, .56), 1.)
	var tint: Color = Arsenal.COLORS[run.rack.selected]
	if run.overheated:
		tint = RED
	draw_circle(p, 3.7, SHADOW)
	draw_circle(p, 1.92, SNOW)
	for side in [-1, 1]:
		var a := 0. if side > 0 else PI
		arc(p, 14., a - .93, a + .93, SHADOW, 3.)
		arc(p, 14., a - .93, a + .93, tint, 1.5)
		draw_line(p + Vector2(side * 9, 0), p + Vector2(side * 18, 0), SNOW, 1., true)
	if run.heat > .003:
		arc(p, 19., PI * .28, PI * (.28 + .46 * run.heat), RED if run.heat > .77 else ORANGE, 2.7)
	if stage.fx.hit_time > 0. and projects(stage.fx.hit_pos):
		var pos := stage.screen(stage.fx.hit_pos)
		for dir in EDGES:
			draw_line(pos + dir * 6, pos + dir * 11, SNOW, 1.8, true)


func nav() -> void:
	var tone := MINT if run.guidance else PALE
	plate(36, 30, 230, 73, STEEL if CHART.has_point(pointer) else DEEP, 9., GRID)
	keycap(54, 43, "C", 27., MINT)
	title(96, 63, "星图", 18, SNOW)
	data(248, 63, "%d M" % roundi(run.player.distance_to(run.destination()) * 5.), 18, PALE, 1.)
	text(54, 90, Sector.LABELS[run.location], 16, tone)
	plate(272, 30, 137, 73, STEEL if GUIDE.has_point(pointer) else DEEP, 9., GRID)
	keycap(286, 43, "G", 27., tone)
	title(325, 63, "领航", 18, tone)
	text(289, 90, "自动引导中" if run.guidance else "手动驾驶", 15, tone)
	var power_color: Color = [PALE, ORANGE, CYAN, MINT][run.mode]
	plate(36, 111, 230, 49, STEEL if ENERGY.has_point(pointer) else DEEP, 9., GRID)
	keycap(54, 123, "R", 27., power_color)
	text(95, 142, "配电", 16, PALE)
	title(246, 143, Sector.MODES[run.mode], 18, power_color, 1.)
	plate(1118, 30, 216, 60, DEEP, 9., GRID)
	text(1134, 67, "待结算", 16, PALE)
	data(1317, 69, "%d  CR" % (run.bounty + run.recovered), 24, ORANGE, 1.)
	if run.order >= 0:
		plate(1080, 100, 324, 69, DEEP, 9., GRID)
		title(1097, 127, run.cargo_name, 16, SNOW)
		text(1097, 155, "交货    /    " + Sector.LABELS[1 - run.start_port], 16, MINT)
		data(1386, 150, "+%d CR" % run.margin, 20, MINT, 1.)
	plate(1344, 30, 60, 60, STEEL if PAUSE.has_point(pointer) else DEEP, 9., GRID)
	bar(1364, 51, 6, 19, PALE)
	bar(1378, 51, 6, 19, PALE)
	if run.display_time > 0.:
		var msg := run.message
		var width := maxf(264., FACE.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 34.)
		plate(720 - width * .5, 124, width, 41, DEEP, 8., GRID)
		text(720, 151, msg, 17, SNOW, .5)


func radar() -> void:
	var centre := Vector2(117, 702)
	draw_circle(centre, 77, DEEP)
	arc(centre, 77, 0, TAU, ink(PALE, .5), 1.)
	arc(centre, 41, 0, TAU, ink(PALE, .29), 1.)
	for i in 16:
		var dir := Vector2.from_angle(i * PI / 8.)
		draw_line(centre + dir * 69., centre + dir * 76., ink(PALE, .4), 1.3, true)
	for side in [-1, 1]:
		draw_line(centre, centre + Vector2(46 * side, -54), ink(MINT, .33), 1., true)
	for c in run.contacts:
		if c.pos.distance_to(run.player) > Sector.LOCK_RANGE:
			continue
		var p := radar_point(centre, c.pos)
		draw_circle(p, 3.5, RED)
		if c.id == run.lock_id:
			diamond(p, 7, ORANGE, 1.5)
	for box in run.loot:
		if box.pos.distance_to(run.player) < 300.:
			draw_circle(radar_point(centre, box.pos), 2.9, MINT)
	diamond(radar_point(centre, run.destination()), 5.4, ORANGE)
	symbol("ship", centre.x, centre.y, .61, SNOW)


func radar_point(centre: Vector2, p: Vector3) -> Vector2:
	var rel := run.orientation.inverse() * (p - run.player)
	return centre - Vector2(rel.x, rel.z).limit_length(300.) * .223


func status() -> void:
	radar()
	plate(211, 635, 273, 137, DEEP, 14., GRID)
	title(230, 669, nameplate, 20, SNOW)
	data(461, 669, "%03d  M/S" % roundi(run.motion.length() * 5.), 24, SNOW, 1.)
	for i in 3:
		var tint: Color = [CYAN, SNOW, ORANGE][i]
		if i == 1 and run.hull < 34:
			tint = RED
		var ratio: float = [run.shield / run.max_shield, run.hull / 100., run.boost / Sector.BOOST_MAX][i]
		var y := 702 + 26 * i
		text(231, y, ["护盾", "船体", "加力"][i], 15, tint)
		meter(282, y - 10, 123, 6, ratio, tint, 8)
		data(461, y, "%d" % roundi(ratio * 100.), 18, tint, 1.)
	var active := run.rack.selected
	for i in 3:
		var r := slot(i)
		var x := r.position.x
		var tint: Color = Arsenal.COLORS[i] if run.rack.levels[i] > 0 else DIM
		plate(x, 611, 140, 53, DEEP, 10., tint if i == active else GRID)
		if i == active:
			bar(x, 611, 140, 3, tint)
		keycap(x + 12, 626, str(i + 1), 25., tint)
		if run.rack.levels[i]:
			title(x + 48, 644, Arsenal.TITLES[i], 17, tint)
			data(x + 126, 644, "L%d" % run.rack.levels[i], 16, tint, 1.)
		else:
			text(x + 49, 644, "未解锁", 15, DIM)
	plate(969, 674, 247, 98, DEEP, 14., GRID)
	title(987, 706, Arsenal.TYPES[active], 17, Arsenal.COLORS[active])
	data(1197, 706, "%d M" % Arsenal.DISTANCES[active], 19, PALE, 1.)
	var hot := RED if run.heat > .77 or run.overheated else ORANGE
	text(987, 736, "过热冷却" if run.overheated else "热量", 15, hot)
	data(1197, 736, "%d%%" % roundi(run.heat * 100.), 19, hot, 1.)
	meter(987, 748, 210, 6, run.heat, hot, 12)
	var ready := run.cooldown <= 0.
	var tint := MINT if ready else PALE
	plate(1225, 674, 176, 98, DEEP, 12., GRID)
	keycap(1241, 693, "E", 26., tint)
	text(1240, 748, "防护", 16, tint)
	var p := Vector2(1345, 724)
	arc(p, 29., -.5 * PI, 1.5 * PI, Color("354755"), 4.)
	arc(p, 29., -.5 * PI, PI * (1.5 - 2. * run.cooldown / run.cooldown_max), tint, 4.)
	if ready:
		symbol("pulse", p.x, p.y, 1.15, MINT)
	else:
		data(p.x, p.y + 7, "%.1f" % (run.cooldown / run.guard_rate), 22, PALE, .5)


func alerts() -> void:
	danger = false
	for shot in run.pulses:
		if shot.hostile and run.imminent(shot) and run.guard <= 0.:
			danger = true
			break
	if danger or run.obstacle or run.overheated:
		var warning := "能量过热    /    冷却中"
		if danger:
			warning = "来袭    /    侧移或开盾"
		if run.obstacle:
			warning = "碰撞警告    /    减速"
		plate(610, 206, 220, 36, Color("370c09c5"), 6., ink(RED, .72))
		title(720, 230, warning, 16, SNOW, .5)
	if run.nearby_port() >= 0 and run.elapsed > .85:
		if run.can_dock():
			var deliver := run.order >= 0 and run.nearby_port() != run.start_port
			action(DOCK, "靠泊并交货" if deliver else "靠泊结算", "F", true)
		else:
			text(720, 502, "减速到 30 m/s 以内靠泊", 17, PALE, .5, true)
	if touched:
		return
	if run.elapsed < 6. or run.ticks < 1500 and run.fired == 0:
		plate(37, 514, 335, 96, DEEP, 10., GRID)
		text(53, 541, "鼠标或方向键转向     W / S  调速", 16)
		text(53, 569, "A / D  侧移     Shift  加力     Q  刹车", 16)
		text(53, 597, "空格追踪射击     左键手动开火", 16)
	elif run.lock_id >= 0:
		text(1186, 594, "空格追踪    /    Tab 切换目标", 16, SNOW, .5, true)
	if run.lock_id < 0 and run.elapsed > 13. and not run.guidance and run.nearby_port() < 0:
		text(720, 57, "C  选择目的地     /     G  领航", 17, SNOW, .5, true)


func touch_pad() -> void:
	draw_circle(STICK, 76, ink(INK, .6))
	arc(STICK, 76, 0, TAU, ink(PALE, .54))
	draw_circle(STICK + pad * 56., 23., ink(CYAN, .64))
	draw_circle(TRACK, 73, DEEP)
	arc(TRACK, 73, 0, TAU, ORANGE, 2.2)
	symbol("cross", TRACK.x, TRACK.y - 17., 1.43, ORANGE)
	title(TRACK.x, TRACK.y + 31., "追击", 19, SNOW, .5)
	action(GAS, "加速", "")
	action(BRAKE, "刹车", "")
	action(BOOST, "加力", "")


func pause_screen() -> void:
	bar(0, 0, 1440, 810, ink(INK, .61))
	plate(384, 89, 673, 644, Color("07121af3"), 22., GRID)
	bar(384, 89, 119, 3, ORANGE)
	data(426, 144, "O P E N   S E C T O R      /      0 3", 18, ORANGE)
	title(424, 202, "巡航暂停", 34)
	text(1012, 201, "待结算    %d CR" % (run.bounty + run.recovered), 18, MINT, 1.)
	var rows := [
		["鼠标 / 方向键", "转向     ·     W / S 调速     ·     A / D 侧移"],
		["Shift / Q", "加力 / 刹车     ·     Z / X 翻滚"],
		["空格 / 左键", "追踪射击 / 手动射击     ·     Tab 换目标"],
		["1 / 2 / 3", "切换武器     ·     E 或右键释放防护脉冲"],
		["C / G", "星图 / 领航    ·    R 配电    ·    F 靠泊结算"]
	]
	if touched:
		rows = [
			["左摇杆", "控制飞船转向，点右侧的加速或刹车键调速。"],
			["追击", "按住自动转向和射击，点敌机手动开火。"],
			["武器", "点右下方切换武器，热量共用。"],
			["防护", "在来袭提示时释放防护脉冲。"],
			["星图", "选择港口并领航前往，靠泊结算。"]
		]
	for i in rows.size():
		var y := 251 + i * 39
		title(426, y, rows[i][0], 16, ORANGE)
		text(605, y, rows[i][1], 16, SNOW)
	text(426, 456, "重新出航或放弃巡航会丢失本次未结算收益。", 16, PALE)
	action(RESUME, "继续巡航", "ESC", true)
	action(RETRY, "重新出航", "R")
	action(LEAVE, "放弃巡航", "Q")
	action(AUDIO, "声音关闭" if muted else "声音开启", "M")
	action(VIDEO, "流畅画质" if low else "高画质", "V")


func report() -> void:
	var won := run.phase == Sector.Phase.CLEARED
	var color := MINT if won else RED
	bar(0, 0, 1440, 810, ink(INK, .55))
	plate(377, 117, 686, 572, Color("06131af5"), 25., GRID)
	bar(377, 117, 137, 3, color)
	data(428, 177, "F L I G H T    R E P O R T     /    0 3", 18, color)
	title(425, 241, "抵达" + Sector.LABELS[run.landed] if won else "飞船损毁", 38, SNOW)
	data(1015, 240, "+%d CR" % run.payout(), 38, color, 1.)
	line(427, 271, 1015, 271, GRID)
	for i in 4:
		var y := 319 + i * 46
		if i == 3 and run.order >= 0:
			text(428, y, "货运利润" if run.delivered() else "保留运单", 18, PALE)
			data(1015, y, "%d CR" % (run.margin if run.delivered() else 0), 22, SNOW, 1.)
			continue
		text(428, y, ["飞行距离", "击坠敌机", "回收物资", "防护拦截"][i], 18, PALE)
		data(
			1015,
			y,
			[
				"%.2f KM" % (run.distance * .005),
				"%d    /    %d CR" % [run.kills, run.bounty],
				"%d    /    %d CR" % [run.caches, run.recovered],
				str(run.blocked)
			][i],
			22,
			SNOW,
			1.
		)
	line(427, 496, 1015, 496, GRID)
	text(428, 536, prompt, 17, ORANGE if saving else PALE)
	action(CONTINUE, "重试结算" if saving else ("进入船坞" if won else "重新出航"), "ENTER", true)
	action(OTHER, "再次出航" if won and not saving else "返回船坞", "R" if won and not saving else "Q")
