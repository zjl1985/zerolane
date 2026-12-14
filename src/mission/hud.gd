extends "res://src/ui/instruments.gd"

const Escort = preload("res://src/sim/escort.gd")
const Stage = preload("res://src/mission/scene.gd")
const Corridor = preload("res://src/mission/corridor.gd")
const PAUSE := Rect2(1354, 34, 46, 46)
const RESUME := Rect2(492, 471, 456, 60)
const RETRY := Rect2(492, 547, 220, 56)
const LEAVE := Rect2(728, 547, 220, 56)
const CONTINUE := Rect2(96, 613, 346, 64)
const REPLAY := Rect2(458, 613, 195, 64)
const ARM := Rect2(934, 695, 181, 77)
const BURST := Rect2(1223, 642, 190, 140)
const STICK := Vector2(153, 559)
const HOLD := Vector2(1323, 516)
const RADIO := [
	[3.73, 6.74, "引航台", "已脱离港区，跟上鹗号。"],
	[6.8, 11.61, "鹗号", "发现拦截机！请掩护我们的左舷。"],
	[17.94, 21.61, "引航台", "前方是碎石带，蓝色信标内有维修补给。"],
	[22., 26.79, "鹗号", "我们走外侧。雨燕，穿过补给信标！"],
	[37., 41.12, "鹗号", "第二批无人机接近，注意红色预警。"],
	[52.8, 56.43, "引航台", "航道被封锁，正在识别大型信号。"],
	[56.81, 61.41, "引航台", "守望者上线。先清除两侧护卫，解除屏障。"],
	[78.61, 82.18, "鹗号", "通道已打开。谢谢你，雨燕。"],
	[82.21, 85.56, "引航台", "已接管引导，准许入港。"]
]
var run: Escort
var stage: Stage
var target := -1
var manual := false
var stopped := false
var touched := false
var pad := Vector2.ZERO
var destination := ""
var origin := ""
var prompt := ""
var saving := false
var pilot_name := "雨燕"
var muted := false
var low := false
var comms := -1
var toast := ""
var timer := .0
var near_miss := 0.


func event_messages() -> void:
	for e in run.events:
		match e.kind:
			Escort.Cue.RECOVER:
				toast = "补给回收     +125 CR     /     鹗号修复"
				timer = 2.21
			Escort.Cue.SCRAPE:
				toast = "擦碰岩体     /     船体受损"
				timer = 1.79
			Escort.Cue.BARRIER:
				if run.route_time > 62.:
					toast = "护卫增援     /     先清除两侧护卫" if e.value else "屏障解除     /     集中攻击核心"
					timer = 2.21
			Escort.Cue.DEFLECT:
				if run.guard > 0.:
					near_miss = .92
	timer = maxf(0., timer - Escort.STEP)
	near_miss = maxf(0., near_miss - Escort.STEP)
	comms = -1
	for i in RADIO.size():
		if run.route_time >= RADIO[i][0] and run.route_time < RADIO[i][1]:
			comms = i
			break


func _draw() -> void:
	if not run:
		return
	if stopped:
		draw_pause()
		return
	if run.ended():
		draw_summary()
		return
	var t := run.route_time
	var shade := 1. - smoothstep(2.84, 4.37, t) + smoothstep(84., 86., t)
	if t > 3.5 and t < 85.49:
		draw_contacts()
		draw_departure()
		draw_status()
		draw_convoy()
		draw_alerts()
		draw_comms()
		if touched and t < 82.:
			touch_controls()
	if shade > .01:
		var h := 73. * shade
		bar(0, 0, 1440, h, Color("020609"))
		bar(0, 810 - h, 1440, h, Color("020609"))
		if t <= 3.67:
			plate(49, 576, 361, 116, DEEP)
			bar(49, 576, 4, 116, ORANGE)
			data(76, 610, "01    /    E C L I P S E     L I N E", 19, ORANGE)
			title(72, 662, "日蚀线", 39)
			text(212, 661, "%s   ·   出港" % origin, 17, PALE)
		elif t > 85.:
			data(60, 679, "D O C K I N G     C O N T R O L", 18, MINT, 0., true)
			title(57, 721, destination + "    ·    靠泊中", 27, SNOW, 0., true)


func draw_departure() -> void:
	var phase := int(run.phase)
	var name0 := ["编队出港", "击退拦截机", "穿越碎石带", "保护鹗号", "突破封锁", "护送入港"][phase] as String
	var progress := ""
	match phase:
		1:
			progress = "%02d / 05" % run.kills
		2:
			progress = "%02d / 03" % run.caches
		3:
			progress = "%02d / 07" % (run.kills - 5)
		4:
			progress = "%02d / 05" % (run.kills - 12)
		_:
			progress = "%03d%%" % roundi(100. * run.route_time / Escort.END)
	if phase == 1 and run.kills == 5:
		name0 = "进入碎石带"
	if phase == 3 and run.kills == 12:
		name0 = "靠近封锁区"
	if phase == 4 and run.kills == 17:
		name0 = "航道已打通"
	plate(38, 32, 293, 83, DEEP, 13., GRID)
	bar(38, 32, 3, 83, ORANGE)
	symbol("defend", 68, 72, 1.11, ORANGE)
	data(94, 59, "01   /   ECLIPSE   LINE", 17, ORANGE)
	title(92, 93, name0, 21)
	data(308, 93, progress, 22, SNOW, 1.)
	for i in 6:
		bar(39 + i * 47, 121, 43, 3, ORANGE if i <= phase else Color("74849093"))
	if run.phase == Escort.Phase.CHANNEL:
		text(44, 155, "穿过青色信标，回收补给", 16, MINT, 0., true)
	if phase == 4 and run.contact(13):
		var boss := run.contact(13)
		plate(515, 32, 410, 70, DEEP, 12.)
		title(536, 64, "守望者", 20)
		text(633, 63, "屏障开启   ·   先清除护卫" if boss.barrier else "核心暴露", 15, ORANGE if boss.barrier else RED)
		data(904, 63, "%d%%" % ceili(100. * boss.hp / boss.maximum), 20, SNOW, 1.)
		meter(537, 78, 366, 6, float(boss.hp) / boss.maximum, RED, 18)


func draw_convoy() -> void:
	var fl := stage.fx.danger
	var color := RED if run.convoy < 35 or fl > .01 else MINT
	plate(1073, 32, 266, 82, DEEP, 12., ink(color, .27 + fl))
	symbol("crate", 1101, 69, 1., color)
	title(1125, 66, "鹗号", 20)
	data(1184, 65, "OSPREY", 16, PALE)
	data(1314, 67, "%d%%" % run.convoy, 25, color, 1.)
	meter(1126, 82, 188, 6, run.convoy / 100., color, 10)
	plate(PAUSE.position.x, PAUSE.position.y, 46, 46, STEEL if PAUSE.has_point(pointer) else DEEP, 7., GRID)
	for i in 2:
		bar(1370 + i * 9, 48, 5, 18, SNOW)
	if not touched:
		data(1377, 105, "ESC", 15, PALE, .5, true)
	var xy := stage.screen(run.hauler + Vector3(0, 6.66, 0))
	if xy.y < 151 or xy.y > 659:
		return
	diamond(xy, 8.5, SHADOW, 4.)
	diamond(xy, 8.5, color)
	text(xy.x + 16, xy.y + 6, "鹗号", 15, color, 0., true)


func draw_status() -> void:
	var t := run.route_time
	var damage := RED if run.hull < 34 else SNOW
	plate(38, 668, 298, 108, DEEP, 16., GRID)
	symbol("ship", 71, 699, 1.04, SNOW)
	title(99, 706, pilot_name, 19)
	data(213, 706, "%03d" % roundi(5 * run.speed), 27, SNOW)
	data(256, 705, "M / S", 15, PALE)
	for i in 2:
		var y := 735. + i * 26.
		var c := CYAN if i == 0 else damage
		var fraction := run.shield / run.max_shield if i == 0 else run.hull / 100.
		text(59, y, "护盾" if i == 0 else "船体", 14, c)
		meter(104, y - 10, 155, 6, fraction, c, 10)
		data(308, y, "%d" % roundi(fraction * 100.), 19, c, 1.)
	var slot := run.rack.selected
	var color: Color = Escort.Arsenal.COLORS[slot]
	plate(934, 695, 181, 77, DEEP, 12., GRID)
	keycap(948, 709, str(slot + 1), 27., color)
	title(986, 729, Escort.Arsenal.TITLES[slot] + "    Lv.%d" % run.rack.levels[slot], 17, color)
	text(949, 757, "点按切换" if touched else "滚轮切换武器", 14, PALE)
	plate(1127, 668, 274, 108, DEEP, 16., GRID)
	var ready := run.cooldown <= 0.
	var tone := CYAN if ready else PALE
	var p := Vector2(1353, 722)
	arc(p, 30, -PI / 2, PI * 1.5, Color("334556"), 4.)
	arc(p, 30, -PI / 2, PI * (1.5 - 2. * run.cooldown / run.cooldown_max), tone, 4.)
	if ready:
		symbol("pulse", p.x, p.y, 1.23, tone)
	else:
		data(p.x, p.y + 7, "%.1f" % run.cooldown, 22, tone, .5)
	title(1148, 703, "脉冲就绪" if ready else "脉冲充能", 18, tone)
	if not touched:
		keycap(1260, 682, "E", 29., tone)
	var heat_color := RED if run.heat > .76 or run.overheated else ORANGE
	text(1148, 735, "过热冷却" if run.overheated else "热量", 14, heat_color)
	data(1290, 735, "%d%%" % roundi(100. * run.heat), 19, heat_color, 1.)
	meter(1149, 747, 142, 5, run.heat, heat_color, 12)
	if touched:
		return
	if t < 15. or (run.fired == 0 and not run.contacts.is_empty()):
		var y := 626.
		plate(39, y - 15, 277, 44, DEEP, 8.)
		keycap(52, y - 6, "W A S D", 67.)
		text(132, y + 13, "侧移", 15, SNOW)
		keycap(181, y - 6, "E")
		text(222, y + 13, "防护", 15, SNOW)
		plate(1105, y - 15, 296, 44, DEEP, 8.)
		text(1120, y + 13, "左键瞄准开火", 15)
		keycap(1224, y - 6, "SPACE", 60.)
		text(1297, y + 13, "辅助射击", 15, SNOW)


func draw_contacts() -> void:
	for c in run.contacts:
		var xy := stage.screen(c.pos)
		var scale0 := 869. / maxf(1., c.pos.z - stage.cam.position.z)
		var r := clampf(scale0 * (12.6 if c.is_warden else 3.98), 21., 157.)
		if xy.x < 0. or xy.x > 1440. or xy.y < 12. or xy.y > 770.:
			var tip := xy.clamp(Vector2(52, 153), Vector2(1388, 616))
			diamond(tip, 6, RED, 1.6)
			continue
		var focusing := c.id == target
		var tone := ORANGE if focusing else RED
		if c.barrier:
			tone = Color("ffa885")
		var box := Vector2(r, r * .538)
		if focusing:
			frame(xy, box, 10., SHADOW, 4.)
			frame(xy, box, 10., tone, 2.)
			arc(xy, 13., .03, PI - .03, SNOW, 1.3)
			arc(xy, 13., PI + .03, TAU - .03, SNOW, 1.3)
			draw_circle(xy, 2.6, SNOW)
		if not c.is_warden:
			var top := xy.y - box.y - 9.
			var start := Vector2(xy.x - 6, top - 11.)
			draw_polyline(
				PackedVector2Array([start, start + Vector2(6, 5), start + Vector2(12, 0)]), SHADOW, 5., true
			)
			draw_polyline(
				PackedVector2Array([start, start + Vector2(6, 5), start + Vector2(12, 0)]), tone, 2.5, true
			)
			if c.hp < c.maximum or focusing:
				bar(xy.x - 22, top - 2, 44, 5, SHADOW)
				bar(xy.x - 21, top - 1, 42. * c.hp / c.maximum, 3, tone)
		if focusing:
			data(
				xy.x,
				xy.y + box.y + 22,
				"%03d M" % roundi(5. * run.player.distance_to(c.pos)),
				16,
				tone,
				.5,
				true
			)
		if c.cooldown < .75 and c.targets_cargo:
			arc(xy, r * .59, -PI / 2., PI * (1.5 - 2. * c.cooldown / .75), RED, 2.7)
	if run.phase == Escort.Phase.CHANNEL:
		var i := 0
		while i < run.OBSTACLES.size() and run.beacons & (1 << i):
			i += 1
		if i < run.OBSTACLES.size():
			var hazard: Vector4 = run.OBSTACLES[i]
			var metres := 5. * (Escort.odometer(hazard.z) - run.distance)
			var at := stage.cam.unproject_position(stage.space.salvage[i].global_position)
			var danger_pos := Corridor.mark(hazard.z, Vector3(hazard.x, hazard.y, 0.)).origin
			var alert := Vector2(hazard.x - run.player.x, hazard.y - run.player.y).length() < hazard.w + 2.35
			var warning := stage.cam.unproject_position(danger_pos)
			if alert:
				diamond(warning, 18., RED, 3.)
				data(warning.x, warning.y + 6, "!", 22, RED, .5, true)
				text(warning.x, warning.y - 29., "避让", 16, RED, .5, true)
			diamond(at, 25., SHADOW, 4.)
			diamond(at, 25., MINT, 2.)
			text(at.x, at.y - 39., "补给    %d m" % roundi(metres), 16, MINT, .5, true)
	if manual:
		var c := CYAN if target >= 0 else SNOW
		for i in 4:
			var dir := Vector2.RIGHT.rotated(i * PI / 2.)
			draw_line(pointer + dir * 7., pointer + dir * 16., SHADOW, 4., true)
			draw_line(pointer + dir * 7., pointer + dir * 16., c, 1.7, true)
		draw_circle(pointer, 2., c)
	if stage.fx.hit_time > 0.:
		var at := stage.screen(stage.fx.hit_pos)
		for corner in EDGES:
			draw_line(at + corner * 6., at + corner * 11., SNOW, 2.4, true)


func draw_alerts() -> void:
	var incoming: Escort.Pulse = null
	for s in run.pulses:
		if not s.hostile:
			continue
		if s.target == 0 and run.player.distance_to(s.end) > 5.3:
			continue
		if not incoming or s.ttl < incoming.ttl:
			incoming = s
	var y := 148 if run.phase != Escort.Phase.WARDEN else 153
	if near_miss > 0.:
		title(720, y, "脉冲拦截", 19, CYAN, .5, true)
	elif incoming and run.guard <= 0. and incoming.ttl <= 1.26:
		var msg := "鹗号受袭" if incoming.target == 1 else "锁定警报"
		if run.cooldown <= 0.:
			msg += ("    /    点按脉冲" if touched else "    /    E  拦截")
		elif incoming.target == 0:
			msg += "    /    侧移躲避"
		plate(577, y - 29, 286, 42, Color("3c1415ee"), 9.)
		bar(578, y + 12, 283 * incoming.ttl / incoming.duration, 3, RED)
		title(720, y, msg, 18, Color("ffb6a2"), .5)
	elif timer > 0.:
		title(720, y, toast, 18, RED if toast.begins_with("擦") else MINT, .5, true)
	if run.overheated and run.route_time > 15.:
		plate(1181, 610, 220, 44, DEEP, 9., GRID)
		title(1291, 639, "过热   /   冷却中", 18, ORANGE, .5)


func draw_comms() -> void:
	if comms < 0:
		return
	var phrase: Array = RADIO[comms]
	var talk: float = run.route_time - phrase[0]
	var x := 454.
	var y := 748.
	plate(x, y - 33, 532, 62, DEEP, 11., GRID)
	for i in 13:
		var wave := 3. + (1. + sin(talk * 17.39 + i * 45.)) * 6. * (.92 + sin(i * .5 + .11 * talk) * .65)
		bar(x + 21 + i * 3, y - 1. - wave * .5, 1.75, wave, MINT)
	text(x + 77, y + 5, phrase[2], 16, MINT)
	bar(x + 142, y - 13, 1, 23, GRID)
	text(x + 159, y + 5, phrase[3].replace("雨燕", pilot_name), 16, SNOW)


func touch_controls() -> void:
	arc(STICK, 72., 0., TAU, ink(SNOW, .53), 2.)
	draw_circle(STICK, 71., ink(INK, .34))
	draw_circle(STICK + pad * 46., 25., ink(SNOW, .65))
	draw_circle(HOLD, 54., ink(INK, .74))
	arc(HOLD, 54., 0., TAU, ORANGE, 2.)
	symbol("cross", HOLD.x, HOLD.y - 9, 1.23, ORANGE)
	text(HOLD.x, HOLD.y + 25, "开火", 15, SNOW, .5)


func draw_pause() -> void:
	plate(443, 124, 554, 562, Color("070f18f5"), 24., GRID)
	bar(443, 124, 124, 4, ORANGE)
	data(492, 183, "ECLIPSE   /   FLIGHT  HOLD", 18, ORANGE)
	title(489, 245, "任务暂停", 41)
	line(492, 271, 948, 271, GRID)
	var tips := [
		["W A S D", "横向与垂直机动"],
		["LMB", "瞄准并开火"],
		["SPACE", "辅助锁定射击"],
		["E  /  RMB", "脉冲保护两艘船"],
		["TAB", "切换目标"]
	]
	if touched:
		tips = [
			["左摇杆", "横移和升降"],
			["点按敌机", "手动瞄准并开火"],
			["按住开火", "辅助锁定射击"],
			["右下脉冲", "拦截来袭，保护两艘船"],
			["青色信标", "修复货船，增加报酬"]
		]
	for i in tips.size():
		var y := 304. + i * 32.
		if touched:
			title(493, y, tips[i][0], 17, CYAN)
		else:
			data(493, y, tips[i][0], 19, CYAN)
		text(637, y, tips[i][1], 17)
	action(RESUME, "继续任务", "ESC", true)
	action(RETRY, "重新出击", "R")
	action(LEAVE, "返回船坞", "Q")
	text(492, 647, "M   开启声音" if muted else "M   静音", 15, PALE)
	text(948, 647, "V   高画质" if low else "V   流畅画质", 15, PALE, 1.)


func draw_summary() -> void:
	var won := run.phase == Escort.Phase.CLEARED
	var tone := MINT if won else RED
	var tag := "护送完成" if won else (pilot_name + "号失联" if run.lost_ship else "鹗号失联")
	var caption := "%s    /    %s" % [origin, destination]
	if not won:
		caption = "留意锁定警报，侧移或使用脉冲" if run.lost_ship else "优先拦截攻击货船的无人机"
	plate(57, 97, 638, 618, Color("060e16ed"), 27., GRID)
	bar(57, 97, 147, 4, tone)
	data(97, 161, "01     /     E C L I P S E    L I N E      +      D E B R I E F", 18, tone)
	title(91, 247, tag, 60)
	text(98, 291, caption, 19, PALE)
	if won:
		arc(Vector2(586, 222), 52., 0, TAU, GRID, 2.)
		arc(Vector2(586, 222), 52., -.5 * PI, PI * 1.26, tone, 3.)
		data(586, 246, run.grade(), 67, tone, .5)
	var stats := [
		["航行用时", "%02d:%02d" % [floori(run.elapsed / 60.), int(run.elapsed) % 60]],
		["击退敌机", "%02d / 17" % run.kills],
		["补给回收", "%d / 3" % run.caches],
		["货船耐久", "%d%%" % run.convoy]
	]
	for i in 4:
		var x := 99. + (i % 2) * 284.
		var y := 354. + (i / 2) * 66.
		bar(x, y - 31, 252, 1, GRID)
		text(x, y, stats[i][0], 17, PALE)
		data(x + 251, y + 1, stats[i][1], 24, SNOW, 1.)
	bar(98, 458, 553, 1, GRID)
	text(98, 504, "护航报酬" if won else "任务失败", 20, tone)
	data(651, 511, "+%d  CR" % run.payout(), 39, tone, 1.)
	text(98, 559, prompt, 16, PALE)
	action(CONTINUE, "返港" if won and not saving else ("重试保存" if won else "重新出击"), "ENTER", true)
	action(REPLAY, "返回船坞" if not won or saving else "再飞一趟", "Q" if not won or saving else "R")
