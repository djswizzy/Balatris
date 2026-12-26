extends SceneTree


func _initialize():
	call_deferred("capture")


func snap(name):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/" + name + ".png")


func capture():
	var table = load("res://table.tscn").instantiate()
	table.game.path = "res://build/sample.cfg"
	root.add_child(table)
	table.game.s = {}
	table.game.profile = {"stars": 0, "ranks": [0, 0, 0, 0], "best": 0}
	seed(1614)
	await snap("menu")
	table.act("new")
	var s = table.game.s
	await snap("start")
	table.set_process(false)
	s.gold = [s.hand[4]]
	table.pointer = Vector2(895, 681)
	table.queue_redraw()
	await snap("gilded")
	s.gold = []
	table.set_process(true)
	s.stage = 5
	s.score = 870
	s.used = 9
	s.lines = 3
	s.jokers = [0, 1, 2, 9]
	for y in range(12, 18):
		for x in 10:
			if x != 6 and (y >= 15 or y >= 12 + int(x / 3.0) and x != 2):
				s.grid[y][x] = (
					[0, 0, 3, 3, 1, 1, -1, 4, 4, 4][x]
					if y >= 16
					else [2, 2, 5, 5, 3, 2, -1, 6, 1, 1][x]
				)
	var matching = s.deck.find(2)
	s.deck[matching] = s.deck[s.hand[0]]
	s.deck[s.hand[0]] = 2
	table.act("card", 0)
	s.pos = Vector2i(4, 4)
	await snap("play")
	s.coins = 10
	s.score = table.game.target() - 10
	table.act("drop")
	await create_timer(table.tally_end() + 1.25).timeout
	await snap("clear")
	var click = InputEventMouseButton.new()
	click.position = Vector2(640, 530)
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	table._input(click)
	await create_timer(.65).timeout
	assert(table.screen == "shop")
	s.offers = [6, 8, 11]
	s.jokers = [0, 1]
	s.gild = 2
	table.change("shop")
	await snap("shop")
	table.set_process(false)
	table.pointer = table.owned_joker_rect(1).get_center()
	table.queue_redraw()
	await snap("hover")
	s.jokers = [0, 1, 2, 6]
	s.coins = 125
	table.pointer = table.owned_joker_rect(3).get_center()
	table.queue_redraw()
	await snap("full")
	table.set_process(true)
	table.change("deck")
	await snap("deck")
	table.change("help")
	await snap("help")
	table.change("workshop")
	await snap("workshop")
	s.stage = 9
	table.game.begin_round()
	s.score = table.game.target() - 1
	s.total = 14330
	table.change("play")
	table.act("card", 0)
	table.act("drop")
	await create_timer(table.tally_end() + 1.25).timeout
	await snap("victory")
	table.close_game()
