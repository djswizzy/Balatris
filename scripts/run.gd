extends RefCounted

const W = 10
const H = 18
const KINDS = ["I", "O", "T", "L", "J", "S", "Z"]
const SHAPES = [
	[0, 1, 2, 3], [0, 1, 4, 5], [1, 4, 5, 6], [2, 4, 5, 6], [0, 4, 5, 6], [1, 2, 4, 5], [0, 1, 5, 6]
]
const TARGETS = [380, 650, 950, 1250, 1550, 1900, 2300, 2700, 3200]
const BOSSES = {
	3: "Rubble  /  2 broken rows",
	6: "Rush  /  faster gravity",
	9: "Eclipse  /  3 broken rows, no redraws"
}
const JOKERS = [
	["Familiar", "Every piece scores +10.", 4],
	["Sunbeam", "Each row adds 60 points.", 5],
	["Orbit", "I and O pieces score triple.", 5],
	["Seer", "Two extra redraws each round.", 3],
	["Heartbeat", "Play 3 more cards per round.", 5],
	["Bloom", "1 coin for each row cleared.", 4],
	["Reaper", "Double points for 2+ rows at once.", 5],
	["Moonfall", "Gravity is 35% slower.", 3],
	["Prism", "Gilded cards score triple.", 4],
	["Elixir", "T, S and Z pieces score double.", 4],
	["Surge", "Every fourth play scores triple.", 5],
	["Regent", "All plays score 50% more.", 7]
]
const PERKS = [
	["Deep pockets", "Start with 2 extra coins per rank.", 3],
	["Second wind", "One extra play per round per rank.", 3],
	["Cold hands", "Slow gravity by 5% per rank.", 4],
	["Gold leaf", "Gild one more starting card per rank.", 5]
]
const FILE = "user://progress.cfg"
var profile = {"stars": 0, "ranks": [0, 0, 0, 0], "best": 0}
var s = {}
var path = FILE
var warning = ""
var last_gain = 0
var last_rows = []
var last_bonus = 0
var final = {}


func load_save():
	var cfg = ConfigFile.new()
	if cfg.load(path) == OK:
		profile = cfg.get_value("save", "profile", profile)
		s = cfg.get_value("save", "run", {})


func save():
	var cfg = ConfigFile.new()
	cfg.set_value("save", "profile", profile)
	cfg.set_value("save", "run", s)
	if cfg.save(path) != OK:
		warning = "Could not save progress"


func upgrade(i):
	var cost = (profile.ranks[i] + 1) * 2
	if profile.ranks[i] < PERKS[i][2] and profile.stars >= cost and s.is_empty():
		profile.stars -= cost
		profile.ranks[i] += 1
		save()


func start():
	s = {
		"stage": 1,
		"coins": 3 + 2 * profile.ranks[0],
		"jokers": [0],
		"deck": [],
		"gold": [],
		"total": 0,
		"earned": 0,
		"phase": "play"
	}
	for i in 28:
		s.deck.append(i % 7)
	var pool = range(28)
	pool.shuffle()
	s.gold = pool.slice(0, profile.ranks[3])
	begin_round()


func empty_row():
	var row = []
	row.resize(W)
	row.fill(-1)
	return row


func begin_round():
	s.phase = "play"
	s.score = 0
	s.grid = []
	s.used = 0
	s.lines = 0
	s.combo = 0
	s.hand = []
	s.pile = []
	s.waste = []
	s.active = -1
	s.discards = 0 if s.stage == 9 else (4 if has(3) else 2)
	s.limit = 16 + profile.ranks[1] + (3 if has(4) else 0)
	for y in H:
		var row = empty_row()
		if y >= H - {3: 2, 9: 3}.get(s.stage, 0):
			row.fill(7)
			row[randi_range(0, W - 1)] = -1
		s.grid.append(row)
	s.pile = range(s.deck.size())
	s.pile.shuffle()
	draw_hand()
	save()


func draw_hand():
	while s.hand.size() < 5:
		if s.pile.is_empty():
			s.pile.assign(s.waste)
			s.waste.clear()
			s.pile.shuffle()
		s.hand.append(s.pile.pop_back())


func has(j):
	return j in s.jokers


func target():
	return TARGETS[s.stage - 1]


func interval():
	return (
		(0.93 - 0.077 * s.stage)
		* (0.6 if s.stage == 6 else 1.0)
		* (0.65 if has(7) else 1.0)
		* (1.0 - 0.05 * profile.ranks[2])
	)


func discard(idx):
	if s.active < 0 and s.discards > 0 and idx in range(s.hand.size()):
		s.discards -= 1
		s.waste.append(s.hand.pop_at(idx))
		draw_hand()
		save()


static func shape(kind, turns = 0):
	var out = []
	for n in SHAPES[kind]:
		out.append(Vector2i(n % 4, n >> 2))
	for i in turns:
		var max_y = 0
		for p in out:
			max_y = maxi(p.y, max_y)
		for j in out.size():
			out[j] = Vector2i(max_y - out[j].y, out[j].x)
	return out


func cells():
	return shape(s.deck[s.active], s.turns)


func fits(pos, piece):
	for offset in piece:
		var p = pos + offset
		if p.x < 0 or p.x >= W or p.y < 0 or p.y >= H or s.grid[p.y][p.x] != -1:
			return false
	return true


func choose(idx):
	if s.active >= 0 or idx not in range(s.hand.size()):
		return
	s.active = s.hand.pop_at(idx)
	s.turns = 0
	s.pos = Vector2i(4 if s.deck[s.active] == 1 else 3, 0)
	if not fits(s.pos, cells()):
		finish(false)
	else:
		save()


func move(delta):
	if fits(s.pos + delta, cells()):
		s.pos += delta
		return true
	return false


func rotate_piece(dir):
	var turn = posmod(s.turns + dir, 4)
	var piece = shape(s.deck[s.active], turn)
	for kick in [0, -1, 1, -2, 2, -3]:
		for lift in 4:
			var p = s.pos + Vector2i(kick, -lift)
			if fits(p, piece):
				s.pos = p
				s.turns = turn
				return true
	return false


func landing():
	var p = s.pos
	var piece = cells()
	while fits(p + Vector2i.DOWN, piece):
		p.y += 1
	return p


func lock():
	var card = s.active
	var kind = s.deck[card]
	for offset in cells():
		var p = s.pos + offset
		s.grid[p.y][p.x] = kind
	s.active = -1
	s.waste.append(card)
	s.used += 1
	last_rows = []
	for y in H:
		if -1 not in s.grid[y]:
			last_rows.append(y)
	for y in last_rows:
		s.grid.remove_at(y)
		s.grid.push_front(empty_row())
	var n = last_rows.size()
	s.lines += n
	s.combo = s.combo + 1 if n else 0
	var gilded = card in s.gold
	var base = 10 + [0, 100, 280, 520, 880][n] + maxi(s.combo - 1, 0) * 50
	base += (25 if gilded else 0) + (10 if has(0) else 0) + (60 * n if has(1) else 0)
	var mult = 1.0
	if has(2) and kind in [0, 1]:
		mult *= 3
	if has(6) and n >= 2:
		mult *= 2
	if has(8) and gilded:
		mult *= 3
	if has(9) and kind in [2, 5, 6]:
		mult *= 2
	if has(10) and s.used % 4 == 0:
		mult *= 3
	if has(11):
		mult *= 1.5
	if has(5):
		s.coins += n
	last_gain = int(base * mult)
	s.score += last_gain
	s.total += last_gain
	if s.score >= target():
		var reward = 2 if s.stage % 3 == 0 else 1
		profile.stars += reward
		s.earned += reward
		last_bonus = 5 + int((s.limit - s.used) / 3.0)
		s.coins += last_bonus
		if s.stage == TARGETS.size():
			finish(true)
			return
		s.phase = "shop"
		s.edited = false
		stock()
	elif s.used >= s.limit:
		finish(false)
		return
	else:
		draw_hand()
	save()


func finish(win):
	profile.best = maxi(profile.best, s.total)
	final = {"win": win, "stage": s.stage, "score": s.total, "earned": s.earned}
	s = {}
	save()


func stock():
	var choices = []
	for i in JOKERS.size():
		if not has(i):
			choices.append(i)
	choices.shuffle()
	s.offers = choices.slice(0, 3)
	var ungilded = []
	for i in s.deck.size():
		if i not in s.gold:
			ungilded.append(i)
	s.gild = -1 if ungilded.is_empty() else ungilded.pick_random()


func plain_card(kind):
	for card in s.deck.size():
		if s.deck[card] == kind and card not in s.gold:
			return card
	return -1


func edit_deck(kind, add):
	if s.phase != "shop" or s.get("edited", false) or s.coins < 2:
		return
	if kind not in range(7):
		return
	if add:
		s.deck.append(kind)
	else:
		var card = plain_card(kind)
		if card < 0:
			return
		s.deck.remove_at(card)
		# Card IDs are deck indices. Keep each gild on the same physical card.
		for i in s.gold.size():
			if s.gold[i] > card:
				s.gold[i] -= 1
		if s.gild == card:
			s.gild = plain_card(kind)
		elif s.gild > card:
			s.gild -= 1
	s.coins -= 2
	s.edited = true
	save()


func shop(action, i = 0):
	if s.phase != "shop":
		return
	match action:
		"buy":
			var j = s.offers[i]
			if j >= 0 and s.coins >= JOKERS[j][2] and s.jokers.size() < 4:
				s.coins -= JOKERS[j][2]
				s.jokers.append(j)
				s.offers[i] = -1
		"sell":
			s.coins += int(JOKERS[s.jokers.pop_at(i)][2] / 2.0)
		"gild":
			if s.gild >= 0 and s.coins >= 2:
				s.gold.append(s.gild)
				s.coins -= 2
				s.gild = -1
		"reroll":
			if s.coins >= 2:
				s.coins -= 2
				stock()
		"next":
			s.stage += 1
			begin_round()
	save()
