extends "res://src/ui/instruments.gd"

const Fleet = preload("res://src/sim/fleet.gd")
const Escort = preload("res://src/sim/escort.gd")
const Ledger = preload("res://src/sim/ledger.gd")
const ARMORY := Rect2(45, 301, 193, 55)
enum Page { SECTOR, CONTRACT, CARGO, FLIGHT, SHIPS }
const RESET := Rect2(1040, 687, 333, 54)
const UPGRADE := Rect2(1041, 601, 333, 62)
const ACTION := Rect2(678, 672, 299, 65)
const SWAP := Rect2(59, 656, 579, 99)
const SIGHT := Rect2(955, 102, 48, 43)
const GUIDE := Rect2(1048, 24, 48, 43)
const AUDIO := Rect2(1346, 24, 48, 43)
const DETAIL := Rect2(1288, 24, 48, 43)
var bay
var book: Ledger
var tab := Page.SECTOR
var hover := -1
var clock := 0.
var flash := 0.
var last_module := -1


func module(i: int) -> Rect2:
	return Rect2(1040, 196 + i * 91, 333, 80)


func section(i: int) -> Rect2:
	return Rect2(42 + 193 * i, 572, 189, 54)


func heading() -> void:
	mark(43, 29, 1.13, ORANGE)
	data(111, 58, "Z E R O L A N E", 30)
	bar(284, 32, 1, 29, GRID)
	title(311, 55, "零号航线", 18, PALE)
	symbol("crate", 679, 45, .771, ORANGE)
	title(705, 52, book.PORTS[book.port], 17, SNOW)
	data(776, 53, "/   BAY   " + ("07" if book.port == 0 else "04"), 18, PALE)
	data(1132, 54, "CR", 19, ORANGE)
	data(1243, 56, str(book.credits), 30, SNOW, 1.)
	bar(1261, 31, 1, 29, GRID)
	line(43, 85, 1394, 85, GRID)
	for r in [GUIDE, DETAIL, AUDIO]:
		plate(
			r.position.x, r.position.y, r.size.x, r.size.y, STEEL if r.has_point(pointer) else DEEP, 8., GRID
		)
	data(1072, 54, "?", 26, PALE, .5)
	var c := PALE if bay.low else ORANGE
	for j in 4:
		bar(1300 + j * 7, 54 - j * 4, 4, 4 + j * 4, c if j < 2 or not bay.low else DIM)
	var sound := PackedVector2Array(
		[
			Vector2(1358, 42),
			Vector2(1364, 42),
			Vector2(1371, 36),
			Vector2(1371, 56),
			Vector2(1364, 50),
			Vector2(1358, 50)
		]
	)
	draw_colored_polygon(sound, PALE)
	if bay.muted:
		line(1376, 42, 1384, 50, RED, 2.)
		line(1376, 50, 1384, 42, RED, 2.)
	else:
		arc(Vector2(1370, 46), 8, -.811, .811, PALE, 1.7)
		arc(Vector2(1370, 46), 13, -.722, .722, PALE, 1.7)


func craft() -> void:
	var kind: int = bay.preview_frame()
	data(48, 138, "%s     /     %s" % [Fleet.SERIALS[kind], Fleet.MODELS[kind]], 20, ORANGE, 0., true)
	title(43, 206, Fleet.TITLES[kind], 54, SNOW, 0., true)
	text(49, 243, Fleet.CLASSES[kind], 18, PALE, 0., true)
	if tab == Page.SHIPS:
		plate(46, 260, 118, 33, DEEP, 9., GRID)
		text(105, 283, "换舰预览" if book.purchased else "购舰预览", 16, ORANGE, .5)
	elif tab == Page.SECTOR and book.patrols > 0:
		text(49, 278, "击坠  %d  架    /    最高  %d CR" % [book.takedowns, book.best_sector], 16, PALE, 0., true)
	elif book.escorts > 0:
		text(49, 278, "护航  %d  次    /    最高  %d CR" % [book.escorts, book.best], 16, PALE, 0., true)
	var tint: Color = Ledger.Arsenal.COLORS[book.weapon]
	plate(45, 301, 193, 55, STEEL if ARMORY.has_point(pointer) else DEEP, 10., ink(tint, .58))
	keycap(59, 316, "K", 28, tint)
	title(101, 336, "武器工坊", 18, SNOW)
	data(220, 336, "LV %d" % book.ranks[book.weapon], 17, tint, 1.)
	plate(955, 102, 48, 43, STEEL if SIGHT.has_point(pointer) else DEEP, 8., GRID)
	frame(Vector2(979, 123), Vector2(11, 8), 6., PALE, 1.6)
	draw_circle(Vector2(979, 123), 2., PALE)
	if hover >= 0 or flash > 0.:
		var i := hover if hover >= 0 else last_module
		var places := [Vector3(3.59, .39, -1.), Vector3(1.982, 1.425, -1.7), Vector3(1.67, -.66, .33)]
		var anchor: Vector2 = bay.camera.unproject_position(bay.ship.to_global(places[i]))
		if Rect2(108, 114, 869, 405).has_point(anchor):
			var end := Vector2(1020, module(i).get_center().y)
			var c := ink(ORANGE, .936 if hover >= 0 else minf(1., flash * 3.))
			var route := PackedVector2Array([anchor, anchor + Vector2(48, -34), Vector2(981, end.y), end])
			draw_polyline(route, SHADOW, 3.6, true)
			draw_polyline(route, c, 1.12, true)
			draw_circle(anchor, 4., c)
			arc(anchor, 11. + 2. * sin(clock * 7.1), 0., TAU, c, 1.4)
	if bay.notice != "":
		plate(43, 503, 598, 49, DEEP, 9., GRID)
		bar(44, 503, 3, 49, ORANGE)
		text(61, 535, bay.notice, 17, SNOW)
	else:
		var tip := "拖动旋转     /     滚轮缩放     /     空格隐藏界面"
		if bay.touch_device:
			tip = "滑动旋转     /     点按部件更换装配     /     右上角查看手册"
		text(48, 554, tip, 15, PALE, 0., true)


func modules() -> void:
	plate(1018, 105, 377, 660, Color("061018ed"), 23., GRID)
	bar(1018, 105, 68, 3, ORANGE)
	title(1042, 162, "船体装配", 26)
	data(1371, 159, "O U T F I T", 16, ORANGE, 1.)
	var kind: int = bay.preview_frame()
	var parts := Fleet.parts(kind, bay.config)
	for i in 3:
		var r := module(i)
		var y := r.position.y
		var hot := hover == i
		var c := ORANGE if hot else PALE
		plate(
			1040,
			y,
			333,
			80,
			Color("302820ee") if hot else Color("17232dd9"),
			10.,
			ink(ORANGE, .73) if hot else GRID
		)
		symbol(["wing", "drive", "crate"][i], 1074, y + 40, 1.18, c)
		bar(1106, y + 20, 1, 40, GRID)
		data(1127, y + 27, ["01  /  W I N G", "02  /  D R I V E", "03  /  C A R G O"][i], 15, c)
		title(1125, y + 57, parts[i], 19)
		for sign0 in [-1, 1]:
			var x := 1339. + float(sign0) * 8.
			line(x, y + 40, x - sign0 * 5., y + 34, c, 1.7)
			line(x, y + 40, x - sign0 * 5., y + 46, c, 1.7)
	var stats := Fleet.stats(kind, bay.config, book.drive_level)
	for i in 3:
		var y := 503. + i * 35.
		text(1044, y, ["载货量", "巡航速度", "机动性"][i], 15, PALE)
		meter(
			1137,
			y - 9,
			130,
			5,
			float(stats[i]) / [32., 398., 100.][i],
			MINT if tab == Page.SHIPS else ORANGE,
			11
		)
		data(1369, y + 1, str(stats[i]) + ["  T", "  M/S", "  %"][i], 20, SNOW, 1.)
	var level := book.drive_level
	var can: bool = level < 3 and not bay.read_only and tab != Page.SHIPS
	var paint := ORANGE if can else PALE
	plate(1040, 601, 334, 62, STEEL if UPGRADE.has_point(pointer) and can else INK, 9., GRID)
	keycap(1053, 620, "U", 28., paint)
	title(1095, 638, "动力  Lv.%d" % level, 17, paint)
	var sub := "升级   %d CR" % book.UPGRADE_COST[level] if level < 3 else "已满级"
	text(1356, 638, sub if tab != Page.SHIPS else "预览中", 15, paint, 1.)
	action(RESET, "恢复初始配置", "R")


func jobs() -> void:
	var active := book.order >= 0
	for i in Page.size():
		var r := section(i)
		var selected := i == tab
		var color := ORANGE if selected else PALE
		var x := r.position.x
		var bg := Color("1d2e3af2") if not selected and r.has_point(pointer) else Color("07101af0")
		if selected:
			bg = Color("352816f5")
		plate(x, 572, 189, 54, bg, 8., GRID)
		if selected:
			bar(x, 572, 189, 3, ORANGE)
		symbol(["cross", "defend", "crate", "wing", "ship"][i], x + 34, 600, .819, color)
		title(x + 61, 607, ["自由巡航", "护航任务", "货运合约", "航标试飞", "飞船交易"][i], 18, color)
		if i == Page.CARGO and active:
			draw_circle(Vector2(x + 164, 600), 4., MINT)
	plate(42, 635, 961, 130, Color("060e16f4"), 21., GRID)
	var x := 68.
	var destination: String = book.PORTS[1 - book.port]
	match tab:
		Page.SECTOR:
			data(x, 666, "03    /    O P E N    S E C T O R", 17, MINT)
			title(x - 2, 707, "近地星域", 28)
			text(x + 154, 704, "自由飞行    ·    悬赏    ·    打捞", 17)
			var label := "打开星图选择航点，回到任一港口结算。"
			if active:
				label = (
					"运往%s    /    %s   ·   净赚 %d CR"
					% [destination, book.GOODS[book.port][book.order], book.profit(book.order)]
				)
			text(x, 741, label, 16, MINT if active else PALE)
			title(
				636,
				700,
				Ledger.Arsenal.TITLES[book.weapon] + "   Lv.%d" % book.ranks[book.weapon],
				18,
				Ledger.Arsenal.COLORS[book.weapon],
				1.
			)
			text(636, 739, "出港武器", 15, PALE, 1.)
			action(ACTION, "进入星域" if not active else "自由送货", "F", true)
		Page.CONTRACT:
			data(x, 666, "01    /    E C L I P S E    L I N E", 17, ORANGE)
			title(x - 2, 707, "日蚀线", 29)
			text(x + 120, 704, "护送鹗号前往" + destination, 18)
			text(x, 741, "拦截无人机    ·    穿越碎石带    ·    突破封锁", 16, PALE)
			data(637, 699, "+%d – %d  CR" % [Escort.BASE_PAY, Escort.BASE_PAY + 775], 24, ORANGE, 1.)
			text(637, 739, "预计  90  秒", 15, PALE, 1.)
			action(ACTION, "开始护航" if not active else "查看运单", "E", true)
		Page.CARGO:
			var i: int = book.order if active else bay.selected
			var source: int = book.port
			text(x, 673, book.PORTS[source] + "     →     " + destination, 16, MINT)
			title(x, 712, "%s    %d t" % [book.GOODS[source][i], book.LOADS[i]], 22)
			text(x + 222, 710, "货款  %d CR        净赚  %d CR" % [book.price(i), book.profit(i)], 17, ORANGE)
			text(x, 743, "按 F 自由送货    /    点击运单或按 T 退款" if active else "点击或按 Tab 切换货物", 15, PALE)
			action(ACTION, "装货出港" if active else "接单装货", "ENTER" if active else "T", true)
		Page.FLIGHT:
			data(x, 668, "07    /    F L I G H T    T E S T", 16, MINT)
			title(x - 2, 707, "航标试飞", 25)
			text(x + 142, 704, "依次穿过三道橙色航标", 17, SNOW)
			text(
				x,
				742,
				"左侧摇杆转向     右侧按钮调速和刹车" if bay.touch_device else "鼠标转向     W / S 调速     空格刹车     R 重飞",
				16,
				PALE
			)
			action(ACTION, "运货出港" if active else "开始试飞", "ENTER", true)
		Page.SHIPS:
			var kind: int = bay.preview_frame()
			data(x, 667, "02    /    F L E E T    R E G I S T R Y", 17, MINT)
			title(x - 2, 707, Fleet.TITLES[kind], 26)
			text(x + 121, 705, "灵活变向，脉冲回充更快" if kind else "护盾更厚，适合长途运输", 17)
			text(x, 740, "已拥有两艘飞船，切换免费" if book.purchased else "购买后永久保留两艘飞船", 16, PALE)
			data(637, 702, "OWNED" if book.purchased else "%d  CR" % Fleet.PRICE, 23, ORANGE, 1.)
			action(ACTION, "切换飞船" if book.purchased else "购买飞船", "B", true)


func _draw() -> void:
	if not book:
		return
	heading()
	craft()
	modules()
	jobs()
	var tip := ""
	if GUIDE.has_point(pointer):
		tip = "H   飞行手册"
	if AUDIO.has_point(pointer):
		tip = "M   恢复声音" if bay.muted else "M   静音"
	if DETAIL.has_point(pointer):
		tip = "V   切换至高画质" if bay.low else "V   切换至流畅画质"
	if SIGHT.has_point(pointer):
		tip = "空格   隐藏界面"
	if tip:
		var x := 805. if SIGHT.has_point(pointer) else (1034. if GUIDE.has_point(pointer) else 1199.)
		var y := 107. if SIGHT.has_point(pointer) else 81.
		plate(x, y, 183, 44, DEEP, 7., GRID)
		text(x + 92, y + 29, tip, 16, SNOW, .5)
