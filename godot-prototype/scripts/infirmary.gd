class_name Infirmary
extends VillageBoard
## The healer's board: who is hurt, who has a bed, more beds, and a night's rest.

const ROWS := 5

var first := 0 ## with many hurt, the page starts here


func open(note := "") -> void:
	wipe()
	var l := village.lodge
	var f := village.faction
	l._board(body, Rect2(190, 40, 900, 640))
	l._text(body, Rect2(226, 66, 400, 44), "Healing House", 32, Lodge.GOLD, Lodge.BOLD)
	l._text(body, Rect2(654, 74, 400, 30), "%d gold" % Care.gold if Season.on else "Day %d      %d gold" % [Care.day, Care.gold], 21, Lodge.GOLD, Lodge.BOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	l._text(body, Rect2(226, 110, 828, 28), _how(), 17, SeasonBoard.URGENT if Season.on and not Season.beds_help() else Lodge.STRAW)
	var ids := Care.patients(f)
	if first >= ids.size():
		first = 0
	var shown := ids.slice(first, first + ROWS)
	for k in shown.size():
		_row(l, f, shown[k], 150 + k * 78)
	if ids.is_empty():
		l._text(body, Rect2(226, 300, 828, 40), "Nobody is hurt. The beds are made.", 24, Lodge.IVORY, Lodge.PLAIN, HORIZONTAL_ALIGNMENT_CENTER)
	l._text(body, Rect2(226, 550, 600, 28), note, 18, Lodge.GOLD)
	if ids.size() > ROWS:
		l._press(body, Rect2(844, 542, 210, 44), "%d to %d of %d, next" % [first + 1, first + shown.size(), ids.size()], func():
			first += ROWS
			open(note))
	l._text(body, Rect2(226, 610, 130, 30), "Beds: %d of %d" % [Care.beds[f], Care.MOST_BEDS], 19)
	var full: bool = Care.beds[f] >= Care.MOST_BEDS
	var more := l._press(body, Rect2(360, 596, 220, 52), "All beds are here" if full else "Add a bed, %d gold" % Care.price(f), func():
		if Care.add_bed(f):
			village.refresh("The new bed is ready."))
	more.disabled = full or Care.gold < Care.price(f)
	l._press(body, Rect2(592, 596, 240, 52), "Plan a day of rest" if Season.on else "Rest until tomorrow", _rest).disabled = Season.on and not (Season.free_day() and Season.can_focus("rest"))
	l._press(body, Rect2(844, 596, 210, 52), "Close", hide)
	show()


func _row(l: Lodge, f: int, id: String, y: float) -> void:
	l._cloth(body, Rect2(226, y, 68, 68), f)
	l._picture(body, Lodge.portrait(id), Vector2(229, y + 3), 62.0 / Lodge.FACE)
	l._text(body, Rect2(310, y + 6, 250, 30), l.names[id], 22, Lodge.GOLD, Lodge.BOLD)
	l._text(body, Rect2(310, y + 36, 250, 26), l.titles[Tribe.kind(id)], 17, Lodge.STRAW)
	l._text(body, Rect2(560, y + 20, 270, 30), Care.words(id), 18)
	if Care.in_bed(id):
		l._text(body, Rect2(844, y + 20, 210, 30), "In a bed", 18, Lodge.GOLD, Lodge.BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		l._press(body, Rect2(844, y + 10, 210, 48), "Give a bed", func():
			Care.give_bed(id)
			village.refresh("%s gets a bed." % l.names[id]))


func _how() -> String:
	if Season.on and Season.s.wet:
		return "The beds are wet: for %d more %s they help nobody." % [Season.s.wet, "day" if Season.s.wet == 1 else "days"]
	if Season.on and Season.s.hungry:
		return "Everyone is hungry, and a bed does not help on an empty stomach. Get food first."
	return "Injuries heal one day each night. A bed doubles that, and the healer mends light ones faster still."


func _rest() -> void:
	if Season.on:
		hide()
		village.season.errand("rest")
		return
	var well := Care.end_day()
	var who := ", ".join(well.filter(func(id): return Lodge.faction_of(id) == village.faction).map(func(id): return village.lodge.names[id]))
	village.refresh("A quiet night. %s" % ("Well again: %s." % who if who else ""))
