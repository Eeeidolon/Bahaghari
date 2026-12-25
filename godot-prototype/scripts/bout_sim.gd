class_name BoutSim
extends RefCounted
## 1v1 port of simulate() in ../game-model.js for the four classes and the Datus.
## Rules only: nothing here draws or knows about animation. tests/ checks it
## event by event against the original JavaScript.

const CLASSES := {
	"shield": {"hp": 50, "attack": 9.0, "guard": 0.32, "dodge": 0.09, "interval": 1900, "reach": 17, "pressure": 0.04, "windup": 455, "recovery": 735},
	"skirmisher": {"hp": 42, "attack": 8.0, "guard": 0.13, "dodge": 0.29, "interval": 1520, "reach": 15, "pressure": 0.16, "windup": 245, "recovery": 560},
	"spear": {"hp": 45, "attack": 10.0, "guard": 0.18, "dodge": 0.16, "interval": 1960, "reach": 32, "pressure": 0.02, "windup": 500, "recovery": 965},
	"blade": {"hp": 47, "attack": 11.0, "guard": 0.16, "dodge": 0.12, "interval": 1730, "reach": 21, "pressure": 0.09, "windup": 350, "recovery": 735},
}
const BASELINES := {"blade": [3, 2, 4, 3, 4, 2], "spear": [4, 2, 2, 3, 4, 3], "shield": [2, 1, 3, 3, 4, 5], "skirmisher": [3, 5, 3, 4, 2, 1]}
const STANCES := {
	"aggressive": {"force": 1.16, "defense": -0.075, "tempo": 0.96, "pressure": 0.16},
	"balanced": {"force": 1.0, "defense": 0.0, "tempo": 1.0, "pressure": 0.07},
	"defensive": {"force": 0.89, "defense": 0.075, "tempo": 1.05, "pressure": -0.05},
}
const MERCY := [0.96, 0.82, 0.67, 0.49]
const WEAPONS := {
	"shieldBash": {"min": 0, "max": 13, "damage": 1.0},
	"shieldCut": {"min": 0, "max": 17, "damage": 1.0},
	"knifeJab": {"min": 0, "max": 15, "damage": 1.0},
	"knifeCut": {"min": 0, "max": 17, "damage": 1.0},
	"knifeLunge": {"min": 0, "max": 21, "lunge": 4, "miss": 360, "damage": 1.05},
	"spearThrust": {"min": 20, "max": 32, "damage": 1.0},
	"spearSweep": {"min": 8, "max": 22, "damage": 0.9},
	"spearJab": {"min": 0, "max": 24, "damage": 0.85},
	"spearCloseJab": {"min": 0, "max": 21, "damage": 0.85},
	"bladeCut": {"min": 0, "max": 21, "damage": 1.0},
	"bladeSweep": {"min": 0, "max": 20, "damage": 1.0},
	"bladeLunge": {"min": 0, "max": 26, "lunge": 6, "miss": 480, "damage": 1.08},
	"bladeThrust": {"min": 0, "max": 24, "lunge": 5, "miss": 400, "damage": 1.0},
}
const CYCLES := {
	"shield": ["shieldBash", "shieldCut"],
	"skirmisher": ["knifeJab", "knifeCut", "knifeJab", "knifeLunge"],
	"spear": ["spearThrust", "spearSweep", "spearThrust"],
	"blade": ["bladeCut", "bladeLunge", "bladeThrust", "bladeSweep"],
}
const SKILL_NAMES := {"spear": "Keep at Bay", "blade": "Guard Break", "shield": "Hold the Line", "skirmisher": "Slip and Strike",
	"rally": "Rally Command", "measuredCounter": "Measured Counter", "breakingArc": "Breaking Arc"}
const LEADERSHIP := {"olive-rattan": "rally", "indigo-clay": "measuredCounter", "rust-sand": "breakingArc"}

var _seed: int
var fighters: Array
var units: Array = []
var hp: Array = []
var events: Array = []
var pos: Array = []
var at := 0.0
var used_skill := [false, false]
var attacks_blocked := [0, 0]
var last_contact := -INF
var attack_turns := [0, 0]
var combos: Array = [null, null]
var pressure: Array = [null, null]
var next_attack := [0.0, 0.0]
var forced_until := [0.0, 0.0]
var zone_until := [0.0, 0.0]
var retreat_ready := [0.0, 0.0]
var followups: Array = []
var datu := [false, false]
var focused := [false, false] ## has picked its opponent yet
var opening_until := [0.0, 0.0]
var counter_ready := [0.0, 0.0]
var counter_opening := [false, false]
var counter_until := [0.0, 0.0]
var shove_ready := [0.0, 0.0]
var push_immune := [0.0, 0.0]
var threat_at := [-INF, -INF] ## when each fighter last attacked
var rally_until := [0.0, 0.0]
var measured: Array = [null, null]


func _init(pair: Array, seed_value: int) -> void:
	fighters = pair
	datu = [pair[0].get("isDatu", false), pair[1].get("isDatu", false)]
	_seed = seed_value & 0xFFFFFFFF
	for f in pair:
		units.append(stats(f))
		hp.append(units[-1].max_hp)
	pos = _drift_positions(0.0)


# mulberry32, so a seed gives the same bout here and in JavaScript.
static func _imul(a: int, b: int) -> int:
	var low := (a & 0xFFFF) * b
	var high := (((a >> 16) * (b & 0xFFFF)) & 0xFFFF) << 16
	return (low + high) & 0xFFFFFFFF


func rng() -> float:
	_seed = (_seed + 0x6D2B79F5) & 0xFFFFFFFF
	var t := _imul(_seed ^ (_seed >> 15), 1 | _seed)
	t = ((t + _imul(t ^ (t >> 7), 61 | t)) & 0xFFFFFFFF) ^ t
	return float((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0


static func js_round(v: float) -> int:
	return int(floor(v + 0.5))


static func stats(f: Dictionary) -> Dictionary:
	var base: Dictionary = CLASSES[f.type]
	var stance: Dictionary = STANCES[f.get("stance", "balanced")]
	var d := []
	for i in 6:
		d.append(0 if f.get("isDatu", false) or not f.has("attributes") else f.attributes[i] - BASELINES[f.type][i])
	return {
		"max_hp": js_round(base.hp * (1 + d[5] * 0.025)),
		"attack": base.attack * stance.force * (1 + d[4] * 0.04),
		"accuracy": d[0] * 0.02,
		"combo_force": 1 + d[2] * 0.065,
		"dodge": maxf(0.03, base.dodge + stance.defense + d[1] * 0.02),
		"guard": maxf(0.05, base.guard + stance.defense + d[3] * 0.02),
		"interval": js_round(maxf(1250, base.interval * stance.tempo)),
		"windup": js_round(maxf(220, base.windup * stance.tempo)),
		"recovery": js_round(maxf(520, base.recovery * stance.tempo)),
		"reach": base.reach,
		"pressure": base.pressure + stance.pressure + (0.025 + d[2] * 0.05 if f.has("attributes") or f.get("isDatu", false) else f.personality * 0.025),
	}


func simulate() -> Dictionary:
	var exchange := 0
	while exchange < 95:
		var scheduled := 1 if next_attack[1] < next_attack[0] else 0
		var follow = null
		if followups.size() and followups[0].at <= next_attack[scheduled]:
			follow = followups.pop_front()
		var a: int = follow.actor if follow else scheduled
		var b := 1 - a
		at = follow.at if follow else next_attack[a]
		var combo = null if follow else combos[a]
		var step: int = combo if combo != null else 1
		if counter_opening[a] and counter_until[a] < at:
			counter_opening[a] = false
		exchange += 1
		threat_at[a] = at
		focused[a] = true
		if not follow or combos[a] != null:
			combos[a] = null
			_recover(a)

		var skill: String = follow.get("skill", "") if follow else ""
		if datu[a] and not used_skill[a] and at >= 4500:
			used_skill[a] = true
			skill = LEADERSHIP[fighters[a].faction]
			if skill != "breakingArc":
				if skill == "rally":
					rally_until[a] = at + 6000
				else:
					measured[a] = {"until": at + 8000, "ready": false}
				_record(a, b, "rally", "%s uses %s." % [fighters[a].name, SKILL_NAMES[skill]], {"skill": skill})
				continue
			combos[a] = null
			next_attack[a] += 450

		# A spear meets a fresh approach before the shorter weapon connects.
		if skill == "" and not follow and step == 1 and _ready_skill(b, "spear") and units[a].reach < units[b].reach \
				and forced_until[b] <= at and at - last_contact >= 1050:
			used_skill[b] = true
			combos[b] = null
			var thrust := _strike(b, a, "spear", 1)
			if hp[a] <= 0:
				return _result(b, thrust.knockout)
			next_attack[b] = maxf(next_attack[b], at + 1000)
			if thrust.effect == "hit":
				next_attack[a] += 650
			elif thrust.effect == "dodge" and _ready_skill(a, "skirmisher") and _below_half(a):
				_queue_counter(a, b)
			elif thrust.effect == "dodge" and _trait(a, "skirmisher"):
				_prepare_counter(a)
			else:
				followups.append({"at": at + 520, "actor": a})
				followups.sort_custom(func(x, y): return x.at < y.at)
			continue

		var breaking := false
		if not (follow and follow.has("skill")) and _ready_skill(a, "blade") and attacks_blocked[a] >= 2:
			used_skill[a] = true
			breaking = true
		var opening: bool = not follow and step == 1 and _ready_skill(a, "spear") and last_contact == -INF
		if opening:
			used_skill[a] = true
		if skill == "":
			skill = "blade" if breaking else ("spear" if opening else "")
		var countering: bool = skill == "" and counter_opening[a]
		if countering:
			counter_opening[a] = false
		var swing := _strike(a, b, skill, step)
		if skill == "breakingArc" and swing.effect == "hit":
			var stun: float = at + units[b].recovery * 0.45
			combos[b] = null
			next_attack[b] = maxf(next_attack[b], stun)
			forced_until[b] = maxf(forced_until[b], stun)
		if opening and swing.effect == "hit":
			combos[b] = null
			next_attack[b] = maxf(next_attack[b], at + 650)
			forced_until[b] = maxf(forced_until[b], at + 650)
		if countering:
			for i in range(events.size() - 1, -1, -1):
				if events[i].actor == a and events[i].effect in ["hit", "block", "dodge"]:
					events[i].text = fighters[a].name + " counters after the dodge. " + events[i].text
					events[i].counter = true
					break
		if hp[b] <= 0:
			return _result(a, swing.knockout)
		if not follow and not skill and not countering and not swing.has("push") and not swing.has("defense") and not swing.get("stopped", false):
			_consider_combo(a, b, step, swing.effect)
		if swing.effect == "dodge" and _ready_skill(b, "skirmisher") and _below_half(b):
			_queue_counter(b, a)
		elif swing.effect == "dodge":
			_prepare_counter(b)

	var share := [float(hp[0]) / units[0].max_hp, float(hp[1]) / units[1].max_hp]
	var winner := int(floor(rng() * 2)) if share[0] == share[1] else int(share[1] > share[0])
	events.append({"at": at, "actor": winner, "target": null, "effect": "decision", "text": fighters[winner].name + " wins by decision.", "hp": hp.duplicate()})
	return _result(winner, "decision")


func _result(winner: int, outcome: String) -> Dictionary:
	return {"events": events, "winner": winner, "outcome": outcome, "units": units, "duration": at}


func _ready_skill(i: int, type: String) -> bool:
	return _trait(i, type) and not used_skill[i]


## Datus lead instead of having a class trait or skill.
func _trait(i: int, type: String) -> bool:
	return not datu[i] and fighters[i].type == type


func _below_half(i: int) -> bool:
	return hp[i] * 2 < units[i].max_hp


func _prepare_counter(a: int) -> void:
	if not _trait(a, "skirmisher") or at < counter_ready[a] or counter_opening[a] or not focused[a]:
		return
	counter_ready[a] = at + 3600
	counter_opening[a] = true
	counter_until[a] = at + 1800
	combos[a] = null
	next_attack[a] = maxf(forced_until[a], minf(next_attack[a], at + 540))


func _queue_counter(a: int, _b: int) -> void:
	used_skill[a] = true
	counter_ready[a] = at + 3600
	counter_opening[a] = false
	combos[a] = null
	followups.append({"at": at + 540, "actor": a, "skill": "skirmisher"})
	followups.sort_custom(func(x, y): return x.at < y.at)
	next_attack[a] = maxf(next_attack[a], at + 1390)


## A Shield Fighter under pressure shoves the opponent away. Zero means no shove.
func _shove_distance(a: int, b: int) -> Vector2:
	if not _trait(a, "shield") or at < shove_ready[a] or at < push_immune[b]:
		return Vector2.ZERO
	var from := Vector2(pos[a].x, pos[a].y)
	var to := Vector2(pos[b].x, pos[b].y)
	var gap := from.distance_to(to)
	if gap < 1 or gap > 28 or absf(to.y - from.y) > 12 or at - threat_at[b] >= 1800:
		return Vector2.ZERO
	var pinned := minf(minf(from.x - 44, 340 - from.x), minf(from.y - 82, 197 - from.y)) < 14
	if not (pinned or combos[b] != null or (_below_half(a) and gap < 20)):
		return Vector2.ZERO
	var dir := (to - from) / gap
	var room := 0
	for step in range(1, 19):
		var x := to.x + dir.x * step
		var y := to.y + dir.y * step
		if x < 44 or x > 340 or y < 82 or y > 197:
			break
		room = step
	if room < 8:
		return Vector2.ZERO
	shove_ready[a] = at + 6000
	return dir * room


func _recover(i: int) -> void:
	var u: Dictionary = units[i]
	next_attack[i] = at + js_round(u.recovery + maxf(150, u.interval - u.recovery) * ((0.55 + rng() * 0.85) * (0.85 if opening_until[i] > at else 1.0)))


func _consider_combo(a: int, b: int, step: int, outcome: String) -> void:
	if (_trait(a, "skirmisher") and step >= 2) or step >= 3 or outcome == "dodge":
		return
	var blade: bool = fighters[a].type == "blade"
	var chance: float = 0.35 if outcome == "hit" else (0.25 if blade else 0.08)
	chance += units[a].pressure
	if _trait(a, "blade"):
		chance += 0.16 if outcome == "hit" else 0.06
	if hp[a] * 2 < units[a].max_hp:
		chance -= 0.12
	if next_attack[b] - at < 370:
		chance -= 0.18
	chance -= (step - 1) * 0.23
	if rng() >= chance:
		return
	combos[a] = step + 1
	next_attack[a] = at + {"spear": 555, "skirmisher": 425}.get(fighters[a].type, 490) + js_round(rng() * 135)


func _strike(a: int, b: int, skill: String, step: int) -> Dictionary:
	var type: String = fighters[a].type
	focused[a] = true
	var target_type: String = "" if datu[b] else fighters[b].type
	var prev_range := maxf(0, absf(pos[b].x - pos[a].x) - 12.8)
	var id := ""
	if skill == "" and not datu[a]:
		id = ({"spear": "spearJab", "blade": "bladeCut", "shield": "shieldCut", "skirmisher": "knifeJab"}[type]) if step > 1 else CYCLES[type][attack_turns[a] % CYCLES[type].size()]
		attack_turns[a] += 1
	elif skill == "spear":
		id = "spearThrust"
	if _trait(a, "blade") and skill == "" and step > 1:
		id = "bladeSweep" if step == 3 else "bladeThrust"

	var retreated := false
	if type == "spear" and skill == "" and step == 1 and prev_range >= 12 and prev_range < 20 and at >= retreat_ready[a]:
		var dir := signf(pos[b].x - pos[a].x)
		var end: float = pos[a].x - dir * (22 - prev_range)
		if end >= 44 and end <= 340:
			retreated = true
			pos[a] = {"x": end, "y": pos[a].y}
			retreat_ready[a] = at + 5000
			id = "spearThrust"
	if type == "spear" and skill == "" and not retreated:
		if prev_range < 20:
			id = "spearCloseJab"
		elif prev_range > WEAPONS[id].max:
			id = "spearThrust"
	var shove := _shove_distance(a, b) if skill == "" and step == 1 else Vector2.ZERO
	if shove:
		id = "shieldBash"
	var weapon: Dictionary = WEAPONS.get(id, {})
	var lunge: float = weapon.get("lunge", 0)
	var contact: float = maxf(weapon.min, weapon.max - lunge - 2) if weapon else float(units[a].reach)

	var approaching: bool = at - last_contact >= 1050 and units[b].reach <= units[a].reach
	if pressure[a] and pressure[a].until < at:
		pressure[a] = null
	var penalty := 0.0
	if id == "spearThrust" and target_type == "shield":
		penalty = 0.10
	elif _trait(a, "blade"):
		penalty = minf(0.12, (pressure[a].stacks if pressure[a] else 0) * 0.04 + (0.08 if skill == "blade" else 0.0))
	last_contact = at

	var an: String = fighters[a].name
	var bn: String = fighters[b].name
	var prefix := ""
	if shove:
		prefix = an + " shoves with the shield. "
	elif skill:
		prefix = "%s uses %s. " % [an, SKILL_NAMES[skill]]
	elif step > 1:
		prefix = "%s follows up with strike %d. " % [an, step]
	var e := {"weapon": id, "contact": contact, "skill": skill, "step": step, "retreated": retreated}
	if shove:
		e.shove = shove
	var order = measured[a]
	var precise: bool = order != null and order.ready and at < order.until and not shove and skill != "skirmisher"
	if precise:
		measured[a] = null
	if _ready_skill(b, "shield") and _below_half(b):
		used_skill[b] = true
		attacks_blocked[a] += 1
		var stopped := _blocked(a, b, step, e)
		e.defense = "shield"
		_record(a, b, "block", prefix + bn + " uses Hold the Line and takes no damage.", e)
		return {"effect": "block", "defense": "shield", "stopped": stopped}

	var roll := 1.0 if skill == "skirmisher" else rng()
	var thrust_vs_blade := id == "spearThrust" and target_type == "blade"
	var dodge: float = maxf(0.03, units[b].dodge - units[a].accuracy - (0.15 if precise else 0.0) - (0.055 if thrust_vs_blade else 0.0))
	if roll < dodge:
		pressure[a] = null
		var u: Dictionary = units[a]
		if _trait(a, "blade") and (step == 3 or skill == "blade"):
			combos[a] = null
			next_attack[a] = maxf(next_attack[a], at + u.recovery)
			forced_until[a] = maxf(forced_until[a], at + u.recovery)
		if _trait(a, "spear"):
			next_attack[a] = maxf(next_attack[a], at + u.recovery * 1.2)
		if lunge:
			e.missed_lunge = true
			next_attack[a] = maxf(next_attack[a], at + u.recovery) + weapon.miss
			forced_until[a] = maxf(forced_until[a], next_attack[a])
		if target_type == "skirmisher":
			opening_until[b] = at + 1100
			next_attack[b] = maxf(forced_until[b], minf(next_attack[b], at + maxf(260, (next_attack[b] - at) * 0.72)))
			e.exploit = true
		_record(a, b, "dodge", prefix + "%s dodges %s's attack." % [bn, an], e)
		return {"effect": "dodge", "push": true} if shove else {"effect": "dodge"}

	var blocked: bool = roll < dodge + maxf(0.03, units[b].guard - penalty - (0.15 if precise else 0.0)) + (0.07 if at < rally_until[b] else 0.0)
	if blocked:
		attacks_blocked[a] += 1
		_blocked(a, b, step, e)
	else:
		pressure[a] = null

	if shove:
		if not blocked:
			push_immune[b] = at + 3500
			combos[b] = null
			next_attack[b] = maxf(next_attack[b], at + 210)
			forced_until[b] = maxf(forced_until[b], at + 210)
		_record(a, b, "block" if blocked else "hit", prefix + bn + (" blocks the push and takes no damage." if blocked else " is pushed back."), e)
		return {"effect": "block" if blocked else "hit", "push": true}

	var thrust_vs_shield := id == "spearThrust" and target_type == "shield"
	var force: float = {"skirmisher": 0.44, "breakingArc": 0.60}.get(skill, 0.54) if skill else (0.32 * units[a].combo_force if step > 1 else 0.43)
	var damage := maxi(1, js_round(units[a].attack * (0.8 + rng() * 0.4) * force * weapon.get("damage", 1.0) * (1.57 if thrust_vs_shield else (1.33 if thrust_vs_blade else 1.0))))
	if blocked:
		damage = 0
	var remaining: int = hp[b] - damage
	hp[b] = maxi(0, remaining)
	if not blocked:
		opening_until[b] = 0.0
		counter_opening[b] = false
		if _trait(a, "blade"):
			next_attack[a] = maxf(at + units[a].recovery, next_attack[a] - 110)
		if _trait(a, "spear") and approaching and zone_until[a] <= at and hp[b] > 0:
			var room := _pushback_room(a, b)
			if room >= 8:
				zone_until[a] = at + 2200
				e.pushback = minf(14, room)
	e.damage = damage
	_record(a, b, "block" if blocked else "hit", prefix + ("%s blocks and takes no damage." % bn if blocked else "%s hits %s for %d." % [an, bn, damage]), e)
	if not blocked and combos[b] != null:
		combos[b] = null
		next_attack[b] = maxf(forced_until[b], at + js_round(units[b].interval * (0.55 + rng() * 0.26)))
	if e.has("pushback"):
		next_attack[b] = maxf(next_attack[b], at + units[b].recovery) + 220
	if remaining > 0:
		return {"effect": "block" if blocked else "hit"}
	if not datu[b] and rng() < (0.14 if remaining <= -5 else 0.035):
		_record(a, b, "fatal", bn + " dies from the finishing blow.")
		return {"effect": "hit", "knockout": "fatal"}
	var surrendered := rng() < 0.72
	_record(a, b, "down", bn + (" goes down and surrenders." if surrendered else " goes down alive."))
	var spared: bool = datu[b] or rng() < MERCY[fighters[a].personality]
	_record(a, b, "spared" if spared else "killed", "%s %s %s." % [an, "spares" if spared else "kills", bn])
	return {"effect": "hit", "knockout": "spared" if spared else "killed"}


## Effects of a caught attack. True when a Shield Fighter ends the combo.
func _blocked(a: int, b: int, step: int, e: Dictionary) -> bool:
	if _trait(a, "blade"):
		var stacks: int = mini(3, (pressure[a].stacks if pressure[a] else 0) + 1)
		pressure[a] = {"stacks": stacks, "until": at + 3600}
		e.stacks = stacks
	if _trait(b, "shield") and step > 1:
		combos[a] = null
		next_attack[a] = maxf(next_attack[a], at + units[a].recovery)
		e.steady = true
		return true
	return false


func _record(a: int, b: int, effect: String, text: String, detail := {}) -> void:
	if effect in ["block", "dodge"] and measured[b] and at < measured[b].until:
		measured[b].ready = true
	if detail.has("shove"):
		if effect == "hit":
			pos[b] = {"x": pos[b].x + detail.shove.x, "y": pos[b].y + detail.shove.y}
		detail.positions = [pos[0], pos[1]]
	elif effect in ["hit", "block", "dodge"]:
		var from: Dictionary = pos[a]
		var to: Dictionary = pos[b]
		var dir := signf(to.x - from.x)
		if dir == 0:
			dir = 1.0 if a == 0 else -1.0
		var dx: float = dir * (detail.contact + 12.8)
		var share := 0.5 if Vector2(to.x - from.x, to.y - from.y).length() > absf(dx) else 1.0
		var x: float = from.x + (to.x - from.x - dx) * share
		var y: float = from.y + (to.y - from.y) * share
		x = maxf(44 - minf(0, dx), minf(340 - maxf(0, dx), x))
		y = clampf(y, 82, 197)
		pos[a] = {"x": x, "y": y}
		pos[b] = {"x": x + dx, "y": y}
		detail.positions = [pos[0], pos[1]]
	if detail.has("stacks"):
		text += " Relentless Pressure lowers block chance by %d points." % (detail.stacks * 4)
	if detail.get("steady", false):
		text += " Steady Guard ends the combo."
	if detail.get("exploit", false):
		text += " Exploit Opening quickens the next approach."
	if detail.has("pushback"):
		text += " Keep Your Distance pushes the approach back."
	if detail.get("missed_lunge", false):
		text += " The missed lunge leaves a longer recovery."
	if detail.get("weapon", "") == "spearCloseJab":
		text += " Uses a short jab at close range."
	events.append({"at": at, "actor": a, "target": b, "effect": effect, "text": text, "hp": hp.duplicate()}.merged(detail))


# arenaPositions() in the original; also the opening places.
static func _drift_positions(ms: float) -> Array:
	var t := ms / 1000.0
	var cx := 192 + sin(t / 6) * 43
	var cy := 131 + sin(t / 4.4) * 17
	var bearing := t / 4 + sin(t / 2.7) * 0.3
	var half := (76 + cos(t / 1.7) * 13) / 2
	return [
		{"x": cx - half * cos(bearing), "y": cy - half * sin(bearing) * 0.65},
		{"x": cx + half * cos(bearing), "y": cy + half * sin(bearing) * 0.65},
	]


# teamArenaPositions(at, 1) in the original, used only for Keep Your Distance.
func _pushback_room(a: int, b: int) -> float:
	var t := at / 1000.0
	var p := []
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var angle := (PI if side < 0 else 0.0) + t * 0.17 + sin(t / 3.3 + i * 1.4) * 0.38
		var radius := 71 + sin(t / 2.7 + i * 1.4) * 13
		p.append([192 + sin(t / 5) * 18 + cos(angle) * radius, 133 + sin(t / 6) * 9 + sin(angle) * radius * 0.55])
	var dx: float = p[b][0] - p[a][0]
	var dy: float = p[b][1] - p[a][1]
	var length := sqrt(dx * dx + dy * dy)
	dx /= length
	dy /= length
	var room_x: float = (340 - p[b][0]) / dx if dx > 0 else ((44 - p[b][0]) / dx if dx < 0 else INF)
	var room_y: float = (197 - p[b][1]) / dy if dy > 0 else ((82 - p[b][1]) / dy if dy < 0 else INF)
	return minf(room_x, room_y)
