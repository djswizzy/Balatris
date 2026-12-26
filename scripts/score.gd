extends RefCounted

# One placement, in scoring order. Each step is both the actual award and
# the receipt used by the animation. Coin awards never enter the multiplier.
const PIECE_POINTS = 10
var kind: int
var rows: int
var row_points: int
var chain_points: int
var gild_points: int
var base: int
var points: int
var coins := 0
var steps: Array[Dictionary] = []


func _init(piece: int, lines: int, combo: int, gilded: bool, play: int, jokers: Array):
	kind = piece
	rows = lines
	row_points = [0, 100, 280, 520, 880][lines]
	chain_points = maxi(combo - 1, 0) * 50
	gild_points = 25 if gilded else 0
	base = PIECE_POINTS + row_points + chain_points + gild_points
	points = base
	if 0 in jokers:
		award(0, 10)
	if 1 in jokers and lines > 0:
		award(1, 60 * lines)
	if 2 in jokers and kind in [0, 1]:
		award(2, 0, 3)
	if 6 in jokers and lines >= 2:
		award(6, 0, 2)
	if 8 in jokers and gilded:
		award(8, 0, 3)
	if 9 in jokers and kind in [2, 5, 6]:
		award(9, 0, 2)
	if 10 in jokers and play % 4 == 0:
		award(10, 0, 3)
	# Apply the only fractional multiplier last so rounding happens once.
	if 11 in jokers:
		award(11, 0, 1.5)
	if 5 in jokers and lines > 0:
		award(5, 0, 1., lines)


func award(joker: int, bonus: int, factor: float = 1.0, cash: int = 0):
	var before = points
	points = int(points * factor) + bonus
	coins += cash
	var step = {
		"joker": joker,
		"gain": points - before,
		"factor": factor,
		"coins": cash,
		"subtotal": points,
	}
	steps.append(step)
