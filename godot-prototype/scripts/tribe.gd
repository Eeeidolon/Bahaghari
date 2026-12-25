class_name Tribe
extends RefCounted
## What each mandirigma has become: attributes, level, skill points and skills.
## The rules in BoutSim only see the finished numbers from sheet().

## In the order the rules use them; SHOWN is the order on screen.
const ATTRIBUTES := [
	["Talas", "Sharpness", "Attacks are harder to dodge"],
	["Liksi", "Agility", "Dodges more often"],
	["Bagsik", "Fierceness", "Longer, harder combos"],
	["Loob", "Inner will", "Blocks more often"],
	["Lakas", "Strength", "Hits harder"],
	["Tatag", "Endurance", "More health"],
]
const SHOWN := [4, 5, 1, 0, 2, 3]
const TYPICAL_DODGE := 0.16 ## of the nine classes
const TYPICAL_BLOCK := 0.18
const START := 3 ## points at level 1
const PER_LEVEL := 2
const TOP := 10
const GATES := [0, 5, 11, 17] ## points spent before each tier opens
const ONCE := [0, 3, 7, 11] ## what they were: skills learned then are kept
const KEY := "dangal-prototype-tribe"

static var folk := {} ## id -> {"level", "xp", "learned": {node: true}}
static var saving := true
static var reading := false ## learning again what was written down
static var book := "" ## the campaign keeps its people apart from Quick Fight's


## Everyone has the class's 30 points, shifted by one here and there, always the same way.
static func born(id: String, type: String, leads: bool) -> Array:
	var base: Array = BoutSim.PROFILES["datu" if leads else type].duplicate()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(id)
	var free := [0, 1, 2, 3, 4, 5]
	for k in 1 + dice.randi() % 2:
		var up := free.filter(func(i): return base[i] < 10)
		var more: int = up[dice.randi() % up.size()]
		free.erase(more)
		var down := free.filter(func(i): return base[i] > 1)
		var less: int = down[dice.randi() % down.size()]
		free.erase(less)
		base[more] += 1
		base[less] -= 1
	if People.is_new(id): # their nature
		var bent: Array = People.trait_of(id)[3]
		if bent[0] >= 0:
			base[bent[0]] = mini(10, base[bent[0]] + 1)
		if bent[1] >= 0:
			base[bent[1]] = maxi(1, base[bent[1]] - 1)
	return base


static func of(id: String) -> Dictionary:
	if not folk.has(id):
		folk[id] = {"level": 1, "xp": 0, "learned": {}}
	return folk[id]


## Whose tree this is: the class in the name, or "datu".
static func kind(id: String) -> String:
	return "datu" if id.begins_with("datu") else id.split("-")[2]


## A place in the tree is "path.tier.s" for a skill or "path.tier.row.step" for a small step.
static func needs(node: String) -> Array:
	var p := node.split(".")
	var tier := int(p[1])
	if p[2] != "s": # the small steps start at the tier's skill
		return ["%s.%d.s" % [p[0], tier]] if p[3] == "0" else ["%s.%d.%s.0" % [p[0], tier, p[2]]]
	return [] if tier == 0 else ["%s.%d.0.1" % [p[0], tier - 1], "%s.%d.1.1" % [p[0], tier - 1]]


static func spent(id: String) -> int:
	return of(id).learned.size()


static func points(id: String) -> int:
	return START + PER_LEVEL * (of(id).level - 1) - spent(id)


## Empty when it can be learned, otherwise the reason it cannot.
static func blocked(id: String, node: String) -> String:
	var learned: Dictionary = of(id).learned
	if learned.has(node):
		return "Learned"
	var tier := int(node.split(".")[1])
	if spent(id) < (ONCE if reading else GATES)[tier]:
		return "Opens after %d points are spent" % GATES[tier]
	var before := needs(node)
	if before and not before.any(func(n): return learned.has(n)):
		return "Learn the step before it first"
	return "" if points(id) > 0 else "No skill points left"


static func learn(id: String, node: String) -> bool:
	if blocked(id, node):
		return false
	of(id).learned[node] = true
	save()
	return true


static func forget(id: String) -> void:
	of(id).learned.clear()
	save()


## The best tier the points spent allow to carry: 0 Plain to 3 Heirloom.
static func opened(id: String) -> int:
	return GATES.filter(func(g): return spent(id) >= g).size() - 1


## The tier of the "weapon" or the "guard" someone fights with: what they own, as far as
## their points allow.
static func tier(id: String, what: String) -> int:
	return mini(int(of(id).get("gear", {}).get(what, 0)), opened(id))


## Every shield and armor has a tier too, and it changes a little how a fight goes.
static func arms(id: String) -> Array:
	return [tier(id, "weapon"), tier(id, "guard")] if Season.on and not id.begins_with("datu") else [0, 0]


## The skill at a place, or an empty list for a small step.
static func skill_at(id: String, node: String) -> Array:
	var p := node.split(".")
	return Talents.TREES[kind(id)][int(p[0])][4][int(p[1])] if p[2] == "s" else []


## The attribute a small step raises. Each path leans on its first, then its second.
static func attribute_at(id: String, node: String) -> int:
	var p := node.split(".")
	var three: Array = Talents.TREES[kind(id)][int(p[0])][3]
	return three[[[0, 0, 1, 1], [0, 1, 2, 2], [0, 0, 1, 2]][int(p[1])][int(p[2]) * 2 + int(p[3])]]


## In the order of the tree.
static func skills(id: String) -> Array:
	var all := []
	for node in nodes():
		if of(id).learned.has(node) and skill_at(id, node):
			all.append(skill_at(id, node))
	return all


static func attributes(id: String, type: String, leads: bool) -> Array:
	var all := born(id, type, leads)
	for node in of(id).learned:
		if not skill_at(id, node):
			all[attribute_at(id, node)] += 1
	for a in of(id).get("gift", []): # what a story in the campaign left behind
		all[a] += 1
	return all


## What an attribute comes to for this fighter, in plain numbers. `more` adds points to it.
static func worth(id: String, type: String, leads: bool, a: int, more := 0) -> String:
	var own := attributes(id, type, leads)
	own[a] += more
	var f := {"type": type, "personality": 1, "arms": arms(id), "isDatu": leads, "leads" if leads else "attributes": own}
	var u := BoutSim.stats(f)
	match a:
		0:
			return "%d%% to land a hit" % roundi(100 * (1 - TYPICAL_DODGE - TYPICAL_BLOCK + u.accuracy))
		1:
			return "%d%% to dodge" % roundi(100 * u.dodge)
		2:
			if BoutSim.RANGED.has(type):
				return "%.2f s to draw" % (0.7 * u.draw)
			return "%d%% to combo" % roundi(100 * (0.35 + u.pressure + (0.16 if type == "blade" and not leads else 0.0)))
		3:
			return "%d%% to block" % roundi(100 * u.guard)
		4:
			var first: String = {"shield": "shieldCut", "spear": "spearThrust", "skirmisher": "knifeJab", "blade": "bladeCut", "heavy": "chop", "brawler": "punch", "staff": "staffSwing", "archer": "aim", "javelin": "cast"}[type]
			return "%.1f damage a hit" % (u.attack * 0.43 if leads else BoutSim.average(type, first, u.attack) * u.shot_force)
	return "%d health" % u.max_hp


static func xp_needed(level: int) -> int: # as in the live game
	return 20 + 15 * (level - 1)


## Returns the new level, or 0 when it stays the same.
static func gain(id: String, xp: int) -> int:
	var f := of(id)
	var before: int = f.level
	if before >= TOP:
		return 0
	f.xp += roundi(xp * People.effect(id, "learn", 1.0))
	while f.level < TOP and f.xp >= xp_needed(f.level):
		f.xp -= xp_needed(f.level)
		f.level += 1
	if f.level == TOP:
		f.xp = 0
	save()
	return f.level if f.level > before else 0


static func save() -> void:
	if not saving:
		return
	var plain := {}
	for id in folk:
		if folk[id].level > 1 or folk[id].xp or folk[id].learned or folk[id].get("gift") or folk[id].get("gear"):
			plain[id] = {"level": folk[id].level, "xp": folk[id].xp, "learned": folk[id].learned.keys()}
			if folk[id].get("gift"):
				plain[id].gift = folk[id].gift
			for more in ["gear", "heir"]:
				if folk[id].get(more):
					plain[id][more] = folk[id][more]
	put(KEY + book, JSON.stringify(plain))


## Writes something down under a name, wherever this machine keeps things.
static func put(key: String, words: String) -> void:
	var shelf = _shelf()
	if shelf:
		shelf.setItem(key, words)
		return
	var out := FileAccess.open(place(key), FileAccess.WRITE)
	if out:
		out.store_string(words)


static func take(key: String):
	var shelf = _shelf()
	if shelf:
		return shelf.getItem(key)
	return FileAccess.get_file_as_string(place(key)) if FileAccess.file_exists(place(key)) else null


static func place(key: String) -> String:
	return "user://%s.json" % key.trim_prefix("dangal-prototype-")


## The browser's own storage keeps a change at once; the engine's files there take
## a second or two and can be lost when the page is closed. The page prepares it
## (head_include in export_presets.cfg) because some pages are not allowed any.
static func _shelf():
	return JavaScriptBridge.get_interface("dangalShelf") if OS.has_feature("web") else null


## Saved places are learned again one by one, so a damaged or older file cannot give impossible ones.
static func restore() -> void:
	folk = {}
	if not saving:
		return
	var words = take(KEY + book)
	if not words:
		return
	var plain = JSON.parse_string(words)
	if not plain is Dictionary:
		return
	saving = false
	reading = true
	var all := nodes()
	for id in plain:
		var was = plain[id]
		if not was is Dictionary or not was.get("learned") is Array:
			continue
		People.meet(id)
		folk[id] = {"level": clampi(int(was.get("level", 1)), 1, TOP), "xp": maxi(0, int(was.get("xp", 0))), "learned": {}}
		if was.get("gift") is Array:
			folk[id].gift = was.gift.filter(func(a): return (a is float or a is int) and int(a) in range(6)).slice(0, 12).map(func(a): return int(a))
		if was.get("gear") is Dictionary:
			folk[id].gear = {}
			for what in Season.SLOTS:
				if was.gear.get(what) is float or was.gear.get(what) is int:
					folk[id].gear[what] = clampi(int(was.gear[what]), 0, 3)
			if was.get("heir") is Dictionary: # the names of what is an heirloom
				folk[id].heir = {}
				for what in Season.SLOTS:
					if was.heir.get(what) is String and folk[id].gear.get(what) == 3:
						folk[id].heir[what] = was.heir[what]
		if was.get("forged") is float or was.get("forged") is int: # from before there were tiers
			folk[id].gear = {"weapon" if int(was.forged) == 4 else "guard": 1}
		for turn in was.learned.size():
			for node in was.learned:
				if node in all:
					learn(id, node)
	reading = false
	saving = true


static func nodes() -> Array:
	var all := []
	for path in 3:
		for tier in 4:
			all.append("%d.%d.s" % [path, tier])
			if tier < 3:
				for row in 2:
					for step in 2:
						all.append("%d.%d.%d.%d" % [path, tier, row, step])
	return all
