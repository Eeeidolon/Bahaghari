extends SceneTree
## The rules of both seasons, then whole years so far played by four kinds of player: nobody gets stuck,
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
		_rain()
		_saves()
	for style in ["careful", "bold", "proud", "careless"]:
		_seasons(style, int(a[1]) if a.size() > 1 else 60)
	print("fights that looked good, even, risky were won: ", range(3).map(func(k): return "%d%% of %d" % [100 * looked[k][1] / maxi(1, looked[k][0] + looked[k][1]), looked[k][0] + looked[k][1]]))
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
	s.faction = 1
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
	_damage()
	Season.restore()
	var older: Dictionary = JSON.parse_string(JSON.stringify(Season.s))
	for key in Season._extra():
		older.erase(key)
	Tribe.put(Season.KEY, JSON.stringify(older))
	Season.restore()
	_check(Season.exists() and Season.s.get("season") == 0, "a campaign from before the rain")
	Season.s.over = true
	Season.begin_rain()
	Tribe.of(Season.s.team[0]).gift = [2, 3]
	Tribe.save()
	Season.play(true)
	_check(Tribe.of(Season.s.team[0]).get("gift") == [2, 3], "a gift is kept")
	Season.s.trouble = "river"
	Season.s.from = 1
	Season.s.story = {"kind": "sneak", "id": Season.s.team[1]}
	Season.s.guest = {"id": Season.s.rivals[2][1], "from": 2}
	Season.save()
	_damage()
	Season.restore()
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


## One thing missing or wrong at a time.
func _damage() -> void:
	var whole: Dictionary = JSON.parse_string(JSON.stringify(Season.s))
	Season.restore()
	_check(Season.exists(), "an undamaged season")
	for key in whole:
		if key == "table":
			continue
		for wrong in [null, "x", [], {"a": 1}, -1, 99, [1, "b", null]]:
			var broken := whole.duplicate(true)
			broken[key] = wrong
			Tribe.put(Season.KEY, JSON.stringify(broken))
			Season.restore()
			if Season.exists():
				var fine: bool = key in ["food", "refused"] and wrong is int and wrong >= 0 or wrong is Array and wrong.is_empty() and key in ["offers", "news", "troubles", "stories"]
				fine = fine or key in ["bought", "wet"] and wrong is int and wrong >= 0 or key == "from" and wrong is int and whole.trouble == "" or key == "weather" and wrong is Array and wrong.is_empty() and whole.season == 0
				_check(fine, "damaged %s: %s" % [key, wrong])
	Tribe.put(Season.KEY, JSON.stringify(whole))


func _rain() -> void:
	var good := func(): return 0.99
	Season.begin(1, Season.six(1).slice(0, 3))
	Season.s.food = 5
	Season.s.over = true
	Care.hurt = {Season.s.team[0]: {"type": "serious", "days": 5, "turn": 0}}
	Season.begin_rain()
	var s := Season.s
	_check(s.season == 1 and s.day == 1 and s.food == 7 and Care.hurt.is_empty() and s.offers.size() == 2, "the rain begins")
	for k in 200:
		var w := Season._skies()
		_check(w.size() == 9 and w[0] == 0 and w[8] == 1 and w.count(2) in [1, 2] and w.has(1) and not range(8).any(func(d): return w[d] == 2 and w[d + 1] == 2), "the weather %s" % [w])
	# Eating, hunger and what it does.
	s.weather = [0, 0, 0, 0, 0, 0, 0, 0, 1]
	Season.train(s.team[0])
	_check(s.food == 6 and not s.hungry, "one food a night")
	s.food = 0
	s.story = {}
	Season.train(s.team[0])
	_check(s.hungry and not Season.beds_help() and Season.advice()[0][0], "hunger, and a warning")
	s.food = 2
	s.story = {}
	Season.train(s.team[0])
	_check(not s.hungry and s.food == 1, "fed again")
	# The farm and the river by weather.
	_check([0, 1, 2].map(func(w): s.weather[s.day - 1] = w; return Season.crop()) == [1, 0, 0], "the farm in the rain")
	# Storms: nobody waits in vain, no fights.
	s.story = {}
	s.day = 3
	s.weather = [0, 0, 2, 0, 1, 0, 0, 0, 1]
	s.offers = [{"from": 0, "foe": s.rivals[0][0], "grade": 0, "left": 1}]
	Season.rest()
	_check(s.offers.size() >= 1 and s.offers[0].left == 1, "messengers sit out the storm")
	for what in ["river", "roof", "travelers", "field"]:
		for yes in [true, false]:
			s.trouble = what
			s.from = 0
			s.food = 6
			s.guest = {}
			Care.gold = 50
			Care.hurt = {}
			_check(not Season.free_day() and Season.can_help(), "the storm asks first")
			Season.settle(yes)
			_check(s.trouble == "", what)
	_check(s.wet == 3 and not Season.beds_help(), "wet beds")
	# Stories leave something behind.
	var id: String = s.team[0]
	var own := Tribe.attributes(id, Tribe.kind(id), false)
	s.story = {"kind": "sneak", "id": id}
	Season.hear(false)
	_check(Tribe.attributes(id, Tribe.kind(id), false)[3] == own[3] + 1, "a promise")
	s.story = {"kind": "teacher", "id": id}
	Season.hear(true)
	_check(not id in Season.fit() and Season.lesson() == 26, "a teacher")
	s.teacher = ""
	# A beaten rival who joins, and is one of yours in every way.
	var foe: String = s.rivals[0][1]
	s.guest = {"id": foe, "from": 0}
	s.bond[0] = 3
	Season.welcome(true)
	_check(foe in s.team and not foe in s.rivals[0] and s.rivals[0].size() == 3 and s.bond[0] == 1, "a rival joins")
	Care.hurt = {foe: {"type": "minor", "days": 4, "turn": 0}}
	s.wet = 0
	_check(foe in Care.patients(1) and Care.in_bed(foe), "and gets a bed here")
	# Mud changes the odds.
	Care.hurt = {}
	for pair in [["heavy", "archer"], ["shield", "brawler"], ["staff", "skirmisher"]]:
		var won := [0, 0]
		for k in 300:
			for wet in 2:
				var men: Array = pair.map(func(t): return {"name": t, "type": t, "personality": 1, "stance": "balanced", "mud": wet == 1})
				won[wet] += int(BoutSim.new(men, k * 13 + 1).simulate().winner == 0)
		print("%s against %s: %d%%, in the mud %d%%" % [pair[0], pair[1], won[0] / 3, won[1] / 3])
		_check(won[1] > won[0], "mud helps the steady")
	# The shared table.
	s.food = 5
	_check([0, 2, 3, 4, 5].map(Season.shared) == [-1, 0, 1, 1, 3], "what a share is worth")


static func sheet(id: String, force := 1.0) -> Dictionary:
	var more := {"force": force, "mud": Season.mud()}
	if id.begins_with("datu"):
		return {"name": id, "type": "blade", "isDatu": true, "faction": "olive-rattan", "personality": 1, "stance": "balanced", "leads": Tribe.attributes(id, "blade", true), "skills": Tribe.skills(id)}.merged(more)
	var t := Tribe.kind(id)
	return {"name": id, "type": t, "personality": 1, "stance": "balanced", "attributes": Tribe.attributes(id, t, false), "skills": Tribe.skills(id), "hurt": Care.is_hurt(id)}.merged(more)


func _spend(id: String) -> void:
	while Tribe.points(id) > 0:
		Tribe.learn(id, Tribe.nodes().filter(func(n): return Tribe.blocked(id, n) == "").pick_random())


var looked := [[0, 0], [0, 0], [0, 0]]


func _bout(style: String) -> void:
	var s := Season.s
	var f: Dictionary = s.fight
	if style != "careless":
		_spend(f.id)
	var look := Season.outlook(f.id, f)
	var r: Dictionary = BoutSim.new([sheet(f.id, Season.HUNGRY if s.hungry else 1.0), sheet(f.foe, Season.FORCE[f.grade])], f.seed).simulate()
	var won: bool = r.winner == 0
	if not f.id.begins_with("datu"):
		looked[look][int(won)] += 1
	tally[f.grade if not f.feast else 3][int(won)] += 1
	var how: String = "decision"
	for e in r.events:
		if e.effect in ["killed", "fatal", "spared"]:
			how = e.effect
	Season.fought(won, how, randf)
	Season.xp(f.id, won)
	if f.feast and s.season == 1 and won:
		Season.answer(["own", "theirs", "children"].pick_random())
	else:
		Season.answer(("boast" if style == "proud" or style == "careless" and randf() < 0.5 else "help") if won else "")


var tally := []


func _seasons(style: String, many: int) -> void:
	var sums := []
	var tallies := []
	for part in 2:
		sums.append({"first": 0, "last": 0, "honor": 0, "theirs": 0, "fights": 0, "team": 0, "gold": 0, "level": 0, "food": 0, "hurt days": 0, "hungry": 0, "refused": 0, "friends": 0})
		tallies.append([[0, 0], [0, 0], [0, 0], [0, 0]])
	for n in many:
		Season.begin(n % 3, Season.six(n % 3).slice(0, 3))
		for part in 2:
			if part:
				Season.begin_rain()
			tally = tallies[part]
			_play(style, sums[part], n)
	for part in 2:
		var words := []
		for key in sums[part]:
			words.append("%s %.1f" % [key, (100.0 if key in ["first", "last"] else 1.0) * sums[part][key] / many])
		print("%-9s %s %s   won: %s" % [style, Season.SEASONS[part], ", ".join(words), range(4).map(func(g): return "%s %d%%" % [["easy", "even", "hard", "feast"][g], 100 * tallies[part][g][1] / maxi(1, tallies[part][g][0] + tallies[part][g][1])])])


func _play(style: String, sum: Dictionary, n: int) -> void:
	var s := Season.s
	var turns := 0
	while not s.over and turns < 40:
		turns += 1
		sum["hurt days"] += s.team.filter(Care.is_hurt).size()
		sum.hungry += int(s.hungry)
		Season.advice()
		if s.trouble:
			Season.settle(Season.can_help() and style in ["careful", "bold"])
		if s.story:
			Season.hear(randf() < 0.5)
		if s.guest:
			Season.welcome(true)
		var well: Array = Season.fit().filter(func(id): return not Care.is_hurt(id))
		var rank := func(id): return Tribe.of(id).level * 2 + (2 * Season.footing(id) if Season.mud() else 0)
		well.sort_custom(func(p, q): return rank.call(p) > rank.call(q))
		if Season.feast_day():
			Season.table(s.food if style in ["careful", "bold"] else 2)
			Season.feast_fight(well[0] if well else Season.can_fight()[0])
			_bout(style)
			continue
		_check(Season.free_day(), "a day with nothing to do")
		if Care.gold >= Care.price(s.faction) and style == "careful" and Care.beds[s.faction] < 3:
			Care.add_bed(s.faction)
		while Season.rains() and style != "careless" and s.food < (8 if s.day == Season.DAYS else 2) * Season.eats() and Season.rice() <= 26 and Season.buy():
			pass
		var able := Season.can_fight()
		var top: int = {"careful": 1, "bold": 2, "proud": 2, "careless": 2}[style]
		var pick := -1
		for k in s.offers.size():
			if s.offers[k].grade <= top and (pick < 0 or s.offers[k].grade > s.offers[pick].grade):
				pick = k
		var storm := Season.storm()
		var get_food := func():
			if Season.rains() and Season.crop() < 2:
				Season.fish()
			else:
				Season.farm()
		var fight := func(id: String):
			Season.accept(pick, id)
			sum.fights += 1
			_bout(style)
		if storm:
			if well.size() < 2 or style == "careless":
				Season.rest()
			else:
				Season.train(well[-1])
		elif style == "careless":
			var x := randi() % 4
			if x == 0 and pick >= 0 and able:
				fight.call(able.pick_random())
			elif x == 1:
				Season.rest()
			elif x == 2:
				Season.train(s.team.pick_random())
			else:
				get_food.call()
		elif Season.rains() and s.food < 2 * Season.eats():
			get_food.call()
		elif pick >= 0 and well and not (s.food < 6 and s.day >= 7):
			fight.call(well[0])
		elif s.food < 6:
			get_food.call()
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
