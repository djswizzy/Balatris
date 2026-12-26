extends "res://scripts/art.gd"

const ORIGIN = Vector2(490, 45)
const CELL = 30
var game = Game.new()
var screen = "menu"
var back_screen = "menu"
var gravity = 0.
var repeat = 0.
var direction = 0
const STEP_TIME = .36
const BASE_TIME = .23
var score_time = INF
var shown_steps = 0
var score_voices: Array[AudioStreamPlayer] = []
var pick_discard = false
var particles = []
var inspected = 0
# Keep the finished board visible while the run has already banked its rewards.
var cleared = {}
var clear_time = 0.0
const REVEAL_START = 0.55
const REVEAL_END = 0.98
const FADE_DURATION = 0.2
var fade_out = 0.0
var fade_in = 0.0
var music = AudioStreamPlayer.new()
var effects = AudioStreamPlayer.new()
var cues = {
	"pick": preload("res://audio/pick.wav"),
	"drop": preload("res://audio/drop.wav"),
	"reward": preload("res://audio/reward.wav"),
	"add": preload("res://audio/add.wav"),
	"multiply": preload("res://audio/multiply.wav"),
	"coin": preload("res://audio/coin.wav")
}


func cue(which):
	if game.profile.get("muted", false) or DisplayServer.get_name() == "headless":
		return
	effects.stream = cues[which]
	effects.volume_db = -10 if which == "reward" else -14
	effects.play()


func _ready():
	prepare()
	game.load_save()
	add_child(music)
	add_child(effects)
	for i in 5:
		var voice = AudioStreamPlayer.new()
		score_voices.append(voice)
		add_child(voice)
	music.stream = preload("res://audio/afterglow.ogg")
	music.volume_db = -6
	if DisplayServer.get_name() != "headless":
		music.play()
	music.stream_paused = game.profile.get("muted", false)
	get_tree().auto_accept_quit = false
	get_window().min_size = Vector2i(800, 500)


func change(dest):
	if dest == "pause":
		game.save()
	screen = dest
	cleared = {}
	clear_time = 0.0
	fade_out = 0.0
	fade_in = 0.0
	pick_discard = false
	inspected = 0
	repeat = 0.
	gravity = 0.
	hits.clear()
	particles.clear()
	score_time = INF
	for voice in score_voices:
		voice.stop()
	queue_redraw()


func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		close_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == "play":
		change("pause")


func close_game():
	set_process_input(false)
	set_process(false)
	game.save()
	music.stop()
	for voice in score_voices:
		voice.stop()
	effects.stop()
	# Allow the audio server to release queued streams before the tree exits.
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()


func _process(dt):
	clock += dt
	if screen == "clear":
		clear_time += dt
		if fade_out > 0:
			fade_out += dt
			if fade_out >= FADE_DURATION:
				change("result" if game.s.is_empty() else "shop")
				fade_in = FADE_DURATION
	else:
		fade_in = maxf(0.0, fade_in - dt)
	if score_time != INF:
		advance_score(dt)
		if screen == "last_drop" and score_time >= tally_end() + .9:
			change("result")
	pointer = get_local_mouse_position()
	for p in particles:
		p.pos += p.vel * dt
		p.vel.y += 820 * dt
		p.life -= dt
	while not particles.is_empty() and particles[0].life <= 0:
		particles.pop_front()
	if screen == "play" and game.s.active >= 0:
		var dir = (
			int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))
			- int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
		)
		repeat -= dt
		if dir != direction:
			direction = dir
			repeat = .18
		elif direction and repeat <= 0:
			game.move(Vector2i(direction, 0))
			repeat = .072
		gravity += minf(.1, dt)
		var speed = (
			.055
			if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
			else game.interval()
		)
		if gravity >= speed:
			gravity = 0.
			if not game.move(Vector2i.DOWN):
				place()
	queue_redraw()


func place():
	var s = game.s
	var at = s.pos
	var previous_stars = game.profile.stars
	game.lock()
	cue("drop")
	if s.phase == "shop" or game.s.is_empty():
		change("clear" if s.phase == "shop" or game.final.win else "last_drop")
		cleared = {"board": s, "sparks": game.profile.stars - previous_stars}
		# Finish all triggers and leave a beat for the total before the summary.
		clear_time = -tally_end()
	score_time = 0.
	shown_steps = 0
	for i in 48 if game.last_rows.size() else 9:
		var pos = (
			Vector2(randf_range(490, 790), ORIGIN.y + game.last_rows[0] * CELL)
			if game.last_rows.size()
			else ORIGIN + Vector2(at) * CELL + Vector2(32, 20)
		)
		particles.append(
			{
				"pos": pos,
				"vel": Vector2(randf_range(-135, 135), randf_range(-270, -35)),
				"life": .68,
				"color": [TEAL, GOLD, CREAM, RED].pick_random()
			}
		)


func tally_end():
	return BASE_TIME + STEP_TIME * game.last_play.steps.size()


func score_cue(which, slot, pitch):
	if game.profile.get("muted", false) or DisplayServer.get_name() == "headless":
		return
	var voice = score_voices[slot]
	voice.stream = cues[which]
	voice.pitch_scale = pitch
	voice.volume_db = -11 if which == "reward" else -13
	voice.play()


func advance_score(dt):
	var receipt = game.last_play
	var prev = score_time
	score_time += dt
	while shown_steps < receipt.steps.size() and score_time >= BASE_TIME + STEP_TIME * shown_steps:
		var step = receipt.steps[shown_steps]
		var sound = "coin" if step.coins else ("multiply" if step.factor > 1 else "add")
		score_cue(sound, shown_steps, 1. + .12 * shown_steps)
		shown_steps += 1
	if prev < tally_end() and score_time >= tally_end():
		if receipt.rows or screen == "clear":
			score_cue("reward", 4, 1. + .04 * receipt.rows)
		elif shown_steps >= 2:
			score_cue("add", 4, .8)
	if score_time > tally_end() + 1.1:
		score_time = INF


func act(action, arg = -1):
	if action not in ["drop", "mute", "inspect"]:
		cue("reward" if action in ["buy", "perk", "gild"] else "pick")
	match action:
		"continue":
			fade_out = 0.001
			hits.clear()
		"mute":
			game.profile.muted = not game.profile.get("muted", false)
			music.stream_paused = game.profile.muted
			effects.stop()
			for voice in score_voices:
				voice.stop()
			game.save()
		"new":
			game.start()
			change("play")
		"resume":
			change(game.s.phase)
		"pause":
			change("pause")
		"help":
			back_screen = screen
			change("help")
		"back":
			change(back_screen)
		"menu":
			change("menu")
		"workshop":
			change("workshop")
		"end":
			change("confirm")
		"confirm":
			game.finish(false)
			change("result")
		"perk":
			game.upgrade(arg)
		"discard":
			if game.s.discards > 0 and game.s.active < 0:
				pick_discard = not pick_discard
		"card", "redraw":
			if game.s.active >= 0:
				return
			if pick_discard or action == "redraw":
				game.discard(arg)
				pick_discard = false
			else:
				game.choose(arg)
				gravity = 0.
				if game.s.is_empty():
					change("result")
		"drop":
			if game.s.active >= 0:
				game.s.pos = game.landing()
				place()
		"rotate":
			if game.s.active >= 0:
				game.rotate_piece(1)
		"left", "right":
			if game.s.active >= 0:
				game.move(Vector2i.LEFT if action == "left" else Vector2i.RIGHT)
		"inspect":
			inspected = arg
		"deck":
			change("deck")
		"add", "cut":
			game.edit_deck(arg, action == "add")
			change("shop")
		"next", "buy", "sell", "reroll", "gild":
			game.shop(action, arg)
			if action == "next":
				change("play")
	queue_redraw()


func _input(e):
	if fade_in > 0 or fade_out > 0:
		return
	if e is InputEventMouseButton and e.pressed:
		for i in range(hits.size() - 1, -1, -1):
			var hit = hits[i]
			if hit[0].has_point(e.position):
				if e.button_index == MOUSE_BUTTON_LEFT:
					act(hit[1], hit[2])
				elif e.button_index == MOUSE_BUTTON_RIGHT and hit[1] == "card":
					act("redraw", hit[2])
				return
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	var k = e.keycode
	if k == KEY_M:
		act("mute")
		return
	if screen == "last_drop":
		return
	if screen == "clear":
		if k in [KEY_ENTER, KEY_KP_ENTER] and clear_time >= REVEAL_END:
			act("continue")
		return
	if k == KEY_ESCAPE:
		match screen:
			"play":
				if pick_discard:
					pick_discard = false
				else:
					act("pause")
			"shop":
				act("pause")
			"deck":
				act("resume")
			"pause":
				act("resume")
			"help":
				act("back")
			"confirm":
				act("pause")
			_:
				act("menu")
		return
	if screen == "menu" and k == KEY_ENTER:
		act("new" if game.s.is_empty() else "resume")
	elif screen == "shop" and k == KEY_ENTER:
		act("next")
	elif screen == "play":
		if k >= KEY_1 and k <= KEY_5:
			act("card", k - KEY_1)
		match k:
			KEY_R:
				act("discard")
			KEY_SPACE:
				act("drop")
			KEY_UP, KEY_X, KEY_W:
				act("rotate")
			KEY_Z, KEY_Q:
				if game.s.active >= 0:
					game.rotate_piece(-1)
			KEY_LEFT, KEY_A:
				act("left")
			KEY_RIGHT, KEY_D:
				act("right")


func _draw():
	hits.clear()
	sky()
	match screen:
		"menu":
			menu()
		"play":
			play(game.s)
		"clear":
			round_clear()
		"last_drop":
			play(cleared.board)
			hits.clear()
		"shop":
			shop()
		"deck":
			deck()
		"help":
			help_page()
		"workshop":
			workshop()
		"pause", "confirm", "result":
			dialog()
	if screen in ["pause", "menu", "play"]:
		var muted = game.profile.get("muted", false)
		var hover = area(1216, 12, 52, 44, "mute")
		var tint = GOLD if hover else DIM
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(1230, 30),
					Vector2(1236, 30),
					Vector2(1243, 23),
					Vector2(1243, 45),
					Vector2(1236, 38),
					Vector2(1230, 38)
				]
			),
			tint
		)
		if muted:
			draw_line(Vector2(1248, 30), Vector2(1256, 38), RED, 3)
			draw_line(Vector2(1256, 30), Vector2(1248, 38), RED, 3)
		else:
			for r in [9, 14]:
				draw_arc(Vector2(1241, 34), r, -.8, .8, 8, tint, 2)
	if fade_in > 0 or fade_out > 0:
		hits.clear()
		box(0, 0, 1280, 800, Color(INK, smoothstep(0., FADE_DURATION, maxf(fade_in, fade_out))))
	var hovering = false
	for hit in hits:
		if hit[0].has_point(pointer):
			hovering = true
			break
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hovering else Input.CURSOR_ARROW)
	if game.warning:
		small(game.warning, 640, 15, 18, RED)


func menu():
	var fresh = game.s.is_empty()
	var bob = sin(clock * 1.5) * 4
	# A pair of inclined orbits around the spread.
	for side in [-1, 1]:
		draw_set_transform(Vector2(640, 310), side * .25, Vector2(1, .29))
		draw_arc(Vector2.ZERO, 473, 0, TAU, 180, Color(GOLD, .48), 2.5)
		draw_set_transform(Vector2.ZERO)
		for i in 3:
			star(
				640 + side * (398 + i * 39),
				314 + side * (i - 1) * 62,
				6 + i * 3,
				TEAL if i % 2 else GOLD
			)
	for i in [-2, 2, -1, 1]:
		card(
			Vector2(640 + i * 139, 331 + abs(i) * 31 + bob * sin(i + clock)),
			[0, 2, 1, 6][i + 2 if i < 0 else i + 1],
			i * .2,
			1.5
		)
	joker(Vector2(640, 334 + bob), 0, 1.67, sin(clock) * .032)
	logo(640, 30 + bob, 824)
	star(291, 65 + bob, 12, CREAM)
	star(983, 166 + bob, 9, CREAM)
	title("DEAL    /    DROP    /    DEFY THE STARS", 640, 510, 32, GOLD)
	button(
		"New run" if fresh else "Continue  /  Round %d" % game.s.stage,
		438,
		546,
		404,
		66,
		"new" if fresh else "resume",
		RED,
		-1,
		true,
		45
	)
	button("Workshop", 438, 637, 194, 53, "workshop", TEAL)
	button("How to play", 648, 637, 194, 53, "help", CREAM)
	star(529, 747, 8, GOLD)
	small("%d sparks" % game.profile.stars, 549, 747, 19, GOLD, 1)
	box(648, 735, 2, 24, RIM)
	small("Best  %d" % game.profile.best, 669, 747, 19, CREAM, 1)


func play(s):
	var target = Game.TARGETS[s.stage - 1]
	logo(251, 43, 332)
	panel(84, 149, 334, 234)
	title("ROUND   %02d / 09" % s.stage, 110, 184, 34, GOLD, 1)
	if s.stage % 3 == 0:
		title("BOSS", 389, 184, 26, RED, -1)
	box(106, 211, 290, 2, RIM)
	small("Round score", 110, 242, 21, DIM, 1)
	var display_score = s.score
	var pulse = 0.
	if score_time != INF:
		display_score += animated_points() - game.last_play.points
		pulse = 1. - smoothstep(0., .32, absf(score_time - tally_end()))
	title(display_score, 110, 286, 65 + roundi(6 * pulse), CREAM.lerp(GOLD, pulse), 1)
	title("/  %d" % target, 390, 290, 36, TEAL, -1)
	slab(110, 337, 282, 19, INK, 4)
	var fill = roundi(276. * minf(1., float(display_score) / target))
	if fill > 5:
		slab(113, 340, fill, 13, TEAL, 2)
	var visible_coins = s.coins
	if score_time != INF:
		if game.last_play.coins and shown_steps < game.last_play.steps.size():
			visible_coins -= game.last_play.coins
		if screen == "clear" and score_time < tally_end():
			visible_coins -= game.last_bonus
	panel(84, 408, 334, 159)
	for i in 3:
		small(["Plays left", "Rows cleared", "Coins"][i], 110, 441 + 45 * i, 20, CREAM, 1)
		title(
			[s.limit - s.used, s.lines, visible_coins][i],
			390,
			441 + 45 * i,
			36,
			[RED, TEAL, GOLD][i],
			-1
		)
	button("Pause", 84, 613, 161, 46, "pause", CREAM)
	button("Rules", 84, 683, 161, 46, "help", TEAL)
	board(s)
	panel(862, 48, 334, 244)
	title("JOKERS", 885, 81, 34, GOLD, 1)
	title("%d / 4" % s.jokers.size(), 1174, 81, 27, DIM, -1)
	var trigger = current_trigger()
	var focus = inspected
	for i in 4:
		var x = 911 + i * 79
		if i < s.jokers.size():
			var hover = area(x - 36, 106, 72, 101, "inspect", i)
			if hover:
				focus = i
			if trigger and trigger.joker == s.jokers[i]:
				joker_hit(x, trigger)
				if screen != "play" or not Rect2(862, 100, 334, 110).has_point(pointer):
					focus = i
			else:
				joker(Vector2(x, 156 - (5 if hover else 0)), s.jokers[i], .57)
		else:
			slab(x - 33, 109, 67, 94, INK)
			star(x, 156, 7, RIM)
	if s.jokers.size():
		var j = Game.JOKERS[s.jokers[focus]]
		title(j[0], 1029, 232, 26, TEAL)
		description(j[1], 1029, 262, 310)
	else:
		small("Shop after each round", 1029, 246)
	if game.last_play and (s.active < 0 or score_time < tally_end()):
		score_panel()
	else:
		controls_panel()
	if s.active < 0:
		button(
			"Cancel" if pick_discard else "Redraw  %d" % s.discards,
			1035,
			613,
			161,
			46,
			"discard",
			RED,
			-1,
			s.discards > 0,
			28
		)
		small("R or right-click", 1115, 699, 16, CREAM)
	else:
		button("Rotate", 1035, 610, 161, 40, "rotate", GOLD, -1, true, 25)
		button("<", 1035, 665, 74, 40, "left", CREAM)
		button(">", 1122, 665, 74, 40, "right", CREAM)
		button("Drop", 1035, 720, 161, 40, "drop", RED, -1, true, 25)
	hand(s)


func controls_panel():
	panel(862, 317, 334, 250)
	title("CONTROLS", 885, 351, 32, GOLD, 1)
	for i in 5:
		var y = 393 + i * 35
		small(["Play card", "Move", "Rotate", "Soft drop", "Hard drop"][i], 885, y, 18, CREAM, 1)
		title(["1 - 5", "A   D", "Q   W", "S", "Space"][i], 1171, y, 25, TEAL, -1)


func board(s):
	var banner = Game.BOSSES.get(
		s.stage, "Pick a card to drop" if s.active < 0 else "Piece in play"
	)
	if screen == "clear":
		banner = "Target reached!" if score_time >= tally_end() else "Scoring..."
	elif screen == "last_drop":
		banner = "Final play"
	elif pick_discard:
		banner = "Choose a card to redraw"
	title(banner, 640, 17, 22, GOLD if s.stage % 3 else RED)
	panel(476, 31, 328, 568, GOLD, Color("342944"))
	box(487, 42, 306, 546, INK)
	for y in Game.H:
		for x in Game.W:
			var p = ORIGIN + Vector2(x, y) * CELL
			box(p.x, p.y, CELL - 1, CELL - 1, Color("1d2138") if (x + y) % 2 else Color("1b2035"))
			var kind = s.grid[y][x]
			if kind >= 0:
				tile(p.x, p.y, CELL, kind)
	for x in [482, 798]:
		for y in [37, 593]:
			star(x, y, 6, GOLD)
	if s.active >= 0:
		var land = game.landing()
		for b in game.cells():
			var p = ORIGIN + Vector2(land + b) * CELL
			tile(p.x, p.y, CELL, s.deck[s.active], true)
		for b in game.cells():
			var p = ORIGIN + Vector2(s.pos + b) * CELL
			tile(p.x, p.y, CELL, s.deck[s.active])
	elif score_time != INF:
		floating_total()
	elif s.used == 0:
		star(640, 248, 11, GOLD)
		title("Choose a card", 640, 292, 36, CREAM)
		small("Click or press 1 - 5", 640, 328, 17, TEAL)
	if score_time < BASE_TIME:
		var glow = 1. - score_time / BASE_TIME
		for row in game.last_rows:
			var h = CELL * glow
			box(
				ORIGIN.x,
				ORIGIN.y + row * CELL + (CELL - h) * .5,
				CELL * Game.W,
				h,
				Color(CREAM, glow * .88)
			)
	for p in particles:
		star(p.pos.x, p.pos.y, 4, p.color)


func hand(s):
	for i in s.hand.size():
		var id = s.hand[i]
		var offset = i - (s.hand.size() - 1) * .5
		var x = 640 + offset * 129
		var y = 689 + abs(offset) * 5
		var hover = false
		if s.active < 0 and screen == "play":
			hover = area(x - 58, y - 92, 116, 183, "card", i)
		if hover:
			y -= 15
		if hover and id in s.gold:
			# Keep the landing area unobstructed while the player plans their next move.
			panel(980, 673, 278, 90, GOLD, INK)
			title("Gilded card", 1119, 700, 28, GOLD)
			small("+25 before multipliers", 1119, 733, 18, CREAM)
		card(Vector2(x, y), s.deck[id], offset * .047, 1., id in s.gold, hover)
		if s.active < 0:
			slab(x - 13, y + 60, 26, 27, RED if pick_discard else INK, 4)
			title(i + 1, x, y + 73, 23, CREAM)


func round_clear():
	var s = cleared.board
	play(s)
	hits.clear()
	if clear_time < REVEAL_START:
		return
	var reveal = smoothstep(REVEAL_START, REVEAL_END, clear_time)
	box(0, 0, 1280, 800, Color(INK, reveal * .74))
	# Keep the winning score readable alongside the payout.
	score_panel()
	var won = game.s.is_empty()
	var y = 174 + roundi((1. - reveal) * 680)
	panel(430, y, 420, 452, GOLD)
	star(461, y + 59, 10, GOLD)
	star(819, y + 59, 10, GOLD)
	title("RUN COMPLETE" if won else "ROUND %d CLEAR" % s.stage, 640, y + 59, 54, GOLD)
	title("%d / %d points" % [s.score, Game.TARGETS[s.stage - 1]], 640, y + 117, 37, CREAM)
	var left = s.limit - s.used
	var rows = "1 row cleared" if s.lines == 1 else "%d rows cleared" % s.lines
	var plays = "1 play left" if left == 1 else "%d plays left" % left
	small(rows + "    /    " + plays, 640, y + 161, 19)
	box(443, y + 194, 394, 2, RIM)
	if won:
		small("Run score", 450, y + 234, 21, CREAM, 1)
		title(s.total, 830, y + 234, 38, TEAL, -1)
	else:
		small("Round payout", 450, y + 234, 21, CREAM, 1)
		title("+$%d" % game.last_bonus, 830, y + 234, 38, GOLD, -1)
	small("Sparks banked", 450, y + 282, 21, CREAM, 1)
	title("+%d" % cleared.sparks, 830, y + 282, 38, TEAL, -1)
	button("Run summary" if won else "Visit Night Market", 461, y + 332, 358, 56, "continue")
	small("Press Enter to continue", 640, y + 419, 16)
	if clear_time < REVEAL_END:
		hits.clear()


func shop():
	var s = game.s
	title("NIGHT MARKET", 640, 60, 72, CREAM)
	small("Round %d cleared    /    %d points" % [s.stage, s.score], 640, 116, 21, GOLD)
	button("Pause", 65, 52, 143, 44, "pause", CREAM, -1, true, 27)
	button("Deck", 226, 52, 143, 44, "deck", TEAL, -1, true, 27)
	panel(956, 22, 268, 73, GOLD, INK)
	coin(995, 58)
	title("Balance", 1027, 57, 28, CREAM, 1)
	title("$%d" % s.coins, 1204, 56, 55, GOLD, -1)
	button("Reroll   $2", 958, 110, 264, 35, "reroll", GOLD, -1, s.coins >= 2, 26)
	for i in 3:
		var j = s.offers[i]
		var x = 190 + i * 300
		panel(x - 137, 163, 274, 351)
		if j < 0:
			title("SOLD", x, 333, 46, TEAL)
			continue
		joker(Vector2(x, 266 + sin(clock * 2 + i) * 3), j)
		var cost = Game.JOKERS[j][2]
		var desc = Game.JOKERS[j][1]
		description(desc, x, 394, 248)
		button(
			"Full" if s.jokers.size() >= 4 else "Buy   $%d" % cost,
			x - 104,
			442,
			208,
			46,
			"buy",
			TEAL,
			i,
			s.coins >= cost and s.jokers.size() < 4
		)
	panel(953, 163, 274, 351, GOLD)
	if s.gild >= 0:
		card(Vector2(1090, 268), s.deck[s.gild], .06, 1.1, true)
		small("+25 each time you play", 1090, 382, 16, CREAM)
		small("this card this run", 1090, 405, 16, CREAM)
		button("Gild   $2", 986, 442, 208, 46, "gild", GOLD, -1, s.coins >= 2)
	else:
		title("GILDED", 1090, 333, 46, GOLD)
	var hovered = -1
	for i in s.jokers.size():
		var j = s.jokers[i]
		var x = 65 + 175 * i
		var over = owned_joker_rect(i).has_point(pointer)
		if over:
			hovered = i
			slab(x - 6, 612, 102, 141, TEAL, 6)
		joker(Vector2(x + 45, 683 - (5 if over else 0)), j, .76)
		button(
			"Sell $%d" % int(Game.JOKERS[j][2] / 2.),
			x + 99,
			655,
			70,
			37,
			"sell",
			CREAM,
			i,
			true,
			21
		)
	if hovered >= 0:
		var info = Game.JOKERS[s.jokers[hovered]]
		info_box(110 + 175 * hovered, 610, info[0], info[1])
	else:
		title("Your jokers   %d / 4" % s.jokers.size(), 64, 572, 33, GOLD, 1)
		if not s.jokers.is_empty():
			small("Hover a joker to see its ability", 304, 573, 17, DIM, 1)
	var next = s.stage + 1
	title("Target   %d" % Game.TARGETS[next - 1], 1017, 588, 42, TEAL)
	small(Game.BOSSES.get(next, "Standard round"), 1017, 633, 17, CREAM)
	button("Round %d   >" % next, 859, 676, 315, 58, "next", RED)


func owned_joker_rect(i):
	return Rect2(59 + 175 * i, 611, 102, 145)


func deck():
	var s = game.s
	var can_edit = not s.get("edited", false) and s.coins >= 2
	title("YOUR DECK", 640, 100, 75, GOLD)
	small(
		"%d cards    /    %d gilded    /    %d coins" % [s.deck.size(), s.gold.size(), s.coins],
		640,
		163,
		22,
		CREAM
	)
	for i in 7:
		var x = 154 + i * 162
		card(Vector2(x, 326), i, 0., 1.13)
		title("x %d" % s.deck.count(i), x, 464, 42, CREAM)
		var gilded = 0
		for id in s.gold:
			if s.deck[id] == i:
				gilded += 1
		small("%d gilded" % gilded, x, 504, 16, GOLD)
		button("Add", x - 65, 549, 130, 43, "add", TEAL, i, can_edit, 26)
		button("Cut", x - 65, 613, 130, 43, "cut", RED, i, can_edit and game.plain_card(i) >= 0, 26)
	var hint = "Add or cut one plain card for $2 per market."
	if s.get("edited", false):
		hint = "Deck updated. Edit again at the next market."
	elif s.coins < 2:
		hint = "You need $2 to add or cut a card."
	small(hint, 640, 211, 19, TEAL)
	button("Back to market", 508, 704, 264, 50, "resume", CREAM)


func help_page():
	panel(185, 55, 910, 680, GOLD)
	title("HOW TO PLAY", 640, 112, 62, GOLD)
	var lines = [
		["Deal", "Click a card or press 1-5. Right-click to redraw one."],
		["Drop", "Move with A/D or arrows. Q/W rotate. S speeds up."],
		["Lock", "Space drops instantly. Fill a row to clear it."],
		["Score", "10 per piece. Clear 1/2/3/4 rows for 100/280/520/880."],
		["Chain", "Consecutive clears add 50 per step. Jokers stack."],
		["Advance", "Beat the target before you run out of plays or space."],
		["Market", "Buy jokers, gild cards or edit your deck for the run."],
		["Sparks", "Clear rounds to earn sparks for permanent upgrades."],
		["Win", "Survive nine rounds. Every third round has a twist."]
	]
	for i in lines.size():
		var y = 194 + i * 50
		title(lines[i][0], 225, y, 29, TEAL, 1)
		small(lines[i][1], 380, y, 19, CREAM, 1)
	button("Back", 515, 646, 250, 52, "back")


func workshop():
	var p = game.profile
	title("WORKSHOP", 640, 83, 78, CREAM)
	small("%d sparks   /   Permanent upgrades" % p.stars, 640, 149, 23, GOLD)
	for i in 4:
		var perk = Game.PERKS[i]
		var level = p.ranks[i]
		var cost = (level + 1) * 2
		var y = 204 + 109 * i
		panel(196, y, 888, 88)
		title(perk[0], 224, y + 27, 33, CREAM, 1)
		small(perk[1], 224, y + 60, 17, DIM, 1)
		for j in perk[2]:
			star(710 + j * 27, y + 44, 9, GOLD if level > j else RIM)
		button(
			"Max" if level >= perk[2] else "%d sparks" % cost,
			868,
			y + 19,
			185,
			45,
			"perk",
			GOLD,
			i,
			game.s.is_empty() and level < perk[2] and p.stars >= cost
		)
	if not game.s.is_empty():
		small("Finish your current run to spend sparks.", 640, 659, 18, GOLD)
	button("Back", 515, 696, 250, 52, "menu")


func dialog():
	panel(360, 111, 560, 578, GOLD)
	if screen == "pause":
		title("PAUSED", 640, 187, 64, CREAM)
		small("Your run saves automatically", 640, 248)
		button("Resume", 455, 302, 370, 57, "resume")
		button("How to play", 455, 390, 370, 53, "help", CREAM)
		button("Save & return", 455, 473, 370, 53, "menu", CREAM)
		button("End run", 455, 556, 370, 53, "end", RED)
	elif screen == "confirm":
		title("END THIS RUN?", 640, 234, 51, RED)
		small("You keep all earned sparks.", 640, 325, 21, CREAM)
		button("Keep playing", 455, 407, 370, 57, "resume")
		button("End run", 455, 502, 370, 57, "confirm", RED)
	else:
		var result = game.final
		title("YOU WIN!" if result.win else "RUN OVER", 640, 195, 72, GOLD)
		small("Round %d of 9" % result.stage, 640, 270, 24)
		title("%d points" % result.score, 640, 335, 52, CREAM)
		small("+%d sparks earned" % result.earned, 640, 399, 22, GOLD)
		button("New run", 455, 462, 370, 56, "new", RED)
		button("Main menu", 455, 550, 370, 53, "menu", CREAM)


func current_trigger():
	if score_time == INF or shown_steps == 0 or score_time >= tally_end():
		return {}
	return game.last_play.steps[shown_steps - 1]


func animated_points():
	var receipt = game.last_play
	if shown_steps == 0:
		return receipt.base
	var step = receipt.steps[shown_steps - 1]
	var age = score_time - BASE_TIME - (shown_steps - 1) * STEP_TIME
	return step.subtotal - roundi(step.gain * (1. - smoothstep(0., .13, age)))


func step_color(step):
	if step.coins:
		return GOLD
	return RED if step.factor > 1 else TEAL


func step_label(step):
	if step.coins:
		return "+$%d" % step.coins
	if step.factor > 1:
		return "x1.5" if step.factor == 1.5 else "x%d" % step.factor
	return "+%d" % step.gain


func joker_hit(x, step):
	var progress = (score_time - BASE_TIME) / STEP_TIME - (shown_steps - 1)
	var lift = sin(progress * PI)
	var tint = step_color(step)
	slab(x - 39, 101 - lift * 12, 78, 111, tint, 6)
	joker(Vector2(x, 156 - lift * 12), step.joker, .57 + .045 * lift, -.07 * sin(progress * TAU))
	for side in [-1, 1]:
		star(x + side * 32, 116 - progress * 32, 3 + 4 * lift, tint)
	slab(x - 33, 183, 66, 30, INK, 4)
	title(step_label(step), x, 197, 30, tint)


func floating_total():
	var receipt = game.last_play
	var age = score_time - tally_end()
	var opacity = 1. - smoothstep(.32, 1., age)
	var center = 222 - maxf(0., age) * 30
	var bounce = sin(clampf(age / .26, 0., 1.) * PI)
	var trigger = current_trigger()
	var value = "+%d" % receipt.base
	var name = "BASE"
	var tint = CREAM
	if receipt.rows:
		name = "1 ROW" if receipt.rows == 1 else "%d ROWS" % receipt.rows
	if trigger:
		name = Game.JOKERS[trigger.joker][0]
		if trigger.factor > 1:
			name += "  " + step_label(trigger)
		value = "+$%d" % trigger.coins if trigger.coins else "+%d" % trigger.gain
		bounce = (
			.65 * sin(PI * (score_time - BASE_TIME - (shown_steps - 1) * STEP_TIME) / STEP_TIME)
		)
		tint = step_color(trigger)
	elif age >= 0:
		name = "PLAY TOTAL"
		value = "+%d" % receipt.points
		tint = GOLD
	slab(523, center - 48, 234, 98, Color(INK, opacity * .93))
	if bounce > 0:
		for side in [-1, 1]:
			star(
				640 + side * (83 + bounce * 17),
				center + 9,
				roundi(9 * bounce),
				Color(tint, opacity)
			)
			star(
				640 + side * (79 + bounce * 9),
				center - 14,
				roundi(5 * bounce),
				Color(CREAM, opacity)
			)
	title(name, 640, center - 26, 28, Color(tint, opacity))
	title(value, 640, center + 13, 60 + roundi(10 * bounce), Color(tint, opacity))


func score_panel():
	var receipt = game.last_play
	var count = receipt.steps.size() if score_time == INF else shown_steps
	var active = current_trigger()
	var total = receipt.points if score_time == INF else animated_points()
	panel(862, 317, 334, 250, GOLD if score_time < tally_end() else RIM)
	title("SCORING" if score_time < tally_end() else "LAST PLAY", 883, 347, 31, GOLD, 1)
	title("+%d" % total, 1177, 347, 37, CREAM, -1)
	box(881, 371, 296, 2, RIM)
	var source = "%s piece +%d" % [Game.KINDS[receipt.kind], Game.Score.PIECE_POINTS]
	if receipt.rows:
		source += (
			"    %d row%s +%d"
			% [receipt.rows, "" if receipt.rows == 1 else "s", receipt.row_points]
		)
	small(source, 883, 391, 16, CREAM, 1)
	var extras = []
	if receipt.gild_points:
		extras.append("Gild +%d" % receipt.gild_points)
	if receipt.chain_points:
		extras.append("Chain +%d" % receipt.chain_points)
	var y = 425
	if extras:
		small("    ".join(extras), 883, 412, 16, GOLD, 1)
		y += 21
	if receipt.steps.is_empty():
		small("No jokers triggered", 1029, 482, 18, DIM)
	for i in count:
		var step = receipt.steps[i]
		var tint = step_color(step)
		var x = 883
		if active and active.joker == step.joker:
			slab(875, y - 15, 308, 30, INK, 3)
			x += roundi(12 * (1. - smoothstep(0., .16, score_time - BASE_TIME - i * STEP_TIME)))
		draw_texture_rect(portraits[step.joker], Rect2(x, y - 11, 22, 22), false)
		title(Game.JOKERS[step.joker][0], x + 30, y - 1, 25, CREAM, 1)
		if step.factor > 1:
			title(step_label(step), 1068, y, 25, tint)
		title("+$%d" % step.coins if step.coins else "+%d" % step.gain, 1175, y, 26, tint, -1)
		y += 32
