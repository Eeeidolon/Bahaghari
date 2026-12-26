extends SceneTree
## The rules of both seasons, then whole years so far played by four kinds of player: nobody gets stuck,
## and honor and gold come out sensibly. A part number gives other seasons.
## godot --headless --path . --script tests/season.gd -- [part] [seasons]

var failed := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAILED ", what)


## A day without a fight.
func _day(what: String, id := "") -> void:
	Season.call_off()
	if id:
		Season.choose_trainee(id)
	Season.s.plan.focus = what
	Season.begin_day()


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
		_plans()
		_deaths()
		_rain()
		_harvest()
		_saves()
	for style in ["careful", "bold", "proud", "careless"]:
		_seasons(style, int(a[1]) if a.size() > 1 else 60)
	print("deaths for each season, ours and theirs: ", deaths)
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
	s.fight.dies = [false, false]
	Season.fought(false, "killed", bad)
	_check(s.honor[0] == 4 and Care.unfit(s.team[1]) and not s.team[1] in Season.can_fight(), "a brave loss")
	Season.answer("")
	Season.accept(0, s.team[2])
	s.fight.dies = [false, false]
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
	_day("farm")
	_check(s.honor[0] == honor and s.offers[0].left == 1 and s.food >= 8, "the messengers wait for the hurt; Olive's farm gives 6")
	Season.refuse(0)
	_check(s.honor[0] == honor - 1, "the second no costs")
	var days: int = Care.hurt[s.team[0]].days
	_day("rest")
	_check(not Care.hurt.has(s.team[0]) or Care.hurt[s.team[0]].days <= days - 4, "resting heals twice")
	# The other strengths.
	s.faction = 1
	Care.hurt = {"indigo-clay-blade-a": {"type": "serious", "days": 3, "turn": 0}, "indigo-clay-blade-b": {"type": "serious", "days": 3, "turn": 0}}
	Care.end_day([])
	_check(Care.hurt["indigo-clay-blade-b"].days == 1, "Indigo heals faster")
	Season.on = false
	_check(Care._pace("indigo-clay-blade-b", false) == 1, "but not in Quick Fight")
	Season.begin(2, Season.six(2).slice(0, 3))
	_check(Season.crop() == 5 and Season.crop(false) == 2, "Rust's farm gives 5")
	Season.s.offers = [{"from": 0, "foe": Season.s.rivals[0][0], "grade": 1, "left": 3}]
	Season.accept(0, Season.s.team[0])
	Season.fought(true, "spared", good)
	_check(Care.gold == 40 + 19, "Rust's crowd pays more, %d" % Care.gold)


## Everything is done every day, and what gets the most effort brings more.
func _plans() -> void:
	Season.begin(1, ["indigo-clay-blade-a", "indigo-clay-heavy-a", "indigo-clay-staff-a"])
	var s := Season.s
	var xp := func(k: int): return Tribe.of(s.team[k]).xp + range(1, Tribe.of(s.team[k]).level).reduce(func(sum, l): return sum + Tribe.xp_needed(l), 0)
	s.offers = []
	Season.choose_trainee(s.team[1])
	Season.focus("farm")
	_check(not Season.begin_day() and s.day == 2 and s.food in [6 + 5 - 2, 6 + 5 - 1] and [0, 1, 2].all(func(k): return xp.call(k) == 5), "most effort on the farm, the village eats, and everyone learns")
	s.offers = []
	Season.focus("train")
	var food: int = s.food
	Season.begin_day()
	_check(s.food >= food and s.plan.train == s.team[1] and xp.call(1) == 5 + 16 and xp.call(0) == 10, "most effort on one, and the farm still feeds everyone")
	Care.gold = 100
	_check(Season.improve() and not Season.improve() and Care.gold == 40 and Season.lesson() == 20 and Season.daily() == 7, "a better yard")
	s.yard = 0
	Season.focus("rest")
	_check(s.plan.focus == "train", "nobody is hurt, so nothing to rest from")
	Season.focus("fight")
	_check(s.plan.focus == "train", "nor to fight for")
	# A fight, with the day's work around it. The fighter does not practise as well.
	for main in ["fight", "farm"]:
		s.offers = [{"from": 0, "foe": s.rivals[0][0], "grade": 0, "left": 3}, {"from": 0, "foe": s.rivals[0][1], "grade": 0, "left": 3}]
		s.fallen = []
		Care.hurt = {}
		Season.agree(1, s.team[1])
		Season.focus(main)
		_check(Season.plan().train != s.team[1] and s.plan.fight == s.rivals[0][1], "somebody else practises then")
		var gold: int = Care.gold
		var day: int = s.day
		food = s.food
		_check(Season.begin_day() and s.fight.foe == s.rivals[0][1] and s.day == day and s.plan.fight == "", "into the arena first")
		s.fight.dies = [false, false]
		Season.fought(true, "spared", func(): return 0.99)
		_check(Care.gold - gold == 10 + s.honor[1] / 2 + (Season.CHEER[0] if main == "fight" else 0), "a crowd from home")
		Season.answer("")
		_check(s.day == day + 1 and s.food >= food + Season.crop(main == "farm") - Season.eats(), "the day went on")
	# The hurt, a storm, and an offer that is gone.
	Care.hurt = {s.team[0]: {"type": "serious", "days": 9, "turn": 0}}
	Season.choose_trainee(s.team[0])
	_check(Season.plan().train != s.team[0] and Season.can_focus("rest"), "the seriously hurt do not practise")
	var pace: int = Care._pace(s.team[0], true)
	s.offers = []
	Season.focus("rest")
	Season.begin_day()
	_check(9 - Care.hurt[s.team[0]].days >= 2 * pace, "rest heals twice")
	s.offers = [{"from": 0, "foe": s.rivals[0][0], "grade": 0, "left": 3}]
	Season.agree(0, s.team[1])
	s.offers = []
	_check(Season.plan().fight == "", "nobody waits any more")
	s.erase("plan")
	s.merge(Season._extra())
	_check(Season.plan().train in s.team, "a campaign from before the plans")


func _deaths() -> void:
	var good := func(): return 0.99
	Season.begin(0, Season.six(0).slice(0, 3))
	var s := Season.s
	while People.effect(s.team[0], "risk", 1.0) != 1.0: # lucky and reckless people have their own odds
		s.team[0] = People.someone(0, "blade", randf, s.team)
	Care.lead = s.team[0]
	var one: String = s.team[0]
	var o := {"from": 1, "foe": s.rivals[1][0], "grade": 1, "left": 3}
	var deadly := o.merged({"death": true})
	_check(Season.risk(one, o) == 0.5 and Season.risk(one, deadly) == 0.8 and Season.risk("datu-0", deadly) == 0, "a beginner's risk")
	var last := 1.0
	for n in 40:
		s.bouts[one] = n
		_check(Season.risk(one, o) <= last and Season.risk(one, o) >= 0.05 and Season.risk(one, deadly) >= 0.5, "less with every fight")
		last = Season.risk(one, o)
	_check(last == 0.05, "never nothing")
	s.bouts[one] = 0
	_check(Season.prize(deadly) == 2 * Season.prize(o) and not Season.datu() in Season.can_answer(deadly) and not Season.can_stake(deadly), "to the death")
	# One of yours dies, and someone comes.
	Tribe.of(one).learned["0.0.s"] = true
	s.offers = [o.duplicate()]
	Season.accept(0, one)
	s.fight.dies = [true, false]
	Season.fought(false, "fatal", good)
	_check(Season.xp(one, false) == 0 and one in s.team and s.after.dead == one and Season._sound(JSON.parse_string(JSON.stringify(s))), "until the farewell")
	Season.answer("")
	_check(not one in s.team and s.team.size() == 3 and s.fallen.size() == 1 and s.fallen[0].fights == 1 and s.fallen[0].ours and Tribe.of(one).learned.is_empty() and Care.lead in s.team and s.day == 2, "remembered and replaced")
	# A rival dies: their village minds, unless it was agreed.
	for agreed in [false, true]:
		s.bond = [0, 0, 0]
		var foe: String = s.rivals[1][0]
		s.offers = [{"from": 1, "foe": foe, "grade": 1, "left": 3}.merged({"death": true} if agreed else {})]
		Season.accept(0, s.team[1])
		_check(s.fight.has("death") == agreed, "written down")
		s.fight.dies = [false, true]
		Season.fought(true, "fatal", good)
		Season.answer("boast")
		_check(not foe in s.rivals[1] and s.rivals[1].size() == 3 and not foe in s.boasted and s.bond[1] == (-1 if agreed else -2), "a rival is mourned")
	# A win on points kills nobody.
	s.offers = [o.merged({"foe": s.rivals[1][0]}, true)]
	Season.accept(0, s.team[2])
	s.fight.dies = [true, true]
	Season.fought(false, "decision", good)
	_check(not s.after.has("dead"), "only who falls can die")
	Season.answer("")
	s.offers = [{"from": 1, "foe": s.rivals[1][0], "grade": 1, "left": 3, "death": true}]
	var no: int = s.refused
	Season.refuse(0)
	_check(s.refused == no, "refusing death is free")
	# The rules of the fight say the same as what was written down.
	var ends := {}
	for n in 300:
		var a := {"name": "A", "type": "blade", "personality": 1, "stance": "balanced", "dies": n % 2 == 0}
		var b := {"name": "B", "type": "spear", "personality": 1, "stance": "balanced", "dies": n % 3 == 0}
		var r: Dictionary = BoutSim.new([a, b], n).simulate()
		ends[r.outcome] = ends.get(r.outcome, 0) + 1
		_check(r.outcome == "decision" or (r.outcome == "fatal") == [a, b][1 - r.winner].dies, "a true ending")
	print("endings ", ends)
	# Many years of dying: the villages never run dry.
	for n in 60:
		s.day = 2
		s.over = false
		s.guest = {}
		s.offers = [{"from": 1 + n % 2, "foe": s.rivals[1 + n % 2][0], "grade": 1, "left": 3}]
		s.trouble = ""
		s.story = {}
		Season.accept(0, s.team[0])
		var ours_die := n % 3 > 0
		s.fight.dies = [ours_die, not ours_die]
		Season.fought(not ours_die, "fatal", good)
		Season.answer("help" if not ours_die else "")
		var all: Array = s.team + s.rivals[1] + s.rivals[2]
		_check(s.team.size() == 3 and all.all(func(id): return all.count(id) == 1) and Season._sound(JSON.parse_string(JSON.stringify(s))), "still three, all different %d" % n)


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
	_day("train", "olive-rattan-blade-a")
	_day("train", "olive-rattan-blade-a")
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
	# In the middle of the last fight, and of a third place's evening.
	Season.s.trouble = ""
	Season.s.story = {}
	Season.s.guest = {}
	Season.s.over = true
	Season.begin_harvest()
	Season.s.day = 9
	Season.s.honor = [30, 20, 10]
	Season.last_table(0)
	Tribe.of(Season.s.team[0]).gear = {"weapon": 3, "guard": 1}
	Tribe.of(Season.s.team[0]).heir = {"weapon": "Low Tide"}
	Season.s.chest = [{"what": "weapon", "name": "Alon's Red Dawn", "kind": "blade"}]
	Season.last_fight(Season.s.team.slice(0, 2))
	before = JSON.stringify(Season.s)
	Season.save()
	_damage()
	Tribe.put(Season.KEY, before)
	Season.play(true)
	Season.restore()
	_check(JSON.stringify(Season.s) == before and Season.s.fight.foe == "datu-1" and Tribe.of(Season.s.team[0]).gear == {"weapon": 3, "guard": 1} and Tribe.of(Season.s.team[0]).heir.weapon == "Low Tide", "the last fight and the smith's work are kept")
	Season.fought(false, "spared", func(): return 0.99)
	before = JSON.stringify(Season.s)
	Season.restore()
	_check(JSON.stringify(Season.s) == before, "and the moment after it")
	Season.answer("")
	Season.restore()
	_check(Season.s.over and Season.s.ending in ["respected", "humbled"], "and the ending")
	Season.begin_year()
	Season.restore()
	_check(Season.exists() and Season.s.year == 2 and Season.s.mark != "", "and the new year")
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
				var fine: bool = key in ["food", "refused"] and wrong is int and wrong >= 0 or wrong is Array and wrong.is_empty() and key in ["offers", "news", "troubles", "stories", "gave", "boasted", "helped", "fallen", "chest"]
				fine = fine or key in ["bought", "wet", "iron", "heired"] and wrong is int and wrong >= 0 or key == "from" and wrong is int and whole.trouble == "" or key == "weather" and wrong is Array and wrong.is_empty() and whole.season != 1 or key == "year" and wrong is int and wrong == 99 and false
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
	s.weather = [0, 0, 2, 2, 0, 0, 0, 0, 1]
	_day("train", s.team[0])
	_check(s.food in [6, 7] and not s.hungry, "two food a night, one or two from the farm and the river")
	s.day = 3
	s.trouble = ""
	s.food = 0
	s.story = {}
	_day("train", s.team[0])
	s.trouble = ""
	_check(s.hungry and not Season.beds_help() and Season.advice()[0][0], "hunger, and a warning")
	s.food = 2
	s.story = {}
	s.day = 4
	_day("train", s.team[0])
	_check(not s.hungry and s.food == 1, "fed again")
	# The farm and the river by weather.
	_check([0, 1, 2].map(func(w): s.weather[s.day - 1] = w; return Season.crop()) == [3, 2, 1], "the farm in the rain")
	# Storms: nobody waits in vain, no fights.
	s.story = {}
	s.day = 3
	s.weather = [0, 0, 2, 0, 1, 0, 0, 0, 1]
	s.offers = [{"from": 0, "foe": s.rivals[0][0], "grade": 0, "left": 1}]
	_day("rest")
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


func _harvest() -> void:
	var good := func(): return 0.99
	Season.begin(0, Season.six(0).slice(0, 3))
	var s := Season.s
	s.over = true
	Season.begin_rain()
	s.over = true
	for id in s.team:
		Tribe.of(id).level = 5
	s.food = 9
	s.boasted = [s.rivals[2][1]]
	s.helped = [s.rivals[1][0]]
	s.bond = [0, 1, -1]
	Season.begin_harvest()
	_check(s.season == 2 and s.field == Season.FIELD and s.food == 9 and Tribe.of("datu-0").level == 5 and s.boasted.size() == 1 and Season.painted() < 0, "the harvest begins")
	# The field: Olive 4, one friend 1 more.
	_check(Season.crop() == 8, "hands in the field")
	_day("farm")
	_check(s.field == Season.FIELD - 8 and s.food in [15, 16] and s.day == 2 and s.story.kind == "trader", "bringing it in, and the trader")
	s.food = 14 # a friend may have sent a basket
	var honor: int = s.honor[0]
	var gold: int = Care.gold
	Season.hear(true)
	_check(Care.gold == gold + Season.BRIBE and s.honor[0] == maxi(0, honor - 3), "taking the bribe")
	Season.sell()
	_check(Care.gold == gold + Season.BRIBE + 8 and s.food == 13, "selling")
	Season.give(2)
	_check(s.bond[2] == 0 and s.food == 10 and not Season.can_give(2) and Season.can_give(1), "rice mends a grudge, once a day")
	_smith()
	_day("rest")
	_check(s.offers.any(func(o): return o.has("old") and o.foe == s.rivals[2][1]) or s.offers.size() >= Season.OPEN, "an old face is back")
	# A stake: double, or gone.
	s.honor[0] = 10
	for won in [true, false]:
		s.offers = [{"from": 1, "foe": s.rivals[1][0], "grade": 1, "left": 3}]
		s.honor[0] = 10
		s.day = 3
		s.story = {}
		s.trouble = ""
		Season.accept(0, s.team[0], true)
		Season.fought(won, "spared", good)
		_check(s.honor[0] == (14 if won else 8), "a stake, %s" % won)
		Season.answer("")
	s.honor[0] = 1
	_check(not Season.can_stake({"from": 1, "grade": 1}), "nobody stakes what they do not have")
	# The thief, and somebody's old village.
	for yes in [true, false]:
		s.trouble = "thief"
		s.from = 1
		s.food = 6
		s.bond[1] = 0
		Season.settle(yes)
		_check(s.bond[1] == (1 if yes else -1) and s.food == (4 if yes else 6), "the thief")
	# First against second; the crowd's answer still counts for how the year is remembered.
	for way in [[true, "help", "loved"], [true, "boast", "feared"], [false, "", "respected"], [false, "", "humbled"]]:
		s.merge({"day": 9, "over": false, "final": {}, "ending": "", "after": {}, "fight": {}, "food": 12, "honor": [30, 25, 10], "offers": []}, true)
		s.bond = [0, -1, 0] if way[2] in ["feared", "humbled"] else [0, 1, 0]
		var e := Season.last_table(3)
		_check(e.opened and e.side == 0 and Season.against() == 1, "the two most honored")
		Season.last_fight(s.team.slice(0, 2))
		_check(s.fight.id == "datu-0" and s.fight.foe == "datu-1" and Season.backing(0).size() == 4 and Season.backing(1).size() == 4, "with two beside each")
		Season.fought(way[0], "spared", good)
		Season.answer(way[1])
		_check(s.over and s.ending == way[2], "%s, not %s" % [way[2], s.ending])
	# Third: open the evening, stand beside one.
	s.merge({"day": 9, "over": false, "final": {}, "ending": "", "after": {}, "fight": {}, "honor": [3, 25, 30], "offers": []}, true)
	s.bond = [0, 1, 1]
	var e := Season.last_table(0)
	_check(not e.opened and e.side == -1 and e.two == [2, 1], "third place")
	Season.open_final(s.team[1])
	Season.fought(true, "spared", good)
	Season.answer("help")
	_check(not s.over and s.final.opened and Season.feast_day(), "the evening goes on")
	Season.side_with(1)
	honor = s.honor[0]
	Season.last_fight(s.team.slice(0, 2))
	_check(s.fight.id == "datu-1" and s.fight.foe == "datu-2", "their Datu, your people beside them")
	Season.fought(true, "spared", good)
	_check(s.honor[0] == honor + 3 and not s.after.won, "honor for standing there")
	Season.answer("")
	_check(s.ending == "loved", "remembered well")
	# And round again.
	Tribe.of(s.team[0]).level = 8
	Season.begin_year()
	_check(s.year == 2 and s.season == 0 and s.day == 1 and s.honor == [0, 0, 0] and s.mark == "loved" and Season.most() == 6 and Tribe.of(s.team[0]).level == 8 and Season.owned(s.team[0], "weapon") >= 1 and Season.level_of(0) == 7, "a new year")


## Points, gold, iron and luck: what each tier asks for, and what stays when someone falls.
func _smith() -> void:
	var s := Season.s
	var id: String = s.team[0]
	var had := Tribe.of(id).duplicate(true)
	var gold := Care.gold
	Tribe.of(id).learned = {}
	Tribe.of(id).gear = {}
	Care.gold = 500
	_check(not Season.can_forge(id, "weapon"), "no Fine weapon for a beginner")
	Tribe.of(id).level = 10
	var spend := func(many: int):
		while Tribe.spent(id) < many:
			Tribe.learn(id, Tribe.nodes().filter(func(n): return Tribe.blocked(id, n) == "")[0])
	spend.call(5)
	Season.forge(id, "weapon")
	_check(Season.owned(id, "weapon") == 1 and Care.gold == 460 and Tribe.arms(id) == [1, 0] and not Season.can_forge(id, "weapon"), "a Fine weapon")
	spend.call(11)
	s.iron = 0
	_check(not Season.can_forge(id, "weapon"), "no Master piece without iron")
	Season.buy_iron()
	Season.forge(id, "weapon")
	_check(Season.owned(id, "weapon") == 2 and s.iron == 0 and Care.gold == 460 - 45 - 80, "a Master weapon")
	spend.call(17)
	_check(not Season.can_forge(id, "weapon") and Season.worthy() == id, "an heirloom is not for sale")
	s.story = {"kind": "heirloom", "id": id}
	Season.hear(true)
	_check(Season.owned(id, "weapon") == 3 and Tribe.arms(id) == [3, 0] and Tribe.of(id).heir.weapon in Season.BOONS, "an heirloom")
	var boon: String = Tribe.of(id).heir.weapon
	var was := s.duplicate(true)
	s.after = {"dead": id, "by": s.rivals[1][0], "won": false, "from": 1, "foe": s.rivals[1][0], "feast": false, "fresh": []}
	Season._bury()
	_check(s.chest == [{"what": "weapon", "name": "%s's %s" % [Season.names[id], boon], "kind": Tribe.kind(id)}], "it stays when its owner falls")
	Season.s.clear()
	Season.s.merge(was)
	Tribe.folk[id] = had
	Tribe.of(id).gear = {"weapon": 1}
	Care.gold = gold


static func sheet(id: String, force := 1.0) -> Dictionary:
	var more := {"force": force, "mud": Season.mud(), "dies": Season.s.fight.dies[int(id != Season.s.fight.id)]}
	if id.begins_with("datu"):
		return {"name": id, "type": "blade", "isDatu": true, "faction": "olive-rattan", "personality": 1, "stance": "balanced", "leads": Season.backed(int(id != Season.s.fight.id), Tribe.attributes(id, "blade", true)), "skills": Tribe.skills(id)}.merged(more)
	var t := Tribe.kind(id)
	return {"name": id, "type": t, "personality": 1, "stance": "balanced", "attributes": Tribe.attributes(id, t, false), "skills": Tribe.skills(id), "arms": Tribe.arms(id), "hurt": Care.is_hurt(id)}.merged(more)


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
	var r: Dictionary = BoutSim.new([sheet(f.id, Season.HUNGRY if s.hungry else 1.0), sheet(f.foe, Season.force(f.grade))], f.seed).simulate()
	var won: bool = r.winner == 0
	if not f.id.begins_with("datu"):
		looked[look][int(won)] += 1
	tally[4 if f.has("final") else f.grade if not f.feast else 3][int(won)] += 1
	var how: String = "decision"
	for e in r.events:
		if e.effect in ["killed", "fatal", "spared"]:
			how = e.effect
	Season.fought(won, how, randf)
	deaths[mini(8, (s.year - 1) * 3 + s.season)][int(won)] += int(s.after.has("dead"))
	Season.xp(f.id, won)
	if f.feast and s.season == 1 and won:
		Season.answer(["own", "theirs", "children"].pick_random())
	else:
		Season.answer(("boast" if style == "proud" or style == "careless" and randf() < 0.5 else "help") if won else "")


var tally := []
var deaths := range(9).map(func(_k): return [0, 0])


func _seasons(style: String, many: int) -> void:
	var sums := []
	var endings := {}
	var tallies := []
	for part in 6:
		sums.append({"first": 0, "last": 0, "honor": 0, "theirs": 0, "fights": 0, "team": 0, "gold": 0, "level": 0, "food": 0, "hurt days": 0, "hungry": 0, "refused": 0, "friends": 0})
		tallies.append([[0, 0], [0, 0], [0, 0], [0, 0], [0, 0]])
	for n in many:
		Season.begin(n % 3, Season.six(n % 3).slice(0, 3))
		for part in 6:
			if part:
				[Season.begin_rain, Season.begin_harvest, Season.begin_year, Season.begin_rain, Season.begin_harvest][part - 1].call()
			tally = tallies[part]
			_play(style, sums[part], n)
			if part == 2:
				endings[Season.s.ending] = endings.get(Season.s.ending, 0) + 1
				_check(Season.s.ending != "", "an ending")
	print(style, " endings ", endings)
	for part in 6:
		var words := []
		for key in sums[part]:
			words.append("%s %.1f" % [key, (100.0 if key in ["first", "last"] else 1.0) * sums[part][key] / many])
		print("%-9s %s %s   won: %s" % [style, (Season.SEASONS + ["year 2", "its rain", "its harvest"])[part], ", ".join(words), range(5).map(func(g): return "%s %d%%" % [["easy", "even", "hard", "feast", "Datu"][g], 100 * tallies[part][g][1] / maxi(1, tallies[part][g][0] + tallies[part][g][1])])])


func _play(style: String, sum: Dictionary, n: int) -> void:
	var s := Season.s
	var turns := 0
	while not s.over and turns < 40:
		turns += 1
		_check(Season._sound(JSON.parse_string(JSON.stringify(s))), "%s season %d day %d year %d would not load" % [style, s.season, s.day, s.year])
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
		if Season.harvest():
			for f in Season.others():
				if style == "careful" and Season.grudge(f):
					Season.give(f)
		if style != "careless" and s.yard < 2 and Care.gold > Season.YARD[s.yard] + 20:
			Season.improve()
		if style != "careless" and Care.gold > 60:
			for id in s.team:
				Season.forge(id, ["weapon", "guard"].pick_random())
			if s.team.any(func(id): return Season.unready(id, "weapon") == "Needs good iron") and Care.gold > 150:
				Season.buy_iron()
		if Season.feast_day() and Season.harvest():
			Season.last_table(s.food if style in ["careful", "bold"] else 2)
			if not s.final.opened:
				Season.open_final(well[0] if well else Season.can_fight()[0])
				_bout(style)
				continue
			if s.final.side < 0:
				Season.side_with(s.final.two.pick_random())
			_spend("datu-%d" % s.final.side)
			Season.last_fight(s.team.slice(0, 2))
			sum["datu"] = sum.get("datu", 0) + Tribe.of("datu-%d" % s.final.side).level
			_bout(style)
			continue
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
			if s.offers[k].has("death") and style != "bold":
				continue
			if s.offers[k].grade <= top and (pick < 0 or s.offers[k].grade > s.offers[pick].grade):
				pick = k
		var storm := Season.storm()
		var get_food := func():
			if Season.crop() == 0 and not Season.rains():
				_day("rest")
			elif Season.rains() and Season.crop() < 2:
				_day("fish")
			else:
				_day("farm")
		var fight := func(id: String):
			Season.agree(pick, id, style == "proud" and randf() < 0.5)
			var short: bool = Season.crop() > 1 and s.food < (12 if not Season.rains() else 3 * Season.eats()) and not Season.harvest() or Season.harvest() and s.field > (Season.DAYS - s.day) * 4
			Season.focus("farm" if short and style != "careless" else "rest" if s.team.filter(Care.is_hurt).size() > 1 else "train" if style == "careful" else "fight")
			Season.begin_day()
			sum.fights += 1
			_bout(style)
		if storm:
			if well.size() < 2 or style == "careless":
				_day("rest")
			else:
				_day("train", well[-1])
		elif style == "careless":
			var x := randi() % 4
			if x == 0 and pick >= 0 and able:
				fight.call(able.pick_random())
			elif x == 1:
				_day("rest")
			elif x == 2:
				_day("train", s.team.pick_random())
			else:
				get_food.call()
		elif Season.harvest() and s.field > 0 and ceili(float(s.field - (Season.DAYS - s.day) * 3) / (Season.crop() - 3 + 0.01)) >= Season.DAYS - s.day + (0 if style == "proud" else 1):
			get_food.call()
		elif Season.harvest() and s.day >= 5 and Tribe.of(Season.datu()).level < Season.their_datu():
			_day("train", Season.datu())
		elif Season.rains() and s.food < 2 * Season.eats():
			get_food.call()
		elif pick >= 0 and well and not (s.food < 0 and s.day >= 7 and not Season.harvest()):
			fight.call(well[0])
		elif s.food < 12 and not Season.harvest():
			get_food.call()
		elif well.size() < 2:
			_day("rest")
		else:
			_day("train", well[0])
	_check(Season._sound(JSON.parse_string(JSON.stringify(s))), "the end of %s season %d would not load" % [style, s.season])
	_check(s.over and turns <= 11, "%s season %d never ended" % [style, n])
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
