class_name SeasonBoard
extends VillageBoard
## Every page of the campaign: the start of the game, choosing a village and three
## mandirigmas, the morning, the messengers, who to send, the feast and how it ended.

const BOX := Rect2(110, 30, 1060, 660)
const LEFT := 150.0
const WIDE := 980.0
const COLORS := [Color("9db04f"), Color("e0ad55"), Color("d9694a")] ## easy, even, hard
const GIFTS := ["The best farm: a day's work gives 3 food, not 2.", "The hurt heal one day more every night.", "The biggest crowd: a quarter more gold."]
const MIDDLE := HORIZONTAL_ALIGNMENT_CENTER

var chosen := 0
var met := [] ## the six
var three := []
var sure := false
var again: Callable ## the page to draw anew after a look at the talents


func _page(title: String, under := "") -> Lodge:
	wipe()
	again = Callable()
	var l := village.lodge
	l._board(body, BOX)
	l._text(body, Rect2(LEFT, 58, 560, 44), title, 32, Lodge.GOLD, Lodge.BOLD)
	if under:
		l._text(body, Rect2(LEFT, 102, WIDE, 28), under, 17, Lodge.STRAW)
	show()
	return l


func _line(l: Lodge, box: Rect2, words: String, size_ := 17, color := Lodge.IVORY, bold := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return l._text(body, box, words, size_, color, Lodge.BOLD if bold else Lodge.PLAIN, align)


func _face(l: Lodge, id: String, at: Vector2, size_: float) -> void:
	l._cloth(body, Rect2(at, Vector2(size_, size_)), Lodge.faction_of(id))
	l._picture(body, Lodge.portrait(id), at + Vector2(3, 3), (size_ - 6) / Lodge.FACE)


func _class(id: String) -> String:
	return "Datu" if id.begins_with("datu") else village.lodge.titles[Tribe.kind(id)]


## The page this moment of the campaign needs.
func now() -> void:
	if not Season.exists():
		start()
	elif Season.s.after:
		crowd()
	elif Season.s.over:
		standings()
	elif Season.feast_day():
		feast()
	else:
		today()


## An errand from somewhere in the village; on a day without errands, whatever matters instead.
func errand(what: String) -> void:
	if not Season.free_day():
		now()
	elif what == "farm":
		Season.farm()
		_next()
	elif what == "train":
		who("train")
	else:
		messengers()


func _next() -> void:
	hide()
	village.morning()


# --- Before the campaign ----------------------------------------------------

func start() -> void:
	var l := _page("")
	sure = false
	for f in 3:
		_face(l, "datu-%d" % f, Vector2(367 + f * 192, 62), 162)
	_line(l, Rect2(LEFT, 238, WIDE, 60), "Dangal ng Nayon", 46, Lodge.GOLD, true, MIDDLE)
	_line(l, Rect2(LEFT, 296, WIDE, 30), "Three seasons, one honor", 20, Lodge.STRAW, false, MIDDLE)
	for k in 2:
		l._board(body, Rect2(LEFT + k * 500, 346, 480, 300), "frame")
	_line(l, Rect2(LEFT + 24, 372, 432, 36), "The campaign", 27, Lodge.GOLD, true, MIDDLE)
	_line(l, Rect2(LEFT + 524, 372, 432, 36), "Quick Fight", 27, Lodge.GOLD, true, MIDDLE)
	_line(l, Rect2(LEFT + 536, 420, 408, 90), "Any two mandirigmas, as often as you like. Its levels, gold and injuries stay apart from the campaign.", 18, Lodge.IVORY, false, MIDDLE)
	var quick := l._press(body, Rect2(LEFT + 610, 568, 260, 54), "Quick Fight", func(): village.to_play.emit(false))
	if not Season.exists():
		_line(l, Rect2(LEFT + 36, 420, 408, 110), "Lead one village with three mandirigmas through planting, rain and harvest. The first season, Tagtanim, is ready to play.", 18, Lodge.IVORY, false, MIDDLE)
		l._press(body, Rect2(LEFT + 110, 568, 260, 54), "Begin", found, "button_on")
		return
	var s := Season.s
	_line(l, Rect2(LEFT + 36, 416, 408, 30), "%s, honor %d" % [Season.factions[s.faction], s.honor[s.faction]], 20, Lodge.IVORY, false, MIDDLE)
	_line(l, Rect2(LEFT + 36, 446, 408, 30), "Tagtanim is over" if s.over else "Tagtanim, the feast" if s.day > Season.DAYS else "Tagtanim, day %d of %d" % [s.day, Season.DAYS], 18, Lodge.STRAW, false, MIDDLE)
	for k in s.team.size():
		_face(l, s.team[k], Vector2(LEFT + 240 - s.team.size() * 38 + k * 76, 484), 68)
	l._press(body, Rect2(LEFT + 30, 568, 204, 54), "Continue", func():
		if Season.on:
			now()
		else:
			village.to_play.emit(true), "button_on")
	var over: Button
	over = l._press(body, Rect2(LEFT + 246, 568, 204, 54), "Start over", func():
		if sure:
			found()
		else:
			sure = true
			over.text = "Tap again to lose it"
			over.add_theme_font_size_override("font_size", 17))


func found() -> void:
	var l := _page("Which village is yours?", "You are its Datu for the whole year. The other two will send their best against you.")
	for f in 3:
		var x := LEFT + f * 332
		_face(l, "datu-%d" % f, Vector2(x + 53, 150), 210)
		_line(l, Rect2(x, 370, 316, 36), Season.factions[f], 26, Lodge.GOLD, true, MIDDLE)
		_line(l, Rect2(x, 404, 316, 28), l.names["datu-%d" % f], 18, Lodge.IVORY, false, MIDDLE)
		_line(l, Rect2(x + 20, 436, 276, 60), GIFTS[f], 18, Lodge.STRAW, false, MIDDLE)
		l._press(body, Rect2(x + 38, 512, 240, 54), "Lead this village", func():
			chosen = f
			met = Season.six(f)
			three = []
			meet(), "button_on")
	l._press(body, Rect2(535, 604, 210, 50), "Back", start)


func meet() -> void:
	var l := _page("Six want to fight for you", "Choose three. Everyone starts at level 1, and others may join you later.")
	for k in 6:
		var id: String = met[k]
		var x := LEFT + 2 + k * 164
		var in_: bool = id in three
		var card := l._press(body, Rect2(x, 146, 156, 420), "", func():
			if id in three:
				three.erase(id)
			elif three.size() < Season.TEAM:
				three.append(id)
			meet(), "button" if in_ else "button_off")
		card.name = "meet%d" % k
		_face(l, id, Vector2(x + 15, 162), 126)
		_line(l, Rect2(x + 4, 294, 148, 32), l.names[id], 22, Lodge.GOLD, true, MIDDLE)
		_line(l, Rect2(x + 4, 324, 148, 26), _class(id), 16, Lodge.STRAW, false, MIDDLE)
		var own := Tribe.born(id, Tribe.kind(id), false)
		for row in 6:
			var a: int = Tribe.SHOWN[row]
			_line(l, Rect2(x + 14, 356 + row * 24, 100, 24), Tribe.ATTRIBUTES[a][1], 16)
			_line(l, Rect2(x + 104, 356 + row * 24, 40, 24), str(own[a]), 16, Lodge.GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT)
		_line(l, Rect2(x + 4, 518, 148, 32), "Chosen" if in_ else "Tap to choose", 17 if in_ else 15, Lodge.GOLD if in_ else Lodge.STRAW, in_, MIDDLE)
	l._press(body, Rect2(LEFT, 604, 180, 50), "Back", found)
	l._press(body, Rect2(LEFT + 200, 604, 220, 50), "Meet six others", func():
		met = Season.six(chosen)
		three = []
		meet())
	var go := l._press(body, Rect2(LEFT + WIDE - 300, 600, 300, 56), "Begin Tagtanim" if three.size() == Season.TEAM else "Choose %d more" % (Season.TEAM - three.size()), func():
		Season.begin(chosen, three)
		village.to_play.emit(true), "button_on")
	go.disabled = three.size() < Season.TEAM


# --- A day ------------------------------------------------------------------

func _purse(l: Lodge) -> void:
	_line(l, Rect2(LEFT + 480, 66, WIDE - 480, 30), "Honor %d     Food %d     %d gold" % [Season.s.honor[Season.ours()], Season.s.food, Care.gold], 21, Lodge.GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT)


func today() -> void:
	var s := Season.s
	var l := _page("Tagtanim, day %d of %d" % [s.day, Season.DAYS])
	_purse(l)
	_line(l, Rect2(LEFT, 118, 470, 32), "This morning", 22, Lodge.GOLD, true)
	var y := 154.0
	var told := Season.morning().slice(-6)
	if s.day == 1:
		told += ["Each day you choose one thing. After eight days the three villages feast together, and each sends one mandirigma.", "Winning brings honor, and so does helping the loser up. The most honored village leads the year.", "Spend the talent points of your three before their first fight."]
	for words: String in told:
		var high := 24.0 * ceilf(Lodge.PLAIN.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x / 445.0) + 8
		if y + high > 484:
			break
		_line(l, Rect2(LEFT, y, 470, high), words)
		y += high
	_line(l, Rect2(LEFT, 494, 470, 30), "Honor of the villages", 19, Lodge.GOLD, true)
	for f in 3:
		var x := LEFT + f * 158
		l._cloth(body, Rect2(x, 528, 56, 56), f)
		_line(l, Rect2(x, 540, 56, 34), str(s.honor[f]), 25, Lodge.IVORY, true, MIDDLE).add_theme_constant_override("outline_size", 7)
		body.get_child(-1).add_theme_color_override("font_outline_color", Lodge.INK)
		_line(l, Rect2(x + 64, 530, 92, 26), ["Olive", "Indigo", "Rust"][f], 17, Lodge.IVORY, true)
		_line(l, Rect2(x + 64, 554, 92, 26), "You" if f == s.faction else "Friendly" if Season.friend(f) else "Grudge" if Season.grudge(f) else "Neutral", 16, Lodge.STRAW)
	_line(l, Rect2(LEFT + 510, 118, 470, 32), "One thing for today", 22, Lodge.GOLD, true)
	var waiting: int = s.offers.size()
	var able := not Season.can_fight().is_empty()
	var things := [
		["Answer a challenge", "Nobody is waiting today." if waiting == 0 else "%d %s at the Gathering Place." % [waiting, "messenger waits" if waiting == 1 else "messengers wait"] if able else "Nobody is well enough to fight.", messengers, waiting == 0],
		["Train", "One mandirigma practises and gains experience.", who.bind("train"), Season.fit().is_empty()],
		["Work the farm", "%d more food. A great feast needs %d." % [Season.crop(), Season.FEAST], errand.bind("farm"), false],
		["Rest", "The hurt heal twice as fast today.", _rest, false]]
	for k in 4:
		var b := l._press(body, Rect2(LEFT + 510, 156 + k * 104, 470, 94), "", things[k][2])
		b.name = "thing%d" % k
		b.disabled = things[k][3]
		l._text(b, Rect2(24, 14, 420, 34), things[k][0], 23, Lodge.STRAW if b.disabled else Lodge.GOLD, Lodge.BOLD)
		l._text(b, Rect2(24, 48, 420, 28), things[k][1], 17, Lodge.STRAW if b.disabled else Lodge.IVORY)
	if s.guest:
		l._press(body, Rect2(LEFT, 604, 300, 50), "%s wants to join you" % l.names[s.guest.id], visitor, "button_on")
	l._press(body, Rect2(LEFT + WIDE - 300, 604, 300, 50), "Walk around the village", hide)


func _rest() -> void:
	Season.rest()
	_next()


func messengers() -> void:
	var s := Season.s
	var l := _page("Messengers", "Everyone may say no once. After that each no, or a messenger who waits in vain, costs 1 honor." if s.refused == 0 else "Each no costs 1 honor now, and so does a messenger who waits in vain.")
	for k in s.offers.size():
		var o: Dictionary = s.offers[k]
		var y: float = 144 + k * 148
		l._board(body, Rect2(LEFT, y, WIDE, 138), "frame")
		_face(l, o.foe, Vector2(LEFT + 22, y + 20), 98)
		_line(l, Rect2(LEFT + 138, y + 18, 260, 34), l.names[o.foe], 25, Lodge.GOLD, true)
		_line(l, Rect2(LEFT + 138, y + 52, 260, 26), "%s, level %d" % [_class(o.foe), maxi(Tribe.of(o.foe).level, Season.level_of(o.grade))], 17)
		_line(l, Rect2(LEFT + 138, y + 80, 260, 26), Season.factions[o.from] + (", a friend" if Season.friend(o.from) else ", holds a grudge" if Season.grudge(o.from) else ""), 17, Lodge.STRAW)
		_line(l, Rect2(LEFT + 410, y + 18, 230, 34), Season.GRADES[o.grade] + " fight", 23, COLORS[o.grade], true)
		_line(l, Rect2(LEFT + 410, y + 52, 230, 26), "+%d honor for a win" % Season.prize(o), 17)
		_line(l, Rect2(LEFT + 410, y + 80, 230, 26), "Last day" if o.left == 1 else "Waits %d days" % o.left, 17, Lodge.STRAW)
		var yes := l._press(body, Rect2(LEFT + 650, y + 42, 170, 54), "Accept", who.bind("fight", k), "button_on")
		yes.name = "accept%d" % k
		yes.disabled = Season.can_fight().is_empty()
		l._press(body, Rect2(LEFT + 832, y + 42, 124, 54), "Say no", func():
			Season.refuse(k)
			village._tell_day()
			messengers())
	if s.offers.is_empty():
		_line(l, Rect2(LEFT, 320, WIDE, 40), "Nobody is waiting. Another messenger may come tomorrow.", 23, Lodge.IVORY, false, MIDDLE)
	if s.guest:
		l._press(body, Rect2(LEFT, 604, 300, 50), "%s wants to join you" % l.names[s.guest.id], visitor, "button_on")
	l._press(body, Rect2(LEFT + WIDE - 420, 604, 200, 50), "The day", today)
	l._press(body, Rect2(LEFT + WIDE - 210, 604, 210, 50), "Close", hide)


## One card for everyone who could go.
func who(what: String, k := 0) -> void:
	var fight := what == "fight"
	var title := "Who trains today?"
	var under := "A day of practice is worth 16 experience, a fight 18 or 25."
	if fight:
		var o: Dictionary = Season.s.offers[k]
		title = "Who faces %s?" % village.lodge.names[o.foe]
		under = "%s, level %d, for %s. %s fight, +%d honor for a win." % [_class(o.foe), maxi(Tribe.of(o.foe).level, Season.level_of(o.grade)), Season.factions[o.from], Season.GRADES[o.grade], Season.prize(o)]
	var l := _page(title, under)
	again = who.bind(what, k)
	_cards(l, 150, "Send" if fight else "Train", fight, func(id: String):
		if fight:
			hide()
			Season.accept(k, id)
			village.to_bout.emit()
		else:
			Season.train(id)
			_next())
	l._press(body, Rect2(LEFT + WIDE - 210, 604, 210, 50), "Back", messengers if fight else today)


func _cards(l: Lodge, y: float, verb: String, with_datu: bool, does: Callable) -> void:
	var ids: Array = Season.s.team + ([Season.datu()] if with_datu else [])
	var wide := minf(236, (WIDE + 12) / ids.size())
	var x0 := LEFT + (WIDE - wide * ids.size() + 12) / 2
	for n in ids.size():
		var id: String = ids[n]
		var x := x0 + n * wide
		var leads := id.begins_with("datu")
		var able: bool = Season.datu_can() if leads else not Care.unfit(id)
		l._board(body, Rect2(x, y, wide - 12, 430), "frame")
		var face := 150.0
		_face(l, id, Vector2(x + (wide - 12 - face) / 2, y + 24), face)
		_line(l, Rect2(x + 8, y + 182, wide - 28, 34), l.names[id], 23, Lodge.GOLD, true, MIDDLE)
		_line(l, Rect2(x + 8, y + 214, wide - 28, 26), "%s, level %d" % [_class(id), Tribe.of(id).level], 16, Lodge.IVORY, false, MIDDLE)
		var state := "%d of %d experience" % [Tribe.of(id).xp, Tribe.xp_needed(Tribe.of(id).level)]
		if leads:
			state = "Once a season the Datu may fight in someone's place." if able else "Has already fought this season."
		elif Care.is_hurt(id):
			state = Care.words(id)
		_line(l, Rect2(x + 14, y + 244, wide - 40, 72), state, 16, Lodge.STRAW, false, MIDDLE)
		if Tribe.points(id) > 0:
			l._press(body, Rect2(x + 18, y + 306, wide - 48, 44), "%d talent %s" % [Tribe.points(id), "point" if Tribe.points(id) == 1 else "points"], func(): village.to_hall.emit(id, "tree")).add_theme_font_size_override("font_size", 16)
		var go := l._press(body, Rect2(x + 18, y + 358, wide - 48, 52), verb if able else "Healing" if not leads else "Not now", does.bind(id), "button_on")
		go.name = "card%d" % n
		go.disabled = not able


func visitor() -> void:
	var s := Season.s
	var id: String = s.guest.id
	var l := _page("A visitor at the Gathering Place")
	_face(l, id, Vector2(LEFT + 20, 150), 260)
	_line(l, Rect2(LEFT + 320, 160, 620, 44), l.names[id], 34, Lodge.GOLD, true)
	_line(l, Rect2(LEFT + 320, 206, 620, 30), _class(id), 20, Lodge.STRAW)
	_line(l, Rect2(LEFT + 320, 256, 620, 120), "\"They say this village helps people up and keeps its word. I have looked for such a place. Let me fight for you, Datu.\"", 22)
	l._press(body, Rect2(LEFT + 320, 400, 260, 58), "Welcome them", func():
		Season.welcome(true)
		_next_page(), "button_on")
	l._press(body, Rect2(LEFT + 594, 400, 200, 58), "Not this time", func():
		Season.welcome(false)
		_next_page())
	l._press(body, Rect2(LEFT + WIDE - 210, 604, 210, 50), "Decide later", hide)


## Someone joined or left: the village as it is now, on the same day.
func _next_page() -> void:
	_next()


## The answer to the crowd, when the page was closed before it was given.
func crowd() -> void:
	var a: Dictionary = Season.s.after
	var l := _page("The fight is over")
	_face(l, a.foe, Vector2(LEFT + 20, 150), 260)
	_line(l, Rect2(LEFT + 320, 170, 620, 100), "You beat %s of %s. The crowd is waiting to see what you do." % [l.names[a.foe], Season.factions[a.from]] if a.won else "%s of %s won this one. Tomorrow is another day." % [l.names[a.foe], Season.factions[a.from]], 24)
	var answer := func(what: String):
		Season.answer(what)
		_next()
	if a.won:
		l._press(body, Rect2(LEFT + 320, 320, 330, 58), "Help them up: +1 honor", answer.bind("help"), "button_on")
		l._press(body, Rect2(LEFT + 320, 392, 330, 58), "Boast to the crowd: +10 gold", answer.bind("boast"))
	else:
		l._press(body, Rect2(LEFT + 320, 320, 330, 58), "Go home", answer.bind(""), "button_on")


# --- The feast --------------------------------------------------------------

func feast() -> void:
	var s := Season.s
	var t := Season.table()
	village._tell_day()
	var l := _page("The planting feast")
	again = feast
	_purse(l)
	var laid := "A table people will talk about all year: +%d honor, and both villages leave as better friends." % t.honor if t.honor == 2 else "There is enough for everyone: +1 honor." if t.honor == 1 else "The table is nearly empty, and people are polite about it."
	_line(l, Rect2(LEFT, 104, WIDE, 28), laid, 18, Lodge.STRAW)
	_face(l, t.foe, Vector2(LEFT, 142), 92)
	_line(l, Rect2(LEFT + 110, 142, WIDE - 110, 34), "%s of %s beat %s, and now waits for you." % [l.names[t.foe], Season.factions[t.from], l.names[t.lost]], 22, Lodge.GOLD, true)
	_line(l, Rect2(LEFT + 110, 176, WIDE - 110, 56), "%s, level %d. Winning the last fight of the season is worth 4 honor. Losing it bravely is worth 1, and 3 for them." % [_class(t.foe), maxi(Tribe.of(t.foe).level, Season.level_of(1))], 17)
	_cards(l, 236, "Send", true, func(id: String):
		hide()
		Season.feast_fight(id)
		village.to_bout.emit())


func standings() -> void:
	var s := Season.s
	var order := Season.standing()
	var place := order.find(s.faction)
	var l := _page(["Your village is the most honored", "Second in honor", "The other two are ahead"][place], ["The planting is done, and every road brings someone who has heard of you.", "The planting is done. One village stands before you, and the year is long.", "The planting is done. The elders say a year is not decided by its first season."][place])
	for k in 3:
		var f: int = order[k]
		var y: float = 146 + k * 118
		l._board(body, Rect2(LEFT, y, WIDE, 108), "frame")
		_line(l, Rect2(LEFT + 22, y + 26, 50, 50), str(k + 1), 36, Lodge.GOLD, true, MIDDLE)
		_face(l, "datu-%d" % f, Vector2(LEFT + 86, y + 16), 76)
		_line(l, Rect2(LEFT + 182, y + 22, 420, 36), Season.factions[f] + (", your village" if f == s.faction else ""), 25, Lodge.GOLD if f == s.faction else Lodge.IVORY, true)
		_line(l, Rect2(LEFT + 182, y + 56, 420, 28), "%d mandirigmas, %d food kept for the rain" % [s.team.size(), s.food] if f == s.faction else "A friend of yours" if Season.friend(f) else "Holds a grudge against you" if Season.grudge(f) else "Neither friend nor rival yet", 17, Lodge.STRAW)
		_line(l, Rect2(LEFT + 700, y + 30, 250, 44), "%d honor" % s.honor[f], 30, Lodge.GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_line(l, Rect2(LEFT, 508, WIDE, 60), "%s\nNext comes Tag-ulan, the rain. That season is still being made; your village is kept for it." % (s.news[-1][1] if s.news else ""), 18, Lodge.IVORY, false, MIDDLE)
	l._press(body, Rect2(LEFT + 190, 604, 290, 50), "Walk around the village", hide)
	l._press(body, Rect2(LEFT + 500, 604, 290, 50), "Main menu", start)
