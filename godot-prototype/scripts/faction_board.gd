class_name FactionBoard
extends VillageBoard
## Where you choose which faction you lead.


func open() -> void:
	wipe()
	var l := village.lodge
	l._board(body, Rect2(150, 70, 980, 580))
	l._text(body, Rect2(186, 98, 600, 44), "Choose your faction", 32, Lodge.GOLD, Lodge.BOLD)
	l._text(body, Rect2(186, 142, 908, 28), "You walk its village as the Datu, and its mandirigmas fight on the left side.", 17, Lodge.STRAW)
	for f in 3:
		var x := 186.0 + f * 308
		var datu: String = Fighter.data.order[f * 19 + 18]
		var here: bool = f == village.faction
		l._cloth(body, Rect2(x + 41, 184, 210, 210), f)
		l._picture(body, Lodge.portrait(datu), Vector2(x + 44, 187), 204.0 / Lodge.FACE)
		l._text(body, Rect2(x, 402, 292, 36), l.factions[f], 25, Lodge.GOLD, Lodge.BOLD, HORIZONTAL_ALIGNMENT_CENTER)
		l._text(body, Rect2(x, 436, 292, 28), l.names[datu], 18, Lodge.IVORY, Lodge.PLAIN, HORIZONTAL_ALIGNMENT_CENTER)
		var hurt := Care.patients(f).size()
		l._text(body, Rect2(x, 462, 292, 28), "%d %s, %s" % [Care.beds[f], "bed" if Care.beds[f] == 1 else "beds", "%d hurt" % hurt if hurt else "nobody hurt"], 17, Lodge.STRAW, Lodge.PLAIN, HORIZONTAL_ALIGNMENT_CENTER)
		var go := l._press(body, Rect2(x + 26, 498, 240, 52), "You are here" if here else "Lead this faction", func(): village.change_faction(f))
		go.disabled = here
	l._press(body, Rect2(424, 574, 210, 48), "Main menu", func():
		hide()
		village.season.start())
	l._press(body, Rect2(646, 574, 210, 48), "Close", hide)
	show()
