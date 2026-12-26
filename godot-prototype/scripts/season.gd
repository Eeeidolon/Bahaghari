class_name Season
extends RefCounted
## The campaign "Three Seasons, One Honor". Tagtanim is the planting,
## Tag-ulan the rain, with weather, hunger and storms, and Tag-ani the harvest, which ends with
## Datu against Datu and how the year is remembered. Each has eight days, and on every
## one the whole village works, with the most effort where you say; then a feast. After the harvest a new year begins, harder than the last. Only rules here; the boards are in
## season_board.gd. The campaign keeps its own levels, gold and injuries (Tribe.book), so
## Quick Fight's stay as they are.
## Everything is in `s`, plain enough to be written down as it is.

const DAYS := 8
const KEY := "dangal-prototype-season"
const GRADES := ["Easy", "Even", "Hard"]
const FORCE := [0.955, 0.985, 1.02] ## a foe's strength; 0.03 is worth about one fight in ten
const PAY := [10, 14, 20]
const TEAM := 3
const SEASONS := ["Tagtanim", "Tag-ulan", "Tag-ani"]
const MOST := [[4, 6, 6], [6, 7, 8]] ## mandirigmas by the end of each, in the first year and later
const OPEN := 3 ## messengers waiting at once
const VISITOR := [5, 14, 24] ## honor that brings one
const FEAST := 12 ## food for a table people talk about
const DRIZZLE := 0
const HEAVY := 1
const STORM := 2
const SKIES := ["Drizzle", "Heavy rain", "Storm"]
const HUNGRY := 0.97 ## of one's strength
const CATCH := [[0.05, 0.2, 0.4, 0.35], [0.2, 0.35, 0.3, 0.15]] ## how likely 0 to 3 fish are
const BITE := [0.5, 0.25] ## and that one bites while everyone is busy elsewhere
const SHARE := 3 ## food for a village that lost its own
const ROOF := 20 ## gold
const GUESTS := 2 ## food for travelers
const LOST := 2 ## food the flooded rows take
const YARD := [60, 120] ## gold for a better training yard
const FIELD := 40 ## baskets of rice waiting at the harvest
const CHEER := [10, 8] ## gold and experience more when the whole village comes along to a fight
const GIFT := 3 ## baskets that make a village like you better
const SLOTS := ["weapon", "guard"] ## the guard is armor, and the shield of a Shield Fighter
const SMITH := [40, 80] ## gold for a Fine and for a Master piece; an Heirloom is never for sale
const IRON := 45 ## gold a trader asks for good iron, without which there is no Master piece
const BOONS := ["Morning Star", "River Tooth", "Quiet Thunder", "First Rain", "Old Promise", "Long Road", "Seven Suns", "Night Heron", "Grandmother's Patience", "Salt Wind", "Last Lantern", "Red Dawn", "Deep Root", "Kite's Shadow", "Low Tide", "Sleeping Hill"]
const HANDFUL := 2 ## for a hungry thief
const BRIBE := 60
const FAME := 5 ## honor for winning the last fight of the year
const BACKING := 2 ## points from each of the two who stand beside a Datu
const STRENGTH := {"shield": 3, "staff": 3, "skirmisher": 1, "spear": 0, "archer": 0, "blade": 2, "heavy": 4, "javelin": 4, "brawler": 5} ## what each class gives
const RISK := 0.5 ## that a first fight, once lost, is the last
const WISER := 0.85 ## what every fight leaves of that
const LEAST := 0.05
const DEADLY := [0.8, 0.5] ## the same in a fight to the death, for a beginner and a veteran
const PURSE := 30 ## gold on top for winning one
const NEIGHBOURS := ["weaver", "elder", "child-a", "fisher", "child-b", "potter"]
const CROWDS := [0, 0, 0, 3, 6, 9] ## the honor that brings each of them

static var on := false ## the campaign is being played, not Quick Fight
static var s := {} ## empty before the first campaign
static var names := {}
static var factions := []


static func exists() -> bool:
	return not s.is_empty()


static func ours() -> int:
	return s.faction


static func others() -> Array:
	return range(3).filter(func(f): return f != s.faction)


static func datu() -> String:
	return "datu-%d" % s.faction


## From the campaign to Quick Fight and back: other levels, other gold, other injuries.
static func play(campaign: bool) -> void:
	on = campaign
	Tribe.book = "-season" if campaign else ""
	Tribe.restore()
	Care.restore()


## Six to meet, each of another class, and nobody anyone has met before. At most two are big.
static func six(faction: int, besides: Array = []) -> Array:
	var kinds: Array = BoutSim.CLASSES.keys()
	kinds.shuffle()
	var all := []
	for k in kinds.slice(0, 6):
		var id := ""
		for turn in 12:
			id = _one(faction, k, besides + all)
			if k == "heavy" or not _big(id) or (all + ([] if "heavy" in all.map(Tribe.kind) or not "heavy" in kinds.slice(0, 6) else [""])).filter(func(one): return one == "" or _big(one)).size() < 2:
				break
		all.append(id)
	return all


static func _one(faction: int, kind: String, not_these: Array) -> String:
	if People.random:
		return People.someone(faction, kind, randf, not_these)
	var two := ["a", "b"].map(func(k): return "%s-%s-%s" % [Wardrobe.VILLAGES[faction], kind, k])
	var free := two.filter(func(id): return not id in not_these)
	return (free if free else two).pick_random()


static func _big(id: String) -> bool:
	return People.is_new(id) and People.look(id).build == "big"


## A new campaign. Everyone starts again at level 1.
static func begin(faction: int, team: Array) -> void:
	on = true
	Tribe.book = "-season"
	Tribe.folk = {}
	Care.fresh()
	Care.lead = team[0]
	s = {"faction": faction, "team": team.duplicate(), "day": 1, "honor": [0, 0, 0], "bond": [0, 0, 0], "food": 6, "offers": [], "refused": 0,
		"stood": false, "fight": {}, "after": {}, "guest": {}, "visited": false, "rivals": [[], [], []], "news": [], "over": false, "seen": false}
	s.merge(_extra())
	for id in team:
		s.bouts[id] = 0
	for f in others(): # the same three come back all year
		s.rivals[f] = six(f, _taken()).slice(0, 3)
	_offer(0)
	_offer(0 if randf() < 0.5 else 1)
	_tell("Planting time. The other two villages have already sent messengers.")
	Tribe.save()
	Care.save()
	save()


## What the later seasons added. A campaign written down before they existed gets these too.
static func _extra() -> Dictionary:
	return _turning().merged(_lasting())


## New in every season.
static func _turning() -> Dictionary:
	return {"season": 0, "weather": [], "hungry": false, "wet": 0, "trouble": "", "from": -1, "troubles": [], "story": {}, "stories": [], "teacher": "", "asked": false, "bought": 0,
		"field": 0, "gave": [], "final": {}, "ending": ""}


## Remembered all year, and the year itself.
static func _lasting() -> Dictionary:
	return {"year": 1, "mark": "", "boasted": [], "helped": [], "deeds": {"help": 0, "boast": 0, "kind": 0, "hard": 0, "rice": 0}, "bouts": {}, "wins": {}, "fallen": [], "iron": 0, "chest": [], "earned": false, "heired": 0, "yard": 0,
		"plan": {"focus": "train", "train": "", "fight": "", "who": "", "stake": false}}


static func _turn(season: int) -> void:
	Care.hurt = {}
	call_off()
	s.merge(_turning(), true)
	s.merge({"season": season, "day": 1, "offers": [], "refused": 0, "stood": false, "fight": {}, "after": {}, "guest": {}, "visited": false, "news": [], "over": false, "seen": false}, true)
	s.erase("table")


## Tag-ulan. The weeks between have healed everyone; food, gold, honor and friends stay.
static func begin_rain() -> void:
	_turn(1)
	s.food += 2
	s.weather = _skies()
	_offer(0)
	_offer(1)
	_tell("The rain has come. The last of the planting brought 2 more food.")
	Care.save()
	save()


## Tag-ani. The Datu has watched and learned all year, and now counts too.
static func begin_harvest() -> void:
	_turn(2)
	s.field = FIELD
	var levels: Array = s.team.map(func(id): return Tribe.of(id).level)
	Tribe.of(datu()).level = maxi(Tribe.of(datu()).level, levels.max())
	_offer(0)
	_offer(1)
	_tell("The field is golden. %d baskets of rice wait in it, and the crowds have silver in their pockets." % FIELD)
	Tribe.save()
	Care.save()
	save()


## The year after. People, levels, beds and the smith's work stay; honor starts again, and the others have learned too.
static func begin_year() -> void:
	var ending: String = s.ending
	_turn(0)
	s.year += 1
	s.mark = ending
	s.honor = [0, 0, 0]
	s.bond = s.bond.map(func(b): return signi(b))
	s.food = mini(s.food, 4) + 2
	s.boasted = []
	s.helped = []
	s.deeds = _lasting().deeds
	for f in others(): # one of the three makes room for somebody younger
		var k := randi_range(1, 2)
		var old: String = s.rivals[f][k]
		s.rivals[f][k] = _fresh(f, s.rivals[f])
		_tell("%s of %s has gone home to raise a family. %s takes their place." % [names[old], factions[f], names[s.rivals[f][k]]])
	_offer(0)
	_offer(1)
	_tell({"loved": "A new year. Children you have never met know your name.", "feared": "A new year. People step aside when you pass, and some of them practise at night.",
		"respected": "A new year. Nobody forgot how you stood at the end of the last one.", "humbled": "A new year. The field does not care who lost, and neither should you."}.get(s.mark, "A new year begins."))
	Care.save()
	save()


## Drizzle to begin with, one or two storms with a day between them, and mud for the feast.
static func _skies() -> Array:
	var all := []
	for k in DAYS:
		all.append(DRIZZLE if k == 0 or randf() < 0.55 else HEAVY)
	var first := randi_range(2, 4)
	all[first] = STORM
	if randf() < 0.6:
		all[randi_range(first + 2, 7)] = STORM
	if not HEAVY in all:
		all[1] = HEAVY
	return all + [HEAVY]


static func rains() -> bool:
	return exists() and s.season == 1


static func sky(day := 0) -> int:
	return s.weather[(day if day else int(s.day)) - 1] if rains() else -1


## The sky to paint: none outside the rain season, and a drizzle once its feast is over.
static func painted() -> int:
	return -1 if not on or not rains() else DRIZZLE if s.over else sky()


## The light of the harvest: golden by day (0), lanterns on the last evening and after (1), -1 otherwise.
static func autumn() -> int:
	return -1 if not on or not harvest() else int(s.over or s.day > DAYS)


static func storm() -> bool:
	return sky() == STORM and not s.over


static func mud() -> bool:
	return sky() == HEAVY


## -1 slips, 1 stands firm, 0 does not care.
static func footing(id: String) -> int:
	return 0 if id.begins_with("datu") else int(signf(BoutSim.MUD.get(Tribe.kind(id), 0.0)))


static func beds_help() -> bool:
	return s.wet == 0 and not s.hungry


## Food eaten every night.
static func eats() -> int:
	return (3 if s.team.size() >= 5 else 2) if s.day <= DAYS else 0


static func title() -> String:
	return SEASONS[s.season]


static func harvest() -> bool:
	return exists() and s.season == 2


static func most() -> int:
	return MOST[mini(s.year, 2) - 1][s.season]


## How much stronger the others are in later years.
static func hardened() -> int:
	return mini(int(s.year) - 1, 4)


static func force(grade: int) -> float:
	return FORCE[grade] + 0.012 * hardened()


## Do people like you? Friends and grudges decide, then what you did with those you beat.
static func liked() -> bool:
	var sum: int = others().reduce(func(all, f): return all + s.bond[f], 0)
	return sum > 0 or sum == 0 and s.deeds.help >= s.deeds.boast


## The two whose Datus would meet if the year ended now.
static func leading() -> Array:
	return standing().slice(0, 2)


static func _tell(words: String) -> void:
	s.news.append([int(s.day), words])
	while s.news.size() > 14:
		s.news.pop_front()


## What is new this morning, or anything older when nothing is.
static func morning() -> Array:
	return s.news.filter(func(n): return int(n[0]) == s.day).map(func(n): return n[1])


static func feast_day() -> bool:
	return s.day > DAYS and not s.over


static func friend(f: int) -> bool:
	return s.bond[f] > 0


static func grudge(f: int) -> bool:
	return s.bond[f] < 0


# --- Who can do what --------------------------------------------------------

static func fit() -> Array:
	return s.team.filter(func(id): return not Care.unfit(id) and id != s.teacher)


## Once a season the Datu steps in; at the feast also when nobody else can.
static func datu_can() -> bool:
	return not s.stood or feast_day() and fit().is_empty()


static func can_fight() -> Array:
	return fit() + ([datu()] if datu_can() else [])


## Nobody lets a Datu fight to the death.
static func can_answer(o: Dictionary) -> Array:
	return fit() if o.has("death") else can_fight()


static func all_hurt() -> bool:
	return s.team.all(Care.is_hurt)


## Waiting for the feast to begin, the fight to end or the season to turn: no ordinary day.
static func free_day() -> bool:
	return not s.over and s.day <= DAYS and s.after.is_empty() and s.fight.is_empty() and s.trouble == "" and s.story.is_empty()


# --- Messengers -------------------------------------------------------------

static func _offer(harder := -1) -> void:
	var f: int = others().pick_random()
	var foes: Array = s.rivals[f].filter(func(id): return not s.offers.any(func(o): return o.foe == id))
	if foes.is_empty() or s.offers.size() >= OPEN:
		return
	var luck := randf()
	var grade := harder
	if grade < 0: # better challengers for the well known, and harder ones from a grudge
		luck += minf(0.2, s.honor[s.faction] * 0.02) + (0.25 if grudge(f) else 0.0)
		grade = 0 if luck < 0.42 else 1 if luck < 0.86 else 2
	var o := {"from": f, "foe": foes.pick_random(), "grade": grade, "left": 3}
	if harder < 0 and grade > 0 and (s.day >= 4 or s.season or s.year > 1) and not s.offers.any(func(one): return one.has("death")) and randf() < (0.35 if grudge(f) else 0.18):
		o.death = true
	s.offers.append(o)


static func level_of(grade: int) -> int:
	return clampi(1 + 6 * (int(s.year) - 1) + 2 * int(s.season) + (int(s.day) - 1) / 3 + (grade - 1 if s.day > 3 or s.season else 0), 1, Tribe.TOP)


## A rival grows on their own: the level of the day, and every point spent.
static func ready_foe(id: String, level: int) -> void:
	var f := Tribe.of(id)
	f.level = maxi(f.level, level)
	var was := Tribe.saving
	Tribe.saving = false
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(id)
	while Tribe.points(id) > 0:
		var open := Tribe.nodes().filter(func(n): return Tribe.blocked(id, n) == "")
		if open.is_empty():
			break
		Tribe.learn(id, open[dice.randi() % open.size()])
	if not id.begins_with("datu"):
		_arm_foe(id, dice.randf())
	Tribe.saving = was
	Tribe.save()


## The others have smiths and stories too. They get a tier a little after their points allow
## it, the guard after the weapon, and only few ever own an heirloom.
static func _arm_foe(id: String, luck: float) -> void:
	var f := Tribe.of(id)
	var gear: Dictionary = f.get("gear", {}).duplicate()
	for k in 2:
		var may := Tribe.GATES.filter(func(g): return Tribe.spent(id) >= (g + 4 + 2 * k if g else 0)).size() - 1
		if may == 3 and (k == 1 or luck > 0.3 or s.get("year", 1) < 2):
			may = 2
		gear[SLOTS[k]] = maxi(may, int(gear.get(SLOTS[k], 0)))
		if gear[SLOTS[k]] == 3 and not f.get("heir", {}).has(SLOTS[k]):
			f.heir = f.get("heir", {}).merged({SLOTS[k]: BOONS[hash(id) % BOONS.size()]})
	f.gear = gear


## Honor for winning, and for losing.
static func prize(offer: Dictionary) -> int:
	return (int(offer.grade) + 1 + int(grudge(offer.from)) + int(offer.has("old"))) * (2 if offer.has("death") else 1)


# --- Life and death ---------------------------------------------------------

## Fights so far. Whoever learned elsewhere has fought about twice for every level.
static func bouts(id: String) -> int:
	return int(s.bouts.get(id, 2 * (Tribe.of(id).level - 1)))


## How likely someone is to die if they lose this fight, from 0 to 1. A Datu never does.
static func risk(id: String, o: Dictionary) -> float:
	if id.begins_with("datu"):
		return 0.0
	var calm := pow(WISER, bouts(id))
	return minf(0.95, People.effect(id, "risk", 1.0) * (lerpf(DEADLY[1], DEADLY[0], calm) if o.has("death") else maxf(LEAST, RISK * calm)))


## Everyone who is alive and here, there or on the road.
static func _taken() -> Array:
	return s.team + s.rivals[0] + s.rivals[1] + s.rivals[2] + [s.guest.get("id", "")]


## Somebody new from a village, of a class that is missing if there is one. Of the known people
## the fallen do not come back, unless in the end nobody else is left: then it is a child who
## carries the name.
static func _fresh(faction: int, beside: Array) -> String:
	var kinds: Array = BoutSim.CLASSES.keys()
	var other := kinds.filter(func(k): return not beside.any(func(one): return Tribe.kind(one) == k))
	var id := _known(faction, other) if not People.random else People.someone(faction, (other if other else kinds).pick_random(), randf, _taken() + s.fallen.map(func(d): return d.id))
	Tribe.folk.erase(id)
	s.bouts.erase(id)
	s.wins.erase(id)
	return id


static func _known(faction: int, kinds: Array) -> String:
	var gone: Array = s.fallen.map(func(d): return d.id)
	var all: Array = Fighter.data.order.filter(func(id): return not id.begins_with("datu") and Lodge.faction_of(id) == faction and not id in _taken())
	var able := all.filter(func(id): return not id in gone)
	if able.is_empty():
		able = all
	var other := able.filter(func(id): return Tribe.kind(id) in kinds)
	return (other if other else able).pick_random()


## Who died is remembered, and someone takes the empty place.
static func _bury() -> void:
	var a: Dictionary = s.after
	if not a.has("dead"):
		return
	var id: String = a.dead
	s.fallen.append({"id": id, "level": Tribe.of(id).level, "fights": bouts(id), "wins": int(s.wins.get(id, 0)), "year": s.year, "season": s.season, "by": a.by, "ours": id in s.team})
	Care.hurt.erase(id)
	for list in [s.boasted, s.helped]:
		list.erase(id)
	if id in s.team:
		for what in Tribe.of(id).get("heir", {}): # it stays here, and so does their name
			var boon: String = Tribe.of(id).heir[what]
			s.chest.append({"what": what, "name": boon if boon.contains("'s ") and boon not in BOONS else "%s's %s" % [names[id], boon], "kind": Tribe.kind(id)})
			_tell("%s's %s hangs in the hall now, until someone is ready to carry it." % [names[id], boon])
		s.team.erase(id)
		if s.team.size() < TEAM:
			var levels: Array = s.team.map(func(one): return Tribe.of(one).level)
			var new := _fresh(s.faction, s.team)
			s.team.append(new)
			Tribe.of(new).level = maxi(1, (levels.reduce(func(x, y): return x + y, 0) / levels.size() if levels else 1) - 1)
			s.bouts[new] = bouts(new)
			_tell("%s heard what happened, and came to take the empty place. Level %d." % [names[new], Tribe.of(new).level])
		if Care.lead == id:
			Care.lead = s.team[0]
	else:
		s.rivals[a.from][s.rivals[a.from].find(id)] = _fresh(a.from, s.rivals[a.from])
		s.offers = s.offers.filter(func(o): return o.foe != id)
		if not a.has("death"): # to the death was agreed by both
			s.bond[a.from] = maxi(-3, s.bond[a.from] - 1)
			_tell("%s mourns %s." % [factions[a.from], names[id]])
	Tribe.folk.erase(id)
	Tribe.save()
	Care.save()


static func refuse(k: int) -> void:
	var o: Dictionary = s.offers[k]
	s.offers.remove_at(k)
	_refused(o, "%s's messenger goes home with a polite no." % names[o.foe])
	save()


static func _refused(o: Dictionary, words: String) -> void:
	if o.has("death"):
		_tell(words + " Nobody is blamed for saying no to a fight to the death.")
		return
	s.refused += 1
	if s.refused == 1:
		_tell(words + " Everyone may say no once.")
	else:
		s.honor[s.faction] = maxi(0, s.honor[s.faction] - 1)
		_tell(words + " People talk: 1 honor lost.")


## Both step into the arena. It is written down first, so closing the page changes nothing.
## With `stake` a win brings its honor twice, and a loss costs it once.
static func accept(k: int, id: String, stake := false) -> void:
	var o: Dictionary = s.offers[k]
	s.offers.remove_at(k)
	if stake and can_stake(o):
		o.stake = true
	if s.plan.focus == "fight":
		o.main = true
	call_off()
	_go(o, id)


static func can_stake(o: Dictionary) -> bool:
	return harvest() and not o.has("death") and s.honor[s.faction] >= prize(o)


static func _go(o: Dictionary, id: String) -> void:
	ready_foe(o.foe, level_for(o)) # their Datu spent the year watching, like yours
	s.fight = {"from": o.from, "foe": o.foe, "grade": o.grade, "id": id, "seed": randi() % 100000, "feast": feast_day()}
	for key in ["old", "stake", "opener", "final", "death", "main"]:
		if o.has(key):
			s.fight[key] = o[key]
	s.fight.dies = [randf() < risk(id, o), randf() < risk(o.foe, o)] # who would not get up again
	if id == datu() and not feast_day():
		s.stood = true
	save()


# --- After the fight --------------------------------------------------------

## Pay, honor, injuries. Returns what to say. `luck` gives numbers from 0 to 1.
static func fought(won: bool, how: String, luck: Callable) -> Array:
	var f: Dictionary = s.fight
	s.fight = {}
	var said := []
	var grade: int = f.grade
	var honor := 0
	var ours_: bool = not f.has("final") or s.final.side == s.faction
	if f.has("final"):
		s.final.won = won
		honor = FAME if won and ours_ else 3 if won else 1
		if not ours_ and won:
			s.honor[s.final.side] += FAME
		if not won:
			s.honor[f.from] += FAME
	elif won:
		honor = 2 if f.has("opener") else 4 if f.feast else prize(f) * (2 if f.has("stake") else 1)
	elif f.has("stake"):
		honor = -prize(f)
	elif f.feast or grade == 2:
		honor = 1 # it was brave
	s.honor[s.faction] = maxi(0, s.honor[s.faction] + honor)
	if won and f.feast and not f.has("opener") and s.heired < s.year: # at most one a year
		s.earned = true
	if won and f.has("death"):
		s.iron += 1
	var gold: int = (PAY[grade] if won else 6) * (2 if harvest() else 1) + mini(10, s.honor[s.faction] / 2) + (10 if f.feast else 0) + (PURSE if won and f.has("death") else 0) + (CHEER[0] if f.has("main") else 0)
	if s.faction == 2:
		gold = ceili(gold * 1.25) # Rust Sand's crowd pays best
	Care.gold += gold
	if honor > 0:
		said.append("+%d honor%s." % [honor, "" if won and ours_ else " for standing with them" if won else " for courage"])
	elif honor < 0:
		said.append("%d honor lost with the stake." % -honor)
	said.append("%d gold." % gold)
	if won and f.has("death"):
		said.append("Their village sends good iron.")
	var fresh := []
	var bad: bool = how in ["killed", "fatal"] or luck.call() < 0.4
	var dead := how in ["killed", "fatal"] and bool(f.get("dies", [false, false])[int(won)])
	if not f.id.begins_with("datu"):
		s.bouts[f.id] = bouts(f.id) + 1
		s.wins[f.id] = int(s.wins.get(f.id, 0)) + int(won)
	if dead and not won:
		said.append("%s did not get up again." % names[f.id])
	elif not f.id.begins_with("datu"):
		if not won and grade == 2 and bad:
			fresh = _hurt(f.id, "serious", 6 if rains() else 5)
		elif not won and luck.call() < [0.75, 0.95, 1.0][grade] or won and luck.call() < [0.15, 0.3, 0.4][grade]:
			fresh = _hurt(f.id, "minor", 4 if rains() else 3)
	if fresh:
		said.append("%s is %s hurt." % [names[f.id], "seriously" if Care.unfit(f.id) else "lightly"])
	s.after = {"from": f.from, "foe": f.foe, "won": won and ours_, "feast": f.feast, "fresh": fresh}
	if not f.feast:
		s.after.id = f.id
	for key in ["opener", "final", "death", "main"]:
		if f.has(key):
			s.after[key] = true
	if dead:
		s.after.dead = f.foe if won else f.id
		s.after.by = f.id if won else f.foe
	if f.feast and not won and not harvest():
		s.honor[f.from] += 3
	Care.save()
	save()
	return said


static func _hurt(id: String, kind: String, days: int) -> Array:
	if Care.hurt.has(id) and Care.hurt[id].type == "serious":
		return []
	Care.hurt[id] = {"type": kind, "days": Care.lasts(id, days), "turn": 0}
	return [id]


static func xp(id: String, won: bool) -> int:
	return 0 if s.after.get("dead", "") == id else Tribe.gain(id, (25 if won else roundi(18 * People.effect(id, "lost", 1.0))) + (CHEER[1] if s.after.has("main") else 0)) if id == datu() or id in s.team else 0 # not a Datu you only stood beside


## A hand for the loser, or a word to the crowd ("help", "boast"), or nothing after a loss.
static func answer(what: String) -> void:
	var a: Dictionary = s.after
	_bury()
	s.after = {}
	var gone: bool = a.has("dead") and a.won
	var village: String = factions[a.from]
	var words := "%s won, and nobody could say otherwise." % names[a.foe]
	if a.has("final") and s.final.won and not a.won:
		words = "%s won, and you stood beside them." % names["datu-%d" % s.final.side]
	if a.won and what in ["help", "boast"]:
		s.deeds[what] += 1
		var list: Array = s.helped if what == "help" else s.boasted
		if not gone and not a.foe in list and not a.foe.begins_with("datu"):
			list.append(a.foe)
	if what == "help" and a.won:
		s.honor[s.faction] += 1
		s.bond[a.from] = mini(3, s.bond[a.from] + 1)
		words = "You knelt beside %s until %s came to carry them home. They will remember it." % [names[a.foe], village] if gone else "You helped %s up. %s will remember it." % [names[a.foe], village]
		if not gone and rains() and not a.feast and not s.asked and s.guest.is_empty() and s.team.size() < most() and s.bond[a.from] >= 2 and randf() < 0.6:
			s.guest = {"id": a.foe, "from": a.from}
			s.asked = true
			words += " That evening %s came back and asked to fight for you." % names[a.foe]
	elif what == "boast" and a.won:
		Care.gold += 10
		s.bond[a.from] = maxi(-3, s.bond[a.from] - 1)
		words = "You boasted over the dead. The crowd was loud, and %s was not." % village if gone else "The crowd loved your boast. %s did not." % village
	elif what == "own":
		s.food += 2
		for id in s.team:
			Tribe.gain(id, 10)
		words = "Your own people ate first, and slept well."
	elif what == "theirs":
		s.bond[a.from] = mini(3, s.bond[a.from] + 2)
		s.honor[s.faction] += 1
		words = "You let %s eat first. The hall went quiet, then loud." % village
	elif what == "children":
		s.honor[s.faction] += 2
		words = "The children of all three villages ate first, and nobody argued."
	if a.has("dead") and not a.won:
		words = "The village buried %s, and nobody worked that day." % names[a.dead]
	if a.has("opener"):
		s.final.opened = true
		_tell(words)
		save()
	elif a.feast:
		_close(words)
	else:
		night(a.fresh, words, "none" if a.has("dead") and not a.won else "fight" if a.has("main") else plan().focus, a.get("id", ""))


# --- What a day is made of ---------------------------------------------------

## Every day there is work on the farm, somebody practises, the hurt heal and one challenge can
## be answered. What gets the most effort (the focus) brings clearly more. This puts right
## whatever the day made impossible, and is what the board shows.
static func plan() -> Dictionary:
	var p: Dictionary = s.plan
	if storm() or not s.offers.any(func(o): return o.foe == p.fight and p.who in can_answer(o)):
		call_off()
	if not p.train in can_train():
		var free := can_train().filter(func(id): return id != datu())
		free.sort_custom(func(a, b): return Tribe.of(a).level < Tribe.of(b).level)
		p.train = free[0] if free else ""
	if not can_focus(p.focus):
		var other := ["train", "farm", "fish", "rest"].filter(can_focus)
		p.focus = other[0] if other else "rest"
	return p


static func can_train() -> Array:
	return (fit() + ([datu()] if harvest() else [])).filter(func(id): return id != s.plan.who)


static func can_focus(what: String) -> bool:
	match what:
		"fight": return s.plan.fight != ""
		"train": return not can_train().is_empty()
		"farm": return crop() > crop(false)
		"fish": return rains() and not storm()
	return s.team.any(Care.is_hurt)


static func focus(what: String) -> void:
	if can_focus(what):
		s.plan.focus = what
		save()


static func choose_trainee(id: String) -> void:
	s.plan.train = id
	save()


## Somebody will answer this messenger today.
static func agree(k: int, id: String, stake := false) -> void:
	s.plan.merge({"fight": s.offers[k].foe, "who": id, "stake": stake}, true)
	save()


static func call_off() -> void:
	s.plan.merge({"fight": "", "who": "", "stake": false}, true)


## The day as planned. With a challenge it goes on after the fight, and this says true.
static func begin_day() -> bool:
	var p := plan()
	if p.fight:
		accept(range(s.offers.size()).filter(func(k): return s.offers[k].foe == p.fight)[0], p.who, p.stake)
		return true
	night([], "", p.focus)
	return false


## Everything that is done on a day besides fighting, and what to say about it. `tired` came from the arena.
static func _work(main: String, tired: String) -> Array:
	var told := []
	var besides := []
	var got := crop(main == "farm")
	s.food += got
	if harvest():
		s.field -= got
	if got and main == "farm":
		told.append("Everyone was in the field: %d baskets of rice brought in%s." % [got, ", and it is empty now" if s.field == 0 else ""] if harvest() else "The whole village worked the rows: %d more food." % got)
	elif got:
		besides.append(("%d %s of rice" % [got, "basket" if got == 1 else "baskets"] if harvest() else "%d food from the farm" % got) + (", the last of it" if harvest() and s.field == 0 else ""))
	if rains() and not storm():
		got = fish(main == "fish")
		if main == "fish":
			told.append(["The nets came up empty.", "One fish, and it was not proud of it: 1 food.", "A fair catch: 2 food.", "The river was generous: 3 food."][got])
		elif got:
			besides.append("1 food from the river")
	var grown := []
	var best: String = plan().train if main == "train" else ""
	for id in s.team + ([datu()] if best == datu() else []):
		var level := Tribe.gain(id, lesson() if id == best else daily())
		if level:
			grown.append("%s is now level %d" % [names[id], level])
	if best:
		told.append("%s trained all day: %d experience. Everyone else gained %d." % [names[best], lesson(), daily()])
	else:
		besides.append("everyone gained %d experience" % daily())
	if grown:
		told.append(", ".join(grown) + ".")
	if besides:
		told.append("Also today: %s." % "; ".join(besides))
	return told


## Experience for the one who gets the most effort.
static func lesson() -> int:
	return 16 + 4 * int(s.yard) + (10 if s.teacher else 0)


## And for everyone, every day.
static func daily() -> int:
	return 5 + 2 * int(s.yard) + (3 if s.teacher else 0)


## A better training yard, for as long as the village stands.
static func improve() -> bool:
	if s.yard >= YARD.size() or Care.gold < YARD[s.yard]:
		return false
	Care.gold -= YARD[s.yard]
	s.yard += 1
	Care.save()
	save()
	return true


## What the farm brings today. It always brings something, and more hands bring more.
static func crop(main := true) -> int:
	var best := int(s.faction == 0)
	var hands := int(s.team.size() >= 5)
	if harvest(): # friends send hands
		return mini(s.field, 6 + best + hands + others().filter(friend).size() if main else 3 + hands)
	if rains():
		return [3 + best, 2 + best, 1][sky()] if main else 1
	return 5 + best + hands if main else 2 + hands


static func fish(main := true) -> int:
	var luck := randf()
	if not main:
		s.food += int(luck < BITE[sky()])
		return int(luck < BITE[sky()])
	var got := 0
	var odds: Array = CATCH[sky()]
	while got < 3 and luck >= odds[got]:
		luck -= odds[got]
		got += 1
	s.food += got
	return got


# --- Trading, sharing and the smith ------------------------------------------

## Baskets the traders buy, in gold. It takes no day.
static func worth() -> int:
	return 10 if s.faction == 2 else 8


static func sell() -> bool:
	if not harvest() or s.food < 1 or s.over:
		return false
	s.food -= 1
	Care.gold += worth()
	Care.save()
	save()
	return true


## Rice for another village, once a day each.
static func can_give(f: int) -> bool:
	return harvest() and not s.over and s.food >= GIFT and s.bond[f] < 3 and not f in s.gave


static func give(f: int) -> void:
	if not can_give(f):
		return
	s.food -= GIFT
	s.bond[f] += 1
	s.gave.append(f)
	s.deeds.rice += 1
	_tell("You sent %d baskets of rice to %s." % [GIFT, factions[f]])
	save()


## What someone owns, whether or not their points let them carry it.
static func owned(id: String, what: String) -> int:
	return int(Tribe.of(id).get("gear", {}).get(what, 0))


## Why the next tier is out of reach, or nothing when the smith can begin.
static func unready(id: String, what: String) -> String:
	var next := owned(id, what) + 1
	if next > 3:
		return "Nothing finer exists"
	if Tribe.spent(id) < Tribe.GATES[next]:
		return "At %d points spent" % Tribe.GATES[next]
	if next == 3:
		return "" if heirloom_for(id, what) >= 0 else "Never sold, only earned"
	if Care.gold < SMITH[next - 1]:
		return "%d gold" % SMITH[next - 1] + (" and good iron" if next == 2 else "")
	return "Needs good iron" if next == 2 and s.iron < 1 else ""


static func can_forge(id: String, what: String) -> bool:
	return not s.over and id in s.team and unready(id, what) == ""


## An heirloom of the fallen that waits for this one; a weapon only goes to the same class.
static func heirloom_for(id: String, what: String) -> int:
	for k in s.chest.size():
		if s.chest[k].what == what and s.chest[k].kind == Tribe.kind(id):
			return k
	return -1


## One tier better, for good. An heirloom from the hall costs nothing.
static func forge(id: String, what: String) -> void:
	if not can_forge(id, what):
		return
	var next := owned(id, what) + 1
	if next == 3:
		var k := heirloom_for(id, what)
		_bestow(id, what, s.chest[k].name)
		s.chest.remove_at(k)
	else:
		Care.gold -= SMITH[next - 1]
		s.iron -= int(next == 2)
		Tribe.of(id).gear = Tribe.of(id).get("gear", {}).merged({what: next}, true)
	Tribe.save()
	Care.save()
	save()


static func _bestow(id: String, what: String, boon: String) -> void:
	Tribe.of(id).gear = Tribe.of(id).get("gear", {}).merged({what: 3}, true)
	Tribe.of(id).heir = Tribe.of(id).get("heir", {}).merged({what: boon}, true)


## Traders bring good iron, in every season. It takes no day.
static func buy_iron() -> bool:
	if s.over or Care.gold < IRON:
		return false
	Care.gold -= IRON
	s.iron += 1
	Care.save()
	save()
	return true


## Who the elders have in mind: ready for an heirloom, with the most wins.
static func worthy() -> String:
	var able := fit().filter(func(id): return Tribe.opened(id) == 3 and SLOTS.any(func(w): return owned(id, w) < 3))
	able.sort_custom(func(a, b): return int(s.wins.get(a, 0)) > int(s.wins.get(b, 0)))
	return able[0] if able else ""


## Traders come by boat. Every basket costs more than the last, and it takes no day.
static func rice() -> int:
	return 10 + 4 * int(s.bought)


static func buy() -> bool:
	if Care.gold < rice() or not rains() or s.over:
		return false
	Care.gold -= rice()
	s.bought += 1
	s.food += 1
	Care.save()
	save()
	return true


## The day's work, the night, and what the others did meanwhile. With the focus "none" nobody works.
static func night(fresh: Array, words: String, main: String, tired := "") -> void:
	var before: Array = s.team.filter(Care.is_hurt)
	var waiting := all_hurt()
	var stormy := storm()
	var done := _work(main, tired) if main != "none" else [] # by today's sky, but told tomorrow
	s.day += 1
	for one in ([words] if words else []) + done:
		_tell(one)
	if main == "rest" and before:
		Care.end_day(fresh)
		_tell("A quiet day. The hurt heal twice as fast.")
	_supper()
	s.wet = maxi(0, s.wet - 1)
	s.gave = []
	Care.end_day(fresh)
	var well := before.filter(func(id): return not Care.is_hurt(id))
	if well:
		_tell("Well again: %s." % ", ".join(well.map(func(id): return names[id])))
	if s.day > DAYS: # nobody is blamed for going home to the feast
		s.offers = []
	elif stormy:
		_tell("The storm has passed. The messengers waited it out with you.")
	elif waiting:
		_tell("Everyone here is hurt. The messengers wait, and nobody blames you.")
	else:
		for o in s.offers.duplicate():
			o.left -= 1
			if o.left <= 0:
				s.offers.erase(o)
				_refused(o, "%s's messenger waited three days and left." % names[o.foe])
	_elsewhere()
	if s.day <= DAYS:
		_visits()
		if not storm() and randf() < (0.6 if s.offers.is_empty() else 0.4 if rains() else 0.3):
			_offer()
		if rains():
			_events()
		elif harvest():
			_autumn()
		if s.earned and s.story.is_empty() and s.trouble == "" and worthy():
			s.story = {"kind": "heirloom", "id": worthy()}
			s.earned = false
			s.heired = s.year
	elif harvest():
		if s.field > 0:
			_tell("%d baskets of rice stayed in the field, and the birds are grateful." % s.field)
			s.field = 0
		_tell("The harvest is over. Tonight the two most honored Datus meet, and the whole valley is here.")
	elif rains():
		_tell("The rain is thinning. Tonight all three villages share one table, and each sends one mandirigma.")
	else:
		_tell("The planting is done. Tonight all three villages feast, and each sends one mandirigma.")
	save()
	Care.save()


## The village eats. Without food people are weaker, and no bed is a comfort.
static func _supper() -> void:
	var need := eats()
	if need == 0:
		return
	var short: bool = s.food < need
	s.food = maxi(0, s.food - need)
	if short:
		_tell("There was not enough to eat. Everyone fights weaker until there is.")
	elif s.hungry:
		_tell("Everyone ate again, and slept better for it.")
	s.hungry = short


## What the storm breaks, and what your own people get up to.
static func _events() -> void:
	if storm():
		var left: Array = ["river", "roof", "travelers", "field"].filter(func(t): return not t in s.troubles and (t != "travelers" or s.guest.is_empty() and s.team.size() < most()))
		s.trouble = left.pick_random()
		s.troubles.append(s.trouble)
		s.from = others().pick_random() if s.trouble == "river" else -1
		return
	var well := fit().filter(func(id): return not Care.is_hurt(id))
	well.sort_custom(func(a, b): return Tribe.of(a).level < Tribe.of(b).level)
	if s.day >= 3 and not "sneak" in s.stories and well.size() > 1:
		s.story = {"kind": "sneak", "id": well[0]}
	elif s.day >= 5 and not "teacher" in s.stories and s.team.size() >= 4 and well.size() > 2:
		var others_ := well.filter(func(id): return not Tribe.of(id).get("gift", [])) # not the one who sneaked off
		s.story = {"kind": "teacher", "id": others_[mini(1, others_.size() - 1)] if others_ else well[1]}
	if s.story:
		s.stories.append(s.story.kind)


## The year comes back: who you boasted over, who you helped, and three small stories.
static func _autumn() -> void:
	var well := fit().filter(func(id): return not Care.is_hurt(id))
	if s.day == 2 and well:
		s.story = {"kind": "trader", "id": well.pick_random()}
	elif s.day == 3:
		_revenge()
	elif s.day == 4:
		var friends_ := others().filter(friend)
		var back: Array = s.helped.filter(func(id): return others().any(func(f): return id in s.rivals[f]))
		if back and friends_:
			var got := mini(s.field, 2)
			s.food += got
			s.field -= got
			_tell("%s, whom you once helped up, came to work in your field: %d baskets more." % [names[back.pick_random()], got] if got else "%s, whom you once helped up, came by to eat with you." % names[back.pick_random()])
	elif s.day == 5:
		s.trouble = "thief"
		s.from = others().pick_random()
		s.troubles.append("thief")
	elif s.day == 6:
		var joined: Array = s.team.filter(func(id): return Lodge.faction_of(id) != s.faction and id != s.teacher)
		if joined:
			s.story = {"kind": "home", "id": joined.pick_random()}
	if s.story:
		s.stories.append(s.story.kind)


## Someone you boasted over has practised all year.
static func _revenge() -> void:
	for f in others():
		for id in s.rivals[f]:
			if id in s.boasted and s.offers.size() < OPEN and not s.offers.any(func(o): return o.foe == id):
				Tribe.of(id).level = mini(Tribe.TOP, maxi(Tribe.of(id).level, level_of(2)) + 1)
				s.offers.append({"from": f, "foe": id, "grade": 2, "left": 3, "old": true})
				_tell("%s is back, and has not forgotten how you boasted over them." % names[id])
				Tribe.save()
				return


## Whether the kind answer can be paid for.
static func can_help() -> bool:
	return {"river": s.food >= SHARE, "roof": Care.gold >= ROOF, "travelers": s.food >= GUESTS, "field": not fit().is_empty(), "thief": s.food >= HANDFUL}.get(s.trouble, true)


## The storm's question: the generous answer, or the careful one.
static func settle(yes: bool) -> void:
	var what: String = s.trouble
	s.trouble = ""
	s.deeds["kind" if yes else "hard"] += 1
	match [what, yes]:
		["river", true]:
			s.food -= SHARE
			s.honor[s.faction] += 2
			s.bond[s.from] = mini(3, s.bond[s.from] + 2)
			_tell("You shared %d food with %s: +2 honor, and they will not forget it." % [SHARE, factions[s.from]])
		["river", false]:
			s.bond[s.from] = maxi(-3, s.bond[s.from] - 1)
			_tell("%s asked for food and went home without it." % factions[s.from])
		["roof", true]:
			Care.gold -= ROOF
			_tell("The Healing House is dry again, for %d gold." % ROOF)
		["roof", false]:
			s.wet = 3
			_tell("The beds are wet and help nobody for three days.")
		["travelers", true]:
			s.food -= GUESTS
			s.honor[s.faction] += 1
			_tell("You fed the travelers: +1 honor.")
			_newcomer("One of the travelers, %s, would like to stay.")
		["travelers", false]:
			s.honor[s.faction] = maxi(0, s.honor[s.faction] - 1)
			_tell("The travelers walked on in the storm. People talk: 1 honor lost.")
		["field", true]:
			var id: String = fit().pick_random()
			if not Care.is_hurt(id):
				_hurt(id, "minor", 4)
			_tell("%s saved the rows in the dark, and came back lightly hurt." % names[id])
		["field", false]:
			s.food = maxi(0, s.food - LOST)
			_tell("The water took the rows: %d food lost." % LOST)
		["thief", true]:
			s.food -= HANDFUL
			s.honor[s.faction] += 1
			s.bond[s.from] = mini(3, s.bond[s.from] + 1)
			_tell("You filled the thief's basket yourself: +1 honor, and %s heard of it." % factions[s.from])
		["thief", false]:
			s.bond[s.from] = maxi(-3, s.bond[s.from] - 1)
			_tell("The thief went home to %s with nothing but the story." % factions[s.from])
	Care.save()
	save()


## One of your own waits for a word. The first answer costs something and gives something.
static func hear(first: bool) -> void:
	var id: String = s.story.id
	var kind: String = s.story.kind
	s.story = {}
	var gift := func(a: int): Tribe.of(id).gift = Tribe.of(id).get("gift", []) + [a]
	if kind == "heirloom":
		var what: String = SLOTS[0 if first else 1]
		if owned(id, what) == 3:
			what = SLOTS[1 if first else 0]
		var boon: String = BOONS.filter(func(n): return not s.team.any(func(one): return n in Tribe.of(one).get("heir", {}).values()) and not s.chest.any(func(c): return c.name.ends_with(n))).pick_random()
		_bestow(id, what, boon)
		_tell("%s carries %s now, %s older than anyone in the village." % [names[id], boon, "a weapon" if what == "weapon" else "a shield and armor" if Tribe.kind(id) == "shield" else "armor"])
	elif kind == "trader" and first:
		Care.gold += BRIBE
		s.honor[s.faction] = maxi(0, s.honor[s.faction] - 3)
		s.deeds.hard += 1
		_tell("%s lost on purpose behind the market: %d gold, and 3 honor lost, because somebody always talks." % [names[id], BRIBE])
	elif kind == "trader":
		gift.call(3)
		s.honor[s.faction] += 1
		s.deeds.kind += 1
		_tell("%s told the trader no in front of everyone: +1 honor, and +1 Inner will for them." % names[id])
	elif kind == "home" and first:
		var home := Lodge.faction_of(id)
		s.food = maxi(0, s.food - HANDFUL)
		s.bond[home] = mini(3, s.bond[home] + 2)
		s.deeds.kind += 1
		_tell("%s went home for an evening with rice on their back. %s thinks better of you now." % [names[id], factions[home]])
	elif kind == "home":
		var home := Lodge.faction_of(id)
		gift.call(2)
		s.bond[home] = maxi(-3, s.bond[home] - 1)
		s.deeds.hard += 1
		_tell("%s stayed: +1 Fierceness. %s took it badly." % [names[id], factions[home]])
	elif kind == "sneak" and first:
		gift.call(2)
		Care.gold += 10
		s.honor[s.faction] = maxi(0, s.honor[s.faction] - 1)
		_tell("You praised %s: +1 Fierceness and 10 gold, but 1 honor lost." % names[id])
	elif kind == "sneak":
		gift.call(3)
		_tell("%s gave you their word: +1 Inner will." % names[id])
	elif first:
		s.teacher = id
		_tell("%s teaches now. Training is worth more, and everyone learns a little every day." % names[id])
	else:
		gift.call(5)
		_tell("%s fights on: +1 Endurance." % names[id])
	Tribe.save()
	Care.save()
	save()


static func _newcomer(words: String) -> void:
	s.guest = {"id": _fresh(s.faction, s.team)}
	_tell(words % names[s.guest.id])


static func _elsewhere() -> void:
	var two := others()
	for k in 2:
		if randf() < (0.58 if rains() else 0.62):
			var up := 1 + int(randf() < 0.4)
			s.honor[two[k]] += up
			_tell(["%s beat %s in the arena.", "%s kept their word to %s, and people noticed.", "%s won a hard fight against %s."].pick_random() % [names[s.rivals[two[k]].pick_random()], names[s.rivals[two[1 - k]].pick_random()]]
				+ " %s: +%d honor." % [factions[two[k]], up])


static func _visits() -> void:
	for f in others():
		if friend(f) and randf() < 0.2 + 0.12 * s.bond[f]:
			var hurt: Array = s.team.filter(Care.is_hurt)
			if hurt.size() > 1:
				Care.heal(hurt)
				_tell("%s sent their healer for a day." % factions[f])
			elif s.bond[f] >= 2 and randf() < 0.4:
				s.iron += 1
				_tell("%s sent good iron. The smith can make a Master piece from it." % factions[f])
			else:
				s.food += 1
				_tell("A basket of food came from %s." % factions[f])
	if not s.visited and s.guest.is_empty() and s.team.size() < most() and s.honor[s.faction] >= VISITOR[s.season]:
		s.visited = true
		_newcomer("%s heard of your honor and came to the Gathering Place.")


## The visitor stays, or walks on.
static func welcome(yes: bool) -> void:
	var id: String = s.guest.id
	var from: int = s.guest.get("from", -1)
	s.guest = {}
	if yes and from >= 0: # their village sends someone else from now on, and minds
		s.rivals[from][s.rivals[from].find(id)] = _fresh(from, s.rivals[from] + [id])
		s.offers = s.offers.filter(func(o): return o.foe != id)
		s.bond[from] = maxi(-3, s.bond[from] - 2)
		_tell("%s is not happy to lose %s." % [factions[from], names[id]])
	if yes:
		var levels: Array = s.team.map(func(one): return Tribe.of(one).level)
		s.team.append(id)
		Tribe.of(id).level = maxi(Tribe.of(id).level, levels.reduce(func(a, b): return a + b) / levels.size())
		s.bouts[id] = bouts(id)
		Tribe.save()
		_tell("%s fights for you now." % names[id])
	else:
		_tell("%s ate, thanked you and walked on." % names[id])
	save()


static func neighbours() -> Array:
	return range(NEIGHBOURS.size()).filter(func(k): return s.honor[s.faction] >= CROWDS[k]).map(func(k): return NEIGHBOURS[k])


# --- The feast --------------------------------------------------------------

## The table is laid, and the two others fight first. Whoever wins waits for you.
## In the rain everyone brings food, and `share` is yours.
static func table(share := 0) -> Dictionary:
	if not s.has("table"):
		var used := mini(s.food, share if rains() else FEAST)
		var honor := shared(used) if rains() else 2 if used >= FEAST else 1 if used >= 3 else 0
		s.food -= used
		s.honor[s.faction] = maxi(0, s.honor[s.faction] + honor)
		var two := others()
		var foes := two.map(func(f): return s.rivals[f][0])
		var luck: float = 0.5 + 0.06 * (s.honor[two[0]] - s.honor[two[1]])
		var first := 0 if randf() < clampf(luck, 0.2, 0.8) else 1
		s.honor[two[first]] += 2
		if honor >= 2:
			for f in two:
				s.bond[f] = mini(3, s.bond[f] + 1)
		s.table = {"used": used, "honor": honor, "from": two[first], "foe": foes[first], "lost": foes[1 - first]}
		save()
	return s.table


## The last evening. Everyone brings rice, then the two most honored villages are named.
static func last_table(share: int) -> Dictionary:
	if not s.final:
		var used := mini(s.food, share)
		var honor := shared(used)
		s.food -= used
		s.honor[s.faction] = maxi(0, s.honor[s.faction] + honor)
		for f in others():
			s.honor[f] += randi_range(1, 2)
			if honor >= 2:
				s.bond[f] = mini(3, s.bond[f] + 1)
		var two := leading()
		var mine: bool = s.faction in two
		s.final = {"used": used, "honor": honor, "two": two, "side": s.faction if mine else -1, "opened": mine, "helpers": [], "won": false}
		save()
	return s.final


## Third place opens the evening, then stands beside one of the two.
static func open_final(id: String) -> void:
	_go({"from": s.final.two[0], "foe": s.rivals[s.final.two[0]][0], "grade": 1, "opener": true}, id)


static func side_with(f: int) -> void:
	s.final.side = f
	ready_foe("datu-%d" % f, their_datu())
	save()


static func against() -> int:
	return s.final.two[1 - s.final.two.find(s.final.side)]


## The level the other Datu will have on the last evening.
static func their_datu() -> int:
	return clampi(6 * int(s.year), 1, Tribe.TOP)


static func level_for(o: Dictionary) -> int:
	return their_datu() if o.has("final") else level_of(o.grade)


## Datu against Datu.
static func last_fight(helpers: Array) -> void:
	s.final.helpers = helpers
	var mine := "datu-%d" % s.final.side
	_go({"from": against(), "foe": "datu-%d" % against(), "grade": 1, "final": true}, mine)


## What those beside a Datu add in the last fight, as attribute numbers; `i` is 0 for your side.
static func backing(i: int) -> Array:
	if not s.get("fight", {}).has("final"):
		return []
	var ids: Array = s.final.helpers if i == 0 else s.rivals[s.fight.from].slice(0, 2)
	var all := []
	for id in ids:
		for k in BACKING:
			all.append(STRENGTH[Tribe.kind(id)])
	return all


## A Datu's attributes with that help.
static func backed(i: int, all: Array) -> Array:
	for a in backing(i) if on else []:
		all[a] += 1
	return all


## Honor for what you put on the shared table. Your last food is worth more than your spare food.
static func shared(share: int) -> int:
	if harvest():
		return -1 if share == 0 else 0 if share < 4 else 1 if share < 8 else 2 if share < 12 else 3
	return -1 if share == 0 else (0 if share < 3 else 1 if share < 5 else 2) + int(share >= 3 and share >= s.food)


static func feast_fight(id: String) -> void:
	_go({"from": s.table.from, "foe": s.table.foe, "grade": 1}, id)


# --- What the player should know ---------------------------------------------

## How a fight looks for `id`: 0 good, 1 even, 2 risky. Every talent point more than the foe
## has is worth about one fight in twenty.
static func outlook(id: String, o: Dictionary) -> int:
	var theirs := Tribe.START + Tribe.PER_LEVEL * (maxi(Tribe.of(o.foe).level, level_for(o)) - 1)
	var better: int = Tribe.arms(id)[0] + Tribe.arms(id)[1] - Tribe.arms(o.foe)[0] - Tribe.arms(o.foe)[1]
	var chance: int = 50 + 5 * (Tribe.spent(id) - theirs) + roundi(1.7 * better) + (5 if o.has("final") else [15, 5, -7][o.grade]) - (22 if Care.is_hurt(id) else 0) - (10 if s.hungry else 0) - 4 * hardened()
	if mud():
		chance += 9 * (footing(id) - footing(o.foe))
	return 0 if chance >= 60 else 1 if chance >= 42 else 2


## What matters this morning, most urgent first: [urgent, words].
static func advice() -> Array:
	var must := []
	var good := []
	var free: Array = (s.team + ([datu()] if harvest() else [])).filter(func(id): return Tribe.points(id) > 0 and id != s.teacher)
	var nights := DAYS + 1 - int(s.day)
	if harvest():
		if s.field > 0:
			var need := ceili(float(s.field - nights * crop(false)) / maxi(1, crop() - crop(false))) # days with the most effort there
			if need >= nights:
				must.append("%d baskets are still in the field. That takes the most effort for %d %s, and %d %s left. The rest is lost." % [s.field, need, "day" if need == 1 else "days", nights, "day is" if nights == 1 else "days are"])
		if s.day >= 5 and Tribe.of(datu()).level < their_datu() and s.faction in leading():
			must.append("The last fight is Datu against Datu. Yours is level %d, theirs will be about %d. Train them." % [Tribe.of(datu()).level, their_datu()])
		if not liked():
			good.append("Grudges weigh more than friends just now. Help people up, or send them rice.")
	var hurt: Array = s.team.filter(Care.is_hurt)
	if s.hungry:
		must.append("Everyone is hungry: they fight weaker, and beds do not help. %s first." % ("Buy food" if storm() else "Get food"))
	elif s.day <= DAYS and s.food + crop(false) < eats():
		must.append("Not enough food for tonight. %s, or everyone goes hungry." % ("Buy some" if storm() else "Put the most effort into food" + (", or buy some" if rains() else "")))
	elif s.day <= DAYS and s.food + crop(false) == eats():
		must.append("After tonight's meal the food is gone.")
	if rains():
		if s.wet:
			must.append("The beds are wet and help nobody for %s." % ("one more day" if s.wet == 1 else "%d more days" % s.wet))
		if storm():
			good.append("Nobody can fight, fish or farm in the storm. A good day to train or rest.")
		elif s.day < DAYS and sky(s.day + 1) == STORM:
			must.append("Storm tomorrow: no fights, no fishing, no farming. Do today what cannot wait.")
	if not storm() and not all_hurt():
		for o in s.offers:
			if o.left == 1:
				must.append("%s's messenger leaves tonight. No answer counts as a no%s." % [names[o.foe], "" if o.has("death") else " and costs 1 honor" if s.refused else ", your free one"])
	if free:
		(must if s.offers and not storm() and s.season else good).append("Talent points to spend: %s. They win fights." % ", ".join(free.map(func(id): return names[id])))
	if mud() and s.offers:
		good.append("Mud today. Shield, Heavy and Staff Fighters stand firm; Skirmishers, Brawlers and Archers slip or miss.")
	if hurt.size() > Care.beds[s.faction] and Care.beds[s.faction] < Care.MOST_BEDS and Care.gold >= Care.price(s.faction):
		good.append("%d are hurt and you have %d %s. Another costs %d gold in the Healing House." % [hurt.size(), Care.beds[s.faction], "bed" if Care.beds[s.faction] == 1 else "beds", Care.price(s.faction)])
	for id in s.team:
		var ready := SLOTS.filter(func(w): return can_forge(id, w))
		if ready:
			good.append("%s waits in the hall, and %s is ready to carry it." % [s.chest[heirloom_for(id, ready[0])].name, names[id]] if owned(id, ready[0]) == 2 else "The smith can make %s for %s: %d gold." % ["a Fine piece" if owned(id, ready[0]) == 0 else "a Master piece", names[id], SMITH[owned(id, ready[0])]])
			break
	var left := nights
	if left <= 3 and not harvest():
		var enough := 5 + eats() * left if rains() else FEAST
		if s.food + (0 if rains() else left * (crop(false) - eats())) < enough:
			good.append("The feast is %s. For a great table have %d food %s; you have %d." % ["tomorrow" if left == 1 else "in %d days" % left, enough, "by now" if rains() else "that evening", s.food])
	if not s.stood and fit().is_empty() and s.offers and not storm():
		good.append("Nobody is well enough, but the Datu may fight once this season.")
	return must.map(func(w): return [true, w]) + good.map(func(w): return [false, w])


static func _close(words: String) -> void:
	s.over = true
	_tell(words)
	for f in 3:
		s.honor[f] = maxi(0, s.honor[f])
	if harvest():
		s.ending = ("loved" if liked() else "feared") if s.final.won else "respected" if liked() else "humbled"
	Care.end_day([])
	save()


## The three villages, most honored first; you are named first when level.
static func standing() -> Array:
	var all := range(3)
	all.sort_custom(func(a, b): return s.honor[a] * 10 + int(a == s.faction) > s.honor[b] * 10 + int(b == s.faction))
	return all


# --- Written down -----------------------------------------------------------

static func save() -> void:
	if Tribe.saving:
		Tribe.put(KEY, JSON.stringify(s))


static func forget() -> void:
	s = {}
	save()


## Anything that does not fit together means no campaign, rather than a broken one.
static func restore() -> void:
	s = {}
	if not Tribe.saving:
		return
	var words = Tribe.take(KEY)
	var was = JSON.parse_string(words) if words else null
	if was is Dictionary:
		was.merge(_extra())
	if was is Dictionary and _sound(was):
		s = _whole(was)
		People.meet(s)


static func _sound(w: Dictionary) -> bool:
	var numbers := func(list, size_): return list is Array and list.size() == size_ and list.all(func(n): return n is float or n is int)
	var known := func(id, f): return id is String and People.exists(id) and not id.begins_with("datu") and Lodge.faction_of(id) == f
	for key in ["faction", "day", "food", "refused", "season", "wet", "bought", "year", "field", "yard"]:
		if not (w.get(key) is float or w.get(key) is int) or w[key] < 0:
			return false
	if w.season > 2 or w.year < 1 or w.year > 90 or w.field > FIELD or w.yard > YARD.size() or w.wet > 3 or w.faction > 2 or w.day < 1 or w.day > DAYS + 1 or not numbers.call(w.get("honor"), 3) or not numbers.call(w.get("bond"), 3):
		return false
	for key in ["stood", "visited", "over", "seen", "hungry", "asked"]:
		if not w.get(key) is bool:
			return false
	var f := int(w.faction)
	if not w.get("team") is Array or w.team.size() < 1 or w.team.size() > MOST[1][2] or not w.team.all(func(id): return known.call(id, f) or (w.season > 0 or w.year > 1) and id is String and known.call(id, Lodge.faction_of(id))):
		return false
	if not w.get("rivals") is Array or w.rivals.size() != 3 or not w.get("offers") is Array or not w.get("news") is Array:
		return false
	for k in 3:
		if not w.rivals[k] is Array or (k != f and (w.rivals[k].size() != 3 or not w.rivals[k].all(func(id): return known.call(id, k)))):
			return false
	var bout := func(o) -> bool: return o is Dictionary and (o.get("from") is float or o.get("from") is int) and int(o.from) in range(3) and int(o.from) != f and known.call(o.get("foe"), int(o.from))
	if not w.get("plan") is Dictionary or not w.plan.get("focus") in ["fight", "train", "farm", "fish", "rest"] or not ["train", "fight", "who"].all(func(key): return w.plan.get(key) is String) or not w.plan.get("stake") is bool:
		return false
	if not w.final is Dictionary or not w.deeds is Dictionary or not _lasting().deeds.keys().all(func(key): return w.deeds.get(key) is float or w.deeds.get(key) is int):
		return false
	if not w.ending in ["", "loved", "feared", "respected", "humbled"] or not w.mark in ["", "loved", "feared", "respected", "humbled"]:
		return false
	if not w.gave is Array or not w.gave.all(func(n): return (n is float or n is int) and int(n) in range(3)) or not w.boasted is Array or not w.helped is Array or not (w.boasted + w.helped).all(func(id): return id is String and known.call(id, Lodge.faction_of(id))):
		return false
	var anyone := func(id) -> bool: return People.exists(id)
	var whole := func(n) -> bool: return (n is float or n is int) and n >= 0
	for key in ["bouts", "wins"]:
		if not w.get(key) is Dictionary or not w[key].keys().all(anyone) or not w[key].values().all(whole):
			return false
	if not w.get("fallen") is Array or not w.fallen.all(func(d): return d is Dictionary and anyone.call(d.get("id")) and anyone.call(d.get("by")) and d.get("ours") is bool and ["level", "fights", "wins", "year", "season"].all(func(key): return whole.call(d.get(key))) and int(d.season) < 3):
		return false
	if not whole.call(w.iron) or not whole.call(w.heired) or not w.earned is bool or not w.chest is Array or not w.chest.all(func(c): return c is Dictionary and c.get("what") in SLOTS and c.get("name") is String and c.get("kind") in BoutSim.CLASSES):
		return false
	if w.fight is Dictionary and w.fight.has("dies") and not (w.fight.dies is Array and w.fight.dies.size() == 2 and w.fight.dies.all(func(b): return b is bool)):
		return false
	if w.after is Dictionary and w.after.has("dead") and not (w.after.dead is String and w.after.get("by") is String and (w.after.dead == w.after.get("foe") and People.exists(w.after.by) if w.after.get("won") else w.after.dead in w.team and anyone.call(w.after.by))):
		return false
	if w.final:
		var e: Dictionary = w.final
		if w.season != 2 or not numbers.call(e.get("two"), 2) or not e.two.all(func(n): return int(n) in range(3)) or int(e.two[0]) == int(e.two[1]):
			return false
		if not (e.get("side") is float or e.get("side") is int) or int(e.side) != -1 and not int(e.side) in [int(e.two[0]), int(e.two[1])] or not e.get("opened") is bool or not e.get("won") is bool:
			return false
		if not e.get("helpers") is Array or not e.helpers.all(func(id): return id in w.team) or not (e.get("honor") is float or e.get("honor") is int):
			return false
	var last := func(o) -> bool: # Datu against Datu
		return w.final and int(w.final.side) >= 0 and (o.get("from") is float or o.get("from") is int) and int(o.from) in range(3) and int(o.from) != int(w.final.side) and o.get("foe") == "datu-%d" % int(o.from)
	var graded := func(o) -> bool: return bout.call(o) and (o.get("grade") is float or o.get("grade") is int) and int(o.grade) in range(3)
	if not w.offers.all(func(o): return graded.call(o) and (o.get("left") is float or o.get("left") is int)):
		return false
	if not w.news.all(func(n): return n is Array and n.size() == 2 and (n[0] is float or n[0] is int) and n[1] is String):
		return false
	for key in ["fight", "after", "guest"]:
		if not w.get(key) is Dictionary:
			return false
	if w.fight and w.fight.has("final"):
		if not last.call(w.fight) or w.fight.get("id") != "datu-%d" % int(w.final.side) or w.fight.get("feast") != true or not (w.fight.get("seed") is float or w.fight.get("seed") is int) or not (w.fight.get("grade") is float or w.fight.get("grade") is int) or not int(w.fight.grade) in range(3):
			return false
	elif w.fight and not (graded.call(w.fight) and (w.fight.get("id") in w.team or w.fight.get("id") == "datu-%d" % f) and w.fight.get("feast") is bool and (w.fight.get("seed") is float or w.fight.get("seed") is int)):
		return false
	if w.after and not ((last.call(w.after) if w.after.has("final") else bout.call(w.after)) and w.after.get("won") is bool and w.after.get("feast") is bool and w.after.get("fresh") is Array):
		return false
	if w.guest and not known.call(w.guest.get("id"), f):
		var from = w.guest.get("from")
		if not (from is float or from is int) or not int(from) in range(3) or int(from) == f or not w.guest.get("id") in w.rivals[int(from)]:
			return false
	if not numbers.call(w.weather, DAYS + 1 if w.season == 1 else 0) or not w.weather.all(func(n): return int(n) in range(3)):
		return false
	if not w.trouble in ["", "river", "roof", "travelers", "field", "thief"] or not (w.from is float or w.from is int) or w.trouble in ["river", "thief"] and (int(w.from) == f or not int(w.from) in range(3)):
		return false
	if not w.troubles is Array or not w.stories is Array or not (w.troubles + w.stories).all(func(n): return n is String) or not w.story is Dictionary or not w.teacher is String or w.teacher and not w.teacher in w.team:
		return false
	if w.story and not (w.story.get("kind") in ["sneak", "teacher", "trader", "home", "heirloom"] and w.story.get("id") in w.team):
		return false
	if w.has("table"):
		var t = w.table
		if not bout.call(t) or not known.call(t.get("lost"), 3 - f - int(t.from)) or not (t.get("used") is float or t.get("used") is int) or not (t.get("honor") is float or t.get("honor") is int):
			return false
	return true


## JSON knows no whole numbers.
static func _whole(value):
	if value is float:
		return int(value)
	if value is Array:
		return value.map(_whole)
	if value is Dictionary:
		var out := {}
		for key in value:
			out[key] = _whole(value[key])
		return out
	return value
