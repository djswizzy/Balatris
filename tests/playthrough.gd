extends SceneTree
# A greedy player. Only uses legal moves, the visible cards and the current offers.
const Run = preload("res://scripts/run.gd")
var g = Run.new()


func evaluate(grid, piece, pos):
	for p in piece:
		grid[pos.y + p.y][pos.x + p.x] = 0
	var holes = 0
	var bump = 0
	var previous = 0
	var height = 0
	var lines = 0
	for y in range(pos.y, mini(18, pos.y + 4)):
		if -1 not in grid[y]:
			lines += 1
	for x in 10:
		var h = 0
		for y in 18:
			if grid[y][x] != -1:
				if not h:
					h = 18 - y
			elif h:
				holes += 1
		height += h
		if x:
			bump += absi(previous - h)
		previous = h
	for p in piece:
		grid[pos.y + p.y][pos.x + p.x] = -1
	return 12 * lines - height - 15 * holes - 2 * bump


func play():
	var s = g.s
	var best = -100000
	var move = []
	for idx in s.hand.size():
		var kind = s.deck[s.hand[idx]]
		for turn in [2, 1, 4, 4, 4, 2, 2][kind]:
			var piece = g.shape(kind, turn)
			for x in 10:
				var p = Vector2i(x, 0)
				if not g.fits(p, piece):
					continue
				while g.fits(p + Vector2i.DOWN, piece):
					p.y += 1
				var value = evaluate(s.grid, piece, p)
				if value > best:
					best = value
					move = [idx, turn, x]
	if move.is_empty():
		g.choose(0)
		return
	g.choose(move[0])
	if g.s.is_empty():
		return
	for i in move[1]:
		g.rotate_piece(1)
	while s.pos.x != move[2]:
		if not g.move(Vector2i(signi(move[2] - s.pos.x), 0)):
			break
	s.pos = g.landing()
	g.lock()


func market():
	var s = g.s
	for j in [11, 2, 10, 6, 1, 9, 4]:
		if j in s.offers and s.coins >= Run.JOKERS[j][2]:
			if s.jokers.size() == 4 and g.has(0) and j in [11, 2, 10]:
				g.shop("sell", s.jokers.find(0))
			g.shop("buy", s.offers.find(j))
	g.shop("gild")
	g.shop("next")


func _initialize():
	seed(1 if OS.get_cmdline_user_args().is_empty() else int(OS.get_cmdline_user_args()[0]))
	g.path = "user://balatris-playtest.cfg"
	g.start()
	while not g.s.is_empty():
		if g.s.phase == "shop":
			print(
				(
					"Round %d   %d pts in %d plays   jokers %s"
					% [g.s.stage, g.s.score, g.s.used, g.s.jokers]
				)
			)
			market()
		else:
			play()
	print(g.final)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.path))
	quit(0 if g.final.win else 1)
