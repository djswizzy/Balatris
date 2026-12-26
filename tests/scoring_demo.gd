extends SceneTree


# Reproducible example for visual checks and recording at a fixed frame rate.
func _initialize():
	call_deferred("demo")


func demo():
	var table = load("res://table.tscn").instantiate()
	table.game.path = "res://build/score-demo.cfg"
	root.add_child(table)
	table.game.profile = {"stars": 0, "ranks": [0, 0, 0, 0], "best": 0}
	seed(72)
	table.act("new")
	var s = table.game.s
	s.stage = 8
	s.score = 125
	s.lines = 1
	s.used = 8
	s.jokers = [0, 1, 2, 6]
	s.deck[s.hand[2]] = 0
	s.gold = [s.hand[2]]
	for y in range(11, 18):
		for x in 10:
			if x != 6 and y >= [13, 14, 14, 15, 16, 16, 18, 16, 13, 12][x]:
				s.grid[y][x] = (
					[4, 4, 4, 1, 1, 3, 7, 2, 2, 2][x]
					if y >= 16
					else [0, 5, 5, 5, 1, 1, 7, 3, 3, 0][x]
				)
	await create_timer(.7).timeout
	table.act("card", 2)
	await create_timer(.25).timeout
	table.act("rotate")
	for i in 3:
		await create_timer(.15).timeout
		table.act("right")
	await create_timer(.45).timeout
	table.act("drop")
	assert(table.game.last_play.points == 2670)
	await create_timer(4.1).timeout
	table.close_game()
