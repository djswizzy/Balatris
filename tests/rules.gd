extends SceneTree
const Run = preload("res://scripts/run.gd")
const TEST_FILE = "user://balatris-test.cfg"
var count = 0
var failures = 0


func check(ok, what):
	count += 1
	if not ok:
		failures += 1
		push_error(what)


func _initialize():
	seed(150)
	var g = Run.new()
	g.path = TEST_FILE
	g.start()
	var s = g.s
	check(s.deck.size() == 28 and s.hand.size() == 5 and s.pile.size() == 23, "Initial deal")
	var old = s.hand[0]
	g.discard(0)
	check(s.waste == [old] and s.discards == 1 and s.hand.size() == 5, "Redraw")
	g.choose(0)
	var restored = Run.new()
	restored.path = TEST_FILE
	restored.load_save()
	check(restored.s == g.s, "Active piece survives a save and load")
	for i in 7:
		s.deck[s.active] = i
		s.turns = 0
		s.pos = Vector2i.ZERO
		var original = g.cells()
		for r in 4:
			check(
				g.rotate_piece(1) and g.fits(s.pos, g.cells()), "Rotation %d for shape %d" % [r, i]
			)
		check(g.cells() == original and not g.move(Vector2i.LEFT), "Wall and orientation")
	s.deck[s.active] = 0
	s.turns = 1
	s.pos = Vector2i(5, 0)
	for y in range(14, 18):
		s.grid[y].fill(3)
		s.grid[y][5] = -1
	s.grid[13][1] = 6
	s.pos = g.landing()
	g.lock()
	check(s.lines == 4 and s.score == 900, "Four-line scoring")
	check(s.grid[17][1] == 6 and s.grid[0].count(-1) == 10, "Collapse and refill")
	check(g.profile.stars == 1 and s.phase == "shop", "Round clear")
	var j = s.offers[0]
	var coins = s.coins
	g.shop("buy", 0)
	check(j in s.jokers and s.coins == coins - Run.JOKERS[j][2], "Purchase")
	g.shop("buy", 0)
	check(s.jokers.size() == 2, "Sold slot blocked")
	g.shop("sell", 1)
	check(s.jokers == [0], "Sale")
	g.shop("gild")
	check(s.gold.size() == 1, "Gild")
	var gold_kind = s.deck[s.gold[0]]
	g.edit_deck(0, false)
	check(s.deck.size() == 27 and s.deck[s.gold[0]] == gold_kind, "Cut preserves gilds")
	g.edit_deck(2, true)
	check(s.deck.size() == 27, "One edit per market")
	g.shop("next")
	check(s.stage == 2 and s.gold.size() == 1 and s.score == 0, "New board keeps deck changes")
	# Check boss rounds and all reward transitions with a final legal play.
	for level in range(2, 10):
		check(s.stage == level and g.target() > Run.TARGETS[level - 2], "Increasing target")
		if level in [3, 9]:
			check(s.grid[17].count(7) == 9, "Boss rubble")
		if level == 9:
			check(s.discards == 0, "Eclipse")
		s.score = g.target() - 10
		g.choose(0)
		s.pos = g.landing()
		g.lock()
		if level == 2:
			g.edit_deck(2, true)
			check(s.deck.size() == 28 and s.deck.count(2) == 5, "Adding a card")
		if level < 9:
			g.shop("next")
	check(g.s.is_empty() and g.final.win and g.profile.stars == 12, "Victory")
	g.upgrade(1)
	restored.load_save()
	check(
		restored.profile.stars == 10 and restored.profile.ranks[1] == 1 and restored.s.is_empty(),
		"Permanent upgrade persists"
	)
	restored.start()
	check(restored.s.limit == 17 and restored.s.jokers == [0], "Upgraded next run")
	restored.s.used = 16
	restored.choose(0)
	restored.s.pos = restored.landing()
	restored.lock()
	check(not restored.final.win and restored.s.is_empty(), "Plays exhausted")
	g.start()
	g.s.grid[0].fill(3)
	g.choose(1)
	check(not g.final.win and g.s.is_empty(), "Top out")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE))
	print("%d checks, %d failed" % [count, failures])
	quit(1 if failures else 0)
