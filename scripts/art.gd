extends Node2D
const Game = preload("res://scripts/run.gd")
const LOGO = preload("res://art/logo.png")
const BIG = preload("res://fonts/Jersey10.ttf")
const BODY = preload("res://fonts/PixelifySans.ttf")
const CREAM = Color("fff1ce")
const GOLD = Color("ffcf70")
const RED = Color("ff725f")
const TEAL = Color("57e1c4")
const INK = Color("101326")
const PANEL = Color("1e233e")
const RIM = Color("525575")
const DIM = Color("b1bad4")
const COLORS = [
	Color("4ce1e9"),
	Color("ffce55"),
	Color("bf83fc"),
	Color("ff934c"),
	Color("5999ff"),
	Color("65e59b"),
	Color("ff596d"),
	Color("7985a1")
]
var clock = 0.0
var portraits = []
var hits = []
var pointer = Vector2.ZERO
var stars = []


func prepare():
	for i in Game.JOKERS.size():
		portraits.append(load("res://art/joker%d.png" % i))
	var sky = RandomNumberGenerator.new()
	sky.seed = 5841
	for i in 230:
		stars.append(
			[
				Vector2(sky.randi_range(0, 1280), sky.randi_range(0, 800)),
				sky.randf_range(0, 6),
				sky.randi_range(1, 5) if i < 60 else 1
			]
		)


func box(x, y, w, h, c):
	draw_rect(Rect2(round(x), round(y), round(w), round(h)), c)


func slab(x, y, w, h, c, r = 5):
	box(x + r, y, w - r * 2, h, c)
	box(x, y + r, r, h - r * 2, c)
	box(x + w - r, y + r, r, h - r * 2, c)
	if r >= 4:
		box(x + 2, y + 2, r - 2, h - 4, c)
		box(x + w - r, y + 2, r - 2, h - 4, c)


func panel(x, y, w, h, edge = RIM, fill = PANEL):
	slab(x - 3, y - 3, w + 6, h + 12, INK, 8)
	slab(x, y, w, h, edge, 6)
	slab(x + 2, y + 2, w - 4, h - 4, fill, 5)


func title(t, x, y, size = 32, c = CREAM, align = 0, font = BIG):
	var w = font.get_string_size(str(t), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var base = (font.get_ascent(size) - font.get_descent(size)) * 0.5
	draw_string(
		font,
		Vector2(round(x - w * (1 - align) / 2.0), round(y + base)),
		str(t),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		size,
		c
	)


func small(t, x, y, size = 18, c = DIM, align = 0):
	title(t, x, y, size, c, align, BODY)


func star(x, y, r, c):
	box(x - r, y - 1, r * 2, 2, c)
	box(x - 1, y - r, 2, r * 2, c)
	if r >= 5:
		box(x - 2, y - 2, 4, 4, c)
	if r >= 9:
		box(x - 3, y - 3, 6, 6, c)


func sky():
	for p in stars:
		var a = .54 + .33 * sin(clock * 1.4 + p[1])
		star(p[0].x, p[0].y, p[2], Color(CREAM, a))


func logo(x, y, w):
	draw_texture_rect(LOGO, Rect2(x - w / 2., y, w, w * 50. / 222.), false)


func area(x, y, w, h, action, arg = -1):
	var bounds = Rect2(x, y, w, h)
	hits.append([bounds, action, arg])
	return bounds.has_point(pointer)


func button(t, x, y, w, h, action, c = TEAL, arg = -1, enabled = true, size = 32):
	var hover = enabled and area(x, y, w, h + 5, action, arg)
	var bg = (c.lightened(.18) if hover else c) if enabled else Color("383c56")
	var fg = INK if enabled else Color("85879b")
	if hover:
		y -= 3
	slab(x - 3, y - 3, w + 6, h + 12, INK, 7)
	slab(x, y + 5, w, h, bg.darkened(.40))
	slab(x, y, w, h, bg)
	box(x + 6, y + 1, w - 12, 3, bg.lightened(.25))
	title(t, x + w * .5, y + h * .5 - 1, size, fg)


func tile(x, y, size, index, ghost = false):
	var c = COLORS[index]
	if ghost:
		box(x + 1, y + 1, size - 2, size - 2, Color(c, .22))
		draw_rect(Rect2(x + 2, y + 2, size - 4, size - 4), c, false, 2)
		return
	var r = maxi(2, roundi(size * .14))
	box(x, y, size, size, INK)
	box(x + 1, y + 1, size - 2, size - 2, c.darkened(.36))
	box(x + 1, y + 1, size - 2, size - r - 1, c)
	box(x + 1, y + 1, size - 2, r, c.lightened(.52))
	box(x + 1, y + 2, r, size - r - 2, c.lightened(.24))
	box(x + size - r - 1, y + r + 1, r, size - 2 * r, c.darkened(.19))
	box(x + r, y + r, r, r, CREAM)


func paper(w, h, bg, border):
	var x = -w * .5
	var y = -h * .5
	slab(x - 3, y + 4, w + 6, h + 6, Color("0e1123"), 7)
	slab(x - 3, y - 3, w + 6, h + 6, INK, 7)
	slab(x, y + 4, w, h, bg.darkened(.34))
	slab(x, y, w, h, bg)
	slab(x + 4, y + 4, w - 8, h - 8, border, 3)
	slab(x + 6, y + 6, w - 12, h - 12, bg, 2)


func card(pos, kind, angle = 0.0, scale_by = 1.0, gild = false, lit = false):
	draw_set_transform(pos, angle, Vector2.ONE * scale_by)
	var col = COLORS[kind].darkened(.42)
	var bg = Color("ffde85") if gild else Color("fff1d2")
	if lit:
		slab(-61, -81, 122, 172, TEAL, 8)
	paper(108, 148, bg, col)
	for signum in [-1, 1]:
		draw_set_transform(pos, angle if signum == 1 else angle + PI, Vector2.ONE * scale_by)
		title(Game.KINDS[kind], -36, -52, 30, col)
		star(-36, -34, 5, col)
		star(34, -53, 5, col)
		box(-20, -56, 36, 2, Color(col, .44))
	draw_set_transform(pos, angle, Vector2.ONE * scale_by)
	draw_arc(Vector2.ZERO, 39, 0, TAU, 48, Color(col, .28), 1.5)
	draw_arc(Vector2.ZERO, 35, 0, TAU, 48, Color(col, .15), 1.2)
	for p in [Vector2(0, 39), Vector2(0, -39), Vector2(39, 0), Vector2(-39, 0)]:
		star(p.x, p.y, 4, col)
	var piece = Game.shape(kind)
	var size = 21 if kind == 0 else 23
	var mid = [Vector2(2, .5), Vector2(1, 1), Vector2(1.5, 1)][mini(2, kind)]
	for p in piece:
		var v = (Vector2(p) - mid) * size
		tile(v.x, v.y, size, kind)
	if gild:
		title("+25", 0, 52, 20, INK)
	draw_set_transform(Vector2.ZERO)


func joker(pos, j, scale_by = 1., angle = 0.):
	draw_set_transform(pos, angle, Vector2.ONE * scale_by)
	paper(120, 166, Color("ffedc0"), Color("9a5b47"))
	title("J O K E R", 0, -64, 22, Color("843d46"))
	for signum in [-1, 1]:
		star(signum * 43, -64, 4, Color("b85545"))
	box(-52, -52, 104, 104, INK)
	draw_texture_rect(portraits[j], Rect2(-50, -50, 100, 100), false)
	title(Game.JOKERS[j][0], 0, 63, 23, INK)
	draw_set_transform(Vector2.ZERO)


func coin(x, y):
	slab(x - 19, y - 17, 38, 38, Color("b66a38"), 8)
	slab(x - 19, y - 20, 38, 38, GOLD, 8)
	slab(x - 14, y - 15, 28, 28, Color("e79636"), 7)
	title("$", x, y - 3, 31, CREAM)
	star(x - 14, y - 14, 6, CREAM)


# Size the popover to its contents and keep the pointer aligned with its card.
func info_box(anchor, tip_y, heading, text):
	var w = maxf(260, BODY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 44)
	var x = clampf(anchor - w / 2, 32, 1248 - w)
	var y = tip_y - 85
	panel(x, y, w, 72, TEAL, INK)
	title(heading, x + w / 2, y + 20, 28, TEAL)
	small(text, x + w / 2, y + 49, 19, CREAM)
	for i in 5:
		box(anchor - 10 + 2 * i, tip_y - 14 + 3 * i, 20 - 4 * i, 3, TEAL)


func description(text, x, y, width):
	var size = 18
	if BODY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width:
		small(text, x, y, size, CREAM)
		return
	var split = text.rfind(" ", text.length() / 2 + 2)
	small(text.left(split), x, y - 11, size, CREAM)
	small(text.substr(split + 1), x, y + 11, size, CREAM)
