extends SceneTree
## Plays all three seasons through their screens, by its buttons, and looks for words that do not
## fit, things that cover each other and days that cannot go on.
## godot --path . --script tests/season_screens.gd -- 0|1|2 [folder for pictures] [seed] [rain|six|harvest|third]
## rain and six start with the rain, harvest and third with eight mandirigmas at the harvest.

var bad := {}
var main
var v: Village
var b: SeasonBoard
var folder := ""
var who := "0"
var taken := {}
var mode := ""


func _init() -> void:
	Tribe.saving = false
	var a := OS.get_cmdline_user_args()
	who = a[0]
	folder = a[1] if a.size() > 1 and a[1] != "-" else ""
	seed(int(a[2]) if a.size() > 2 else 3 + int(who))
	main = load("res://game.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	v = main.village
	v.set_process(false)
	b = v.season
	seed(int(a[2]) if a.size() > 2 else 3 + int(who))
	_check(b.visible and not Season.on, "the game opens with the choice")
	await _look("start")
	_tap("Begin")
	await _look("villages")
	_all("Lead this village")[int(who)].pressed.emit()
	await _look("six")
	for k in 4:
		(b.body.get_node("meet%d" % k) as Button).pressed.emit()
	await _look("three")
	_check(b.three.size() == 3, "three and no more")
	_tap("Begin Tagtanim")
	_wait(1.0)
	_check(Season.on and v.faction == int(who) and b.visible, "the first morning")
	await _look("guide")
	_tap("I understand")
	await _village()
	if a.size() > 3: # straight to the rain
		Season.s.over = true
		Season.s.honor[Season.ours()] = 9
		if a[3] == "six": # a full house, some of them from another village, and strong
			for id in Fighter.data.order:
				if Season.s.team.size() < 6 and id not in Season.s.team and not id.begins_with("datu"):
					Season.s.team.append(id)
			for id in Season.s.team:
				Tribe.of(id).level = 6
				for n in 12: # sure to win, to see what follows
					Tribe.of(id).gift = Tribe.of(id).get("gift", []) + [n % 4]
		b.now()
	else:
		await _days()
	mode = a[3] if a.size() > 3 else ""
	await _look("standings")
	_tap("Begin Tag-ulan")
	_wait(1.0)
	_check(Season.rains() and b.visible, "the rain begins")
	await _look("guide")
	_tap("I understand")
	Season.s.food = 12 if a.size() > 3 and int(who) == 1 else int(Season.s.food)
	if mode in ["harvest", "third"]:
		Season.s.over = true
		for id in Fighter.data.order:
			if Season.s.team.size() < 8 and id not in Season.s.team and not id.begins_with("datu"):
				Season.s.team.append(id)
		for id in Season.s.team:
			Tribe.of(id).level = 5
		Season.s.honor = [2, 2, 2] if mode == "third" else [22, 22, 22]
		b.now()
	else:
		await _days()
	await _look("standings")
	_check(Season.s.over and not Season.free_day(), "the season ends")
	_tap("Begin Tag-ani")
	_wait(1.0)
	_check(Season.harvest() and b.visible, "the harvest begins")
	await _look("guide")
	_tap("I understand")
	await _village()
	await _days()
	_check(Season.s.over and Season.s.ending != "", "the year ends")
	await _look("ending " + Season.s.ending)
	for e in SeasonBoard.ENDINGS: # every way it can end fits the page
		var real: String = Season.s.ending
		Season.s.ending = e
		b.ending()
		await _look("ending " + e)
		Season.s.ending = real
	b.now()
	await _village()
	_tap("Walk around the village")
	b.errand("farm")
	_check(b.visible and Season.s.over, "no more errands afterwards")
	_tap("Begin year 2")
	_wait(1.0)
	_check(Season.s.year == 2 and Season.s.day == 1 and b.visible and Season.s.honor[int(who)] == 0, "a new year")
	await _look("guide year 2")
	_tap("I understand")
	await _look("day1 year 2")
	await _village()
	b.start()
	await _look("start again")
	_tap("Quick Fight")
	_wait(0.3)
	_check(not Season.on and v.arena_button.text == "Arena" and v.trainees.size() == 2, "Quick Fight as before")
	v.choice.open()
	for k in bad:
		print("PROBLEM ", k)
	print("season screens %s, honor %s, team %d, problems %d" % [who, Season.s.honor, Season.s.team.size(), bad.size()])
	quit()


## One season, from its first morning to its feast.
func _days() -> void:
	var turns := 0
	while not Season.s.over and turns < 30:
		turns += 1
		b.now()
		if Season.feast_day() and Season.rains():
			await _look("share")
			while not _all("Less")[0].disabled and randf() < 0.7:
				_tap("Less")
			await _look("share less")
			_tap("Lay the table")
		if Season.feast_day() and Season.harvest():
			await _look("last table")
			_tap("Lay the table")
			if not Season.s.final.opened:
				await _look("opening")
				await _send()
				await _fight()
				_check(Season.feast_day() and b.visible, "the evening goes on")
			if Season.s.final.side < 0:
				await _look("sides")
				(b.body.get_node("side%d" % (randi() % 2)) as Button).pressed.emit()
			await _look("support")
			for k in 3:
				(b.body.get_node("beside%d" % k) as Button).pressed.emit()
			await _look("two chosen")
			_check(b.beside.size() == 2, "two and no more")
			_tap("Into the ring")
			await _fight()
			continue
		if Season.feast_day():
			await _look("feast")
			await _send()
			await _fight()
			if Season.s.after:
				await _look("who eats first")
				(b.body.get_node("first%d" % (randi() % 3)) as Button).pressed.emit()
				_wait(1.0)
			continue
		while Season.s.trouble or Season.s.story:
			await _look(Season.s.trouble if Season.s.trouble else Season.s.story.kind)
			var first: Button = b.body.get_node("answer0")
			(b.body.get_node("answer1") if first.disabled or randf() < 0.4 else first).pressed.emit()
		if Season.s.day in [2, 5] and Season.s.offers: # so that every run sees one
			Season.s.offers[0].death = true
		await _look("day%d" % Season.s.day)
		if Season.rains():
			await _village_sky()
			if not Season.storm() and Care.gold >= Season.rice() and randf() < 0.4:
				var had: int = Season.s.food
				_all("Food, %d gold" % Season.rice() if Season.s.guest else "Buy 1 food, %d gold" % Season.rice())[0].pressed.emit()
				_check(Season.s.food == had + 1, "buying food")
		var forge: Button = b.body.get_node_or_null("smith")
		if forge and randf() < 0.4:
			forge.pressed.emit()
			await _look("smith early")
			_tap("Back")
		if Season.harvest() and randf() < 0.6:
			(b.body.get_node("aside0") as Button).pressed.emit()
			await _look("rice")
			var could := _all("Sell 1, +%d gold" % Season.worth())[0] as Button
			if not could.disabled:
				could.pressed.emit()
			for k in 2:
				var send: Button = b.body.get_node("send%d" % k)
				if not send.disabled:
					send.pressed.emit()
			await _look("rice after")
			_tap("Back")
			(b.body.get_node("aside1") as Button).pressed.emit()
			await _look("smith")
			for n in 3:
				var better: Button = b.body.get_node_or_null("forge%d_%d" % [n, n % 2])
				if better and not better.disabled:
					better.pressed.emit()
			await _look("smith after")
			_tap("Back")
		if Season.s.day == 4 and Season.s.season == 0 and Season.s.team.size() < Season.most() and not Season.s.visited: # so that every run meets one
			Season.s.honor[Season.ours()] = 6
			Season._visits()
			b.now()
			await _look("someone came")
		if Season.s.guest:
			await _rooms()
			b.visitor()
			await _look("visitor")
			_tap("Welcome them")
			_wait(1.0)
			var newest: String = Season.s.team[-1]
			_check(v.folk.any(func(one): return one.id == newest) or v.trainees.any(func(t): return t.f.id == newest) or Care.is_hurt(newest), "they live here")
			b.now()
		var day: int = Season.s.day
		if Season.s.offers and Season.can_fight() and not Season.storm() and randf() < 0.7:
			(b.body.get_node("who_fight") as Button).pressed.emit()
			await _look("messengers%d" % Season.s.offers.size())
			if Season.s.offers.size() == 3:
				_all("Say no")[0].pressed.emit()
				await _look("after a no")
			var yes := _all("Accept").filter(func(x): return not x.disabled)
			if yes.is_empty():
				_tap("The day")
			else:
				yes[0].pressed.emit()
				await _look("send")
				var bet: Button = b.body.get_node_or_null("stake")
				_check((bet != null) == Season.harvest(), "staking only at the harvest")
				if bet and not bet.disabled and randf() < 0.6:
					bet.pressed.emit()
					await _look("staked")
				await _send()
				_check(Season.s.plan.fight != "", "agreed, and still planning")
				await _look("planned")
				if randf() < 0.2:
					(b.body.get_node("who_fight") as Button).pressed.emit()
					await _look("agreed")
					_tap("Call it off")
					_check(Season.s.plan.fight == "", "called off")
					_tap("The day")
		var things: Array = ["fight", "train", "farm", "fish", "rest"].map(func(k): return b.body.get_node_or_null("thing_" + k)).filter(func(t): return t and not t.disabled and (t.name != "thing_fight" or Season.s.plan.fight))
		if things:
			var which: Button = things.pick_random()
			var what := which.name.trim_prefix("thing_")
			which.pressed.emit()
			if what == "train":
				b.errand("train")
				await _look("who gets the most")
				var yard: Button = b.body.get_node("yard")
				if not yard.disabled and randf() < 0.5:
					yard.pressed.emit()
					await _look("better yard")
				var today_: int = Season.s.day
				await _send()
				_check(Season.s.day == today_ and b.visible, "choosing somebody does not end the day")
			_check(Season.s.plan.focus == what, "most effort on " + what)
			await _look("most " + what)
		var arena: bool = Season.s.plan.fight != ""
		(b.body.get_node("begin") as Button).pressed.emit()
		await _look("proceed" + (" arena" if arena else ""))
		(b.body.get_node("proceed") as Button).pressed.emit()
		if arena:
			await _fight()
		_wait(1.0)
		if day == 3 or day == 6:
			await _village()
		_check(Season.s.day == day + 1, "day %d ended" % day)
	b.now()


## Words whose gaps were never filled in.
func _gaps(from: Node) -> void:
	for l in from.find_children("*", "Label", true, false) + from.find_children("*", "Button", true, false):
		_check(not l.text.replace("% death risk", "").replace("% risk of death", "").contains("%"), "unfinished words: " + l.text)


func _check(ok: bool, what: String) -> void:
	if not ok:
		bad[what] = true


func _wait(seconds: float) -> void:
	for i in int(seconds * 60):
		v.step(1.0 / 60)


func _all(words: String) -> Array:
	return b.body.get_children().filter(func(c): return c is Button and c.text == words)


func _tap(words: String) -> void:
	var found := _all(words)
	_check(found.size() > 0 and not found[0].disabled, "no button '%s'" % words)
	if found:
		found[0].pressed.emit()


func _send() -> void:
	for n in 9:
		var c: Button = b.body.get_node_or_null("card%d" % n)
		if c and not c.disabled:
			c.pressed.emit()
			await _look("compared") # shown before a fight, not before training
			if main.matchup.visible:
				_check(main.matchup.body.get_node_or_null("agree") != null, "both are compared first")
				(main.matchup.body.get_node("agree") as Button).pressed.emit()
			return
	_check(false, "nobody to send")


func _fight() -> void:
	_check(not v.visible and Season.s.fight, "the arena")
	_check(["fight", "random", "village", "tribe", "help"].all(func(id): return not main.buttons[id].visible), "only the fight that was agreed")
	var t := 0
	while not main.ended and t < 20000:
		main._process(1.0 / 20)
		if main.matchup.visible:
			await _look("face to face")
			_check(main.time == 0, "the fight waits")
			(main.matchup.body.get_node("begin") as Button).pressed.emit()
		t += 1
		if t % 20 == 10 and t < 200:
			await _picture("fighting%s %d" % [" in mud" if Season.mud() else "", t])
	await _picture("fight %s" % ("won" if main.buttons.help.visible else "lost"))
	_check(main.buttons.help.visible or main.buttons.home.visible, "an answer is asked")
	var words: String = main.message.text
	main.buttons.replay.pressed.emit()
	while not main.ended and t < 40000:
		main._process(1.0 / 20)
		t += 1
	_check(main.message.text == words and Season.s.after, "a replay changes nothing")
	if main.buttons.home.text == "Choose who eats first":
		main.buttons.home.pressed.emit()
	elif main.buttons.help.visible:
		main.buttons[["help", "boast"].pick_random()].pressed.emit()
	else:
		main.buttons.home.pressed.emit()
	_check(v.visible and b.visible, "home again")
	if Season.s.after.has("dead") and not Season.s.after.won:
		var gone: String = Season.s.after.dead
		await _look("farewell")
		_tap("Say farewell")
		_wait(1.0)
		_check(not gone in Season.s.team and Season.s.team.size() >= 3 and not v.folk.any(func(one): return one.id == gone), "nobody walks after a burial")
		if _all("Memory"):
			_tap("Memory")
			await _look("memory%d" % Season.s.fallen.size())
			_tap("Back")


## Both houses, with the visitor in one and the hurt in the other.
func _rooms() -> void:
	b.hide()
	for room in ["requests", "healer"]:
		v._step_in(room)
		_wait(0.5)
		if room == "requests":
			_check(v.folk.any(func(one): return one.id == Season.s.guest.id), "the visitor waits inside")
		for one in v.folk:
			v.datu.position = one.position + Vector2(0, 40)
			v._look_around()
			_check(v.prompt.visible, "a word with %s inside" % one.id)
		await _picture(room)
		if room == "healer":
			v._see_patients()
			await _picture("patients")
			v.infirmary.hide()
		v._step_out()
		_wait(1.5)
	b.now()


## The village under each kind of sky.
func _village_sky() -> void:
	b.hide()
	_wait(1.0)
	await _picture("village " + Season.SKIES[Season.sky()])
	for who_ in v.folk: # nobody speaks of sunshine
		v._talk(who_)
		_check(who_.said != "", "%s has something to say" % who_.id)
		if who_.title in ["Elder", "Fisher"]:
			_check(who_.said in v._wet_words(who_) or who_.said == v.news, "%s speaks of the weather" % who_.title)
			v.datu.position = who_.position + Vector2(26, 0)
			_wait(0.1)
			await _picture("%s %d" % [who_.title, Season.s.day])
	v._stop_talking()
	b.now()


func _village() -> void:
	b.hide()
	_wait(1.0)
	_check(v.folk.filter(func(one): return one.title != "").size() >= (1 if Season.rains() else 3), "ordinary people")
	for one in v.folk:
		v.datu.position = one.position + Vector2(0, 30)
		v._talk(one)
		v._look_around()
		_check(one.said != "" and v.prompt.visible, "talking with " + one.id)
		v._stop_talking()
	v.datu.position = v._vec(v.layout.spawn)
	for i in 1500:
		v.step(1.0 / 60)
		for one in v.folk:
			_check(v.open_at(one.position), one.id + " is inside something")
	await _picture("village day%d" % Season.s.day)
	for i in v.ui.get_child_count():
		for j in range(i + 1, v.ui.get_child_count()):
			var p: Control = v.ui.get_child(i)
			var q: Control = v.ui.get_child(j)
			_check(not (p.visible and q.visible and p.get_global_rect().intersects(q.get_global_rect())), "on the screen %s covers %s" % [q.get_global_rect(), p.get_global_rect()])


## Where the words of a label really are.
func _ink(l: Label) -> Rect2:
	var font := l.get_theme_font("font")
	var size_ := l.get_theme_font_size("font_size")
	var wide := minf(l.size.x, font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, size_).x)
	var at := l.get_global_rect().position
	at.x += (l.size.x - wide) * [0.0, 0.5, 1.0][l.horizontal_alignment]
	return Rect2(at + Vector2(0, 3), Vector2(wide, l.get_line_count() * l.get_line_height() - 6))


func _look(name_: String) -> void:
	await process_frame
	var things := []
	var over: bool = main.matchup.visible
	var on: Control = main.matchup.body if over else b.body
	var board := Rect2(20, 16, 1240, 688) if over else SeasonBoard.BOX
	for c in on.get_children():
		if c is Button:
			things.append([c.get_global_rect(), "'%s'" % c.text])
			var wide: float = c.get_theme_font("font").get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x
			_check(wide < c.size.x - 12, "%s: '%s' is too long for its button" % [name_, c.text])
			for l in c.get_children():
				if l is Label:
					_check(c.get_global_rect().grow(-4).encloses(_ink(l)), "%s: '%s' leaves its button" % [name_, l.text])
	for c in on.get_children():
		if c is Label and c.text:
			var box := _ink(c)
			if not things.any(func(t): return t[0].encloses(box) and t[1] == "''"):
				things.append([box, "'%s'" % c.text])
			_check(board.grow(-18).encloses(box), "%s: '%s' leaves the board" % [name_, c.text])
	for i in things.size():
		for j in range(i + 1, things.size()):
			_check(not things[i][0].intersects(things[j][0]), "%s: %s covers %s" % [name_, things[i][1], things[j][1]])
	_gaps(v)
	_gaps(main.hud)
	await _picture(name_)


func _picture(name_: String) -> void:
	if folder == "" or taken.has(name_ + str(Season.s.get("season"))):
		return
	taken[name_ + str(Season.s.get("season"))] = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s%s_%s.png" % [folder, ["s", "r", "h"][Season.s.season] if Season.on else "s", who, name_.replace(" ", "_")])
