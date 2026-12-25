class_name Care
extends RefCounted
## Days, gold, injuries and healing beds, by the live game's rules. A day passes after
## every fight, or when the village rests. The Datus lead and never need a bed, and in
## this prototype nobody dies: whoever would have is seriously hurt instead.
## A light injury costs 5% instead of the live 14%: here that wins one even fight in four, not one in fifteen.

const MOST_BEDS := 4
const KEY := "dangal-prototype-care"
const WIN := 16
const LOSS := 6
const HURT_FORCE := 0.95 ## what is left of a fighter's strength and quickness

static var on := false ## the tests of the arena fight without lasting injuries
static var day := 1
static var gold := 40
static var beds := [1, 1, 1] ## in each faction's Healing House
static var lead := "" ## who fights on your side; their faction is yours
static var hurt := {} ## id -> {"type", "days", "turn"}: a higher turn gets a bed first


static func is_hurt(id: String) -> bool:
	return on and hurt.has(id)


## Too badly hurt to fight.
static func unfit(id: String) -> bool:
	return is_hurt(id) and hurt[id].type == "serious"


## Everyone hurt in a faction, whoever has a bed first.
static func patients(faction: int) -> Array:
	if not on:
		return []
	var ids: Array = hurt.keys().filter(func(id): return Season.on or Lodge.faction_of(id) == faction) # in the campaign only your own can be hurt, wherever they came from
	var place := {}
	for k in ids.size():
		place[ids[k]] = [-hurt[ids[k]].turn, 0 if hurt[ids[k]].type == "serious" else 1, k]
	ids.sort_custom(func(a, b): return place[a] < place[b])
	return ids


static func in_bed(id: String) -> bool:
	var f := Season.ours() if Season.on else Lodge.faction_of(id)
	return patients(f).find(id) in range(beds[f])


## How many days of the injury one night takes away.
static func _pace(id: String, bed: bool) -> int:
	if Season.on:
		bed = bed and Season.beds_help()
	return 1 + (1 + int(hurt[id].type == "minor") + int(Season.on and Season.rains()) if bed else 0) + int(Season.on and Season.ours() == 1) # the healer's strength is minor wounds; in the campaign Indigo Clay heals fastest


## Some heal a day sooner than others, some a day later.
static func lasts(id: String, days_: int) -> int:
	return maxi(1, days_ + int(People.effect(id, "heal", 0)))


## Days until this one is well, if nothing changes.
static func days(id: String) -> int:
	return ceili(float(hurt[id].days) / _pace(id, in_bed(id)))


static func words(id: String) -> String:
	var left := days(id)
	return "%s hurt, well in %d %s" % ["Seriously" if unfit(id) else "Lightly", left, "day" if left == 1 else "days"]


static func give_bed(id: String) -> void:
	var top := 0
	for other in hurt:
		top = maxi(top, hurt[other].turn)
	hurt[id].turn = top + 1
	save()


static func price(faction: int) -> int:
	return beds[faction] * 20


static func add_bed(faction: int) -> bool:
	if beds[faction] >= MOST_BEDS or gold < price(faction):
		return false
	gold -= price(faction)
	beds[faction] += 1
	save()
	return true


## The night passes. Returns who is well again. `fresh` were hurt today and only start tomorrow.
static func end_day(fresh: Array = []) -> Array:
	var resting := hurt.keys().filter(in_bed)
	var well := []
	for id in hurt.keys():
		if id in fresh:
			continue
		hurt[id].days -= _pace(id, id in resting)
		if hurt[id].days <= 0:
			well.append(id)
	for id in well:
		hurt.erase(id)
	day += 1
	save()
	return well


## One more night's healing for these.
static func heal(ids: Array) -> void:
	for id in ids:
		hurt[id].days -= _pace(id, in_bed(id))
	for id in ids:
		if hurt[id].days <= 0:
			hurt.erase(id)


## After a fight: pay, injuries, and the night. `pair` is left and right, and the left
## side is yours. `luck` gives numbers from 0 to 1. Returns who got hurt.
static func after_fight(pair: Array, winner: int, how: String, luck: Callable) -> Array:
	if not on:
		return []
	gold += WIN if winner == 0 else LOSS
	var fresh := []
	var beaten: String = pair[1 - winner]
	if not beaten.begins_with("datu"):
		var serious: bool = how in ["killed", "fatal"] or how == "spared" and luck.call() < 0.55
		if serious or not unfit(beaten):
			hurt[beaten] = {"type": "serious" if serious else "minor", "days": lasts(beaten, 3 if serious else 2), "turn": 0}
			fresh.append(beaten)
	var best: String = pair[winner]
	if not best.begins_with("datu") and not hurt.has(best) and luck.call() < 0.22:
		hurt[best] = {"type": "minor", "days": lasts(best, 2), "turn": 0}
		fresh.append(best)
	end_day(fresh)
	return fresh


static func save() -> void:
	if not (Tribe.saving and on):
		return
	Tribe.put(KEY + Tribe.book, JSON.stringify({"day": day, "gold": gold, "beds": beds, "hurt": hurt, "lead": lead}))


static func fresh() -> void:
	day = 1
	gold = 40
	beds = [1, 1, 1]
	hurt = {}
	lead = ""


## Takes back only what makes sense, so a damaged file does no harm.
static func restore() -> void:
	fresh()
	if not (Tribe.saving and on):
		return
	var kept = Tribe.take(KEY + Tribe.book)
	var was = JSON.parse_string(kept) if kept else null
	if not was is Dictionary:
		return
	day = maxi(1, int(_number(was.get("day"), 1)))
	gold = maxi(0, int(_number(was.get("gold"), 40)))
	if was.get("lead") is String and People.exists(was.lead):
		lead = was.lead
		People.meet(lead)
	if was.get("beds") is Array and was.beds.size() == 3:
		for k in 3:
			beds[k] = clampi(int(_number(was.beds[k], 1)), 1, MOST_BEDS)
	if was.get("hurt") is Dictionary:
		for id in was.hurt:
			var one = was.hurt[id]
			if People.exists(id) and not id.begins_with("datu") and one is Dictionary and one.get("type") in ["minor", "serious"]:
				People.meet(id)
				hurt[id] = {"type": one.type, "days": clampi(int(_number(one.get("days"), 1)), 1, 7), "turn": maxi(0, int(_number(one.get("turn"), 0)))}


static func _number(value, otherwise: float) -> float:
	return value if value is float or value is int else otherwise
