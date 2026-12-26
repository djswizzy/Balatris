extends SceneTree
var table


func key(code):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	table._input(e)


func _initialize():
	call_deferred("exercise")


func exercise():
	table = load("res://table.tscn").instantiate()
	table.game.path = "user://balatris-input-test.cfg"
	root.add_child(table)
	table.game.s = {}
	key(KEY_ENTER)
	assert(table.screen == "play")
	key(KEY_R)
	key(KEY_3)
	assert(table.game.s.discards == 1)
	key(KEY_2)
	key(KEY_W)
	key(KEY_A)
	assert(table.game.s.turns == 1)
	key(KEY_ESCAPE)
	assert(table.screen == "pause")
	key(KEY_ESCAPE)
	key(KEY_SPACE)
	assert(table.game.s.used == 1)
	assert(table.animated_points() == 10)
	table._process(table.BASE_TIME + .01)
	assert(table.current_trigger().joker == 0)
	table._process(.16)
	assert(table.animated_points() == 20)
	key(KEY_3)
	assert(table.game.s.active >= 0)
	key(KEY_SPACE)
	assert(table.game.s.used == 2 and table.shown_steps == 0)
	key(KEY_M)
	assert(table.game.profile.muted)
	table.act("pause")
	table.act("menu")
	key(KEY_ENTER)
	assert(table.game.s.used == 2 and table.screen == "play")
	# Win on a placement with no row clear. The market must wait for confirmation.
	var s = table.game.s
	s.score = table.game.target() - 1
	key(KEY_1)
	key(KEY_SPACE)
	assert(table.screen == "clear" and table.cleared.sparks == 1)
	key(KEY_ENTER)
	key(KEY_2)
	assert(table.fade_out == 0 and s.active == -1)
	table._process(5.)
	assert(table.screen == "clear" and s.phase == "shop")
	var coins = s.coins
	key(KEY_ENTER)
	key(KEY_ENTER)
	table._process(.25)
	assert(table.screen == "shop" and s.stage == 1 and s.coins == coins)
	table._process(.25)
	table.act("buy", 0)
	assert(s.coins < coins and s.jokers.size() == 2)
	assert(table.owned_joker_rect(1).has_point(Vector2(285, 680)))
	assert(not table.owned_joker_rect(1).has_point(Vector2(365, 680)))
	table.act("sell", 1)
	assert(s.jokers.size() == 1)
	s.stage = 8
	key(KEY_ENTER)
	s.score = table.game.target() - 1
	key(KEY_1)
	key(KEY_SPACE)
	assert(table.screen == "clear" and table.cleared.sparks == 2)
	table._process(table.tally_end() + 1.)
	key(KEY_ENTER)
	table._process(.25)
	assert(table.screen == "result" and table.game.final.win)
	table.act("new")
	table.game.s.used = table.game.s.limit - 1
	key(KEY_1)
	key(KEY_SPACE)
	assert(table.screen == "last_drop")
	table._process(3.)
	assert(table.screen == "result" and not table.game.final.win)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(table.game.path))
	print("Input, pause, shop and victory checks passed")
	quit()
