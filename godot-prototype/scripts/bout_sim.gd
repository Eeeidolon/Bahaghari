class_name BoutSim
extends RefCounted
## 1v1 port of simulate() in ../game-model.js for all nine classes and the Datus.
## Rules only: nothing here draws or knows about animation. tests/ checks it
## event by event against the original JavaScript.

const CLASSES := {
	"shield": {"hp": 50, "attack": 9.0, "guard": 0.32, "dodge": 0.09, "interval": 1900, "reach": 17, "pressure": 0.04, "windup": 455, "recovery": 735},
	"skirmisher": {"hp": 42, "attack": 8.0, "guard": 0.13, "dodge": 0.29, "interval": 1520, "reach": 15, "pressure": 0.16, "windup": 245, "recovery": 560},
	"spear": {"hp": 45, "attack": 10.0, "guard": 0.18, "dodge": 0.16, "interval": 1960, "reach": 32, "pressure": 0.02, "windup": 500, "recovery": 965},
	"blade": {"hp": 47, "attack": 11.0, "guard": 0.16, "dodge": 0.12, "interval": 1730, "reach": 21, "pressure": 0.09, "windup": 350, "recovery": 735},
	"heavy": {"hp": 49, "attack": 13.0, "guard": 0.19, "dodge": 0.07, "interval": 2200, "reach": 23, "pressure": 0.02, "windup": 640, "recovery": 1020},
	"brawler": {"hp": 46, "attack": 8.0, "guard": 0.14, "dodge": 0.22, "interval": 1560, "reach": 13, "pressure": 0.14, "windup": 270, "recovery": 580},
	"staff": {"hp": 44, "attack": 9.0, "guard": 0.26, "dodge": 0.16, "interval": 1810, "reach": 27, "pressure": 0.07, "windup": 395, "recovery": 790},
	"archer": {"hp": 39, "attack": 10.0, "guard": 0.08, "dodge": 0.2, "interval": 1860, "reach": 165, "pressure": 0.0, "windup": 485, "recovery": 720, "ammo": 6},
	"javelin": {"hp": 43, "attack": 11.0, "guard": 0.13, "dodge": 0.17, "interval": 1930, "reach": 142, "pressure": 0.04, "windup": 490, "recovery": 750, "ammo": 3},
}
const MOVEMENT := {"shield": 0.78, "spear": 1.0, "blade": 1.0, "skirmisher": 1.2, "heavy": 0.8, "brawler": 1.12, "staff": 1.0, "archer": 1.0, "javelin": 1.0}
const BASELINES := {"blade": [3, 2, 4, 3, 4, 2], "spear": [4, 2, 2, 3, 4, 3], "shield": [2, 1, 3, 3, 4, 5], "skirmisher": [3, 5, 3, 4, 2, 1],
	"heavy": [2, 1, 4, 2, 5, 4], "brawler": [3, 3, 4, 2, 3, 3], "staff": [4, 2, 2, 5, 2, 3], "archer": [5, 2, 3, 4, 2, 2], "javelin": [4, 3, 4, 3, 3, 1]}
## The prototype's own classes: 30 points each, from 1 to 10, in the same order: Talas,
## Liksi, Bagsik, Loob, Lakas, Tatag. The same points mean the same numbers for everyone,
## so what a class is good and bad at comes from here. A Datu is even in all six.
const PROFILES := {
	"shield": [3, 1, 3, 9, 4, 10],
	"skirmisher": [5, 10, 7, 3, 2, 3],
	"spear": [7, 3, 2, 6, 6, 6],
	"blade": [5, 3, 7, 4, 7, 4],
	"heavy": [3, 1, 4, 3, 10, 9],
	"brawler": [4, 7, 9, 2, 3, 5],
	"staff": [7, 4, 3, 9, 3, 4],
	"archer": [10, 6, 5, 2, 4, 3],
	"javelin": [6, 5, 6, 2, 8, 3],
	"datu": [5, 5, 5, 5, 5, 5],
}
## Damage of the class's weapon in average hands (5 Lakas).
const WEIGHT := {"shield": 10.73, "skirmisher": 7.56, "spear": 11.24, "blade": 12.46, "heavy": 14.58, "brawler": 8.24, "staff": 9.03, "archer": 7.97, "javelin": 7.51, "datu": 11.6}
## What each point of Lakas adds to the damage.
const MIGHT := 0.075
## Heavy weapons strike rarely and light ones often: the time between attacks, against the
## live game's. It makes up for the damage of a hit, so that no class is worse off.
const PACE := {"shield": 0.976, "skirmisher": 0.677, "spear": 1.277, "blade": 1.259, "heavy": 1.453, "brawler": 0.749, "staff": 0.837, "archer": 1.096, "javelin": 0.835, "datu": 1.0}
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
	"chop": {"min": 0, "max": 23, "damage": 1.10},
	"haft": {"min": 0, "max": 16, "damage": 0.83},
	"overhead": {"min": 0, "max": 24, "damage": 1.30},
	"punch": {"min": 0, "max": 13, "damage": 1.0},
	"body": {"min": 0, "max": 12, "damage": 1.0},
	"elbow": {"min": 0, "max": 12, "damage": 1.28},
	"kick": {"min": 0, "max": 15, "damage": 1.48},
	"staffJab": {"min": 0, "max": 27, "damage": 0.94},
	"staffSwing": {"min": 0, "max": 25, "damage": 1.0},
	"staffSweep": {"min": 0, "max": 24, "damage": 1.30},
	"butt": {"min": 0, "max": 16, "damage": 0.93},
	"aim": {"min": 0, "max": 165, "damage": 1.72},
	"quickShot": {"min": 0, "max": 165, "damage": 1.50},
	"shove": {"min": 0, "max": 15, "damage": 0.63},
	"cast": {"min": 0, "max": 142, "damage": 1.13},
	"shortThrust": {"min": 0, "max": 24, "damage": 0.94},
	"sidearm": {"min": 0, "max": 16, "damage": 0.76},
}
const CYCLES := {
	"shield": ["shieldBash", "shieldCut"],
	"skirmisher": ["knifeJab", "knifeCut", "knifeJab", "knifeLunge"],
	"spear": ["spearThrust", "spearSweep", "spearThrust"],
	"blade": ["bladeCut", "bladeLunge", "bladeThrust", "bladeSweep"],
	"heavy": ["chop", "haft", "chop"],
	"brawler": ["punch", "body"],
	"staff": ["staffJab", "staffSwing", "butt"],
	"archer": ["aim", "quickShot"],
	"javelin": ["cast"],
}
## Follow-up strikes of the newer classes: second and third.
const FINISHERS := {"heavy": ["chop", "overhead"], "staff": ["staffSwing", "staffSweep"], "brawler": ["elbow", "kick"]}
const SKILL_NAMES := {"spear": "Keep at Bay", "blade": "Guard Break", "shield": "Hold the Line", "skirmisher": "Slip and Strike",
	"heavy": "Crushing Blow", "brawler": "Inside Break", "staff": "Turning Guard", "archer": "Piercing Aim", "javelin": "Driving Cast",
	"rally": "Rally Command", "measuredCounter": "Measured Counter", "breakingArc": "Breaking Arc"}
const LEADERSHIP := {"olive-rattan": "rally", "indigo-clay": "measuredCounter", "rust-sand": "breakingArc"}

## The prototype's own rules, not in the live game: bows and javelins are strong from
## afar and weak when caught. "close" and "shot" change the damage, "caught" is what is
## lost from dodging and from blocking when the opponent strikes from close by, "pace"
## the time to draw, "ammo" how many are carried. A javelin hits harder than an arrow.
const RANGED := {
	"archer": {"close": 0.70, "shot": 1.35, "caught": [0.06, 0.05], "pace": 0.8, "ammo": 6},
	"javelin": {"close": 0.65, "shot": 2.15, "caught": [0.04, 0.04], "pace": 0.8, "ammo": 5},
}
const MOST := 0.7 ## of the full health is the most one shot can take
## Who is hard to shoot: a long shaft knocks shots aside, a blade cuts some down, and an
## archer knows when to step aside. Added to blocking, for archers to dodging.
const AGAINST_SHOTS := {"spear": 0.16, "blade": 0.08, "archer": 0.16, "brawler": 0.12, "skirmisher": 0.08}
## And who is easy to: slow and heavy, an arrow that gets past the guard strikes true.
const ARROWS := {"shield": 1.3, "heavy": 1.3}
static var live := false ## true plays by the live game's rules, for tests/parity.gd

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
var facing := [1.0, -1.0]
var ammo := [0, 0]
var loose: Array = [] ## missed arrows and javelins on the ground
var interrupted := [0, 0]
var pending: Array = [null, null] ## the shot being released right now
## Skills from the talent tree (see talents.gd). They roll no dice, so a fight
## without any goes exactly as it does in the live game.
var talents := [[], []]
var landed := [0, 0] ## hits so far
var taken := [0, 0]
var rest := [0.0, 0.0] ## what rounding left over, kept for the next hit: a tenth more counts for small hits too
var after := ["", ""] ## what just happened to each: block, dodge or missed
var breath := [true, true] ## Last Breath not used yet
var back_at := [INF, INF] ## when Mastery returns the class skill
var mastered := [false, false]
var foe := [1, 0] ## who each of them is up against right now
var keep_last := [-1, -1] ## last javelin against a bow: 1 keeps it for a thrust


func _init(pair: Array, seed_value: int) -> void:
	fighters = pair
	datu = [pair[0].get("isDatu", false), pair[1].get("isDatu", false)]
	_seed = seed_value & 0xFFFFFFFF
	for f in pair:
		units.append(stats(f))
		hp.append(units[-1].max_hp)
	for i in 2:
		for skill in pair[i].get("skills", []):
			talents[i].append(skill[3].merged({"name": skill[0]}))
	pos = _drift_positions(0.0)
	ammo = [_ranged(0), _ranged(1)]
	if ammo[0] or ammo[1]: # against a bow or javelin the others have to walk in first
		for i in 2:
			if not _ranged(i):
				next_attack[i] = float(mini(1250, js_round(120 / (0.085 * MOVEMENT[pair[i].type]))))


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
	# A Datu's own numbers come as "leads": the live game averages the team's instead.
	var leads: bool = f.get("isDatu", false)
	var own: Array = f.get("leads" if leads else "attributes", [])
	if not live:
		return _numbers(f, base, stance, own, "datu" if leads else f.type)
	var d := []
	for i in 6:
		d.append(0 if own.is_empty() else own[i] - (3 if leads else BASELINES[f.type][i]))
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
		"shot_force": 1.0,
		"draw": 1.0,
		"pressure": base.pressure + stance.pressure + (0.025 + d[2] * 0.05 if f.has("attributes") or f.get("isDatu", false) else f.personality * 0.025),
	}


## In the mud quick feet slip and wet bowstrings shoot wide, while the steady ones stand firm.
const MUD := {"skirmisher": -0.07, "brawler": -0.07, "archer": -0.09, "shield": 0.05, "heavy": 0.05, "staff": 0.05}


## What each tier of a weapon or of a guard adds. All of it together, the finest against the
## plainest, wins about 60 of 100 fights that would otherwise be even.
const EDGE := 0.014 ## of the force
const PLATE := 0.014 ## of the health


## What the six attributes come to. Speed and reach belong to the class and its weapon.
static func _numbers(f: Dictionary, base: Dictionary, stance: Dictionary, own: Array, kind: String) -> Dictionary:
	var p: Array = own if own else PROFILES[kind]
	var shoots: bool = RANGED.has(kind)
	var ground: float = MUD.get(kind, 0.0) if f.get("mud", false) else 0.0 # who keeps their footing
	var well: float = (Care.HURT_FORCE if f.get("hurt", false) else 1.0) * f.get("force", 1.0)
	var arms: Array = f.get("arms", [0, 0]) # tiers of the weapon and the guard
	return {
		"max_hp": js_round((32 + p[5] * 2.4) * well * (1 + PLATE * arms[1])),
		"attack": (1 + EDGE * arms[0]) * well * WEIGHT[kind] * stance.force * (1 + (p[4] - 5) * MIGHT),
		"accuracy": (p[0] - 5) * 0.025 + (ground if shoots else 0.0),
		"combo_force": 1 + (p[2] - 5) * 0.05,
		"dodge": maxf(0.03, (0.03 + p[1] * 0.026 + stance.defense + (ground if ground < 0 and not shoots else 0.0)) * well),
		"guard": maxf(0.05, (0.04 + p[3] * 0.026 + stance.defense + maxf(0, ground)) * well),
		"interval": js_round(maxf(900, base.interval * PACE[kind] * stance.tempo / well)),
		"windup": js_round(maxf(220, base.windup * stance.tempo / well)),
		"recovery": js_round(maxf(520, base.recovery * stance.tempo / well)),
		"reach": base.reach,
		"shot_force": 1 + (p[2] - 5) * 0.04 if shoots else 1.0, # fierceness gives a shot force
		"draw": clampf(1 - (p[2] - 5) * 0.07, 0.5, 1.3) * RANGED[kind].pace if shoots else 1.0, # and hurries it
		"pressure": 0.095 + (p[2] - 5) * 0.03 + stance.pressure,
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
		for i in 2: # Mastery: the class skill comes back once
			if used_skill[i] and not mastered[i] and _has(i, "again"):
				if back_at[i] == INF:
					back_at[i] = at + _sum(i, "self", "again")
				elif at >= back_at[i]:
					mastered[i] = true
					used_skill[i] = false
		if _handle_ranged(a, b, follow):
			continue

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
				_queue({"at": at + 520, "actor": a})
			continue

		var breaking := false
		if not (follow and follow.has("skill")) and _ready_skill(a, "blade") and attacks_blocked[a] >= 2:
			used_skill[a] = true
			breaking = true
		var opening: bool = not follow and step == 1 and _ready_skill(a, "spear") and last_contact == -INF
		if opening:
			used_skill[a] = true
		if skill == "" and not used_skill[a] and (pending[a] != null or (_trait(a, "heavy") and attack_turns[a] > 0 and step == 1)):
			used_skill[a] = true
			skill = fighters[a].type
		if skill == "":
			skill = "blade" if breaking else ("spear" if opening else "")
		var countering: bool = skill == "" and counter_opening[a]
		if countering:
			counter_opening[a] = false
		var swing := _strike(a, b, skill, step)
		if skill == "heavy" and swing.effect != "hit":
			next_attack[a] = maxf(next_attack[a], at + units[a].interval + 450)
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


func _has(i: int, key: String) -> bool:
	return talents[i].any(func(t): return t.has(key))


## Adds up what a fighter's skills give in this situation. `why` collects the names
## of those worth calling out.
func _sum(i: int, on: String, key: String, now := {}, why = null) -> float:
	var total := 0.0
	for t in talents[i]:
		if t.on != on or not t.has(key):
			continue
		if t.has("with") and not now.get("weapon", "") in Talents.MOVES[t.with][1]:
			continue
		if t.has("step") and now.get("step", 1) < t.step or t.has("after") and now.get("after", "") != t.after:
			continue
		if t.has("first") and landed[i] != 1 or t.has("every") and landed[i] % int(t.every) != 0:
			continue
		if t.has("low") and not _below_half(i) or t.has("high") and _below_half(i) or t.has("weak") and not _below_half(foe[i]):
			continue
		total += t[key]
		if why != null and (t.has("first") or t.has("every") or t.has("after")):
			why.append(t.name)
	return total


## Attack sooner, but never before the last move has been shown.
func _hasten(i: int, ms: float) -> void:
	if ms > 0 and next_attack[i] > at + units[i].recovery:
		next_attack[i] = maxf(forced_until[i], maxf(at + units[i].recovery, next_attack[i] - ms))


func _ready_skill(i: int, type: String) -> bool:
	return _trait(i, type) and not used_skill[i]


## Datus lead instead of having a class trait or skill.
func _trait(i: int, type: String) -> bool:
	return not datu[i] and fighters[i].type == type


func _below_half(i: int) -> bool:
	return hp[i] * 2 < units[i].max_hp


func _ranged(i: int) -> int:
	return CLASSES[fighters[i].type].get("ammo", 0) if live else RANGED.get(fighters[i].type, {}).get("ammo", 0)


## Kept in order of time; actions due together stay in the order they were made.
func _queue(action: Dictionary) -> void:
	var k := followups.size()
	while k > 0 and followups[k - 1].at > action.at:
		k -= 1
	followups.insert(k, action)


func _gap(p: Dictionary, q: Dictionary) -> float:
	var x: float = p.x - q.x
	var y: float = p.y - q.y
	return sqrt(x * x + y * y)


func _reposition(i: int, end: Dictionary) -> float:
	var start: Dictionary = pos[i]
	var travel := ceilf(_gap(start, end) / (0.085 * MOVEMENT[fighters[i].type]))
	pos[i] = end
	_record(i, i, "reposition", fighters[i].name + " changes position.", {"travel": travel, "start": start, "end": end})
	return travel


## Go and pick up a missed arrow or javelin.
func _retrieve(i: int) -> bool:
	var archer := _trait(i, "archer")
	if ammo[i] >= _ranged(i) or (not archer and _gap(pos[0], pos[1]) <= 30):
		return false
	var start: Dictionary = pos[i]
	var found := []
	for d in loose:
		if d.get("taken", false):
			continue
		if archer:
			if fighters[d.owner].type != "archer" or followups.any(func(f): return f.get("pickup") == d and hp[f.actor] > 0 and f.token == interrupted[f.actor]):
				continue
		elif d.owner != i:
			continue
		var k := found.size() # nearest first, oldest first when equal
		while k > 0 and _gap(start, found[k - 1]) > _gap(start, d):
			k -= 1
		found.insert(k, d)
	for d in found:
		var span := _gap(start, d)
		if not archer and span > (22 if ammo[i] else 44):
			break
		var t := maxf(0, 1 - 9 / maxf(1, span))
		var end := {"x": start.x + (d.x - start.x) * t, "y": start.y + (d.y - start.y) * t}
		if not archer: # never past the opponent
			var p: Dictionary = pos[1 - i]
			var dx: float = end.x - start.x
			var dy: float = end.y - start.y
			var length := dx * dx + dy * dy
			var u := minf(1, maxf(0, ((p.x - start.x) * dx + (p.y - start.y) * dy) / (length if length else 1.0)))
			if _gap(p, {"x": start.x + u * dx, "y": start.y + u * dy}) < 34:
				continue
		var travel := _reposition(i, end) if span > 14 else 0.0
		_queue({"actor": i, "at": at + travel + 520, "pickup": d, "token": interrupted[i]})
		next_attack[i] = at + travel + 850
		return true
	return false


## Bows and javelins: draw, shoot, pick up, step back. False leaves a close strike.
func _handle_ranged(i: int, j: int, queued) -> bool:
	if not _ranged(i):
		return false
	var archer := _trait(i, "archer")
	var apart := _gap(pos[i], pos[j])
	if queued and queued.has("pickup"):
		var drop: Dictionary = queued.pickup
		if not drop.get("taken", false) and queued.token == interrupted[i] and (archer or apart > 30) and _gap(pos[i], drop) <= 24:
			drop.taken = true
			ammo[i] += 1
			_record(i, i, "pickup", fighters[i].name + " retrieves ammunition.", {"pickup": drop.id, "ammo": ammo[i]})
			next_attack[i] = at + 300
		return true
	if queued and queued.has("draw"):
		if queued.get("cancelled", false) or apart < (30 if archer else 35):
			return true
		pending[i] = queued
		return false
	if queued:
		return false
	if (not archer or not ammo[i]) and _retrieve(i):
		return true
	if archer:
		if not ammo[i]:
			return false
		if _make_room(i, j, apart):
			return true
		if apart < _too_near(j, 30):
			return false
	else:
		if not live and ammo[i] and _make_room(i, j, apart):
			return true
		if not ammo[i] or apart < _too_near(j, 39):
			return false
		if ammo[i] == 1 and _trait(j, "archer"):
			if keep_last[i] < 0:
				keep_last[i] = int(rng() < 0.5)
			if keep_last[i]:
				return false
	var draw: float = js_round((units[i].windup if used_skill[i] else 700) * units[i].draw)
	var flight: float = mini(410, js_round(apart * 2.1))
	_queue({"actor": i, "at": at + draw + flight, "draw": draw, "flight": flight})
	next_attack[i] = at + draw + flight + maxf(520, js_round(units[i].recovery * units[i].draw))
	return true


## Nobody can draw or throw within reach of the opponent's sword or spear.
func _too_near(j: int, least: float) -> float:
	return least if live or _ranged(j) else maxf(least, units[j].reach + 14)


## A step back to shoot from, now and then.
func _make_room(i: int, j: int, apart: float) -> bool:
	if at < retreat_ready[i] or apart >= _too_near(j, 39):
		return false
	var forward := -1.0 if i else 1.0
	var end := {"x": maxf(44, minf(340, pos[i].x - forward * 25)), "y": pos[i].y}
	if _gap(pos[i], end) < 12 or _gap(end, pos[j]) < _too_near(j, 36 if _trait(i, "archer") else 39):
		return false
	retreat_ready[i] = at + 4300
	next_attack[i] = at + _reposition(i, end)
	return true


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
	_queue({"at": at + 540, "actor": a, "skill": "skirmisher"})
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
	next_attack[i] = at + js_round(u.recovery + maxf(150, u.interval - u.recovery) * ((0.55 + rng() * 0.85) * (0.85 if opening_until[i] > at else 1.0) * (_tempo(i))))


func _tempo(i: int) -> float:
	var share := 1.0
	for t in talents[i]:
		share *= t.get("tempo", 1.0)
	return share


func _consider_combo(a: int, b: int, step: int, outcome: String) -> void:
	if (_trait(a, "skirmisher") and step >= 2) or step >= 3 or outcome == "dodge":
		return
	if _trait(a, "archer") or (_trait(a, "javelin") and (step >= 2 or ammo[a] > 0)):
		return
	var blade: bool = fighters[a].type == "blade"
	var chance: float = 0.35 if outcome == "hit" else (0.25 if blade else 0.08)
	chance += units[a].pressure + _sum(a, "self", "combo")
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
	var facing_gap: float = pos[b].x - pos[a].x
	if absf(facing_gap) >= 4:
		facing[a] = signf(facing_gap)
	var target_type: String = "" if datu[b] else fighters[b].type
	var prev_range := maxf(0, absf(pos[b].x - pos[a].x) - 12.8)
	var id := ""
	if skill == "" and not datu[a]:
		id = {"spear": "spearJab", "blade": "bladeCut", "shield": "shieldCut", "skirmisher": "knifeJab"}[type] if step > 1 and type in ["spear", "blade", "shield", "skirmisher"] else CYCLES[type][attack_turns[a] % CYCLES[type].size()]
		attack_turns[a] += 1
	elif skill == "spear":
		id = "spearThrust"
	if _trait(a, "blade") and skill == "" and step > 1:
		id = "bladeSweep" if step == 3 else "bladeThrust"

	var shot = null
	if FINISHERS.has(type):
		if step > 1:
			id = FINISHERS[type][step - 2]
		elif skill:
			id = {"heavy": "overhead", "staff": "staffSweep", "brawler": "punch"}[type]
	elif _ranged(a):
		shot = pending[a]
		pending[a] = null
		if not shot:
			id = "shove" if type == "archer" else ("shortThrust" if ammo[a] else "sidearm")
		else:
			ammo[a] -= 1
			if type == "javelin":
				id = "cast"
			elif skill:
				id = "aim"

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
	var within: float = contact if weapon else units[a].reach * 0.65

	var approaching: bool = at - last_contact >= 1050 and units[b].reach <= units[a].reach
	if pressure[a] and pressure[a].until < at:
		pressure[a] = null
	var penalty := 0.0
	if id == "spearThrust" and target_type == "shield":
		penalty = 0.10
	elif skill == "heavy":
		penalty = 0.12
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
	if shot:
		e.projectile = {"id": events.size(), "kind": type, "draw": shot.draw, "flight": shot.flight, "ammo": ammo[a]}
	var order = measured[a]
	var precise: bool = order != null and order.ready and at < order.until and not shove and skill != "skirmisher"
	if precise:
		measured[a] = null
	if _ready_skill(b, "staff") and facing_gap * facing[b] <= 0 and within <= WEAPONS.staffSweep.max and not shot and not shove and skill == "":
		used_skill[b] = true
		_blocked(a, b, step, e)
		e.defense = "staff"
		_record(a, b, "block", bn + " uses Turning Guard.", e)
		_queue({"at": at + 480, "actor": b, "skill": "staff"})
		next_attack[b] = maxf(next_attack[b], at + 1150)
		return {"effect": "block", "defense": "staff"}
	if _ready_skill(b, "shield") and _below_half(b):
		used_skill[b] = true
		attacks_blocked[a] += 1
		var stopped := _blocked(a, b, step, e)
		e.defense = "shield"
		_record(a, b, "block", prefix + bn + " uses Hold the Line and takes no damage.", e)
		return {"effect": "block", "defense": "shield", "stopped": stopped}

	var now := {"weapon": id, "step": step, "after": after[a]}
	var sure := _sum(a, "atk", "sure", now) if not shove else 0.0
	if not shove:
		after[a] = ""
	var roll := 1.0 if skill == "skirmisher" else rng()
	var caught: Array = [0.0, 0.0] if live or shot or datu[b] else RANGED.get(fighters[b].type, {}).get("caught", [0.0, 0.0])
	var wary: float = AGAINST_SHOTS.get(target_type, 0.0) if shot and not live else 0.0
	var jab_vs_brawler: bool = target_type == "brawler" and id in ["spearCloseJab", "spearJab"]
	var thrust_vs_blade := id == "spearThrust" and target_type == "blade"
	var dodge: float = maxf(0.03, units[b].dodge - units[a].accuracy - (0.15 if precise else 0.0) \
		+ (-0.06 if skill == "archer" else (0.05 if id == "quickShot" else 0.0)) - (0.04 if jab_vs_brawler else (0.055 if thrust_vs_blade else 0.0)) \
		- sure - caught[0] + (wary if target_type == "archer" else 0.0) + _sum(b, "def", "dodge", now))
	if roll < dodge:
		pressure[a] = null
		after[a] = "missed"
		after[b] = "dodge"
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
		if _ready_skill(b, "brawler") and not shot and within <= 18:
			used_skill[b] = true
			_queue({"at": at + 390, "actor": b, "skill": "brawler"})
			next_attack[b] = maxf(next_attack[b], at + 1350)
		if target_type == "skirmisher":
			opening_until[b] = at + 1100
			next_attack[b] = maxf(forced_until[b], minf(next_attack[b], at + maxf(260, (next_attack[b] - at) * 0.72)))
			e.exploit = true
		_hasten(b, _sum(b, "dodge", "hasten"))
		_record(a, b, "dodge", prefix + "%s dodges %s's attack." % [bn, an], e)
		return {"effect": "dodge", "push": true} if shove else {"effect": "dodge"}

	var brace := 0.055 if target_type == "blade" and _trait(a, "javelin") and not shot else (0.12 if target_type == "staff" and _trait(a, "blade") and step > 1 else 0.0)
	var blocked: bool = roll < dodge + maxf(0.03, units[b].guard + brace - penalty - sure - caught[1] + (wary if target_type != "archer" else 0.0) + _sum(b, "def", "block", now) - (0.15 if precise else 0.0)) + (0.07 if at < rally_until[b] else 0.0)
	if blocked:
		attacks_blocked[a] += 1
		_blocked(a, b, step, e)
		after[a] = "missed"
		after[b] = "block"
		_hasten(b, _sum(b, "block", "hasten"))
		next_attack[a] += _sum(b, "block", "stun")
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

	var why := []
	var boost := 1.0
	if not blocked:
		landed[a] += 1
		boost += _sum(a, "atk", "dmg", now, why) + (_sum(a, "self", "mighty") if skill else 0.0)
		if why:
			e.boosts = why
	var thrust_vs_shield := id == "spearThrust" and target_type == "shield"
	var force: float = {"skirmisher": 0.44, "breakingArc": 0.60}.get(skill, 0.54) if skill else ((0.43 if id == "overhead" else 0.32) * units[a].combo_force if step > 1 else 0.43)
	var match_up := 1.57 if thrust_vs_shield else (1.33 if thrust_vs_blade else (1.12 if jab_vs_brawler else (1.16 if id == "staffJab" and target_type == "blade" else 1.0)))
	if shot and not live and _trait(a, "archer"):
		match_up *= ARROWS.get(target_type, 1.0)
	var exact: float = units[a].attack * (0.8 + rng() * 0.4) * force * (0.82 if skill == "staff" else weapon.get("damage", 1.0)) * match_up * boost * _range_force(fighters[a].type, id) * (units[a].shot_force if shot else 1.0)
	if not live and not blocked:
		exact = maxf(0.5, exact * (1 - _sum(b, "def", "less", now)) + rest[a])
	var damage := maxi(1, js_round(exact))
	if not live and not blocked:
		rest[a] = clampf(exact - damage, -0.5, 0.5)
	if shot and not live:
		damage = mini(damage, int(units[b].max_hp * MOST))
	if blocked:
		damage = 0
	else:
		taken[b] += 1
	if damage >= hp[b] and hp[b] > 1 and breath[b] and _has(b, "breath"):
		breath[b] = false
		damage = hp[b] - 1
		e.saved = Talents.BREATH[0]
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
				e.keep = true
	if not blocked and hp[b] > 0:
		next_attack[b] += _sum(a, "land", "stun", now)
		_hasten(a, _sum(a, "land", "hasten", now))
		var push: float = {"shove": 30, "kick": 12}.get(id, {"staff": 18, "heavy": 12, "javelin": 14}.get(skill, 0))
		if push:
			e.pushback = push
		if ammo[a] and id in ["shove", "shortThrust"]:
			next_attack[a] = at + 610
			if id == "shortThrust" and at >= retreat_ready[a]:
				retreat_ready[a] = at + 4700
				e.pushback = 19.0
			if not live: # shove or thrust, step back, shoot
				retreat_ready[a] = at
		if skill == "brawler":
			combos[a] = 2
			next_attack[a] = at + 480
	e.damage = damage
	_record(a, b, "block" if blocked else "hit", prefix + ("%s blocks and takes no damage." % bn if blocked else "%s hits %s for %d." % [an, bn, damage]), e)
	if not blocked and combos[b] != null:
		combos[b] = null
		next_attack[b] = maxf(forced_until[b], at + js_round(units[b].interval * (0.55 + rng() * 0.26)))
	if e.has("pushback"):
		next_attack[b] = maxf(next_attack[b], at + units[b].recovery) + 220
		if _ranged(a):
			next_attack[b] = maxf(next_attack[b], at + 1400)
	if remaining > 0:
		return {"effect": "block" if blocked else "hit"}
	if fighters[b].has("dies"): # the campaign knows who will not get up
		var dies: bool = fighters[b].dies and not datu[b]
		if not dies:
			_record(a, b, "down", bn + " goes down and surrenders.")
		_record(a, b, "fatal" if dies else "spared", bn + " falls and does not get up again." if dies else "%s spares %s." % [an, bn])
		return {"effect": "hit", "knockout": "fatal" if dies else "spared"}
	if not datu[b] and rng() < (0.14 if remaining <= -5 else 0.035):
		_record(a, b, "fatal", bn + " dies from the finishing blow.")
		return {"effect": "hit", "knockout": "fatal"}
	var surrendered := rng() < 0.72
	_record(a, b, "down", bn + (" goes down and surrenders." if surrendered else " goes down alive."))
	var spared: bool = datu[b] or rng() < MERCY[fighters[a].personality]
	_record(a, b, "spared" if spared else "killed", "%s %s %s." % [an, "spares" if spared else "kills", bn])
	return {"effect": "hit", "knockout": "spared" if spared else "killed"}


static func _range_force(type: String, id: String) -> float:
	if live or not RANGED.has(type):
		return 1.0
	return RANGED[type]["shot" if WEAPONS[id].max > 100 else "close"]


## Damage of an average hit, for the fighter's page.
static func average(type: String, id: String, attack: float) -> float:
	var later: bool = id in ["overhead", "elbow", "kick", "staffSweep"]
	return attack * WEAPONS[id].damage * (0.32 if later and id != "overhead" else 0.43) * _range_force(type, id)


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
	if effect == "hit": # breaks a draw or a pickup, but cannot recall a shot in flight
		interrupted[b] += 1
		for f in followups:
			if f.actor == b and f.has("draw") and at < f.at - f.flight:
				f.cancelled = true
	if detail.has("projectile"):
		detail.positions = [pos[0], pos[1]]
		if effect != "hit":
			var near: Dictionary = pos[a]
			var there: Dictionary = pos[b]
			var span := _gap(near, there)
			if span == 0:
				span = 1.0
			var ratio := -minf(55, span * 0.72) / span if effect == "block" else 11 / span
			loose.append({"id": detail.projectile.id, "owner": a, "x": maxf(44, minf(340, there.x + (there.x - near.x) * ratio)), "y": maxf(82, minf(197, there.y + (there.y - near.y) * ratio))})
	elif detail.has("shove"):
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
		var share := 1.0 if _trait(b, "archer") else 0.5 if Vector2(to.x - from.x, to.y - from.y).length() > absf(dx) else 1.0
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
	if detail.has("keep"):
		text += " Keep Your Distance pushes the approach back."
	if detail.get("missed_lunge", false):
		text += " The missed lunge leaves a longer recovery."
	if detail.get("weapon", "") == "spearCloseJab":
		text += " Uses a short jab at close range."
	for skill in detail.get("boosts", []):
		text += " %s!" % skill
	if detail.has("saved"):
		text += " %s stays up with %s." % [fighters[b].name, detail.saved]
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
