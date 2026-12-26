class_name SeasonBoard
extends VillageBoard
## Every page of the campaign: the start of the game, choosing a village and three
## mandirigmas, the morning, the messengers, who to send, the feast and how it ended.

const BOX := Rect2(110, 30, 1060, 660)
const LEFT := 150.0
const WIDE := 980.0
const COLORS := [Color("9db04f"), Color("e0ad55"), Color("d9694a")] ## easy, even, hard
const GIFTS := ["The best farm: most effort there gives 1 food more.", "The hurt heal one day more every night.", "The biggest crowd: a quarter more gold."]
const URGENT := Color("ff9a6b")
const OUTLOOK := ["Good chance", "Even fight", "Risky"]
const SKY := [Color("a9d0dc"), Color("7fb2e6"), Color("c9a6ff")]
const GUIDES := [
	[["Every day", "Everyone gains experience, the farm gives food and the village eats. Choose what gets the most effort: it brings more. Day nine is the feast."],
	["Honor", "Easy, even and hard wins bring 1, 2 and 3 honor. Losing a hard fight bravely brings 1. The most honored village leads the year."],
	["After a win", "Help the loser up for 1 honor and a friend, or boast for 10 gold and a grudge."],
	["Messengers", "They wait three days. Your first no is free, later ones cost 1 honor. A fight to the death may always be refused, and winning one brings good iron."],
	["Danger", "Whoever loses may die: half of the beginners, few of the experienced. The seriously hurt cannot fight until a bed has healed them."],
	["Talents", "Every level gives talent points. Spend them before a fight. After 5, 11 and 17 the smith's Fine and Master work and an Heirloom can be carried."]],
	[["Weather", "The top of every morning shows today and tomorrow. No fights, fishing or farming in a storm."],
	["Mud", "In heavy rain Shield, Heavy and Staff Fighters stand firm. Skirmishers and Brawlers slip, and Archers miss more."],
	["Food", "The village still eats 2 a night, or 3 with five mandirigmas, but less grows. Hungry people fight weaker and beds stop helping."],
	["Getting food", "The farm and the nets bring a little every day, and more with the most effort. Traders sell food for gold."],
	["Storms", "Each one brings a problem with two answers. Kind answers cost something and bring honor or friends."],
	["The shared table", "The feast is on day nine, in the mud. Bring what food you can: your last food earns the most honor."]],
	[["The last evening", "On day nine the Datus of the two most honored villages fight. The third village chooses whom to stand beside."],
	["Your Datu", "Train them. They fight for the year, with two of your mandirigmas beside them who each lend a strength."],
	["The rice", "40 baskets stand in the field, and what is still out on day nine is lost. Friends send helping hands."],
	["What rice is for", "Sell it, send 3 baskets to a village to mend a grudge, or keep it for the last table. The village eats 2 or 3 a night."],
	["Staking honor", "Before a fight you may stake your honor: a win counts twice, a loss costs as much. Fights pay double gold."],
	["How you are remembered", "Winning is one half. The other is whether people like you: friends, grudges, a hand held out, a boast."]]]
const ENDINGS := { ## title, story; %s is the Datu who was beaten or won
	"loved": ["Honored and loved", "The last fight is over, and nobody goes home. %s eats at your table. Someone starts a song about you, and people from all three villages already know the words."],
	"feared": ["Honored but feared", "Nobody doubts who the strongest is. The road empties quickly after the last fight, and %s leaves without a word. The field is full, and the table is quiet."],
	"respected": ["Beaten but respected", "%s takes the year. Yet when the drums stop, it is you they come to: with rice, with thanks, with a hand on the shoulder."],
	"humbled": ["Humbled", "%s takes the year, and few are sorry for you. The lanterns burn down. One by one your own people sit down beside you, and nobody says a word. They stay."]}
const WAYS := {"shield": "their shield", "staff": "a calm head", "skirmisher": "quick feet", "spear": "a long eye", "archer": "a sharp eye", "blade": "fierceness", "heavy": "weight", "javelin": "a strong arm", "brawler": "a hard chin"}
const TROUBLES := { ## title, story, kind answer, careful answer; %s is a village
	"river": ["The river took their food", "A boat from %s comes through the storm. Their stores are under water and they ask for help.", "Share 3 food", "+2 honor, and they become better friends", "Keep it", "They will remember"],
	"roof": ["The Healing House roof is open", "The wind took a corner of the roof. Rain falls on the beds.", "Repair it, 20 gold", "The beds stay dry", "Wait for better weather", "Beds help nobody for three days"],
	"travelers": ["Someone knocks", "Travelers stand in the rain with everything they own on their backs.", "Feed them, 2 food", "+1 honor, and one of them may want to stay", "Send them on", "1 honor lost"],
	"thief": ["A thief in the rice", "The garden tender holds someone by the sleeve: thin, from %s, with a half full basket. They have not eaten since yesterday.", "Fill their basket", "2 baskets of rice. +1 honor, and their village becomes a better friend", "Send them off", "Nothing lost but some goodwill in their village"],
	"field": ["The water is in the rows", "The field is flooding, and someone would have to go out into the dark to save it.", "Send someone out", "The food is saved, but they come back lightly hurt", "Let it go", "2 food lost"]}
const STORIES := {
	"sneak": ["%s was out all night", "%s sneaked off to fight in another village's ring, and won. The purse is on the table. Now they wait for what you say.", "Praise their courage", "+1 Fierceness for them and 10 gold, but 1 honor lost", "Ask for a promise", "+1 Inner will for them"],
	"teacher": ["%s wants to teach", "\"I have had enough of the ring, Datu. The young ones hold their weapons like spoons. Let me show them.\"", "Let them teach", "They stop fighting. The one who trains gains 10 more, and everyone else 3 more each day", "I still need you", "They keep fighting, with +1 Endurance"],
	"trader": ["A trader asks for %s", "\"One little fight behind the market. Your fighter slips, my friends win their bets, and nobody is hurt. Sixty gold.\" The trader smiles with every tooth.", "Take the gold", "+60 gold, but 3 honor lost: somebody always talks", "Say no, loudly", "+1 honor, and +1 Inner will for them"],
	"heirloom": ["The elders send for %s", "A long chest stands open in the hall. \"This was carried before any of us was born,\" the oldest says. \"You have earned one thing from it, and it will carry your name after you.\"", "The weapon", "An Heirloom weapon, the finest there is", "The armor", "Heirloom armor, and the shield for a Shield Fighter"],
	"home": ["%s got a message from home", "Their old village is bringing in its own harvest with too few hands, and asks them to come for an evening.", "Send them with rice", "2 baskets of rice, and their old village thinks much better of you", "Keep them here", "+1 Fierceness for them, but their old village takes it badly"]}
const MIDDLE := HORIZONTAL_ALIGNMENT_CENTER

var chosen := 0
var met := [] ## the six
var three := []
var told := [] ## what came of an answer just given, shown first
var gives := 99 ## food for the shared table
var sure := false
var stake := false
var beside := [] ## who stands with the Datu in the last fight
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
	elif not Season.s.seen:
		guide()
	elif Season.s.trouble:
		var t: Array = TROUBLES[Season.s.trouble].duplicate()
		if Season.s.trouble in ["river", "thief"]:
			t[1] = t[1] % Season.factions[Season.s.from]
		if Season.can_help():
			t[3] += {"river": _after_giving(Season.SHARE), "travelers": _after_giving(Season.GUESTS), "roof": ". You have %d gold" % Care.gold}.get(Season.s.trouble, "")
		_question(t, {"river": "datu-%d" % Season.s.from, "roof": "healer", "travelers": "potter", "thief": "child-b", "field": "garden-tender"}[Season.s.trouble], Season.can_help(), Season.settle)
	elif Season.s.story:
		var t: Array = STORIES[Season.s.story.kind].duplicate()
		var name_: String = village.lodge.names[Season.s.story.id]
		t[0] = t[0] % name_
		if t[1].contains("%s"):
			t[1] = t[1] % name_
		_question(t, Season.s.story.id, true, Season.hear)
	elif Season.feast_day():
		feast()
	else:
		today()


## An errand from somewhere in the village plans the day; on a day without errands, whatever
## matters instead.
func errand(what: String) -> void:
	if not Season.free_day():
		now()
	elif what == "train":
		who("train")
	elif what == "fight" and not Season.storm():
		messengers()
	else:
		Season.focus(what)
		today()


## What this season is about. Once at its start, and whenever asked for.
func guide() -> void:
	var s := Season.s
	var l := _page("How %s works" % Season.title(), "You can read this again any morning." if s.year == 1 or s.season else "Year %d. Everyone keeps their level, honor starts again from zero, and the others have grown stronger too." % s.year)
	for k in 6:
		var at := Vector2(LEFT + k % 2 * 496, 140 + k / 2 * 150)
		l._board(body, Rect2(at, Vector2(484, 142)), "frame")
		_line(l, Rect2(at + Vector2(24, 18), Vector2(436, 32)), GUIDES[s.season][k][0], 21, Lodge.GOLD, true)
		_line(l, Rect2(at + Vector2(24, 48), Vector2(440, 78)), GUIDES[s.season][k][1], 17)
	l._press(body, Rect2(LEFT + WIDE - 300, 604, 300, 50), "I understand", func():
		s.seen = true
		Season.save()
		now(), "button_on")


## How long the food lasts once some is given away.
func _after_giving(many: int) -> String:
	var rest: int = Season.s.food - many
	var nights := rest / maxi(1, Season.eats())
	return ". Leaves %d food, enough for %s" % [rest, "no meal tonight" if nights == 0 else "tonight only" if nights == 1 else "%d nights" % nights]


## Who of yours has the best chance against this one, in a few words.
func _best(o: Dictionary) -> Array:
	var ids := Season.fit()
	if ids.is_empty():
		return ["", Lodge.STRAW]
	var order := range(3).map(func(k): return ids.filter(func(id): return Season.outlook(id, o) == k))
	if order[2].size() == ids.size() and ids.any(func(id): return Tribe.points(id) > 0):
		return ["Risky for now. Spend talent points before you send someone.", COLORS[2]]
	for k in 3:
		if order[k]:
			var names_: Array = order[k].map(func(id): return village.lodge.names[id])
			return [["Good chance: ", "Even fight for ", "Risky for everyone"][k] + (", ".join(names_.slice(0, 2)) + (" and %d more" % (names_.size() - 2) if names_.size() > 2 else "") if k < 2 else ""), COLORS[k]]
	return ["", Lodge.STRAW]


## Something happened that wants one of two answers before the day goes on.
func _question(t: Array, id: String, able: bool, does: Callable) -> void:
	var l := _page(t[0])
	var x := LEFT + 260
	if People.exists(id):
		_face(l, id, Vector2(LEFT + 20, 130), 210)
	else: # people without a portrait stand there themselves
		l._cloth(body, Rect2(LEFT + 20, 130, 210, 210), village.faction)
		var figure := AtlasTexture.new()
		figure.atlas = load("res://art/village/%s.png" % id)
		figure.region = Rect2(20, 12, 168, 168)
		var p := l._picture(body, figure, Vector2(LEFT + 24, 134), 1.0)
		p.size = Vector2(202, 202)
	_line(l, Rect2(x, 140, LEFT + WIDE - 40 - x, 130), t[1], 23)
	_purse(l)
	for k in 2:
		var b := l._press(body, Rect2(LEFT + 100, 368 + k * 112, WIDE - 200, 98), "", func():
			var before := Season.morning()
			does.call(k == 0)
			told = Season.morning().filter(func(w): return w not in before)
			village._tell_day()
			now(), "button")
		b.name = "answer%d" % k
		b.disabled = k == 0 and not able
		l._text(b, Rect2(28, 16, WIDE - 256, 34), t[2 + k * 2], 23, Lodge.STRAW if b.disabled else Lodge.GOLD, Lodge.BOLD)
		l._text(b, Rect2(28, 50, WIDE - 256, 28), t[3 + k * 2] if able or k else "You do not have enough for this.", 17, Lodge.STRAW if b.disabled else Lodge.IVORY)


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
	l._board(body, Rect2(LEFT, 346, 480, 300), "frame")
	l._board(body, Rect2(LEFT + 500, 346, 480, 212), "frame")
	l._board(body, Rect2(LEFT + 500, 562, 480, 84), "frame")
	_line(l, Rect2(LEFT + 24, 372, 432, 36), "Campaign", 27, Lodge.GOLD, true, MIDDLE)
	_line(l, Rect2(LEFT + 524, 366, 432, 36), "Quick Battle", 27, Lodge.GOLD, true, MIDDLE)
	_line(l, Rect2(LEFT + 536, 408, 408, 60), "One against one, or up to five against five. Straight to the arena, with nothing at stake.", 18, Lodge.IVORY, false, MIDDLE)
	l._press(body, Rect2(LEFT + 610, 480, 260, 54), "Quick Battle", func(): village.main.quick_battle(), "button_on").name = "quick"
	_line(l, Rect2(LEFT + 526, 576, 250, 28), "Free Village", 20, Lodge.GOLD, true)
	_line(l, Rect2(LEFT + 526, 602, 262, 28), "Your own village, without seasons.", 15)
	l._press(body, Rect2(LEFT + 810, 582, 148, 44), "Visit", func(): village.to_play.emit(false)).name = "free"
	if not Season.exists():
		_line(l, Rect2(LEFT + 36, 416, 408, 110), "Lead one village with three mandirigmas through planting, rain and harvest. Then the year is remembered, and a new one begins.", 18, Lodge.IVORY, false, MIDDLE)
		l._press(body, Rect2(LEFT + 110, 568, 260, 54), "Begin", found, "button_on")
		return
	var s := Season.s
	_line(l, Rect2(LEFT + 36, 416, 408, 30), "%s, honor %d" % [Season.factions[s.faction], s.honor[s.faction]] + (", year %d" % s.year if s.year > 1 else ""), 20, Lodge.IVORY, false, MIDDLE)
	_line(l, Rect2(LEFT + 36, 446, 408, 30), ("%s is over" if s.over else "%s, the feast") % Season.title() if s.over or s.day > Season.DAYS else "%s, day %d of %d" % [Season.title(), s.day, Season.DAYS], 18, Lodge.STRAW, false, MIDDLE)
	var gap := minf(70, 420.0 / s.team.size())
	for k in s.team.size():
		_face(l, s.team[k], Vector2(LEFT + 243 - s.team.size() * gap / 2 + k * gap, 486), gap - 6)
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
	var last: String = three[-1] if three else met[0]
	if People.is_new(last):
		_line(l, Rect2(LEFT, 568, WIDE, 30), "%s. %s" % [People.of(last).name, People.of(last).story], 15, Lodge.STRAW, false, MIDDLE)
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
		_face(l, id, Vector2(x + 25, 160), 106)
		_line(l, Rect2(x + 4, 270, 148, 32), l.names[id], 22, Lodge.GOLD, true, MIDDLE)
		_line(l, Rect2(x + 4, 298, 148, 26), _class(id), 16, Lodge.STRAW, false, MIDDLE)
		var nature := People.trait_of(id)
		if nature:
			_line(l, Rect2(x + 4, 322, 148, 24), nature[0], 16, Lodge.IVORY, true, MIDDLE)
		var own := Tribe.born(id, Tribe.kind(id), false)
		for row in 6:
			var a: int = Tribe.SHOWN[row]
			_line(l, Rect2(x + 14, 354 + row * 24, 100, 24), Tribe.ATTRIBUTES[a][1], 16)
			_line(l, Rect2(x + 104, 354 + row * 24, 40, 24), str(own[a]), 16, Lodge.GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT)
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
	_line(l, Rect2(LEFT + 480, 66, WIDE - 480, 30), "Honor %d     %s %d%s     %d gold" % [Season.s.honor[Season.ours()], "Rice" if Season.harvest() else "Food", Season.s.food, " (%d a night)" % Season.eats() if Season.eats() else "", Care.gold], 21, Lodge.GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT)


## How much room words take, at size 17.
func _tall(words: String, wide: float) -> float:
	return Lodge.PLAIN.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, wide, 17).y + 8


func today() -> void:
	var s := Season.s
	var l := _page("%s, day %d of %d" % [Season.title(), s.day, Season.DAYS])
	again = today
	_purse(l)
	if Season.rains():
		var next: int = Season.sky(s.day + 1)
		_line(l, Rect2(LEFT, 98, 240, 28), "Today: " + Season.SKIES[Season.sky()], 18, SKY[Season.sky()], true)
		_line(l, Rect2(LEFT + 240, 98, 250, 28), "Tomorrow: " + Season.SKIES[next], 18, SKY[next], true)
	elif Season.harvest():
		_line(l, Rect2(LEFT, 98, 235, 28), "%d %s in the field" % [s.field, "basket" if s.field == 1 else "baskets"] if s.field else "The field is empty", 18, Lodge.GOLD, true)
		_line(l, Rect2(LEFT + 240, 98, 240, 28), "People mostly like you" if Season.liked() else "People are wary of you", 18, COLORS[0] if Season.liked() else URGENT, true)
	var y := 132.0
	var news := Season.morning()
	if told.any(func(w): return w in news): # what your answer brought
		for words: String in told:
			var high := _tall(words, 470)
			_line(l, Rect2(LEFT, y, 470, high), words, 17, Lodge.GOLD)
			y += high
		y += 6
		news = news.filter(func(w): return w not in told)
	var hints := Season.advice().slice(0, 4)
	if hints:
		_line(l, Rect2(LEFT, y, 470, 30), "Before you choose", 21, Lodge.GOLD, true)
		y += 32
		for one in hints:
			var high := _tall(one[1], 440)
			if y + high > 440:
				break
			_line(l, Rect2(LEFT, y, 20, 24), "!" if one[0] else "-", 18, URGENT if one[0] else Lodge.STRAW, true, MIDDLE)
			_line(l, Rect2(LEFT + 24, y, 446, high), one[1], 17, URGENT if one[0] else Lodge.IVORY)
			y += high
		y += 6
	if news and y < 440:
		_line(l, Rect2(LEFT, y, 470, 30), "This morning", 21, Lodge.GOLD, true)
		y += 32
		for words: String in news:
			var high := _tall(words, 460)
			if y + high > 492:
				break
			_line(l, Rect2(LEFT, y, 470, high), words)
			y += high
	_line(l, Rect2(LEFT, 494, 470, 30), "Honor of the villages" if not Season.harvest() else "If it ended today: %s against %s" % Season.leading().map(func(f): return ["Olive", "Indigo", "Rust"][f]), 19, Lodge.GOLD, true)
	for f in 3:
		var x := LEFT + f * 158
		l._cloth(body, Rect2(x, 528, 56, 56), f)
		_line(l, Rect2(x, 540, 56, 34), str(s.honor[f]), 25, Lodge.IVORY, true, MIDDLE).add_theme_constant_override("outline_size", 7)
		body.get_child(-1).add_theme_color_override("font_outline_color", Lodge.INK)
		_line(l, Rect2(x + 64, 530, 92, 26), ["Olive", "Indigo", "Rust"][f], 17, Lodge.IVORY, true)
		_line(l, Rect2(x + 64, 554, 92, 26), "You" if f == s.faction else "Friendly" if Season.friend(f) else "Grudge" if Season.grudge(f) else "Neutral", 16, Lodge.STRAW)
	var able := not Season.can_fight().is_empty()
	_line(l, Rect2(LEFT + 510, 100, 470, 30), "All of this gets done today", 21, Lodge.GOLD, true)
	_line(l, Rect2(LEFT + 510, 128, 470, 24), "Tap what gets the most effort. It brings more.", 16, Lodge.STRAW)
	var plan := Season.plan()
	var things := _things(plan)
	var tall := (300.0 if Season.harvest() else 382.0) / things.size()
	for k in things.size():
		var what: String = things[k][0]
		var top := 156 + k * tall
		var picks := what in ["fight", "train"]
		var main: bool = plan.focus == what
		var b := l._press(body, Rect2(LEFT + 510, top, 324 if picks else 470, tall - 8), "", func():
			if what == "fight" and not plan.fight:
				messengers()
				return
			Season.focus(what)
			today(), "button_on" if main else "button")
		b.name = "thing_" + what
		b.disabled = not Season.can_focus(what) and not (what == "fight" and s.offers and able and not Season.storm())
		l._text(b, Rect2(20, maxf(5, tall / 2 - 36), 200, 32), things[k][1], 21, Lodge.STRAW if b.disabled else Lodge.INK if main else Lodge.GOLD, Lodge.BOLD)
		l._text(b, Rect2(20, tall / 2 - 4, 296 if picks else 436, 26), things[k][2], 16, Lodge.STRAW if b.disabled else Lodge.INK if main else Lodge.IVORY)
		if main:
			l._text(b, Rect2(b.size.x - 122, tall / 2 - 32, 104, 24), "Most effort", 15, Lodge.INK, Lodge.BOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		if picks: # and who does it
			var id: String = plan.who if what == "fight" else plan.train
			var c := l._press(body, Rect2(LEFT + 842, top, 138, tall - 8), "" if id else "Choose who", messengers if what == "fight" else who.bind("train"))
			c.name = "who_" + what
			c.disabled = b.disabled and not id
			if id:
				var face := minf(tall - 22, 64)
				l._cloth(c, Rect2(10, (tall - 8 - face) / 2, face, face), Lodge.faction_of(id))
				l._picture(c, Lodge.portrait(id), Vector2(12, (tall - 8 - face) / 2 + 2), (face - 4) / Lodge.FACE)
				l._text(c, Rect2(16 + face, tall / 2 - 16, 116 - face, 24), "Change", 14, Lodge.GOLD, Lodge.BOLD)
	if Season.harvest(): # neither takes effort
		for k in 2:
			var b := l._press(body, Rect2(LEFT + 510 + k * 239, 456, 231, 74), "", [rice, smith][k])
			b.name = "aside%d" % k
			l._text(b, Rect2(16, 10, 206, 30), ["Rice", "The smith"][k], 20, Lodge.GOLD, Lodge.BOLD)
			l._text(b, Rect2(16, 38, 206, 24), ["Sell or send some", "Better weapons and armor"][k], 15)
	l._press(body, Rect2(LEFT + 510, 540, 470, 56), "Begin the day", proceed, "button_on").name = "begin"
	var ask := l._press(body, Rect2(LEFT + 510, 604, 116, 50), "How it works", guide)
	ask.add_theme_font_size_override("font_size", 17)
	var row := 632.0
	if not Season.harvest():
		var forge := l._press(body, Rect2(LEFT + 632, 604, 106, 50), "The smith", smith)
		forge.name = "smith"
		forge.add_theme_font_size_override("font_size", 17)
		row = 744.0
	if s.guest:
		l._press(body, Rect2(LEFT, 604, 300, 50), "%s wants to join you" % l.names[s.guest.id], visitor, "button_on")
	if s.fallen.any(func(d): return d.ours):
		l._press(body, Rect2(LEFT + row, 604, 100, 50), "Memory", memory).add_theme_font_size_override("font_size", 17)
		row += 106
	l._press(body, Rect2(LEFT + row, 604, WIDE - row, 50), "Walk around the village" if WIDE - row > 300 else "Walk around", hide).add_theme_font_size_override("font_size", 19 if WIDE - row > 160 else 17)
	if Season.rains():
		var buy := l._press(body, Rect2(LEFT + (312 if s.guest else 0), 604, 186 if s.guest else 300, 50), ("Food, %d gold" if s.guest else "Buy 1 food, %d gold") % Season.rice(), func():
			Season.buy()
			village._tell_day()
			today())
		buy.disabled = Care.gold < Season.rice()


## The last look before the day begins.
func proceed() -> void:
	var s := Season.s
	var plan := Season.plan()
	var l := _page("Proceed with this day?")
	_purse(l)
	var eats := Season.eats()
	var got := Season.crop(plan.focus == "farm")
	var lines := [["The arena", "%s faces %s.%s" % [l.names[plan.who], l.names[plan.fight], " Your honor is staked." if plan.stake else ""] if plan.fight else "Nobody fights today."],
		["Most effort", {"fight": "The challenge. The whole village comes along: +%d gold, +%d experience." % Season.CHEER, "train": "Training. %s gains %d experience." % [l.names.get(plan.train, ""), Season.lesson()],
			"farm": "The harvest." if Season.harvest() else "The farm.", "fish": "Fishing. 0 to 3 food.", "rest": "Rest. The hurt heal twice as fast."}[plan.focus] if Season.can_focus(plan.focus) else "Nothing in particular."],
		["Everyone", "+%d experience for every mandirigma." % Season.daily()],
		["Food", "%d now, +%d from the farm%s, %d eaten tonight." % [s.food, got, ", and what the river gives" if Season.rains() and not Season.storm() else "", eats]]]
	for k in lines.size():
		var y := 124.0 + k * 74
		l._board(body, Rect2(LEFT, y, WIDE, 68), "frame")
		_line(l, Rect2(LEFT + 24, y + 23, 190, 32), lines[k][0], 21, Lodge.GOLD, true)
		_line(l, Rect2(LEFT + 220, y + 25, 740, 28), lines[k][1], 18)
	if plan.fight: # one more look at both
		l._press(body, Rect2(LEFT + WIDE - 196, 135, 180, 46), "Compare them", func():
			compare(plan.who, s.offers.filter(func(o): return o.foe == plan.fight)[0])).name = "compare"
	var warn: Array = Season.advice().filter(func(one): return one[0]).map(func(one): return one[1])
	if s.offers and not plan.fight and not Season.storm() and Season.can_fight():
		warn.append("%s, and nobody answers." % ("A messenger waits" if s.offers.size() == 1 else "%d messengers wait" % s.offers.size()))
	var y := 430.0
	for words in warn:
		var high := _tall(words, WIDE - 24)
		if y + high > 590:
			break
		_line(l, Rect2(LEFT, y, 20, 24), "!", 18, URGENT, true, MIDDLE)
		_line(l, Rect2(LEFT + 24, y, WIDE - 24, high), words, 17, URGENT)
		y += high
	l._press(body, Rect2(LEFT, 598, 300, 56), "Not yet", today).name = "back"
	l._press(body, Rect2(LEFT + WIDE - 420, 598, 420, 56), "Proceed to the arena" if plan.fight else "Proceed", func():
		hide()
		if Season.begin_day():
			village.to_bout.emit()
		else:
			_next(), "button_on").name = "proceed"


## What a day is made of: [what, title, what it brings now and could bring].
func _things(plan: Dictionary) -> Array:
	var s := Season.s
	var l := village.lodge
	var both := func(what: String, most: String, less: String) -> String:
		return most if plan.focus == what else "%s. Most effort: %s" % [less, most] if less != most else less
	var fight := "Nobody is waiting today."
	if Season.storm():
		fight = "Not in this storm. The messengers wait."
	elif plan.fight:
		fight = "%s faces %s." % [l.names[plan.who], l.names[plan.fight]] if plan.focus != "fight" else "+%d gold, +%d experience for them" % Season.CHEER
	elif s.offers and Season.can_fight().is_empty():
		fight = "Nobody is well enough to fight."
	elif s.offers:
		fight = "1 messenger waits." if s.offers.size() == 1 else "%d messengers wait." % s.offers.size()
	var unit := "%d baskets" if Season.harvest() else "%d food"
	var farm := "Every basket is in."
	if Season.storm():
		farm = "1 food from the covered rows. No more in this storm."
	elif Season.crop():
		farm = both.call("farm", unit % Season.crop(), "1 basket" if Season.harvest() and Season.crop(false) == 1 else unit % Season.crop(false))
		farm += ". %d are still out there" % s.field if Season.harvest() else "" if Season.rains() else ". A great feast needs %d" % Season.FEAST
	var things := [["fight", "Answer a challenge", fight],
		["train", "Train", ("%s gains %d, everyone else %d" % [l.names[plan.train], Season.lesson(), Season.daily()] if plan.focus == "train" else "All gain %d. Most effort: %s gains %d" % [Season.daily(), l.names[plan.train], Season.lesson()]) if plan.train else "All gain %d. Nobody is free for more." % Season.daily()],
		["farm", "Bring in the rice" if Season.harvest() else "Work the farm", farm],
		["rest", "Rest", both.call("rest", "The hurt heal twice as fast" if plan.focus == "rest" else "twice as fast", "The hurt heal a little") if s.team.any(Care.is_hurt) else "Nobody is hurt."]]
	if Season.rains():
		things.insert(3, ["fish", "Go fishing", "Not in this storm." if Season.storm() else both.call("fish", "0 to 3 food, mostly %s" % ["2 or 3", "1 or 2"][Season.sky()], "0 or 1 food")])
	return things


## Selling rice, or sending it where a grudge is. No day passes.
func rice() -> void:
	var s := Season.s
	var l := _page("What the rice is for", "Neither selling nor sending takes any effort.")
	_purse(l)
	l._board(body, Rect2(LEFT, 142, WIDE, 130), "frame")
	_line(l, Rect2(LEFT + 24, 164, 560, 34), "Sell to the traders", 24, Lodge.GOLD, true)
	_line(l, Rect2(LEFT + 24, 200, 560, 52), "%d gold for a basket.%s" % [Season.worth(), " Traders pay more in Rust Sand." if s.faction == 2 else ""], 18)
	for k in 2:
		var many: int = [1, 3][k]
		var sell := l._press(body, Rect2(LEFT + 610 + k * 178, 180, 168, 54), "Sell %d, +%d gold" % [many, many * Season.worth()], func():
			for n in many:
				Season.sell()
			village._tell_day()
			rice())
		sell.disabled = s.food < many
		sell.add_theme_font_size_override("font_size", 17)
	for k in 2:
		var f: int = Season.others()[k]
		var y := 284.0 + k * 130
		l._board(body, Rect2(LEFT, y, WIDE, 120), "frame")
		_face(l, "datu-%d" % f, Vector2(LEFT + 20, y + 18), 84)
		_line(l, Rect2(LEFT + 122, y + 22, 470, 34), Season.factions[f], 24, Lodge.GOLD, true)
		_line(l, Rect2(LEFT + 122, y + 58, 470, 28), _mood(f), 18, URGENT if Season.grudge(f) else Lodge.IVORY)
		var send := l._press(body, Rect2(LEFT + 610, y + 34, 346, 54), "Send %d baskets" % Season.GIFT if s.bond[f] < 3 and not f in s.gave else "Sent today" if f in s.gave else "The best of friends", func():
			Season.give(f)
			village._tell_day()
			rice(), "button_on")
		send.name = "send%d" % k
		send.disabled = not Season.can_give(f)
	_line(l, Rect2(LEFT, 548, WIDE, 50), "The last table: 4, 8 or 12 baskets earn 1, 2 or 3 honor. All you have, if that is at least 3, earns 1 more.", 17, Lodge.STRAW, false, MIDDLE)
	l._press(body, Rect2(LEFT + WIDE - 210, 604, 210, 50), "Back", today)


## How a village thinks of you, in words that also say how far it is to the next step.
func _mood(f: int) -> String:
	return ["Holds a deep grudge", "Holds a grudge", "Holds a small grudge", "Neither friend nor rival", "A friend", "A good friend", "The best of friends"][Season.s.bond[f] + 3]


## Better weapons and guards for your people, one tier at a time.
func smith() -> void:
	var s := Season.s
	var l := _page("The smith", "Fine work costs %d gold, Master work %d and good iron. Each tier wins about 2 fights more in 100." % Season.SMITH)
	_purse(l)
	var step := minf(112, 440.0 / ceili(s.team.size() / 2.0))
	for n in s.team.size():
		var id: String = s.team[n]
		var at := Vector2(LEFT + n % 2 * 494, 142 + n / 2 * step)
		l._board(body, Rect2(at, Vector2(486, step - 4)), "frame")
		_face(l, id, at + Vector2(14, (step - 72) / 2), 66)
		_line(l, Rect2(at + Vector2(90, step / 2 - 38), Vector2(140, 28)), l.names[id], 19, Lodge.GOLD, true)
		_line(l, Rect2(at + Vector2(90, step / 2 - 12), Vector2(140, 22)), _class(id), 14)
		_line(l, Rect2(at + Vector2(90, step / 2 + 8), Vector2(140, 22)), "%d points spent" % Tribe.spent(id), 14, Lodge.STRAW)
		for k in 2:
			var what: String = Season.SLOTS[k]
			var tier := Season.owned(id, what)
			var why := Season.unready(id, what)
			var b := l._press(body, Rect2(at + Vector2(228 + k * 126, step / 2 - 42), Vector2(122, 80)), "", func():
				Season.forge(id, what)
				village._tell_day()
				smith())
			b.name = "forge%d_%d" % [n, k]
			b.disabled = why != ""
			l._text(b, Rect2(4, 8, 114, 24), "%s %s" % [Wardrobe.TIERS[tier], _slot(id, what)], 15, Lodge.IVORY, Lodge.BOLD, MIDDLE)
			l._text(b, Rect2(4, 30, 114, 22), "Make it " + Wardrobe.TIERS[tier + 1] if tier < 2 else "Take the heirloom" if why == "" else Tribe.of(id).get("heir", {}).get(what, "Heirloom next"), 14 if tier < 2 else 12, Lodge.STRAW if b.disabled else Lodge.GOLD, Lodge.BOLD, MIDDLE)
			l._text(b, Rect2(4, 51, 114, 20), why if why else "Free" if tier == 2 else "%d gold%s" % [Season.SMITH[tier], ", iron" if tier == 1 else ""], 12, Lodge.IVORY, Lodge.PLAIN, MIDDLE)
	var iron := l._press(body, Rect2(LEFT, 604, 270, 50), "Good iron, %d gold" % Season.IRON, func():
		Season.buy_iron()
		village._tell_day()
		smith())
	iron.name = "iron"
	iron.disabled = Care.gold < Season.IRON
	var words := "You have %d good iron. Friends send it too." % s.iron
	if s.chest:
		words += " In the hall: %s." % ", ".join(s.chest.map(func(c): return "%s (%s)" % [c.name, l.titles[c.kind]]))
	_line(l, Rect2(LEFT + 286, 602, 470, 56), words, 16, Lodge.STRAW)
	l._press(body, Rect2(LEFT + WIDE - 210, 604, 210, 50), "Back", today)


func _slot(id: String, what: String) -> String:
	return "weapon" if what == "weapon" else "shield" if Tribe.kind(id) == "shield" else "armor"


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
		if o.has("old"):
			_line(l, Rect2(LEFT + 138, y + 101, 262, 24), "Remembers your boast", 16, URGENT)
		if _ground(o.foe):
			_line(l, Rect2(LEFT + 138, y + 101, 262, 24), _ground(o.foe).strip_edges(), 16, Lodge.IVORY)
		var best := _best(o)
		_line(l, Rect2(LEFT + 410, y + 101, 546, 24), best[0], 16, best[1], true)
		_line(l, Rect2(LEFT + 138, y + 78, 270, 26), Season.factions[o.from] + (", a friend" if Season.friend(o.from) else ", holds a grudge" if Season.grudge(o.from) else ""), 17, Lodge.STRAW)
		_line(l, Rect2(LEFT + 410, y + 18, 236, 34), "%s, to the death" % Season.GRADES[o.grade] if o.has("death") else Season.GRADES[o.grade] + " fight", 23, URGENT if o.has("death") else COLORS[o.grade], true)
		_line(l, Rect2(LEFT + 410, y + 52, 236, 26), "+%d honor, +%d gold for a win" % [Season.prize(o), Season.PURSE] if o.has("death") else "+%d honor for a win" % Season.prize(o), 17)
		_line(l, Rect2(LEFT + 410, y + 76, 230, 26), "Last day" if o.left == 1 else "Waits %d days" % o.left, 17, Lodge.STRAW)
		var agreed: bool = Season.s.plan.fight == o.foe
		var yes := l._press(body, Rect2(LEFT + 650, y + 36, 170, 54), "Call it off" if agreed else "Accept", func():
			if agreed:
				Season.call_off()
				Season.save()
				messengers()
			else:
				who("fight", k), "button" if agreed else "button_on")
		yes.name = "accept%d" % k
		yes.disabled = Season.can_answer(o).is_empty()
		l._press(body, Rect2(LEFT + 832, y + 36, 124, 54), "Say no", func():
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
	var title := "Who gains the most when you train?"
	var under := "On a day of training they gain %d experience, everyone else %d. Choosing somebody does not start the day." % [Season.lesson(), Season.daily()]
	if fight:
		var o: Dictionary = Season.s.offers[k]
		title = "Who faces %s%s?" % [village.lodge.names[o.foe], " in the mud" if Season.mud() else ""]
		under = "%s, level %d, for %s. %s, +%d honor for a win.%s" % [_class(o.foe), maxi(Tribe.of(o.foe).level, Season.level_of(o.grade)), Season.factions[o.from], Season.GRADES[o.grade] + (" fight to the death" if o.has("death") else " fight"), Season.prize(o), _ground(o.foe)]
	var l := _page(title, under)
	again = who.bind(what, k)
	if not fight:
		stake = false
		var more: bool = Season.s.yard < Season.YARD.size()
		var yard := l._press(body, Rect2(LEFT, 604, 290, 50), "Improve the yard, %d gold" % Season.YARD[Season.s.yard] if more else "The yard is at its best", func():
			Season.improve()
			village._tell_day()
			who("train"))
		yard.name = "yard"
		yard.disabled = not more or Care.gold < Season.YARD[Season.s.yard]
		_line(l, Rect2(LEFT + 304, 616, 450, 28), "Training yard %d of 3. Better: +4 for this one, +2 for all, every day." % (Season.s.yard + 1) if more else "Training yard 3 of 3.", 15, Lodge.STRAW)
	elif Season.harvest():
		var o: Dictionary = Season.s.offers[k]
		stake = stake and Season.can_stake(o)
		var bet := l._press(body, Rect2(LEFT, 604, 260, 50), "Honor staked" if stake else "Stake your honor", func():
			stake = not stake
			who(what, k), "button_on" if stake else "button")
		bet.name = "stake"
		bet.disabled = not Season.can_stake(o)
		_line(l, Rect2(LEFT + 274, 616, 480, 28), "Win: +%d honor. Lose: -%d honor. You have %d." % [Season.prize(o) * 2, Season.prize(o), Season.s.honor[Season.ours()]] if stake else "A win counts twice, a loss costs %d honor." % Season.prize(o) if Season.can_stake(o) else "Life is stake enough in this one." if o.has("death") else "Not enough honor to stake.", 17, URGENT if stake else Lodge.STRAW)
	_cards(l, 150, "Choose", Season.s.offers[k] if fight else {}, func(id: String):
		if fight:
			compare(id, Season.s.offers[k], func():
				Season.agree(k, id, stake)
				stake = false
				today())
			return
		Season.choose_trainee(id)
		today())
	l._press(body, Rect2(LEFT + WIDE - 210, 604, 210, 50), "Back", messengers if fight else today)


## Both side by side before anyone is sent. `does` sends them; without it this is only a look.
func compare(id: String, o: Dictionary, does := Callable()) -> void:
	var told := _verdict(id, o)
	var notes := [told]
	if not id.begins_with("datu"):
		notes.append(["%d%% risk of death if %s loses" % [_risk(id, o), village.lodge.names[id]], _dread(id, o)])
	var buttons := [["back", "Close", func(): pass, "button"]]
	if does.is_valid():
		buttons = [["back", "Choose someone else", func(): pass, "button"], ["agree", "Send %s" % village.lodge.names[id], func():
			village.main.agreed = [id, o.foe]
			does.call(), "button_on"]]
	village.main.matchup.open([id, o.foe], o, "Face to face", notes, buttons)


## The foe's place in the mud, in the words of a messenger.
func _ground(id: String) -> String:
	return "" if not Season.mud() or Season.footing(id) == 0 else " They stand firm in the mud." if Season.footing(id) > 0 else " They slip in the mud."


## What to know about sending someone against `foe`, and its colour.
func _verdict(id: String, foe: Dictionary) -> Array:
	var k := Season.outlook(id, foe)
	var why := ""
	if Season.mud() and Season.footing(id):
		why = ", firm in mud" if Season.footing(id) > 0 else ", slips in mud"
	return [OUTLOOK[k] + why, COLORS[k]]


## The chance to die after losing, in percent, and its colour.
func _risk(id: String, foe: Dictionary) -> int:
	return roundi(100 * Season.risk(id, foe))


func _dread(id: String, foe: Dictionary) -> Color:
	var r := Season.risk(id, foe)
	return URGENT if r >= 0.3 else COLORS[1] if r >= 0.12 else COLORS[0]


func _cards(l: Lodge, y: float, verb: String, foe: Dictionary, does: Callable) -> void:
	var ids: Array = Season.s.team + ([Season.datu()] if foe and not foe.has("opener") or not foe and Season.harvest() else [])
	var step := 106.0 if ids.size() < 9 else 93.0
	if ids.size() > 8:
		y -= 14
	var up := 0.0 if ids.size() < 9 else 6.0
	var small := ids.size() > 4 # two columns of rows
	var wide := minf(236, (WIDE + 12) / ids.size())
	var x0 := LEFT + (WIDE - wide * ids.size() + 12) / 2
	for n in ids.size():
		var id: String = ids[n]
		var leads := id.begins_with("datu")
		var able: bool = id in (Season.can_answer(foe) if foe else Season.can_train())
		var level: int = Tribe.of(id).level
		var state := "%d of %d experience" % [Tribe.of(id).xp, Tribe.xp_needed(level)]
		if leads and foe:
			state = "Once a season the Datu may fight in someone's place." if able else "No Datu fights to the death." if foe.has("death") else "Has already fought this season."
			if small:
				state = "Not to the death" if foe.has("death") else "Has fought this season"
		elif not foe and id == Season.s.plan.who:
			state = "Fights in the arena today"
		elif id == Season.s.teacher:
			state = "Teaches the others now"
		elif Care.is_hurt(id):
			state = Care.words(id)
		var button := verb if able else "Not now" if leads else "Teaching" if id == Season.s.teacher else "Fighting" if not foe and id == Season.s.plan.who else "Healing"
		var chosen_: bool = not foe and id == Season.plan().train
		if chosen_:
			button = "Chosen"
		var free := Tribe.points(id)
		var talents := "%d talent %s" % [free, "point" if free == 1 else "points"]
		var look := func(): village.to_hall.emit(id, "tree")
		var go: Button
		if small:
			var at := Vector2(LEFT + n % 2 * 494, y + n / 2 * step)
			l._board(body, Rect2(at, Vector2(486, step - 2)), "frame")
			_face(l, id, at + Vector2(16, 16 if step > 100 else 10), 72)
			_line(l, Rect2(at + Vector2(98, 15 - up), Vector2(212, 28)), l.names[id], 20, Lodge.GOLD, true)
			_line(l, Rect2(at + Vector2(98, 42 - up), Vector2(212, 22)), "%s, level %d" % [_class(id), level], 15)
			if foe and able and not leads:
				_line(l, Rect2(at + Vector2(194, 18 - up), Vector2(116, 22)), "%d%% death risk" % _risk(id, foe), 14, _dread(id, foe), true, HORIZONTAL_ALIGNMENT_RIGHT).name = "risk%d" % n
			var told := _verdict(id, foe) if foe and able else [state, Lodge.STRAW]
			if leads and able and foe:
				told[0] += ", once a season"
			elif foe and able and Care.is_hurt(id):
				told[0] += ", lightly hurt"
			_line(l, Rect2(at + Vector2(98, 63 - up), Vector2(216, 22)), told[0], 15, told[1], foe and able)
			go = l._press(body, Rect2(at + (Vector2(318, 14 if step > 100 else 10) if free > 0 else Vector2(318, 28 if step > 100 else 20)), Vector2(150, 42 if free > 0 else 48)), button, does.bind(id), "button" if not foe and not chosen_ else "button_on")
			if free > 0:
				l._press(body, Rect2(at + Vector2(318, 60 if step > 100 else 55), Vector2(150, 30 if step > 100 else 26)), talents, look).add_theme_font_size_override("font_size", 14)
		else:
			var x := x0 + n * wide
			l._board(body, Rect2(x, y, wide - 12, 430), "frame")
			var face := 140.0
			_face(l, id, Vector2(x + (wide - 12 - face) / 2, y + 22), face)
			_line(l, Rect2(x + 8, y + 166, wide - 28, 34), l.names[id], 23, Lodge.GOLD, true, MIDDLE)
			_line(l, Rect2(x + 8, y + 197, wide - 28, 26), "%s, level %d" % [_class(id), level], 16, Lodge.IVORY, false, MIDDLE)
			var down := 0.0
			if foe and able:
				var told := _verdict(id, foe)
				_line(l, Rect2(x + 8, y + 224, wide - 28, 26), told[0], 16, told[1], true, MIDDLE)
				down = 26.0
			_line(l, Rect2(x + 14, y + 226 + down, wide - 40, 50), state, 16, Lodge.STRAW, false, MIDDLE)
			if foe and able and not leads:
				_line(l, Rect2(x + 8, y + 276, wide - 28, 26), "%d%% risk of death if beaten" % _risk(id, foe), 15, _dread(id, foe), true, MIDDLE)
			if free > 0:
				l._press(body, Rect2(x + 18, y + 306, wide - 48, 44), talents, look).add_theme_font_size_override("font_size", 16)
			go = l._press(body, Rect2(x + 18, y + 358, wide - 48, 52), button, does.bind(id), "button" if not foe and not chosen_ else "button_on")
		go.name = "card%d" % n
		go.disabled = not able


func visitor() -> void:
	var s := Season.s
	var id: String = s.guest.id
	var l := _page("A visitor at the Gathering Place")
	_face(l, id, Vector2(LEFT + 20, 150), 260)
	_line(l, Rect2(LEFT + 320, 160, 620, 44), l.names[id], 34, Lodge.GOLD, true)
	var rival: bool = s.guest.has("from")
	_line(l, Rect2(LEFT + 320, 206, 620, 30), "%s, level %d%s" % [_class(id), Tribe.of(id).level, ", until now of %s" % Season.factions[s.guest.from] if rival else ""], 20, Lodge.STRAW)
	_line(l, Rect2(LEFT + 320, 256, 620, 120), "\"You beat me, and then you gave me your hand. Nobody at home ever did. Let me fight on your side, Datu.\"" if rival else "\"They say this village helps people up and keeps its word. I have looked for such a place. Let me fight for you, Datu.\"", 22)
	var cost := []
	if rival:
		cost.append("%s will not like it." % Season.factions[s.guest.from])
	if s.team.size() == 4:
		cost.append("With five mandirigmas the village eats 3 food a night.")
	_line(l, Rect2(LEFT + 320, 366, 620, 26), " ".join(cost), 17, URGENT)
	if People.is_new(id):
		var nature := People.trait_of(id)
		_line(l, Rect2(LEFT + 20, 480, WIDE - 40, 28), "%s: %s, but %s." % [nature[0], nature[1], nature[2]], 19, Lodge.GOLD, true)
		_line(l, Rect2(LEFT + 20, 512, WIDE - 40, 60), People.of(id).story, 18)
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
	if a.has("dead") and not a.won:
		farewell()
		return
	var l := _page("The fight is over")
	_face(l, a.foe, Vector2(LEFT + 20, 150), 260)
	_line(l, Rect2(LEFT + 320, 170, 620, 100), ("%s of %s fell and did not get up again. The crowd is silent, and looks at you." if a.has("dead") else "You beat %s of %s. The crowd is waiting to see what you do.") % [l.names[a.foe], Season.factions[a.from]] if a.won else "%s of %s won this one. Tomorrow is another day." % [l.names[a.foe], Season.factions[a.from]], 24)
	if a.has("final") and Season.s.final.won and not a.won:
		wipe()
		l = _page("The last fight is over")
		_face(l, "datu-%d" % Season.s.final.side, Vector2(LEFT + 20, 150), 260)
		_line(l, Rect2(LEFT + 320, 170, 620, 100), "%s won the year, and you stood beside them. They hold up your arm as well as their own." % l.names["datu-%d" % Season.s.final.side], 24)
	elif a.has("final") and not a.won:
		body.get_child(-1).text = "%s of %s won the last fight. The drums stop, and everyone looks at you." % [l.names[a.foe], Season.factions[a.from]]
	var answer := func(what: String):
		Season.answer(what)
		_next()
	if a.won and a.feast and Season.rains():
		meal()
	elif a.won:
		l._press(body, Rect2(LEFT + 320, 320, 330, 58), "Honor the fallen: +1 honor" if a.has("dead") else "Help them up: +1 honor", answer.bind("help"), "button_on")
		l._press(body, Rect2(LEFT + 320, 392, 330, 58), "Boast to the crowd: +10 gold", answer.bind("boast"))
	else:
		l._press(body, Rect2(LEFT + 320, 320, 330, 58), "To the last table" if a.feast and Season.harvest() else "Go home", answer.bind(""), "button_on")


## One of your own did not come back.
func farewell() -> void:
	var a: Dictionary = Season.s.after
	var id: String = a.dead
	var l := _page("Farewell, %s" % village.lodge.names[id])
	_face(l, id, Vector2(LEFT + 20, 150), 260)
	_line(l, Rect2(LEFT + 320, 160, 620, 34), "%s, level %d" % [_class(id), Tribe.of(id).level], 22, Lodge.GOLD, true)
	_line(l, Rect2(LEFT + 320, 196, 620, 30), _record(Season.bouts(id), int(Season.s.wins.get(id, 0))), 18, Lodge.STRAW)
	_line(l, Rect2(LEFT + 320, 244, 620, 130), "%s fell against %s of %s. Your people carry them home without a word. An old woman washes the dust from their hands, and the children are allowed to stay up." % [l.names[id], l.names[a.foe], Season.factions[a.from]], 21)
	l._press(body, Rect2(LEFT + 320, 400, 330, 58), "Say farewell", func():
		Season.answer("")
		_next(), "button_on")


func _record(fights: int, wins: int) -> String:
	return "%d %s, %d won" % [fights, "fight" if fights == 1 else "fights", wins]


## Everyone the village has lost, the last one first.
func memory() -> void:
	var gone: Array = Season.s.fallen.filter(func(d): return d.ours)
	gone.reverse()
	var l := _page("Those we remember", "Nobody works on the day of a burial, and nobody forgets a name." if gone.size() <= 8 else "The last eight of %d. The elders know the other names by heart." % gone.size())
	for n in mini(8, gone.size()):
		var d: Dictionary = gone[n]
		var at := Vector2(LEFT + n % 2 * 494, 146 + n / 2 * 112)
		l._board(body, Rect2(at, Vector2(486, 104)), "frame")
		_face(l, d.id, at + Vector2(16, 16), 72)
		_line(l, Rect2(at + Vector2(102, 14), Vector2(366, 28)), l.names[d.id], 20, Lodge.GOLD, true)
		_line(l, Rect2(at + Vector2(102, 41), Vector2(366, 24)), "%s, level %d. %s" % [_class(d.id), d.level, _record(d.fights, d.wins)], 15)
		_line(l, Rect2(at + Vector2(102, 64), Vector2(366, 24)), "%s, year %d, against %s" % [Season.SEASONS[d.season], d.year, l.names[d.by]], 15, Lodge.STRAW)
	l._press(body, Rect2(LEFT + WIDE - 210, 604, 210, 50), "Back", now)


# --- The feast --------------------------------------------------------------

## The winner of the rain feast says who eats first.
func meal() -> void:
	var a: Dictionary = Season.s.after
	var l := _page("Who eats first?", "You won the last fight of the rain, so the word is yours. The whole hall is listening.")
	var ways := [["own", "Your own people", "2 food back, and everyone gains 10 experience"], ["theirs", Season.factions[a.from], "+1 honor, and they become much better friends"], ["children", "The children of all three villages", "+2 honor"]]
	for k in 3:
		var b := l._press(body, Rect2(LEFT + 100, 190 + k * 122, WIDE - 200, 106), "", func():
			Season.answer(ways[k][0])
			_next())
		b.name = "first%d" % k
		l._text(b, Rect2(28, 20, WIDE - 256, 34), ways[k][1], 23, Lodge.GOLD, Lodge.BOLD)
		l._text(b, Rect2(28, 54, WIDE - 256, 28), ways[k][2], 17)


## How much of your food goes on the shared table.
func share() -> void:
	var s := Season.s
	var last := Season.harvest()
	var l := _page("The last table", "Every village brings from its harvest. What do you bring?") if last else _page("One table for three villages", "The rain is thinning, and everyone brings what they have left. What do you bring?")
	_purse(l)
	gives = clampi(gives, 0, s.food)
	_line(l, Rect2(LEFT, 200, WIDE, 80), ("%d of your %d baskets" if last else "%d of your %d food") % [gives, s.food], 44, Lodge.GOLD, true, MIDDLE)
	var worth := Season.shared(gives)
	_line(l, Rect2(LEFT, 274, WIDE, 34), "%s%d honor%s" % ["+" if worth >= 0 else "", worth, ", and both villages become better friends" if worth >= 2 else ""], 23, Lodge.IVORY if worth >= 0 else URGENT, false, MIDDLE)
	var less := l._press(body, Rect2(LEFT + 260, 340, 200, 56), "Less", func():
		gives -= 1
		share())
	less.disabled = gives == 0
	var more := l._press(body, Rect2(LEFT + 520, 340, 200, 56), "More", func():
		gives += 1
		share())
	more.disabled = gives >= s.food
	_line(l, Rect2(LEFT + 100, 420, WIDE - 200, 90), "4 baskets earn 1 honor, 8 earn 2 and 12 earn 3. Putting all you have on the table, at least 3, earns 1 more. What is left goes into the new year, up to 4 baskets." if last else "3 food earns 1 honor and 5 food earns 2. Putting all you have on the table, at least 3, earns 1 more. What you keep stays for the harvest.", 18, Lodge.STRAW, false, MIDDLE)
	if Care.gold >= Season.rice() and not last:
		l._press(body, Rect2(LEFT, 604, 300, 50), "Buy 1 food, %d gold" % Season.rice(), func():
			Season.buy()
			gives += 1
			village._tell_day()
			share())
	l._press(body, Rect2(LEFT + WIDE - 300, 604, 300, 50), "Lay the table", func():
		if last:
			Season.last_table(gives)
			village._tell_day()
		else:
			Season.table(gives)
		feast(), "button_on")


# --- The last evening -------------------------------------------------------

func last_evening() -> void:
	var s := Season.s
	if s.final.is_empty():
		share()
	elif not s.final.opened:
		opening()
	elif s.final.side < 0:
		sides()
	else:
		support()


func _lead(l: Lodge) -> void:
	var laid: int = Season.s.final.honor
	_line(l, Rect2(LEFT, 104, WIDE, 28), "Your table: %s%d honor. " % ["+" if laid >= 0 else "", laid] + "The two most honored villages are %s and %s." % Season.s.final.two.map(func(f): return Season.factions[f]), 18, Lodge.STRAW)


## Third place still opens the evening.
func opening() -> void:
	var two: Array = Season.s.final.two
	var foe: String = Season.s.rivals[two[0]][0]
	var l := _page("You open the evening")
	_purse(l)
	_lead(l)
	_face(l, foe, Vector2(LEFT, 140), 76)
	_line(l, Rect2(LEFT + 92, 140, WIDE - 92, 60), "The third village opens the evening. %s of %s waits in the ring, %s, level %d. A win brings 2 honor, and nothing is lost." % [l.names[foe], Season.factions[two[0]], _class(foe), maxi(Tribe.of(foe).level, Season.level_of(1))], 18)
	_cards(l, 226, "Send", {"foe": foe, "from": two[0], "grade": 1, "opener": true}, func(id: String):
		compare(id, {"foe": foe, "from": two[0], "grade": 1, "opener": true}, func():
			hide()
			Season.open_final(id)
			village.to_bout.emit()))


## Whose side the third village takes.
func sides() -> void:
	var two: Array = Season.s.final.two
	var l := _page("Whom do you stand beside?")
	_purse(l)
	_line(l, Rect2(LEFT, 104, WIDE, 28), "Two of your people go with you, and that can decide it. If your side wins you share the honor.", 18, Lodge.STRAW)
	for k in 2:
		var f: int = two[k]
		var x := LEFT + k * 496
		var id := "datu-%d" % f
		l._board(body, Rect2(x, 146, 484, 436), "frame")
		_face(l, id, Vector2(x + 152, 172), 180)
		_line(l, Rect2(x + 20, 362, 444, 40), l.names[id], 28, Lodge.GOLD, true, MIDDLE)
		_line(l, Rect2(x + 20, 400, 444, 28), "%s, %d honor" % [Season.factions[f], Season.s.honor[f]], 18, Lodge.IVORY, false, MIDDLE)
		_line(l, Rect2(x + 20, 428, 444, 28), "%s. Level %d" % [_mood(f), maxi(Tribe.of(id).level, Season.their_datu())], 18, URGENT if Season.grudge(f) else Lodge.STRAW, false, MIDDLE)
		_line(l, Rect2(x + 20, 456, 444, 28), "+3 honor for you if they win, +1 if not", 17, Lodge.IVORY, false, MIDDLE)
		var b := l._press(body, Rect2(x + 92, 500, 300, 56), "Stand with them", func():
			Season.side_with(f)
			support(), "button_on")
		b.name = "side%d" % k


## The two who stand beside the Datu.
func support() -> void:
	var s := Season.s
	var mine := "datu-%d" % s.final.side
	var foe := "datu-%d" % Season.against()
	beside = beside.filter(func(id): return id in s.team)
	var l := _page("Datu against Datu")
	_purse(l)
	_lead(l)
	_face(l, mine, Vector2(LEFT, 140), 92)
	_face(l, foe, Vector2(LEFT + WIDE - 92, 140), 92)
	_line(l, Rect2(LEFT + 106, 146, 330, 32), l.names[mine], 24, Lodge.GOLD, true)
	_line(l, Rect2(LEFT + 544, 146, 330, 32), l.names[foe], 24, Lodge.GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT)
	var level := func(id: String) -> int: return Tribe.of(id).level if id == Season.datu() else maxi(Tribe.of(id).level, Season.their_datu())
	_line(l, Rect2(LEFT + 106, 178, 330, 26), "Level %d%s" % [level.call(mine), "" if mine == Season.datu() else ", you stand with them"], 17)
	_line(l, Rect2(LEFT + 544, 178, 330, 26), "Level %d" % level.call(foe), 17, Lodge.IVORY, false, HORIZONTAL_ALIGNMENT_RIGHT)
	var free := Tribe.points(mine) if mine == Season.datu() else 0
	if free > 0:
		var spend := l._press(body, Rect2(LEFT + 106, 204, 220, 30), "%d talent %s to spend" % [free, "point" if free == 1 else "points"], func(): village.to_hall.emit(mine, "tree"))
		spend.add_theme_font_size_override("font_size", 15)
		again = support
	else:
		var v := _verdict(mine, {"foe": foe, "from": Season.against(), "grade": 0, "final": true})
		_line(l, Rect2(LEFT + 106, 204, 330, 28), v[0], 18, v[1], true)
	_line(l, Rect2(LEFT + 440, 160, 100, 40), "against", 19, Lodge.STRAW, false, MIDDLE)
	_line(l, Rect2(LEFT, 244, WIDE, 28), "Who stands beside them? Choose two. Each lends +%d of what their class does best." % Season.BACKING, 18, Lodge.IVORY, false, MIDDLE)
	var wide := minf(236, (WIDE + 12) / minf(4, s.team.size()))
	var low: bool = s.team.size() > 4
	for n in s.team.size():
		var id: String = s.team[n]
		var row: int = n / 4
		var in_row := mini(4, s.team.size() - row * 4)
		var at := Vector2(LEFT + (WIDE + 12 - wide * in_row) / 2 + n % 4 * wide, 282 + row * 156)
		var in_: bool = id in beside
		var b := l._press(body, Rect2(at, Vector2(wide - 12, 148 if low else 260)), "", func():
			if id in beside:
				beside.erase(id)
			elif beside.size() < 2:
				beside.append(id)
			support(), "button" if in_ else "button_off")
		b.name = "beside%d" % n
		var face := 60.0 if low else 130.0
		_face(l, id, at + (Vector2(16, 18) if low else Vector2((wide - 12 - face) / 2, 18)), face)
		var words := [[l.names[id], 19, Lodge.GOLD], [_class(id), 14, Lodge.IVORY], ["+%d %s" % [Season.BACKING, Tribe.ATTRIBUTES[Season.STRENGTH[Tribe.kind(id)]][1]], 17, COLORS[0]], ["Beside them" if in_ else "Tap to choose", 15, Lodge.GOLD if in_ else Lodge.STRAW]]
		for k in 4:
			var box := Rect2(at + (Vector2(86, 18 + k * 26) if low and k < 2 else Vector2(12, 34 + k * 26) if low else Vector2(12, 154 + k * 24)), Vector2(wide - 12 - (94 if low and k < 2 else 24), 26))
			_line(l, box, words[k][0], words[k][1], words[k][2], k != 1, HORIZONTAL_ALIGNMENT_LEFT if low and k < 2 else MIDDLE)
	var go := l._press(body, Rect2(LEFT + WIDE - 300, 604, 300, 50), "Into the ring" if beside.size() == 2 else "Choose %d more" % (2 - beside.size()), func():
		hide()
		Season.last_fight(beside)
		beside = []
		village.to_bout.emit(), "button_on")
	go.disabled = beside.size() < 2


## How the year is remembered.
func ending() -> void:
	var s := Season.s
	var other: int = s.final.two[1] if s.final.two[0] == s.final.side else s.final.two[0]
	var l := _page(ENDINGS[s.ending][0])
	var story: String = ENDINGS[s.ending][1] % l.names["datu-%d" % other]
	if s.final.side != s.faction and s.final.won:
		story = "You came in third, and still stood where it mattered: beside %s, who took the year and shares it with you. " % l.names["datu-%d" % s.final.side] + ("Your people are welcome in every village." if s.ending == "loved" else "Not everyone is glad about it, and they let you see it.")
	_line(l, Rect2(LEFT + 480, 66, WIDE - 480, 30), "Year %d is over" % s.year, 19, Lodge.STRAW, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_line(l, Rect2(LEFT, 106, WIDE, 80), story, 19)
	var order := Season.standing()
	for k in 3:
		var f: int = order[k]
		var y := 196.0 + k * 58
		_face(l, "datu-%d" % f, Vector2(LEFT, y), 52)
		_line(l, Rect2(LEFT + 64, y + 2, 300, 28), Season.factions[f] + (", yours" if f == s.faction else ""), 19, Lodge.GOLD if f == s.faction else Lodge.IVORY, true)
		_line(l, Rect2(LEFT + 64, y + 27, 300, 24), "%d honor%s" % [s.honor[f], "" if f == s.faction else ". " + _mood(f)], 15, Lodge.STRAW)
	_line(l, Rect2(LEFT, 374, 400, 30), "What led here", 21, Lodge.GOLD, true)
	var y := 406.0
	for one in _deeds():
		_line(l, Rect2(LEFT, y, 20, 24), "+" if one[0] else "-", 18, COLORS[0] if one[0] else URGENT, true, MIDDLE)
		_line(l, Rect2(LEFT + 24, y, 390, 26), one[1], 17)
		y += 27
	_line(l, Rect2(LEFT + 440, 190, 540, 30), "What became of them", 21, Lodge.GOLD, true)
	var step := minf(62, 374.0 / s.team.size())
	for n in s.team.size():
		var id: String = s.team[n]
		var at := Vector2(LEFT + 440, 224 + n * step)
		_face(l, id, at, step - 5)
		_line(l, Rect2(at + Vector2(60, (step - 28) / 2 - 2), Vector2(480, 28)), _fate(id), 16)
	l._press(body, Rect2(LEFT + WIDE - 290, 604, 290, 50), "Begin year %d" % (s.year + 1), func():
		beside = []
		Season.begin_year()
		_next(), "button_on")
	l._press(body, Rect2(LEFT, 604, 280, 50), "Walk around the village", hide)
	l._press(body, Rect2(LEFT + 296, 604, 200, 50), "Main menu", start)


## The choices that counted, as [good, words].
func _deeds() -> Array:
	var s := Season.s
	var d: Dictionary = s.deeds
	var all := []
	var times := func(n: int) -> String: return "once" if n == 1 else "twice" if n == 2 else "%d times" % n
	all.append([s.final.won, ("You won the last fight" if s.final.side == s.faction else "The Datu you stood beside won") if s.final.won else "The last fight was lost"])
	if d.help:
		all.append([true, "You helped the beaten up %s" % times.call(d.help)])
	if d.boast:
		all.append([false, "You boasted over them %s" % times.call(d.boast)])
	if d.rice:
		all.append([true, "You sent rice to others %s" % times.call(d.rice)])
	if d.kind:
		all.append([true, "You gave the kind answer %s" % times.call(d.kind)])
	if d.hard:
		all.append([false, "You gave the hard answer %s" % times.call(d.hard)])
	return all.slice(0, 7)


## A few words about each, from what really happened to them.
func _fate(id: String) -> String:
	var s := Season.s
	var name_: String = village.lodge.names[id]
	if id == s.teacher:
		return name_ + " teaches, and half the children now stand like them."
	if id in s.final.helpers:
		return name_ + " stood beside the Datu when it counted, lending %s." % WAYS[Tribe.kind(id)]
	if Care.is_hurt(id):
		return name_ + " is still mending, and tells the story better each day."
	if Lodge.faction_of(id) != s.faction:
		return name_ + " came from %s and calls this village home." % Season.factions[Lodge.faction_of(id)]
	if Tribe.of(id).get("heir"):
		return name_ + " carries %s, and lets the children hold it once a year." % Tribe.of(id).heir.values()[0]
	if Tribe.of(id).get("gear", {}).values().any(func(t): return t > 0):
		return name_ + " sleeps next to the smith's work, polished every night."
	if Tribe.of(id).level >= 7:
		return name_ + " is known by name in all three villages."
	return name_ + [" slept two days after the feast and woke up hungry.", " went back to the field, and practises when nobody looks.", " wants to go again tomorrow. It is not tomorrow yet."][id.hash() % 3]


func feast() -> void:
	var s := Season.s
	if Season.harvest():
		last_evening()
		return
	if Season.rains() and not s.has("table"):
		share()
		return
	var t := Season.table()
	village._tell_day()
	var l := _page("The feast of the rain" if Season.rains() else "The planting feast")
	again = feast
	_purse(l)
	var laid := "A table people will talk about all year: +%d honor, and both villages leave as better friends." % t.honor if t.honor >= 2 else "There is enough for everyone: +1 honor." if t.honor == 1 else "The table is nearly empty, and people are polite about it."
	_line(l, Rect2(LEFT, 104, WIDE, 28), laid, 18, Lodge.STRAW)
	_face(l, t.foe, Vector2(LEFT, 142), 92)
	_line(l, Rect2(LEFT + 110, 142, WIDE - 110, 34), "%s of %s beat %s, and now waits for you." % [l.names[t.foe], Season.factions[t.from], l.names[t.lost]], 22, Lodge.GOLD, true)
	_line(l, Rect2(LEFT + 110, 176, WIDE - 110, 56), "%s, level %d.%s Winning the last fight of the season is worth 4 honor. Losing it bravely is worth 1, and 3 for them." % [_class(t.foe), maxi(Tribe.of(t.foe).level, Season.level_of(1)), _ground(t.foe)], 17)
	_cards(l, 236, "Send", {"foe": t.foe, "from": t.from, "grade": 1}, func(id: String):
		compare(id, {"foe": t.foe, "from": t.from, "grade": 1}, func():
			hide()
			Season.feast_fight(id)
			village.to_bout.emit()))


func standings() -> void:
	var s := Season.s
	if Season.harvest():
		ending()
		return
	var order := Season.standing()
	var place := order.find(s.faction)
	var done := "The rain" if s.season else "The planting"
	var l := _page(["Your village is the most honored", "Second in honor", "The other two are ahead"][place], [done + " is done, and every road brings someone who has heard of you.", done + " is done. One village stands before you, and the year is long.", done + " is done. The elders say a year is only decided at its end."][place])
	for k in 3:
		var f: int = order[k]
		var y: float = 146 + k * 118
		l._board(body, Rect2(LEFT, y, WIDE, 108), "frame")
		_line(l, Rect2(LEFT + 22, y + 26, 50, 50), str(k + 1), 36, Lodge.GOLD, true, MIDDLE)
		_face(l, "datu-%d" % f, Vector2(LEFT + 86, y + 16), 76)
		_line(l, Rect2(LEFT + 182, y + 22, 420, 36), Season.factions[f] + (", your village" if f == s.faction else ""), 25, Lodge.GOLD if f == s.faction else Lodge.IVORY, true)
		_line(l, Rect2(LEFT + 182, y + 56, 420, 28), "%d mandirigmas, %d food kept" % [s.team.size(), s.food] if f == s.faction else "A friend of yours" if Season.friend(f) else "Holds a grudge against you" if Season.grudge(f) else "Neither friend nor rival yet", 17, Lodge.STRAW)
		_line(l, Rect2(LEFT + 700, y + 30, 250, 44), "%d honor" % s.honor[f], 30, Lodge.GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_line(l, Rect2(LEFT, 508, WIDE, 60), "%s\n%s" % [s.news[-1][1] if s.news else "", "The rain stops one morning, and the field is golden. Everyone is well again, and Tag-ani begins." if s.season else "Some weeks later the sky turns dark. Everyone is well again, and Tag-ulan begins."], 18, Lodge.IVORY, false, MIDDLE)
	l._press(body, Rect2(LEFT + WIDE - 300, 604, 300, 50), "Begin Tag-ani" if s.season else "Begin Tag-ulan", func():
		gives = 99
		if s.season:
			Season.begin_harvest()
		else:
			Season.begin_rain()
		_next(), "button_on")
	l._press(body, Rect2(LEFT, 604, 290, 50), "Walk around the village", hide)
	l._press(body, Rect2(LEFT + 310, 604, 200, 50), "Main menu", start)
