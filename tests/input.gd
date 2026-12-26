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
	key(KEY_M)
	assert(table.game.profile.muted)
	table.act("pause")
	table.act("menu")
	key(KEY_ENTER)
	assert(table.game.s.used == 1 and table.screen == "play")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(table.game.path))
	print("Input and pause checks passed")
	quit()
