class_name QuickBoard
extends VillageBoard
## Putting a quick battle together: how many on each side, how experienced they are, and who.
## Everything here is only lent, see main.quick_battle().

const MOST_ := 5
const TOP_LEVEL := 12
const MIDDLE := HORIZONTAL_ALIGNMENT_CENTER

var main: Node
var many := 3
var level := 5
var camps := [0, 1]
var sides := [[], []]
var spot := [0, 0] ## the side and the place being changed


func open() -> void:
	if sides[0].is_empty():
		mix()
	draw_()
	show()


## Two villages at random, and who fights for them.
func mix() -> void:
	camps = [0, 1, 2]
	camps.shuffle()
	camps.resize(2)
	var led := many >= 3 and randf() < 0.4 # a Datu on both sides or on neither
	for i in 2:
		sides[i] = []
		if led:
			sides[i].append("datu-%d" % camps[i])
		_fill(i)
	_lend()


## Up to as many as there should be, of every class once before one comes twice.
func _fill(i: int) -> void:
	sides[i] = sides[i].slice(0, many)
	var folk: Array = Fighter.data.order.slice(camps[i] * 19, camps[i] * 19 + 18).filter(func(id): return not taken(id))
	folk.shuffle()
	for twice in [false, true]:
		for id in folk:
			if sides[i].size() < many and not id in sides[i] and (twice or not sides[i].any(func(other): return Tribe.kind(other) == Tribe.kind(id) and not other.begins_with("datu"))):
				sides[i].append(id)


func taken(id: String) -> bool:
	return id in sides[0] or id in sides[1]


func now() -> String:
	return sides[spot[0]][spot[1]]


func put(id: String) -> void:
	sides[spot[0]][spot[1]] = id
	_lend()
	draw_()


## Everyone knows as much as the others, and has spent their points their own way.
func _lend() -> void:
	Tribe.folk = {}
	for id in sides[0] + sides[1]:
		Season.ready_foe(id, level)


func _size_to(count: int) -> void:
	many = count
	for i in 2:
		_fill(i)
	_lend()
	draw_()


func _level_to(value: int) -> void:
	level = clampi(value, 1, TOP_LEVEL)
	_lend()
	draw_()


func _other(i: int) -> void:
	camps[i] = 3 - camps[0] - camps[1]
	sides[i] = []
	_fill(i)
	_lend()
	draw_()


func draw_() -> void:
	wipe()
	var l: Lodge = main.lodge
	l._board(body, Rect2(20, 16, 1240, 688))
	l._text(body, Rect2(320, 36, 640, 44), "Quick Battle", 32, Lodge.GOLD, Lodge.BOLD, MIDDLE)
	l._text(body, Rect2(60, 97, 160, 28), "On each side", 18, Lodge.STRAW)
	for n in range(1, MOST_ + 1):
		l._press(body, Rect2(170 + (n - 1) * 92, 88, 84, 44), "%d vs %d" % [n, n], _size_to.bind(n), "button_on" if n == many else "button").name = "size%d" % n
	l._text(body, Rect2(850, 97, 220, 28), "Everyone's level", 18, Lodge.STRAW, Lodge.PLAIN, HORIZONTAL_ALIGNMENT_RIGHT)
	var less := l._press(body, Rect2(1084, 88, 44, 44), "-", _level_to.bind(level - 1))
	less.name = "less"
	less.disabled = level == 1
	l._text(body, Rect2(1130, 94, 44, 32), str(level), 24, Lodge.IVORY, Lodge.BOLD, MIDDLE)
	var more := l._press(body, Rect2(1176, 88, 44, 44), "+", _level_to.bind(level + 1))
	more.name = "more"
	more.disabled = level == TOP_LEVEL
	l._text(body, Rect2(640, 97, 210, 28), "Tap anyone to change them", 16, Lodge.IVORY)
	for i in 2:
		_team(l, i, 50 + i * 640)
	l._text(body, Rect2(592, 362, 96, 40), "against", 20, Lodge.STRAW, Lodge.BOLD, MIDDLE)
	l._press(body, Rect2(300, 634, 210, 52), "Main menu", main.leave_quick).name = "menu"
	l._press(body, Rect2(535, 634, 210, 52), "Shuffle all", func():
		mix()
		draw_()).name = "mix"
	l._press(body, Rect2(770, 634, 210, 52), "To the arena", func():
		hide()
		main.quick_start(), "button_on").name = "go"


func _team(l: Lodge, i: int, x: float) -> void:
	l._board(body, Rect2(x, 144, 540, 478), "frame")
	l._text(body, Rect2(x + 24, 163, 300, 34), main.FACTIONS[camps[i]], 24, Lodge.GOLD, Lodge.BOLD)
	l._press(body, Rect2(x + 356, 160, 164, 38), "Other village", _other.bind(i)).name = "other%d" % i
	var tall := minf(100, 396.0 / many)
	var top := 208 + (396 - tall * many) / 2
	for k in many:
		var id: String = sides[i][k]
		var y := top + k * tall
		var card := l._press(body, Rect2(x + 20, y + 2, 500, tall - 4), "", func():
			spot = [i, k]
			main._open_picker(i))
		card.name = "one%d%d" % [i, k]
		var face := tall - 18
		l._cloth(body, Rect2(x + 30, y + 9, face, face), Lodge.faction_of(id))
		l._picture(body, Lodge.portrait(id), Vector2(x + 32, y + 11), (face - 4) / Lodge.FACE)
		var f := Matchup.sheet(id, i)
		var u := BoutSim.stats(f) if many == 1 else TeamSim.lot(f)
		var hit := Matchup.hits(f, u)
		var mid := y + tall / 2
		l._text(body, Rect2(x + 126, mid - 28, 190, 30), l.names[id], 21, Lodge.GOLD, Lodge.BOLD)
		l._text(body, Rect2(x + 126, mid, 190, 24), "Datu" if id.begins_with("datu") else l.titles[f.type], 16, Lodge.IVORY)
		l._text(body, Rect2(x + 300, mid - 26, 206, 24), "Health %d" % u.max_hp, 16, Lodge.IVORY, Lodge.PLAIN, HORIZONTAL_ALIGNMENT_RIGHT)
		l._text(body, Rect2(x + 300, mid, 206, 24), "Damage %s" % Matchup._span(hit[0]), 16, Lodge.IVORY, Lodge.PLAIN, HORIZONTAL_ALIGNMENT_RIGHT)
