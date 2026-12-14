extends "res://src/ui/instruments.gd"

const Arsenal = preload("res://src/sim/arsenal.gd")
const Ledger = preload("res://src/sim/ledger.gd")
const CLOSE := Rect2(1141, 70, 180, 50)
const EQUIP := Rect2(1021, 616, 297, 61)
const TUNE := Rect2(716, 616, 291, 61)
const NAMES := ["STREAM", "PRISM", "NOVA"]
var book: Ledger
var selected := 0
var note := ""
var warning := false
var read_only := false
var loadout: Array
signal dismissed
signal installed


func open(ledger: Ledger, modules: Array, locked: bool) -> void:
	book = ledger
	loadout = modules
	read_only = locked
	selected = book.weapon
	note = ""
	warning = false
	show()
	queue_redraw()


func row(i: int) -> Rect2:
	return Rect2(120, 201 + 101 * i, 1199, 94)


func choose(i: int) -> void:
	selected = i
	note = ""
	warning = false
	queue_redraw()


func purchase(improve: bool) -> void:
	if read_only:
		note = "存档异常，已锁定交易。"
	elif not improve and selected == book.weapon:
		note = "已是出港时使用的武器。"
	else:
		note = book.fit(selected, improve, loadout)
	warning = not note.is_empty()
	if not warning:
		note = (
			"%s 已升至 Lv.%d" % [Arsenal.TITLES[selected], book.ranks[selected]]
			if improve
			else "出港武器已切换为" + Arsenal.TITLES[selected]
		)
		installed.emit()
	queue_redraw()


func control(event: InputEvent, key: int) -> void:
	if event is InputEventMouseMotion:
		pointer = event.position
		queue_redraw()
	var mouse: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if (mouse or event is InputEventScreenTouch) and event.pressed:
		var at: Vector2 = event.position
		if CLOSE.has_point(at):
			key = KEY_ESCAPE
		if EQUIP.has_point(at):
			key = KEY_ENTER
		if TUNE.has_point(at):
			key = KEY_U
		for i in 3:
			if row(i).has_point(at):
				choose(i)
	match key:
		KEY_K, KEY_ESCAPE:
			hide()
			dismissed.emit()
		KEY_1, KEY_2, KEY_3:
			choose(key - KEY_1)
		KEY_DOWN, KEY_RIGHT, KEY_TAB:
			choose((selected + 1) % 3)
		KEY_UP, KEY_LEFT:
			choose((selected + 2) % 3)
		KEY_ENTER, KEY_KP_ENTER:
			purchase(false)
		KEY_U:
			purchase(true)


func emblem(kind: int, p: Vector2, c: Color) -> void:
	draw_set_transform(p, -.37)
	for i in 3:
		arc(Vector2.ZERO, 30 + i * 3, .19, .88, ink(c, .68 - .24 * i), 1.6)
		arc(Vector2.ZERO, 30 + i * 3, PI + .19, PI + .88, ink(c, .68 - .24 * i), 1.6)
	match kind:
		0:
			for j in range(-1, 2):
				var x := 17. if j == 0 else 7.
				for k in 4:
					line(x - 23 + k * 5, j * 9, x, j * 9, ink(c, .16 + k * .14), 10 - k * 2.4)
				line(x - 9, j * 9, x, j * 9, SNOW, 1.9)
		1:
			var prism := PackedVector2Array(
				[Vector2(-25, 0), Vector2(-8, 0), Vector2(6, -15), Vector2(23, -15)]
			)
			for side in [-1, 1]:
				draw_set_transform(p, -.37, Vector2(1, side))
				draw_polyline(prism, ink(c, .18), 7., true)
				draw_polyline(prism, c, 2., true)
				draw_circle(prism[-1], 3.4, SNOW)
			draw_circle(Vector2(-8, 0), 4., SNOW)
		2:
			for i in 12:
				var a := Vector2.from_angle(i * TAU / 12.)
				draw_line(a * 14, a * (26 if i % 2 == 0 else 20), c, 1.6, true)
			for r in 5:
				draw_circle(Vector2.ZERO, 16 - r * 2, ink(c, .21))
			draw_circle(Vector2.ZERO, 6, SNOW)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if not book:
		return
	bar(0, 0, 1440, 810, Color("03080dc7"))
	plate(78, 40, 1284, 729, Color("07121af9"), 28, GRID)
	bar(79, 40, 132, 3, ORANGE)
	data(121, 87, "Z L     /     O U T F I T T I N G      0 4", 17, ORANGE)
	title(118, 134, "武器工坊", 35)
	text(
		310, 130, "出港默认    /    %s   Lv.%d" % [Arsenal.TITLES[book.weapon], book.ranks[book.weapon]], 18, PALE
	)
	data(1099, 111, "%d  CR" % book.credits, 29, ORANGE, 1.)
	action(CLOSE, "回船坞", "K")
	var columns := [564, 702, 840, 974, 1109]
	text(137, 184, "武器    /    特性", 16, DIM)
	for j in columns.size():
		text(columns[j], 184, ["单发伤害", "每秒发数", "爆发秒伤", "射程", "每发热量"][j], 16, DIM, .5)
	text(1292, 184, "状态", 16, DIM, 1.)
	for i in 3:
		var box := row(i)
		var y := box.position.y
		var c: Color = Arsenal.COLORS[i]
		var hover := box.has_point(pointer)
		var fill := ink(c, .105 if selected == i else (.065 if hover else .026))
		plate(120, y, 1199, 94, fill, 13, c if selected == i else GRID)
		if selected == i:
			bar(120, y, 4, 94, c)
		keycap(139, y + 35, str(i + 1), 28, c)
		emblem(i, Vector2(225, y + 47), c)
		title(285, y + 41, Arsenal.TITLES[i], 24)
		data(352, y + 40, NAMES[i], 21, c)
		text(286, y + 70, Arsenal.TYPES[i], 16, PALE)
		var level: int = book.ranks[i]
		var amount := Arsenal.strength(i, level)
		var rate := Arsenal.rate(i)
		var values := [
			"%d" % amount,
			"%.2f" % rate if i == 2 else "%.0f" % rate,
			"%.0f" % (rate * amount),
			"%d M" % Arsenal.DISTANCES[i],
			"%.2f%%" % (Arsenal.VOLUMES[i] * 100.)
		]
		var ratios := [
			amount / 27.,
			rate / 10.,
			rate * amount / 45.,
			Arsenal.DISTANCES[i] / 1550.,
			Arsenal.VOLUMES[i] / .28
		]
		for j in columns.size():
			data(columns[j], y + 49, values[j], 24, SNOW, .5)
			meter(columns[j] - 38, y + 63, 76, 3, ratios[j], c)
		if level > 0:
			text(
				1294,
				y + 42,
				"出港默认" if book.weapon == i else "已拥有",
				17,
				MINT if book.weapon == i else PALE,
				1.
			)
			data(1294, y + 70, "LV  %d   /   3" % level, 19, c, 1.)
		else:
			text(1294, y + 42, "待解锁", 16, PALE, 1.)
			data(1294, y + 70, "%d   CR" % Arsenal.FEES[i][0], 21, ORANGE, 1.)
	var rank: int = book.ranks[selected]
	var tint: Color = Arsenal.COLORS[selected]
	title(122, 550, Arsenal.TITLES[selected] + "    /    " + Arsenal.TYPES[selected], 21, tint)
	text(122, 587, Arsenal.NOTES[selected], 18, SNOW)
	text(1314, 550, "均衡配电    /    从冷态连发 %d 次后过热" % ceili(1. / Arsenal.VOLUMES[selected]), 16, PALE, 1.)
	var unlocked := rank > 0
	var upgradable := unlocked and rank < Arsenal.MAX_RANK
	var next := "购买后可在飞行中随时切换。" if not unlocked else "武器已满级。"
	var upgrade := "已满级" if unlocked else "需先解锁"
	if upgradable:
		var base := Arsenal.strength(selected, rank)
		var upgraded := Arsenal.strength(selected, rank + 1)
		next = (
			"Lv.%d   →   Lv.%d        单发   %d → %d        秒伤   %.0f → %.0f"
			% [
				rank,
				rank + 1,
				base,
				upgraded,
				base * Arsenal.rate(selected),
				upgraded * Arsenal.rate(selected)
			]
		)
		upgrade = "升级    %d CR" % Arsenal.FEES[selected][rank]
	text(122, 650, next, 18, PALE)
	var label := "已设为默认" if selected == book.weapon else "设为出港默认"
	if not unlocked:
		label = "购买    %d CR" % Arsenal.FEES[selected][0]
	var can := not read_only and book.order < 0
	action(TUNE, upgrade, "U", selected == book.weapon, can and upgradable)
	action(EQUIP, label, "ENTER", selected != book.weapon, can and selected != book.weapon)
	line(120, 701, 1318, 701, GRID)
	var hint := "飞行中按 1 / 2 / 3 切换已购武器。热量共用，松开开火键散热。"
	if not can:
		hint = "存档异常，交易锁定。" if read_only else "完成运单或卸货后可改装武器。"
	text(122, 738, note if note else hint, 16, (RED if warning else MINT) if note else PALE)
	text(1317, 738, "保留货款    %d CR" % book.price(0), 16, DIM, 1.)
