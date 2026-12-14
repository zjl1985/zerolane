extends "res://src/ui/instruments.gd"

const Sector = preload("res://src/sim/sector.gd")
const PLOT := Rect2(96, 143, 675, 554)
const CLOSE := Rect2(1163, 66, 183, 52)
const GUIDE := Rect2(1075, 677, 273, 62)
const MARK := Rect2(849, 677, 211, 62)
const SELECT := [2, 3, 4, 5, 0, 1]
const PIN := Sector.NodeId.PIN
const GRID_SCALE := .42
const FIELD := Rect2(115, 162, 674, 518)
const LOWER := Rect2(1119, 580, 108, 52)
const RAISE := Rect2(1239, 580, 108, 52)
var preview := preload("res://src/sim/navigation.gd").new()
var pin := Vector3.INF
var run: Sector
var selected := 2
signal picked(site: int, auto: bool)


func open(state: Sector) -> void:
	run = state
	selected = run.location
	pin = run.pin
	preview.setup(run.rocks, run.buildings)
	if selected == PIN:
		preview_route()
	show()
	queue_redraw()


func place(p: Vector3) -> Vector2:
	# North is +Z, west is +X. Altitude is given separately on the instrument.
	return PLOT.get_center() - Vector2(p.x, p.z - 540.) * GRID_SCALE


func row(i: int) -> Rect2:
	return Rect2(848, 152 + 57 * i, 500, 52)


func choose_pin(p: Vector2) -> void:
	var coords := (PLOT.get_center() - p) / GRID_SCALE
	var altitude := pin.y if selected == PIN else run.player.y
	pin = Vector3(coords.x, altitude, coords.y + 540.)
	selected = PIN
	preview_route()


func preview_route() -> void:
	# The chart is paused. Recompute only on edits and leave the current
	# route untouched until a new destination is confirmed.
	if run.pin_available(pin):
		preview.plot(run.player, pin)
	else:
		preview.bends.clear()
		preview.reachable = false


func tone(i: int) -> Color:
	if i == PIN:
		return ORANGE if run.pin_available(pin) else RED
	if i < 2:
		return CYAN
	if run.remaining(i) == 0:
		return DIM
	return [RED, MINT, ORANGE, RED][i - 2]


func control(event: InputEvent, key: int, press: Vector2) -> void:
	if event is InputEventMouseMotion:
		pointer = event.position
		queue_redraw()
	if key in [KEY_C, KEY_ESCAPE, KEY_P] or CLOSE.has_point(press):
		picked.emit(-1, false)
		return
	var guide := key in [KEY_ENTER, KEY_G, KEY_KP_ENTER] or GUIDE.has_point(press)
	if guide or key == KEY_N or MARK.has_point(press):
		if selected == PIN:
			if not run.pin_available(pin) or (guide and not preview.reachable):
				return
			# Closing the chart without confirming must leave the last route intact.
			run.pin = pin
		picked.emit(selected, guide)
		return
	if selected == PIN:
		var wheel := 0
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				wheel = 1
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				wheel = -1
		if key == KEY_PAGEUP or RAISE.has_point(press):
			wheel = 1
		if key == KEY_PAGEDOWN or LOWER.has_point(press):
			wheel = -1
		if wheel != 0:
			pin.y += 20. * wheel
			preview_route()
			queue_redraw()
			return
	for i in SELECT.size():
		var site: int = SELECT[i]
		if (
			key == KEY_1 + i
			or row(i).has_point(press)
			or place(Sector.LOCATIONS[site]).distance_to(press) < 32.
		):
			selected = site
			queue_redraw()
			return
	if FIELD.has_point(press):
		choose_pin(press)
	elif key in [KEY_DOWN, KEY_RIGHT, KEY_TAB]:
		selected = SELECT[(SELECT.find(selected) + 1) % SELECT.size()]
	elif key in [KEY_UP, KEY_LEFT]:
		selected = SELECT[-1] if selected == PIN else SELECT[SELECT.find(selected) - 1]
	queue_redraw()


func plot_grid() -> void:
	plate(94, 141, 716, 559, Color("07131afc"), 23., GRID)
	for j in 17:
		line(119 + j * 41, 158, 119 + j * 41, 677, ink(CYAN, .063))
	for j in 13:
		line(116, 170 + j * 41, 788, 170 + j * 41, ink(CYAN, .063))
	var rng := RandomNumberGenerator.new()
	rng.seed = 451
	for i in 520:
		var p := Vector2(rng.randf_range(110., 785.), rng.randf_range(154., 671.))
		draw_circle(p, rng.randf_range(.4, 1.7), ink(PALE, rng.randf_range(.06, .4)))
	for r in run.rocks:
		var p := place(Vector3(r.x, r.y, r.z))
		if PLOT.grow(-15.).has_point(p):
			draw_circle(p, r.w * .32, ink(DIM, .18))
	var me := place(run.player)
	var cropped := PLOT.grow(-16.)
	me = me.clamp(cropped.position, cropped.end)
	var target := place(pin if selected == PIN else Sector.LOCATIONS[selected])
	var origin := me
	if selected == PIN:
		for bend in preview.bends:
			var corner := place(bend).clamp(cropped.position, cropped.end)
			draw_dashed_line(origin, corner, ink(ORANGE, .85), 1.6, 7.)
			draw_circle(corner, 4., ORANGE)
			origin = corner
	draw_dashed_line(origin, target, ink(ORANGE, .85), 1.6, 7.)
	for i in 6:
		var p := place(Sector.LOCATIONS[i])
		var c := tone(i)
		if i in Sector.GARRISONS and run.remaining(i) > 0:
			draw_circle(p, 62., ink(c, .045))
			arc(p, 62., 0., TAU, ink(c, .34), 1.)
		if i == selected:
			arc(p, 25., 0, TAU, ORANGE, 1.4)
			frame(p, Vector2(30, 30), 9., ORANGE)
		if i < 2:
			arc(p, 12., 0, TAU, c)
			draw_circle(p, 4., c)
		else:
			diamond(p, 12., c)
		title(p.x + 37, p.y + 6, Sector.LABELS[i], 17, c, 0., true)
	for c in run.contacts:
		draw_circle(place(c.pos), 2.4, RED)
	for l in run.loot:
		draw_circle(place(l.pos), 2.1, MINT)
	if selected == PIN:
		var c := tone(PIN)
		arc(target, 15., 0., TAU, SHADOW, 5.)
		arc(target, 15., 0., TAU, c, 2.)
		for dir in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			draw_line(target + dir * 7., target + dir * 20., c, 2., true)
	var nose := -Vector2(run.orientation.z.x, run.orientation.z.z)
	draw_set_transform(me, nose.angle())
	draw_colored_polygon(
		PackedVector2Array([Vector2(15, 0), Vector2(-9, -8), Vector2(-4, 0), Vector2(-9, 8)]), SNOW
	)
	draw_set_transform(Vector2.ZERO)
	arc(me, 20., 0., TAU, ink(SNOW, .5), 1.)
	data(123, 182, "+ Z", 19, DIM)
	data(780, 678, "500 M", 15, DIM, 1.)
	line(680, 671, 722, 671, DIM, 2.)


func _draw() -> void:
	if not run:
		return
	bar(0, 0, 1440, 810, Color("030810c8"))
	plate(55, 36, 1330, 738, Color("061019f7"), 27., GRID)
	bar(56, 36, 118, 3, ORANGE)
	title(94, 106, "近地星图", 32)
	data(267, 105, "O R B I T   /   0 3", 20, ORANGE)
	text(460, 103, "飞行已暂停    /    点击星图空白处自定航点", 17, PALE)
	action(CLOSE, "关闭", "C")
	plot_grid()
	for j in 6:
		var i: int = SELECT[j]
		var r := row(j)
		var y := r.position.y
		var color := tone(i)
		var focus := selected == i
		plate(
			848,
			y,
			500,
			52,
			ink(color, .13 if focus else (.09 if r.has_point(pointer) else .035)),
			10.,
			ORANGE if focus else GRID
		)
		keycap(861, y + 13, str(j + 1), 26., color)
		title(905, y + 33, Sector.LABELS[i], 18, SNOW)
		data(1175, y + 33, "%d M" % roundi(run.player.distance_to(Sector.LOCATIONS[i]) * 5.), 19, PALE, 1.)
		if i < 2:
			var deliver := run.order >= 0 and i != run.start_port
			text(1322, y + 33, "交货" if deliver else "靠泊", 17, MINT if deliver else CYAN, 1.)
		elif run.remaining(i) == 0:
			text(1322, y + 33, "已完成", 16, DIM, 1.)
		else:
			data(1322, y + 33, "+%d  CR" % run.worth(i), 21, color, 1.)
	line(848, 522, 1346, 522, GRID)
	text(98, 738, "白色箭头是你的飞船    /    红点为敌机    /    青点为补给箱", 16, PALE)
	if selected == PIN:
		pin_info()
		return
	var site_type: String = ["贸易港", "贸易港", "游猎机", "补给箱", "精英机", "守望者"][selected]
	if selected >= 2:
		site_type += (
			"   ×   %d" % run.remaining(selected)
			if selected != 5
			else "    /    剩余 %d 架" % run.remaining(selected)
		)
	title(849, 566, site_type, 20, tone(selected))
	var altitude: float = (Sector.LOCATIONS[selected].y - run.player.y) * 5.
	text(1340, 565, "相对高度    %+.0f m" % altitude, 16, PALE, 1.)
	var brief: String = Sector.BRIEFS[selected]
	if run.order >= 0 and selected < 2:
		brief = (
			"回到出发港将保留运单和货物。"
			if selected == run.start_port
			else run.cargo_name + "    /    交货净赚 %d CR" % run.margin
		)
	text(849, 606, brief, 17, SNOW)
	text(849, 642, "领航会自动转向、减速。手动操控可随时接管。", 16, PALE)
	action(MARK, "仅标记", "N")
	action(GUIDE, "领航前往", "G", true)


func pin_info() -> void:
	var valid := run.pin_available(pin)
	title(849, 562, "自定航点", 20, tone(PIN))
	data(1340, 562, "%d M" % roundi(run.player.distance_to(pin) * 5.), 21, SNOW, 1.)
	text(849, 612, "相对高度    %+.0f m" % ((pin.y - run.player.y) * 5.), 18, PALE)
	action(LOWER, "−100 m", "")
	action(RAISE, "+100 m", "")
	if not valid:
		text(849, 657, "航点靠近障碍物，请调整位置或高度。", 16, RED)
	elif not preview.reachable:
		text(849, 657, "航线受阻，可仅标记航点，手动飞行。", 16, ORANGE)
	else:
		if preview.via:
			text(982, 561, "绕行    /    %d 次转向" % preview.bends.size(), 16, PALE)
		text(849, 657, "滚轮或按钮调高度。可随时打开星图改道。", 16, PALE)
	action(MARK, "仅标记", "N", false, valid)
	action(GUIDE, "领航前往", "G", true, valid and preview.reachable)
