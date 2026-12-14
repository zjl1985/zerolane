extends Control

## Shared vector instruments. All coordinates use the 1440 x 810 design viewport.
const FACE = preload("res://art/type/ZLDeck.otf")
const DATA = preload("res://art/type/BarlowCondensed-SemiBold.ttf")
const INK := Color("071019")
const DEEP := Color("080f16eb")
const STEEL := Color("17232ce8")
const PALE := Color("bdcfd8")
const SNOW := Color("f4f6f4")
const DIM := Color("849ba9")
const GRID := Color("7192a64d")
const ORANGE := Color("ffad52")
const MINT := Color("79edd5")
const CYAN := Color("86d9fb")
const RED := Color("ff7559")
const SHADOW := Color("040c14c4")
const LIME := Color("d8e999")
const CANVAS := Rect2(0, 0, 1440, 810)
const CENTER := Vector2(720, 405)
const EDGES := [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
var pointer := Vector2(-1, -1)
var semibold := FontVariation.new()


func _init() -> void:
	size = CANVAS.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	semibold.base_font = FACE
	semibold.variation_embolden = .51


func ink(base: Color, opacity: float) -> Color:
	return Color(base, opacity)


func bar(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func line(x: float, y: float, end_x: float, end_y: float, color: Color, weight: float = 1.) -> void:
	draw_line(Vector2(x, y), Vector2(end_x, end_y), color, weight, true)


func plate(
	x: float, y: float, w: float, h: float, fill: Color, cut: float = 12., edge: Color = Color.TRANSPARENT
) -> void:
	var pts := PackedVector2Array(
		[
			Vector2(x, y),
			Vector2(x + w, y),
			Vector2(x + w, y + h - cut),
			Vector2(x + w - cut, y + h),
			Vector2(x, y + h)
		]
	)
	draw_colored_polygon(pts, fill)
	if edge.a > 0.:
		pts.append(pts[0])
		draw_polyline(pts, edge, 1., true)


func print_at(
	f: Font, x: float, y: float, value: String, px: int, c: Color, anchor: float, shade: bool
) -> void:
	var at := Vector2(x, y)
	if anchor != 0.:
		at.x -= f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * anchor
	at = at.round()
	if shade:
		draw_string_outline(f, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, SHADOW)
	draw_string(f, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


func text(
	x: float, y: float, value: String, px: int = 16, c: Color = SNOW, anchor: float = 0., shade: bool = false
) -> void:
	print_at(FACE, x, y, value, px, c, anchor, shade)


func title(
	x: float, y: float, value: String, px: int = 22, c: Color = SNOW, anchor: float = 0., shade: bool = false
) -> void:
	print_at(semibold, x, y, value, px, c, anchor, shade)


func data(
	x: float, y: float, value: String, px: int = 19, c: Color = SNOW, anchor: float = 0., shade: bool = false
) -> void:
	print_at(DATA, x, y, value, px, c, anchor, shade)


func keycap(x: float, y: float, key: String, w: float = 28., c: Color = PALE) -> void:
	draw_rect(Rect2(x, y, w, 25), INK)
	draw_rect(Rect2(x, y, w, 25), ink(c, .67), false, 1.)
	data(x + w * .5, y + 18, key, 17, c, .5)


func meter(x: float, y: float, w: float, h: float, fraction: float, c: Color, parts: int = 1) -> void:
	var span := (w + 3.) / parts
	for i in parts:
		bar(x + span * i, y, span - 3., h, Color("384955"))
		var on := clampf(fraction * parts - i, 0., 1.)
		if on > 0.:
			bar(x + span * i, y, (span - 3.) * on, h, c)


func frame(at: Vector2, r: Vector2, span: float, c: Color, stroke: float = 1.5) -> void:
	for flip in EDGES:
		var p: Vector2 = at + r * flip
		draw_line(p, p - Vector2(span * flip.x, 0), c, stroke, true)
		draw_line(p, p - Vector2(0, span * flip.y), c, stroke, true)


func diamond(at: Vector2, half: float, c: Color, weight: float = 2.) -> void:
	var a := Vector2(half, 0.)
	var b := Vector2(0., half)
	draw_polyline(PackedVector2Array([at - a, at - b, at + a, at + b, at - a]), c, weight, true)


func arc(p: Vector2, r: float, start: float, end: float, c: Color, w: float = 2.) -> void:
	if absf(end - start) > .001:
		draw_arc(p, r, start, end, 48, c, w, true)


func mark(x: float, y: float, s: float, c: Color) -> void:
	# A cut Z over three rising vector lines.
	draw_set_transform(Vector2(x, y), 0., Vector2(s, s))
	draw_colored_polygon(
		PackedVector2Array([Vector2(10, 0), Vector2(46, 0), Vector2(38, 7), Vector2(6, 7)]), c
	)
	draw_colored_polygon(
		PackedVector2Array([Vector2(4, 30), Vector2(37, 30), Vector2(42, 23), Vector2(12, 23)]), c
	)
	for i in 3:
		var a := 14. * i
		draw_colored_polygon(
			PackedVector2Array(
				[Vector2(a + 1, 21), Vector2(a + 11, 9), Vector2(a + 18, 9), Vector2(a + 8, 21)]
			),
			c
		)
	draw_set_transform(Vector2.ZERO)


func symbol(id: String, x: float, y: float, scale0: float, c: Color) -> void:
	draw_set_transform(Vector2(x, y), .0, Vector2(scale0, scale0))
	var path: PackedVector2Array
	match id:
		"wing":
			path = PackedVector2Array(
				[Vector2(-12, -2), Vector2(12, -9), Vector2(5, 2), Vector2(-8, 6), Vector2(-12, -2)]
			)
			line(-4, 8, 5, 5, c, 1.6)
		"drive":
			path = PackedVector2Array(
				[
					Vector2(-7, 6),
					Vector2(-7, -6),
					Vector2(0, -10),
					Vector2(7, -6),
					Vector2(7, 6),
					Vector2(-7, 6)
				]
			)
			for i in 3:
				line(-4 + i * 4, 8, -4 + i * 4, 11 + i % 2 * 2, c, 1.6)
			line(-5, -3, 5, -3, c, 1.6)
		"crate":
			path = PackedVector2Array(
				[
					Vector2(0, -11),
					Vector2(10, -6),
					Vector2(10, 6),
					Vector2(0, 11),
					Vector2(-10, 6),
					Vector2(-10, -6),
					Vector2(0, -11)
				]
			)
			line(-10, -6, 0, -1, c, 1.6)
			line(0, -1, 10, -6, c, 1.6)
			line(0, -1, 0, 11, c, 1.6)
		"defend":
			path = PackedVector2Array(
				[
					Vector2(-9, -7),
					Vector2(0, -11),
					Vector2(9, -7),
					Vector2(8, 3),
					Vector2(0, 11),
					Vector2(-8, 3),
					Vector2(-9, -7)
				]
			)
			line(-4, -1, 0, 3, c, 1.8)
			line(0, 3, 5, -3, c, 1.8)
		"pulse":
			arc(Vector2.ZERO, 10.5, .33, PI - .33, c, 1.7)
			arc(Vector2.ZERO, 10.5, PI + .33, TAU - .33, c, 1.7)
			path = PackedVector2Array(
				[
					Vector2(-14, 0),
					Vector2(-5, 0),
					Vector2(-2, -5),
					Vector2(2, 5),
					Vector2(5, 0),
					Vector2(14, 0)
				]
			)
		"ship":
			path = PackedVector2Array(
				[
					Vector2(0, -12),
					Vector2(4, -2),
					Vector2(12, 5),
					Vector2(12, 9),
					Vector2(0, 6),
					Vector2(-12, 9),
					Vector2(-12, 5),
					Vector2(-4, -2),
					Vector2(0, -12)
				]
			)
		"cross":
			arc(Vector2.ZERO, 8.5, 0, TAU, c, 1.5)
			for i in 4:
				var dir := Vector2.RIGHT.rotated(i * PI / 2.)
				draw_line(dir * 4., dir * 13., c, 1.6, true)
	if path.size() >= 2:
		draw_polyline(path, c, 1.76, true)
	draw_set_transform(Vector2.ZERO)


func action(r: Rect2, caption: String, hotkey: String, primary: bool = false, enabled: bool = true) -> void:
	var hover := r.has_point(pointer) and enabled
	var bg := ORANGE.lightened(.22 if hover else .0) if primary else (Color("263c4a") if hover else STEEL)
	var fg := INK if primary else SNOW
	if not enabled:
		bg = Color("202c33")
		fg = DIM
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	plate(x, y, w, h, bg, 12., ink(fg, .18))
	if hotkey != "":
		var span := maxf(29., DATA.get_string_size(hotkey, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 17.)
		draw_rect(Rect2(x + 17, y + h / 2. - 13, span, 26), ink(fg, .57), false, 1.)
		data(x + 17 + span * .5, y + h * .5 + 6, hotkey, 17, fg, .5)
		title(x + 30 + span, y + h * .5 + 7, caption, 18, fg)
	else:
		title(x + w * .5, y + h * .5 + 7, caption, 18, fg, .5)
	if primary or hover:
		var offset := 3 if hover else 0
		for i in 2:
			var a := x + w - 36 + i * 7 + offset
			line(a, y + h * .5 - 6, a + 5, y + h * .5, fg, 2.)
			line(a + 5, y + h * .5, a, y + h * .5 + 6, fg, 2.)
