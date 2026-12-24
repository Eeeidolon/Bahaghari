class_name BoutSim
extends RefCounted
## 1v1 port of simulate() in ../game-model.js for Blade and Spear Fighters.
## Rules only: nothing here draws or knows about animation. tests/ checks it
## event by event against the original JavaScript.

const CLASSES := {
	"spear": {"hp": 45, "attack": 10.0, "guard": 0.18, "dodge": 0.16, "interval": 1960, "reach": 32, "pressure": 0.02, "windup": 500, "recovery": 965},
	"blade": {"hp": 47, "attack": 11.0, "guard": 0.16, "dodge": 0.12, "interval": 1730, "reach": 21, "pressure": 0.09, "windup": 350, "recovery": 735},
}
const BASELINES := {"blade": [3, 2, 4, 3, 4, 2], "spear": [4, 2, 2, 3, 4, 3]}
const STANCES := {
	"aggressive": {"force": 1.16, "defense": -0.075, "tempo": 0.96, "pressure": 0.16},
	"balanced": {"force": 1.0, "defense": 0.0, "tempo": 1.0, "pressure": 0.07},
	"defensive": {"force": 0.89, "defense": 0.075, "tempo": 1.05, "pressure": -0.05},
}
const MERCY := [0.96, 0.82, 0.67, 0.49]
const WEAPONS := {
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
	"spear": ["spearThrust", "spearSweep", "spearThrust"],
	"blade": ["bladeCut", "bladeLunge", "bladeThrust", "bladeSweep"],
}
const SKILL_NAMES := {"spear": "Keep at Bay", "blade": "Guard Break"}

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


func _init(pair: Array, seed_value: int) -> void:
	fighters = pair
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
		d.append(f.attributes[i] - BASELINES[f.type][i] if f.has("attributes") else 0)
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
		"pressure": base.pressure + stance.pressure + (0.025 + d[2] * 0.05 if f.has("attributes") else f.personality * 0.025),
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
		exchange += 1
		if not follow or combos[a] != null:
			combos[a] = null
			_recover(a)

		# A spear meets a fresh approach before the shorter weapon connects.
		if not follow and step == 1 and _ready_skill(b, "spear") and units[a].reach < units[b].reach \
				and forced_until[b] <= at and at - last_contact >= 1050:
			used_skill[b] = true
			combos[b] = null
			var thrust := _strike(b, a, "spear", 1)
			if hp[a] <= 0:
				return _result(b, thrust.knockout)
			next_attack[b] = maxf(next_attack[b], at + 1000)
			if thrust.effect == "hit":
				next_attack[a] += 650
			else:
				followups.append({"at": at + 520, "actor": a})
				followups.sort_custom(func(x, y): return x.at < y.at)
			continue

		var skill := ""
		if _ready_skill(a, "blade") and attacks_blocked[a] >= 2:
			skill = "blade"
		var opening: bool = not follow and step == 1 and _ready_skill(a, "spear") and last_contact == -INF
		if opening:
			skill = "spear"
		if skill:
			used_skill[a] = true
		var swing := _strike(a, b, skill, step)
		if opening and swing.effect == "hit":
			combos[b] = null
			next_attack[b] = maxf(next_attack[b], at + 650)
			forced_until[b] = maxf(forced_until[b], at + 650)
		if hp[b] <= 0:
			return _result(a, swing.knockout)
		if not follow and not skill:
			_consider_combo(a, b, step, swing.effect)

	var share := [float(hp[0]) / units[0].max_hp, float(hp[1]) / units[1].max_hp]
	var winner := int(floor(rng() * 2)) if share[0] == share[1] else int(share[1] > share[0])
	events.append({"at": at, "actor": winner, "target": null, "effect": "decision", "text": fighters[winner].name + " wins by decision.", "hp": hp.duplicate()})
	return _result(winner, "decision")


func _result(winner: int, outcome: String) -> Dictionary:
	return {"events": events, "winner": winner, "outcome": outcome, "units": units, "duration": at}


func _ready_skill(i: int, type: String) -> bool:
	return fighters[i].type == type and not used_skill[i]


func _recover(i: int) -> void:
	var u: Dictionary = units[i]
	next_attack[i] = at + js_round(u.recovery + maxf(150, u.interval - u.recovery) * (0.55 + rng() * 0.85))


func _consider_combo(a: int, b: int, step: int, outcome: String) -> void:
	if step >= 3 or outcome == "dodge":
		return
	var blade: bool = fighters[a].type == "blade"
	var chance: float = 0.35 if outcome == "hit" else (0.25 if blade else 0.08)
	chance += units[a].pressure
	if blade:
		chance += 0.16 if outcome == "hit" else 0.06
	if hp[a] * 2 < units[a].max_hp:
		chance -= 0.12
	if next_attack[b] - at < 370:
		chance -= 0.18
	chance -= (step - 1) * 0.23
	if rng() >= chance:
		return
	combos[a] = step + 1
	next_attack[a] = at + (490 if blade else 555) + js_round(rng() * 135)


func _strike(a: int, b: int, skill: String, step: int) -> Dictionary:
	var type: String = fighters[a].type
	var target_type: String = fighters[b].type
	var prev_range := maxf(0, absf(pos[b].x - pos[a].x) - 12.8)
	var id := ""
	if skill == "":
		id = ({"spear": "spearJab", "blade": "bladeCut"}[type]) if step > 1 else CYCLES[type][attack_turns[a] % CYCLES[type].size()]
		attack_turns[a] += 1
	elif skill == "spear":
		id = "spearThrust"
	if type == "blade" and skill == "" and step > 1:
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
	var weapon: Dictionary = WEAPONS.get(id, {})
	var lunge: float = weapon.get("lunge", 0)
	var contact: float = maxf(weapon.min, weapon.max - lunge - 2) if weapon else float(units[a].reach)

	var approaching: bool = at - last_contact >= 1050 and units[b].reach <= units[a].reach
	if pressure[a] and pressure[a].until < at:
		pressure[a] = null
	var penalty := 0.0
	if type == "blade":
		penalty = minf(0.12, (pressure[a].stacks if pressure[a] else 0) * 0.04 + (0.08 if skill == "blade" else 0.0))
	last_contact = at

	var an: String = fighters[a].name
	var bn: String = fighters[b].name
	var prefix := ""
	if skill:
		prefix = "%s uses %s. " % [an, SKILL_NAMES[skill]]
	elif step > 1:
		prefix = "%s follows up with strike %d. " % [an, step]
	var e := {"weapon": id, "contact": contact, "skill": skill, "step": step, "retreated": retreated}

	var roll := rng()
	var thrust_vs_blade := id == "spearThrust" and target_type == "blade"
	var dodge: float = maxf(0.03, units[b].dodge - units[a].accuracy - (0.055 if thrust_vs_blade else 0.0))
	if roll < dodge:
		pressure[a] = null
		var u: Dictionary = units[a]
		if type == "blade" and (step == 3 or skill == "blade"):
			combos[a] = null
			next_attack[a] = maxf(next_attack[a], at + u.recovery)
			forced_until[a] = maxf(forced_until[a], at + u.recovery)
		if type == "spear":
			next_attack[a] = maxf(next_attack[a], at + u.recovery * 1.2)
		if lunge:
			e.missed_lunge = true
			next_attack[a] = maxf(next_attack[a], at + u.recovery) + weapon.miss
			forced_until[a] = maxf(forced_until[a], next_attack[a])
		_record(a, b, "dodge", prefix + "%s dodges %s's attack." % [bn, an], e)
		return {"effect": "dodge"}

	var blocked: bool = roll < dodge + maxf(0.03, units[b].guard - penalty)
	if blocked:
		attacks_blocked[a] += 1
		if type == "blade":
			var stacks: int = mini(3, (pressure[a].stacks if pressure[a] else 0) + 1)
			pressure[a] = {"stacks": stacks, "until": at + 3600}
			e.stacks = stacks
	else:
		pressure[a] = null

	var force: float = 0.54 if skill else (0.32 * units[a].combo_force if step > 1 else 0.43)
	var damage := maxi(1, js_round(units[a].attack * (0.8 + rng() * 0.4) * force * weapon.get("damage", 1.0) * (1.33 if thrust_vs_blade else 1.0)))
	if blocked:
		damage = 0
	var remaining: int = hp[b] - damage
	hp[b] = maxi(0, remaining)
	if not blocked:
		if type == "blade":
			next_attack[a] = maxf(at + units[a].recovery, next_attack[a] - 110)
		if type == "spear" and approaching and zone_until[a] <= at and hp[b] > 0:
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
	if rng() < (0.14 if remaining <= -5 else 0.035):
		_record(a, b, "fatal", bn + " dies from the finishing blow.")
		return {"effect": "hit", "knockout": "fatal"}
	var surrendered := rng() < 0.72
	_record(a, b, "down", bn + (" goes down and surrenders." if surrendered else " goes down alive."))
	var spared: bool = rng() < MERCY[fighters[a].personality]
	_record(a, b, "spared" if spared else "killed", "%s %s %s." % [an, "spares" if spared else "kills", bn])
	return {"effect": "hit", "knockout": "spared" if spared else "killed"}


func _record(a: int, b: int, effect: String, text: String, detail := {}) -> void:
	if effect in ["hit", "block", "dodge"]:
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
