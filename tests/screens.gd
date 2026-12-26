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
	await snap("start")
	var s = table.game.s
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
	s.phase = "shop"
	s.offers = [6, 8, 11]
	s.jokers = [0, 1]
	s.gild = 2
	s.coins = 7
	table.change("shop")
	await snap("shop")
	table.change("deck")
	await snap("deck")
	table.change("help")
	await snap("help")
	table.change("workshop")
	await snap("workshop")
	table.close_game()
