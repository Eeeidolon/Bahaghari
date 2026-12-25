extends SceneTree
## Tagtanim's rules, then whole seasons played by four kinds of player: nobody gets stuck,
## and honor and gold come out sensibly. A part number gives other seasons.
## godot --headless --path . --script tests/season.gd -- [part] [seasons]

var failed := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAILED ", what)


func _init() -> void:
	Tribe.saving = false
	Fighter.data = JSON.parse_string(FileAccess.get_file_as_string("res://art/parts.json"))
	Season.names = load("res://scripts/main.gd").NAMES
	Season.factions = ["Olive Rattan", "Indigo Clay", "Rust Sand"]
	Care.on = true
	var a := OS.get_cmdline_user_args()
	var part := int(a[0]) if a else 0
	seed(part * 1000 + 5)
	if part == 0:
		_rules()
		_saves()
	for style in ["careful", "bold", "proud", "careless"]:
		_seasons(style, int(a[1]) if a.size() > 1 else 60)
	print("season checked, failures ", failed)
	quit()


func _rules() -> void:
	var good := func(): return 0.99
	var bad := func(): return 0.0
	var six := Season.six(0)
	var kinds := {}
	for id in six:
		kinds[Tribe.kind(id)] = true
	_check(kinds.size() == 6 and six.all(func(id): return Lodge.faction_of(id) == 0), "six of different classes")
	Season.begin(0, six.slice(0, 3))
	var s := Season.s
	_check(s.day == 1 and s.offers.size() == 2 and s.offers[0].from != 0 and s.offers[0].foe != s.offers[1].foe and s.offers[0].grade == 0, "two messengers on the first day, one easy")
	# A win: honor, gold, and help afterwards.
	s.offers = [{"from": 1, "foe": s.rivals[1][0], "grade": 1, "left": 3}, {"from": 2, "foe": s.rivals[2][0], "grade": 2, "left": 3}, {"from": 2, "foe": s.rivals[2][1], "grade": 0, "left": 1}]
	Season.accept(0, s.team[0])
	_check(s.fight.id == s.team[0] and s.offers.size() == 2 and not Season.free_day() and Tribe.points(s.fight.foe) == 0, "stepping in")
	Season.fought(true, "spared", good)
	_check(s.honor[0] == 2 and Care.gold == 40 + 15 and not s.after.is_empty() and Care.hurt.is_empty(), "an even win")
	Season.answer("help")
	_check(s.honor[0] == 3 and Season.friend(1) and s.day == 2 and s.after.is_empty(), "helping up")
	_check(s.refused == 1 and s.honor[0] == 3 and not s.offers.any(func(o): return o.left < 1), "a messenger who waited in vain, the first is free")
	# A hard loss: courage, and a serious injury. Easy fights never cause one.
	s.offers = [{"from": 2, "foe": s.rivals[2][0], "grade": 2, "left": 3}, {"from": 2, "foe": s.rivals[2][1], "grade": 0, "left": 3}, {"from": 2, "foe": s.rivals[2][2], "grade": 0, "left": 3}]
	Season.accept(0, s.team[1])
	Season.fought(false, "killed", bad)
	_check(s.honor[0] == 4 and Care.unfit(s.team[1]) and not s.team[1] in Season.can_fight(), "a brave loss")
	Season.answer("")
	Season.accept(0, s.team[2])
	Season.fought(false, "killed", bad)
	_check(s.honor[0] == 4 and Care.hurt[s.team[2]].type == "minor", "an easy fight only bruises")
	Season.answer("")
	# The Datu, once. Then a boast, and a grudge that is worth more.
	s.offers = [{"from": 2, "foe": s.rivals[2][2], "grade": 0, "left": 3}]
	_check(Season.datu() in Season.can_fight(), "the Datu may")
	Season.accept(0, "datu-0")
	Season.fought(true, "spared", bad)
	_check(not Care.is_hurt("datu-0") and not "datu-0" in Season.can_fight(), "but only once")
	var gold := Care.gold
	Season.answer("boast")
	_check(Care.gold == gold + 10 and Season.grudge(2) and Season.prize({"from": 2, "grade": 1}) == 3, "boasting")
	# Refusing again costs honor, unless everyone is hurt.
	s.offers = [{"from": 1, "foe": s.rivals[1][0], "grade": 0, "left": 1}]
	var honor: int = s.honor[0]
	for id in s.team:
		Care.hurt[id] = {"type": "serious", "days": 3, "turn": 0}
	Season.farm()
	_check(s.honor[0] == honor and s.offers[0].left == 1 and s.food >= 5, "the messengers wait for the hurt; Olive's farm gives 3")
	Season.refuse(0)
	_check(s.honor[0] == honor - 1, "the second no costs")
	var days: int = Care.hurt[s.team[0]].days
	Season.rest()
	_check(not Care.hurt.has(s.team[0]) or Care.hurt[s.team[0]].days <= days - 4, "resting heals twice")
	# The other strengths.
	Care.hurt = {"indigo-clay-blade-a": {"type": "serious", "days": 3, "turn": 0}, "indigo-clay-blade-b": {"type": "serious", "days": 3, "turn": 0}}
	Care.end_day([])
	_check(Care.hurt["indigo-clay-blade-b"].days == 1, "Indigo heals faster")
	Season.on = false
	_check(Care._pace("indigo-clay-blade-b", false) == 1, "but not in Quick Fight")
	Season.begin(2, Season.six(2).slice(0, 3))
	_check(Season.crop() == 2, "Rust's farm gives 2")
	Season.s.offers = [{"from": 0, "foe": Season.s.rivals[0][0], "grade": 1, "left": 3}]
	Season.accept(0, Season.s.team[0])
	Season.fought(true, "spared", good)
	_check(Care.gold == 40 + 19, "Rust's crowd pays more, %d" % Care.gold)


func _saves() -> void:
	var keys := [Season.KEY, Tribe.KEY, Care.KEY, Tribe.KEY + "-season", Care.KEY + "-season"]
	var was := keys.map(Tribe.take)
	Tribe.saving = true
	Season.on = false
	Tribe.book = ""
	Tribe.folk = {"olive-rattan-blade-a": {"level": 6, "xp": 3, "learned": {}}}
	Care.fresh()
	Care.gold = 99
	Tribe.save()
	Care.save()
	Season.begin(0, ["olive-rattan-blade-a", "olive-rattan-archer-b", "olive-rattan-staff-a"])
	_check(Tribe.of("olive-rattan-blade-a").level == 1 and Care.gold == 40, "everyone starts again")
	Season.train("olive-rattan-blade-a")
	Season.train("olive-rattan-blade-a")
	Season.s.offers = [{"from": 1, "foe": Season.s.rivals[1][0], "grade": 1, "left": 3}]
	Season.accept(0, "olive-rattan-blade-a")
	var before := JSON.stringify(Season.s)
	Season.play(false)
	_check(Tribe.of("olive-rattan-blade-a").level == 6 and Care.gold == 99, "Quick Fight as it was")
	Season.s = {}
	Season.restore()
	Season.play(true)
	_check(JSON.stringify(Season.s) == before and Season.s.day is int and Season.s.offers.is_empty() and Tribe.of("olive-rattan-blade-a").level == 2 and Care.gold == 40, "and the campaign, in the middle of a fight")
	Season.fought(true, "spared", func(): return 0.99)
	before = JSON.stringify(Season.s)
	Season.restore()
	_check(JSON.stringify(Season.s) == before, "and before the answer to the crowd")
	Season.answer("help")
	var whole: Dictionary = JSON.parse_string(JSON.stringify(Season.s))
	Season.restore()
	_check(Season.exists(), "a normal day")
	for key in whole: # one thing missing or wrong at a time
		if key == "table":
			continue
		for wrong in [null, "x", [], {"a": 1}, -1, 99, [1, "b", null]]:
			var broken := whole.duplicate(true)
			broken[key] = wrong
			Tribe.put(Season.KEY, JSON.stringify(broken))
			Season.restore()
			if Season.exists():
				var fine: bool = key in ["food", "refused"] and wrong is int or wrong is Array and wrong.is_empty() and key in ["offers", "news"]
				_check(fine, "damaged %s: %s" % [key, wrong])
	for words in ["nonsense", "[]", "{}", "null"]:
		Tribe.put(Season.KEY, words)
		Season.restore()
		_check(not Season.exists(), "damaged: " + words)
	for k in keys.size():
		if was[k] != null:
			Tribe.put(keys[k], was[k])
		elif FileAccess.file_exists(Tribe.place(keys[k])):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Tribe.place(keys[k])))
	Tribe.saving = false


static func sheet(id: String, force := 1.0) -> Dictionary:
	if id.begins_with("datu"):
		return {"name": id, "type": "blade", "isDatu": true, "faction": "olive-rattan", "personality": 1, "stance": "balanced", "leads": Tribe.attributes(id, "blade", true), "skills": Tribe.skills(id)}
	var t := Tribe.kind(id)
	return {"name": id, "type": t, "personality": 1, "stance": "balanced", "attributes": Tribe.attributes(id, t, false), "skills": Tribe.skills(id), "hurt": Care.is_hurt(id), "force": force}


func _spend(id: String) -> void:
	while Tribe.points(id) > 0:
		Tribe.learn(id, Tribe.nodes().filter(func(n): return Tribe.blocked(id, n) == "").pick_random())


func _bout(style: String) -> void:
	var f: Dictionary = Season.s.fight
	if style != "careless":
		_spend(f.id)
	var r: Dictionary = BoutSim.new([sheet(f.id), sheet(f.foe, Season.FORCE[f.grade])], f.seed).simulate()
	var won: bool = r.winner == 0
	tally[f.grade if not f.feast else 3][int(won)] += 1
	var how: String = "decision"
	for e in r.events:
		if e.effect in ["killed", "fatal", "spared"]:
			how = e.effect
	Season.fought(won, how, randf)
	Season.xp(f.id, won)
	Season.answer(("boast" if style == "proud" or style == "careless" and randf() < 0.5 else "help") if won else "")


var tally := []


func _seasons(style: String, many: int) -> void:
	tally = [[0, 0], [0, 0], [0, 0], [0, 0]]
	var sum := {"first": 0, "last": 0, "honor": 0, "theirs": 0, "fights": 0, "team": 0, "gold": 0, "level": 0, "food": 0, "hurt days": 0, "refused": 0, "friends": 0}
	for n in many:
		Season.begin(n % 3, Season.six(n % 3).slice(0, 3))
		var s := Season.s
		var turns := 0
		while not s.over and turns < 40:
			turns += 1
			sum["hurt days"] += s.team.filter(Care.is_hurt).size()
			if s.guest:
				Season.welcome(true)
			var well: Array = s.team.filter(func(id): return not Care.is_hurt(id))
			well.sort_custom(func(p, q): return Tribe.of(p).level > Tribe.of(q).level)
			if Season.feast_day():
				Season.table()
				Season.feast_fight(well[0] if well else Season.can_fight()[0])
				_bout(style)
				continue
			_check(Season.free_day(), "a day with nothing to do")
			if Care.gold >= Care.price(s.faction) and style == "careful" and Care.beds[s.faction] < 2:
				Care.add_bed(s.faction)
			var able := Season.can_fight()
			var top: int = {"careful": 1, "bold": 2, "proud": 2, "careless": 2}[style]
			var pick := -1
			for k in s.offers.size():
				if s.offers[k].grade <= top and (pick < 0 or s.offers[k].grade > s.offers[pick].grade):
					pick = k
			if style == "careless":
				[func(): Season.farm(), func(): Season.rest(), func(): Season.train(s.team.pick_random()), func():
					if pick >= 0 and able:
						Season.accept(pick, able.pick_random())
						sum.fights += 1
						_bout(style)
					else:
						Season.farm()].pick_random().call()
			elif pick >= 0 and well and not (s.food < 6 and s.day >= 7):
				Season.accept(pick, well[0])
				sum.fights += 1
				_bout(style)
			elif s.food < 6:
				Season.farm()
			elif well.size() < 2:
				Season.rest()
			else:
				Season.train(well[0])
		_check(s.over and turns <= 10, "%s season %d never ended" % [style, n])
		var order := Season.standing()
		sum.first += int(order[0] == s.faction)
		sum.last += int(order[2] == s.faction)
		sum.honor += s.honor[s.faction]
		for f in Season.others():
			sum.theirs += s.honor[f] / 2.0
			sum.friends += int(Season.friend(f))
		sum.team += s.team.size()
		sum.gold += Care.gold
		sum.food += s.food
		sum.refused += s.refused
		sum.level += s.team.map(func(id): return Tribe.of(id).level).max()
	var words := []
	for key in sum:
		words.append("%s %.1f" % [key, 100.0 * sum[key] / many] if key in ["first", "last"] else "%s %.1f" % [key, 1.0 * sum[key] / many])
	print("%-9s %s" % [style, ", ".join(words)], "   won: ", ["easy", "even", "hard", "feast"].map(func(g): return "%s %d%%" % [g, 100 * tally[["easy", "even", "hard", "feast"].find(g)][1] / maxi(1, tally[["easy", "even", "hard", "feast"].find(g)].reduce(func(p, q): return p + q))]))
