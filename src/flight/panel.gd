extends "res://src/ui/instruments.gd"

const Fleet = preload("res://src/sim/fleet.gd")
const Pilot = preload("res://src/flight/pilot.gd")
const RETURN := Rect2(1232, 34, 168, 51)
const GUIDE := Rect2(1145, 698, 255, 69)
const REPEAT := Rect2(922, 698, 201, 69)
const DOCK := Rect2(549, 128, 342, 61)
const MARK := Vector2(153, 533)
const PUSH := Rect2(1228, 349, 170, 87)
const STOP := Rect2(1228, 445, 170, 87)
const BACK := Rect2(1228, 541, 170, 87)
var controller
var pilot: Pilot
var mobile := false
var stick := Vector2.ZERO
var at_port := false
var clock := 0.


func _draw() -> void:
	if not pilot:
		return
	var active := pilot.next < 3
	var cargo := pilot.freight
	var complete := not cargo and not active
	var auto: bool = controller.auto
	var headline: String = "货运   /   " + controller.destination if cargo else "航标试飞"
	var frame_size := 119 if cargo else 87
	plate(38, 32, 339, frame_size, DEEP, 13., GRID)
	bar(38, 32, 3, frame_size, ORANGE)
	symbol("crate" if cargo else "cross", 71, 73, 1.07, ORANGE)
	data(100, 61, "0%d    /    %s" % [7, "FREIGHT" if cargo else "FREE  FLIGHT"], 17, ORANGE)
	title(99, 95, headline, 21, SNOW)
	data(351, 94, "%02d  /  03" % pilot.next, 21, MINT if not active else SNOW, 1.)
	if cargo:
		text(99, 132, controller.manifest, 16, PALE)
	for i in 3:
		bar(39 + 112 * i, 39 + frame_size, 107, 3, MINT if i < pilot.next else GRID)
	plate(1000, 34, 215, 51, DEEP, 10., GRID)
	text(1017, 66, "用时", 15, PALE)
	data(1190, 70, "%06.2f   S" % pilot.elapsed, 25, ORANGE if active else MINT, 1.)
	action(RETURN, "返港", "ESC")
	if active:
		waypoint(pilot.target(), false)
	elif cargo:
		var distance := roundi(5. * pilot.docking_range())
		if at_port:
			action(DOCK, "靠泊并交货" if not controller.save_error else "重试保存", "F", true)
		else:
			waypoint(pilot.berth, true)
			plate(516, 38, 408, 68, DEEP, 10., GRID)
			title(720, 68, "泊位    /    %d m" % distance, 19, MINT, .5)
			text(720, 92, "靠近至 60 m 以内，减速到 10 m/s 以下", 15, PALE, .5)
	else:
		plate(509, 36, 422, 67, DEEP, 11., GRID)
		symbol("defend", 552, 68, 1.04, MINT)
		title(592, 77, "试飞完成", 22, MINT)
		data(889, 79, "%.2f   S" % pilot.elapsed, 29, SNOW, 1.)
	if controller.flash > 0. and active:
		title(720, 93, "航标  0%d  已通过" % pilot.next, 20, MINT, .5, true)
	if controller.impact > 0.:
		plate(539, 158, 362, 56, Color("3b1714ed"), 11.)
		title(720, 194, "碰撞停机    /    转向后再加速", 18, RED, .5)
	plate(38, 664, 291, 106, DEEP, 17., GRID)
	symbol("ship", 74, 697, 1.09, PALE)
	title(104, 705, Fleet.CALLSIGNS[controller.vehicle], 20)
	data(235, 707, "%03d" % roundi(pilot.speed * 5.), 31, SNOW, 1.)
	data(251, 705, "M / S", 17, PALE)
	meter(62, 728, 239, 6, pilot.speed / pilot.limit, CYAN, 18)
	data(62, 756, "ZL    /    " + Fleet.MODELS[controller.vehicle], 15, DIM)
	var fps := Engine.get_frames_per_second()
	if controller.timing and fps > 0 and clock > 1.:
		data(300, 756, "%.1f  MS" % (1000. / fps), 15, DIM, 1.)
	action(REPEAT, "重新起飞", "R")
	action(GUIDE, "关闭领航" if auto else "自动领航", "G", auto)
	if mobile:
		draw_circle(MARK, 76., ink(INK, .56))
		arc(MARK, 76., 0., TAU, PALE)
		draw_circle(MARK + stick * 48., 25., SNOW)
		action(PUSH, "加速", "", controller.mobile_push > 0)
		action(STOP, "刹车", "", controller.mobile_brake)
		action(BACK, "减速", "", controller.mobile_push < 0)
	else:
		var message := "已启用领航    ·    空格接管并刹车" if auto else "鼠标转向     W / S 调速     空格刹车"
		if complete:
			message = "试飞记录已生成    /    可继续探索或返回船坞"
		plate(393, 702, 478, 60, DEEP, 10., GRID)
		text(632, 738, message, 17, MINT if auto or complete else PALE, .5)


func waypoint(goal: Vector3, arrival: bool) -> void:
	var cam: Camera3D = controller.cam
	var p := cam.unproject_position(goal)
	var d := pilot.pos.distance_to(goal)
	var behind := cam.is_position_behind(goal)
	var color := MINT if arrival else ORANGE
	if behind:
		p = Vector2(104., 368.) if cam.to_local(goal).x < 0 else Vector2(1336., 368.)
		title(p.x, 322, "目标在身后", 17, color, .5, true)
	else:
		p = p.clamp(Vector2(87, 236), Vector2(1353, 603))
	var tag := "泊位" if arrival else "航标   0%d" % (pilot.next + 1)
	if not arrival and pilot.pos.z >= goal.z:
		title(720, 159, "已错过航标    /    启用领航重新进场", 17, ORANGE, .5, true)
	if d < 19. and not arrival:
		return
	var delta := 45. + 18. * sin(clock * 1.79)
	var at := p - Vector2(0., delta)
	plate(at.x - 86., at.y - 26, 172., 42, Color("050e18cb"), 8., ink(color, .47))
	text(at.x - 67, at.y + 1, tag, 15, color)
	data(at.x + 70, at.y + 2, "%d M" % roundi(d * 5.), 19, SNOW, 1.)
	diamond(p, 8., SHADOW, 4.6)
	diamond(p, 8., color, 1.8)
	if not behind and d > 45.:
		arc(p, 18., .46, PI - .46, ink(color, .87), 1.45)
		arc(p, 18., PI + .46, TAU - .46, ink(color, .87), 1.45)
