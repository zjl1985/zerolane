extends "res://src/ui/instruments.gd"

signal dismissed
const CLOSE := Rect2(1038, 111, 153, 51)
const SECTOR := Rect2(250, 195, 226, 47)
const GUIDE := Rect2(483, 195, 226, 47)
const NOTES := Rect2(716, 195, 226, 47)
const CREDITS := Rect2(949, 195, 240, 47)
const PATROL = [
	["F  自由巡航", "从船坞起飞，无计时限制。敌机守在三个据点，白沙残骸可打捞。"],
	["C  星图", "点击空白处自定航点，可调高度。G 领航，N 只做标记。"],
	["驾驶", "鼠标或方向键转向，W / S 调速，A / D 侧移，Z / X 翻滚。"],
	["Shift / Q", "加力 / 刹车。接近港口，减速到 30 m/s 以内按 F 靠泊。"],
	["空格追击", "自动追踪射击，Tab 切换目标。左键手动开火，E 或右键防护。"],
	["K  武器工坊", "船坞内选武器，Enter 购买或设为默认，U 升级。飞行时按 1 / 2 / 3 切换。"],
	["R  配电", "火力减少积热但停止回盾，防护加速回盾但降速，机动提速但积热更快。"],
	["返航与交货", "靠泊领取赏金和打捞费，运单在对港结算。放弃或损毁会失去未结算收益。"]
]
const OPERATIONS = [
	["护送鹗号", "编队自动向前飞。清除所有敌机，护送货船进港。"],
	["W A S D", "横移、升降。保持机动，离开红色警报的落点。"],
	["左键 / 空格", "按住左键瞄准开火，或按住空格辅助射击。Tab 切换目标。"],
	["E / 右键", "来袭时发动脉冲，同时保护两艘船。右下圆环显示冷却时间。"],
	["1 / 2 / 3", "切换已购武器。热量和开火间隔共用，松开开火键散热。"],
	["补给", "穿过青色补给信标，修复货船、补充护盾并额外获得 125 CR。"],
	["守望者", "先消灭两侧护卫，再攻击核心。新的护卫会让屏障恢复。"],
	["触屏", "左侧摇杆控制移动，按住开火辅助射击。点右下角释放脉冲。"]
]
const HANGAR = [
	["船坞", "拖动旋转，滚轮缩放。空格隐藏界面，R 重置装配。"],
	["护航与交易", "E 开始护航。B 预览另一艘船，再按 B 购买或切换。"],
	["装配", "点击右侧部件切换。外挂货舱提高容量和护盾，也会降低机动性。"],
	["货运", "Tab 换单，T 装货或退款。F 自由送货，Enter 走航标航道。"],
	["飞行", "鼠标或 A / D 转向，上下键俯仰。W / S 调速，空格刹车。"],
	["导航", "G 切换领航。货运途中穿过三道航标，进站减速后按 F 交货。"],
	["升级", "空舱时 U 升级动力。换船时保留升级，购买会预留下一单货款。"],
	["通用", "M 静音，V 切换画质。巡航和护航时 Esc 暂停，航标试飞时 Esc 返港。"]
]
var page := 0
var licenses := RichTextLabel.new()


func _ready() -> void:
	licenses.position = Vector2(253, 268)
	licenses.size = Vector2(934, 390)
	licenses.add_theme_font_override("normal_font", FACE)
	licenses.add_theme_font_size_override("normal_font_size", 16)
	licenses.add_theme_color_override("default_color", PALE)
	licenses.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	licenses.selection_enabled = true
	add_child(licenses)
	licenses.hide()
	hide()


func source() -> String:
	var result := "ZEROLANE   /   0.4.0\n\n"
	# The shipped notices are also visible in the repository. Keep the text
	# readable here without passing any third-party content to a markup parser.
	if FileAccess.file_exists("res://art/CREDITS.md"):
		var references := RegEx.new()
		references.compile(r"\[([^\]]+)\]\(([^)]+)\)")
		for raw in FileAccess.get_file_as_string("res://art/CREDITS.md").split("\n"):
			if raw.begins_with("| ---") or raw.begins_with("| 文件"):
				continue
			var line := raw.trim_prefix("## ").trim_prefix("# ").replace("`", "")
			if line.begins_with("|"):
				line = line.trim_prefix("| ").trim_suffix(" |").replace(" | ", "  ·  ")
			result += references.sub(line, "$1  ($2)", true) + "\n"
	for path in ["res://art/type/Barlow-LICENSE.txt", "res://art/type/Noto-LICENSE.txt"]:
		if FileAccess.file_exists(path):
			result += FileAccess.get_file_as_string(path) + "\n\n"
	result += Engine.get_license_text() + "\n\n"
	for part in Engine.get_copyright_info():
		result += part.name + "\n"
		for term in part.parts:
			result += "\n".join(term.copyright) + "  /  " + term.license + "\n"
	var notices := Engine.get_license_info()
	for key in notices:
		result += "\n\n" + key + "\n\n" + notices[key]
	return result


func show_section(i: int) -> void:
	page = i
	show()
	licenses.visible = i == 3
	if i == 3 and licenses.text.is_empty():
		licenses.text = source()
	queue_redraw()


func control(event: InputEvent, key: int) -> void:
	if key in [KEY_ESCAPE, KEY_H, KEY_F1, KEY_ENTER]:
		dismissed.emit()
		return
	if key in [KEY_TAB, KEY_RIGHT]:
		show_section((page + 1) % 4)
	if key == KEY_LEFT:
		show_section((page + 3) % 4)
	if event is InputEventMouseMotion:
		pointer = event.position
		if not licenses.visible:
			queue_redraw()
	if (
		(event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)
		or (event is InputEventScreenTouch and event.pressed)
	):
		if CLOSE.has_point(event.position):
			dismissed.emit()
		for i in 4:
			var r: Rect2 = [SECTOR, GUIDE, NOTES, CREDITS][i]
			if r.has_point(event.position):
				show_section(i)


func _draw() -> void:
	plate(207, 71, 1026, 669, Color("060e17f7"), 24., GRID)
	bar(207, 71, 131, 4, ORANGE)
	data(251, 121, "Z E R O L A N E    /    F L I G H T    M A N U A L", 17, ORANGE)
	title(247, 165, "飞行手册", 31)
	action(CLOSE, "关闭", "ESC")
	for i in 4:
		var r: Rect2 = [SECTOR, GUIDE, NOTES, CREDITS][i]
		plate(r.position.x, r.position.y, r.size.x, r.size.y, STEEL if page == i else INK, 7., GRID)
		title(
			r.get_center().x,
			r.position.y + 30,
			["自由巡航", "护航操作", "交易与试飞", "鸣谢与许可"][i],
			17,
			ORANGE if i == page else PALE,
			.5
		)
	if page != 3:
		var steps: Array = [PATROL, OPERATIONS, HANGAR][page]
		for i in steps.size():
			var y := 290. + i * 49
			title(254, y, steps[i][0], 17, MINT)
			text(461, y, steps[i][1], 17, SNOW)
			bar(252, y + 17, 933, 1, GRID)
	data(251, 700, "B A Y     C O N T R O L       /       0 1", 16, DIM)
	text(1186, 701, "向下滚动查看完整许可" if page == 3 else "Tab   切换页面", 15, PALE, 1.)
