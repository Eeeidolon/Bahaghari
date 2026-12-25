class_name Season
extends RefCounted
## The campaign "Three Seasons, One Honor". So far its first season, Tagtanim, the planting:
## eight days with one thing to do on each, then the feast. Only rules here; the boards are in
## season_board.gd. The campaign keeps its own levels, gold and injuries (Tribe.book), so
## Quick Fight's stay as they are.
## Everything is in `s`, plain enough to be written down as it is.

const DAYS := 8
const KEY := "dangal-prototype-season"
const GRADES := ["Easy", "Even", "Hard"]
const FORCE := [0.955, 0.985, 1.02] ## a foe's strength; 0.03 is worth about one fight in ten
const PAY := [10, 14, 20]
const TEAM := 3
const MOST := 4 ## in this season
const OPEN := 3 ## messengers waiting at once
const VISITOR := 5 ## honor that brings one
const FEAST := 6 ## food for a table people talk about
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


## Six to meet, each of another class.
static func six(faction: int) -> Array:
	var kinds: Array = BoutSim.CLASSES.keys()
	kinds.shuffle()
	return kinds.slice(0, 6).map(func(k): return _one(faction, k))


static func _one(faction: int, kind: String) -> String:
	return "%s-%s-%s" % [["olive-rattan", "indigo-clay", "rust-sand"][faction], kind, ["a", "b"].pick_random()]


## A new campaign. Everyone starts again at level 1.
static func begin(faction: int, team: Array) -> void:
	on = true
	Tribe.book = "-season"
	Tribe.folk = {}
	Care.fresh()
	Care.lead = team[0]
	s = {"faction": faction, "team": team.duplicate(), "day": 1, "honor": [0, 0, 0], "bond": [0, 0, 0], "food": 2, "offers": [], "refused": 0,
		"stood": false, "fight": {}, "after": {}, "guest": {}, "visited": false, "rivals": [[], [], []], "news": [], "over": false, "seen": false}
	for f in others(): # the same three come back all year
		s.rivals[f] = six(f).slice(0, 3)
	_offer(0)
	_offer(0 if randf() < 0.5 else 1)
	_tell("Planting time. The other two villages have already sent messengers.")
	Tribe.save()
	Care.save()
	save()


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
	return s.team.filter(func(id): return not Care.unfit(id))


## Once a season the Datu steps in; at the feast also when nobody else can.
static func datu_can() -> bool:
	return not s.stood or feast_day() and fit().is_empty()


static func can_fight() -> Array:
	return fit() + ([datu()] if datu_can() else [])


static func all_hurt() -> bool:
	return s.team.all(Care.is_hurt)


## Waiting for the feast to begin, the fight to end or the season to turn: no ordinary day.
static func free_day() -> bool:
	return not s.over and s.day <= DAYS and s.after.is_empty() and s.fight.is_empty()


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
	s.offers.append({"from": f, "foe": foes.pick_random(), "grade": grade, "left": 3})


static func level_of(grade: int) -> int:
	return clampi(1 + (int(s.day) - 1) / 3 + (grade - 1 if s.day > 3 else 0), 1, Tribe.TOP)


## A rival grows on their own: the level of the day, and every point spent.
static func ready_foe(id: String, grade: int) -> void:
	var f := Tribe.of(id)
	f.level = maxi(f.level, level_of(grade))
	var was := Tribe.saving
	Tribe.saving = false
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(id)
	while Tribe.points(id) > 0:
		var open := Tribe.nodes().filter(func(n): return Tribe.blocked(id, n) == "")
		if open.is_empty():
			break
		Tribe.learn(id, open[dice.randi() % open.size()])
	Tribe.saving = was
	Tribe.save()


## Honor for winning, and for losing.
static func prize(offer: Dictionary) -> int:
	return int(offer.grade) + 1 + int(grudge(offer.from))


static func refuse(k: int) -> void:
	var o: Dictionary = s.offers[k]
	s.offers.remove_at(k)
	_refused(o, "%s's messenger goes home with a polite no." % names[o.foe])
	save()


static func _refused(o: Dictionary, words: String) -> void:
	s.refused += 1
	if s.refused == 1:
		_tell(words + " Everyone may say no once.")
	else:
		s.honor[s.faction] = maxi(0, s.honor[s.faction] - 1)
		_tell(words + " People talk: 1 honor lost.")


## Both step into the arena. It is written down first, so closing the page changes nothing.
static func accept(k: int, id: String) -> void:
	var o: Dictionary = s.offers[k]
	s.offers.remove_at(k)
	_go(o, id)


static func _go(o: Dictionary, id: String) -> void:
	ready_foe(o.foe, o.grade)
	s.fight = {"from": o.from, "foe": o.foe, "grade": o.grade, "id": id, "seed": randi() % 100000, "feast": feast_day()}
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
	if won:
		honor = 4 if f.feast else prize(f)
	elif f.feast or grade == 2:
		honor = 1 # it was brave
	s.honor[s.faction] += honor
	var gold: int = (PAY[grade] if won else 6) + mini(10, s.honor[s.faction] / 2) + (10 if f.feast else 0)
	if s.faction == 2:
		gold = ceili(gold * 1.25) # Rust Sand's crowd pays best
	Care.gold += gold
	if honor:
		said.append("+%d honor%s." % [honor, "" if won else " for courage"])
	said.append("%d gold." % gold)
	var fresh := []
	var bad: bool = how in ["killed", "fatal"] or luck.call() < 0.4
	if f.id != datu():
		if not won and grade == 2 and bad:
			fresh = _hurt(f.id, "serious", 5)
		elif not won and luck.call() < [0.75, 0.95, 1.0][grade] or won and luck.call() < [0.15, 0.3, 0.4][grade]:
			fresh = _hurt(f.id, "minor", 3)
	if fresh:
		said.append("%s is %s hurt." % [names[f.id], "seriously" if Care.unfit(f.id) else "lightly"])
	s.after = {"from": f.from, "foe": f.foe, "won": won, "feast": f.feast, "fresh": fresh}
	if f.feast and not won:
		s.honor[f.from] += 3
	Care.save()
	save()
	return said


static func _hurt(id: String, kind: String, days: int) -> Array:
	if Care.hurt.has(id) and Care.hurt[id].type == "serious":
		return []
	Care.hurt[id] = {"type": kind, "days": days, "turn": 0}
	return [id]


static func xp(id: String, won: bool) -> int:
	return Tribe.gain(id, 25 if won else 18)


## A hand for the loser, or a word to the crowd ("help", "boast"), or nothing after a loss.
static func answer(what: String) -> void:
	var a: Dictionary = s.after
	s.after = {}
	var village: String = factions[a.from]
	var words := "%s won, and nobody could say otherwise." % names[a.foe]
	if what == "help" and a.won:
		s.honor[s.faction] += 1
		s.bond[a.from] = mini(3, s.bond[a.from] + 1)
		words = "You helped %s up. %s will remember it." % [names[a.foe], village]
	elif what == "boast" and a.won:
		Care.gold += 10
		s.bond[a.from] = maxi(-3, s.bond[a.from] - 1)
		words = "The crowd loved your boast. %s did not." % village
	if a.feast:
		_close(words)
	else:
		night(a.fresh, words)


# --- The other days ---------------------------------------------------------

static func train(id: String) -> void:
	var grown := Tribe.gain(id, 16)
	night([], "%s trained all day%s" % [names[id], ", and is now level %d." % grown if grown else "."])


static func crop() -> int:
	return 3 if s.faction == 0 else 2


static func farm() -> void:
	s.food += crop()
	night([], "The whole village worked the rows: %d more food." % crop())


static func rest() -> void:
	Care.end_day([])
	night([], "A quiet day. The hurt heal twice as fast.")


## The night, and what the others did meanwhile.
static func night(fresh: Array, words: String) -> void:
	var before: Array = s.team.filter(Care.is_hurt)
	var waiting := all_hurt()
	s.day += 1
	_tell(words)
	Care.end_day(fresh)
	var well := before.filter(func(id): return not Care.is_hurt(id))
	if well:
		_tell("Well again: %s." % ", ".join(well.map(func(id): return names[id])))
	if s.day > DAYS: # nobody is blamed for going home to the feast
		s.offers = []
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
		if randf() < (0.6 if s.offers.is_empty() else 0.3):
			_offer()
	else:
		_tell("The planting is done. Tonight all three villages feast, and each sends one mandirigma.")
	save()
	Care.save()


static func _elsewhere() -> void:
	var two := others()
	for k in 2:
		if randf() < 0.62:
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
			else:
				s.food += 1
				_tell("A basket of food came from %s." % factions[f])
	if not s.visited and s.guest.is_empty() and s.team.size() < MOST and s.honor[s.faction] >= VISITOR:
		var kinds: Array = BoutSim.CLASSES.keys().filter(func(k): return not s.team.any(func(id): return Tribe.kind(id) == k))
		s.guest = {"id": _one(s.faction, kinds.pick_random())}
		s.visited = true
		_tell("%s heard of your honor and came to the Gathering Place." % names[s.guest.id])


## The visitor stays, or walks on.
static func welcome(yes: bool) -> void:
	var id: String = s.guest.id
	s.guest = {}
	if yes:
		var levels: Array = s.team.map(func(one): return Tribe.of(one).level)
		s.team.append(id)
		Tribe.of(id).level = maxi(1, levels.reduce(func(a, b): return a + b) / levels.size())
		Tribe.save()
		_tell("%s fights for you now." % names[id])
	else:
		_tell("%s ate, thanked you and walked on." % names[id])
	save()


static func neighbours() -> Array:
	return range(NEIGHBOURS.size()).filter(func(k): return s.honor[s.faction] >= CROWDS[k]).map(func(k): return NEIGHBOURS[k])


# --- The feast --------------------------------------------------------------

## The table is laid, and the two others fight first. Whoever wins waits for you.
static func table() -> Dictionary:
	if not s.has("table"):
		var used := mini(s.food, FEAST)
		var honor := 2 if used >= FEAST else 1 if used >= 3 else 0
		s.food -= used
		s.honor[s.faction] += honor
		var two := others()
		var foes := two.map(func(f): return s.rivals[f][0])
		var luck: float = 0.5 + 0.06 * (s.honor[two[0]] - s.honor[two[1]])
		var first := 0 if randf() < clampf(luck, 0.2, 0.8) else 1
		s.honor[two[first]] += 2
		if honor == 2:
			for f in two:
				s.bond[f] = mini(3, s.bond[f] + 1)
		s.table = {"used": used, "honor": honor, "from": two[first], "foe": foes[first], "lost": foes[1 - first]}
		save()
	return s.table


static func feast_fight(id: String) -> void:
	_go({"from": s.table.from, "foe": s.table.foe, "grade": 1}, id)


static func _close(words: String) -> void:
	s.over = true
	_tell(words)
	for f in 3:
		s.honor[f] = maxi(0, s.honor[f])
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
	if was is Dictionary and _sound(was):
		s = _whole(was)


static func _sound(w: Dictionary) -> bool:
	var numbers := func(list, size_): return list is Array and list.size() == size_ and list.all(func(n): return n is float or n is int)
	var known := func(id, f): return id is String and id in Fighter.data.order and not id.begins_with("datu") and Lodge.faction_of(id) == f
	for key in ["faction", "day", "food", "refused"]:
		if not (w.get(key) is float or w.get(key) is int) or w[key] < 0:
			return false
	if w.faction > 2 or w.day < 1 or w.day > DAYS + 1 or not numbers.call(w.get("honor"), 3) or not numbers.call(w.get("bond"), 3):
		return false
	for key in ["stood", "visited", "over", "seen"]:
		if not w.get(key) is bool:
			return false
	var f := int(w.faction)
	if not w.get("team") is Array or w.team.size() < 1 or w.team.size() > 8 or not w.team.all(func(id): return known.call(id, f)):
		return false
	if not w.get("rivals") is Array or w.rivals.size() != 3 or not w.get("offers") is Array or not w.get("news") is Array:
		return false
	for k in 3:
		if not w.rivals[k] is Array or (k != f and (w.rivals[k].size() != 3 or not w.rivals[k].all(func(id): return known.call(id, k)))):
			return false
	var bout := func(o) -> bool: return o is Dictionary and (o.get("from") is float or o.get("from") is int) and int(o.from) in range(3) and int(o.from) != f and known.call(o.get("foe"), int(o.from))
	var graded := func(o) -> bool: return bout.call(o) and (o.get("grade") is float or o.get("grade") is int) and int(o.grade) in range(3)
	if not w.offers.all(func(o): return graded.call(o) and (o.get("left") is float or o.get("left") is int)):
		return false
	if not w.news.all(func(n): return n is Array and n.size() == 2 and (n[0] is float or n[0] is int) and n[1] is String):
		return false
	for key in ["fight", "after", "guest"]:
		if not w.get(key) is Dictionary:
			return false
	if w.fight and not (graded.call(w.fight) and (w.fight.get("id") in w.team or w.fight.get("id") == "datu-%d" % f) and w.fight.get("feast") is bool and (w.fight.get("seed") is float or w.fight.get("seed") is int)):
		return false
	if w.after and not (bout.call(w.after) and w.after.get("won") is bool and w.after.get("feast") is bool and w.after.get("fresh") is Array):
		return false
	if w.guest and not known.call(w.guest.get("id"), f):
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
