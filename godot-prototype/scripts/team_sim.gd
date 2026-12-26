class_name TeamSim
extends BoutSim
## Many against many. Every blow is struck by the same rules as in a duel (BoutSim._strike),
## so classes, talents, skills and damage are what they are there. What is new is here: who
## goes for whom, how they get there, and whose turn it is. The whole battle is worked out
## before it is shown, so a replay shows the same one.

const STEP := 25.0 ## ms between two places
const LONGEST := 180000.0
const OPENING := 1600.0 ## they greet before anyone moves
const SAND := Rect2(200, 486, 1136, 286) ## where they may stand, in arena pixels
const PACE_ := 330.0 ## arena pixels a second, times the class's own
const LANE := 58.0 ## between two who attack the same opponent from the same side
const BREATHER := 400.0 ## between two blows on the same person, so that each can be seen
const BEHIND := 170.0 ## how much farther away an archer behind the others seems
const REEL := 300.0
## Damage against that of a duel. Where many fight, someone else keeps the opponent of a bow
## or a javelin busy, and whoever has to get close is struck from two sides.
const CROWD := {"javelin": 0.63, "archer": 0.8, "skirmisher": 1.21, "blade": 1.16, "brawler": 1.13, "heavy": 1.06, "staff": 1.08, "spear": 1.03, "shield": 1.0}
const NEAR := 330.0 ## how far a Datu's call carries

var size := 0 ## how many are on the left; the rest are on the right
var many := 0
var stage: Callable ## (strike) fills in how it looks; without it only the rules count
var reach: Callable ## (who, move) how far away the opponent stands, in pixels
var leads: Array = [] ## ms each needs from the decision to the blow

var clock := 0.0
var places: Array = [] ## where everyone is now
var speeds: Array = []
var looks: Array = [] ## 1 looks right, -1 left
var tracks: Array = [] ## everybody's place at every STEP
var turns: Array = [] ## and which way they looked
var strikes: Array = []
var falls := {} ## who went down: {t, how, by}
var aims: Array = [] ## whom each goes for
var acts: Array = [] ## the blow each is about to strike
var struck: Array = [] ## when the last blow on each lands, already decided
var own: Array = [] ## when each strikes themselves
var shoves: Array = [] ## being pushed or stepping aside: {by, from, until}
var ready_at: Array = [] ## since when each could have struck
var last_touch: Array = []
var reeling: Array = [] ## until when someone pushed off by an archer finds their feet
var errands: Array = [] ## the arrow or javelin someone is on the way to
var _hits: Array = []


func _init(everyone: Array, left: int, seed_value: int) -> void:
	super([everyone[0], everyone[left]], seed_value)
	fighters = everyone
	size = left
	many = everyone.size()
	units = everyone.map(lot)
	hp = units.map(func(u): return u.max_hp)
	datu = everyone.map(func(f): return f.get("isDatu", false))
	talents = everyone.map(func(f): return f.get("skills", []).map(func(skill): return skill[3].merged({"name": skill[0]})))
	ammo = range(many).map(_ranged)
	for each in [["used_skill", false], ["attacks_blocked", 0], ["attack_turns", 0], ["combos", null], ["pressure", null],
			["forced_until", 0.0], ["zone_until", 0.0], ["retreat_ready", 0.0], ["focused", false], ["opening_until", 0.0],
			["counter_ready", 0.0], ["counter_opening", false], ["counter_until", 0.0], ["shove_ready", 0.0], ["push_immune", 0.0],
			["threat_at", -INF], ["rally_until", 0.0], ["measured", null], ["facing", 1.0], ["interrupted", 0], ["pending", null],
			["landed", 0], ["taken", 0], ["rest", 0.0], ["after", ""], ["breath", true], ["back_at", INF], ["mastered", false],
			["keep_last", -1], ["foe", 0], ["pos", null], ["aims", -1], ["acts", null], ["struck", -INF], ["own", -INF],
			["shoves", null], ["ready_at", INF], ["last_touch", -INF], ["errands", null], ["reeling", -INF], ["speeds", Vector2.ZERO], ["leads", 480.0]]:
		var list := []
		list.resize(many)
		list.fill(each[1])
		set(each[0], list)
	next_attack = range(many).map(func(i): return OPENING + rng() * 500 + (900 if _ranged(i) else 0))
	for i in many:
		var mine := i < size
		var row := i if mine else i - size
		var count := size if mine else many - size
		var back := 130.0 if _ranged(i) else 0.0
		var y := SAND.get_center().y + (row - (count - 1) / 2.0) * minf(80, 290.0 / maxi(1, count - 1))
		places.append(Vector2(768 + (-1 if mine else 1) * (285 + back + (row % 2) * 34), y))
		looks.append(1.0 if mine else -1.0)
		facing[i] = looks[i]
		tracks.append(PackedVector2Array())
		turns.append(PackedFloat32Array())
	_mark()


## The numbers someone fights with among many.
static func lot(f: Dictionary) -> Dictionary:
	var u := stats(f)
	if not f.get("isDatu", false):
		u.attack *= CROWD[f.type]
	return u


func side(i: int) -> int:
	return int(i >= size)


func standing(which: int) -> Array:
	return range(many).filter(func(i): return side(i) == which and hp[i] > 0)


func _shoots(i: int) -> bool:
	return ammo[i] > 0 and not datu[i]


## The rules measure in units of four pixels.
func _mark() -> void:
	for i in many:
		pos[i] = {"x": places[i].x / 4, "y": places[i].y / 4}
		tracks[i].append(places[i])
		turns[i].append(looks[i])


func simulate() -> Dictionary:
	var done := INF
	while clock < LONGEST and clock < done:
		clock += STEP
		if clock > OPENING:
			for i in many:
				if hp[i] > 0 and (aims[i] < 0 or hp[aims[i]] <= 0 or (int(clock / STEP) + i) % 5 == 0): # a look around now and then
					_choose(i)
			var line := range(many) # nobody is always asked first
			line.sort_custom(func(a, b): return next_attack[a] < next_attack[b] if next_attack[a] != next_attack[b] else a < b)
			for i in line:
				if hp[i] > 0 and acts[i] == null:
					_decide(i)
		for i in many:
			_move(i)
		_part()
		_mark()
		if done == INF and (standing(0).is_empty() or standing(1).is_empty()):
			done = 0.0
			for one in strikes:
				done = maxf(done, one.t + 700)
	at = clock
	var left := []
	for which in 2:
		left.append(standing(which).reduce(func(sum, i): return sum + float(hp[i]) / units[i].max_hp, 0.0))
	var over: bool = left[0] == 0 or left[1] == 0
	strikes.sort_custom(func(p, q): return p.t < q.t if p.t != q.t else p.n < q.n)
	return {"events": events, "winner": 0 if left[0] >= left[1] else 1, "outcome": "beaten" if over else "decision", "units": units, "duration": clock}


# --- Whom to fight -----------------------------------------------------------

## The nearest, but rather someone who is not already surrounded.
func _choose(i: int) -> void:
	var best := -1
	var least := INF
	for j in many:
		if side(j) == side(i) or hp[j] <= 0:
			continue
		var way: Vector2 = places[j] - places[i]
		var far := Vector2(way.x, way.y * 1.5).length()
		if aims[i] == j:
			far -= 70
		if not _shoots(i):
			var crowd := 0
			for k in many:
				crowd += int(k != i and hp[k] > 0 and side(k) == side(i) and aims[k] == j and not _shoots(k))
			far += 210 * crowd if crowd < 3 else 900
			if _shoots(j): # those in front keep the bows and javelins safe
				far += BEHIND
		if far < least:
			least = far
			best = j
	if best != aims[i]:
		if acts[i] == null:
			combos[i] = null
			ready_at[i] = INF
		aims[i] = best


## Someone with a weapon in their face has no time to draw a bow.
func _threat(i: int) -> int:
	var near := -1
	var least := 1e9
	for j in many:
		if side(j) != side(i) and hp[j] > 0:
			var far: float = places[i].distance_to(places[j])
			if far < _too_near(j, 30) * 4 and far < least:
				least = far
				near = j
	return near


func _gap_to(i: int, move := "") -> float:
	return reach.call(i, move) if reach.is_valid() else (minf(units[i].reach, 24) + 12.8) * 2.8


## Which side of the opponent to stand on, and how far up or down.
func _post(i: int, j: int) -> Vector2:
	var from := signf(places[i].x - places[j].x)
	if from == 0:
		from = -1.0 if side(i) == 0 else 1.0
	var beside := [0, 0]
	for k in i:
		if side(k) == side(i) and hp[k] > 0 and aims[k] == j and not _shoots(k):
			beside[int(places[k].x > places[j].x)] += 1
	var here := int(from > 0)
	if beside[here] > beside[1 - here]: # room on the other side
		here = 1 - here
	var lane: float = [0.0, 1.0, -1.0][beside[here] % 3] * LANE
	var y := clampf(places[j].y + lane, SAND.position.y, SAND.end.y)
	return Vector2(places[j].x + (1 if here else -1) * _gap_to(i), y)


# --- Whose turn it is --------------------------------------------------------

func _decide(i: int) -> void:
	if errands[i] != null:
		return
	var forced = null
	for f in followups:
		if f.actor == i:
			forced = f
			break
	if forced != null and hp[forced.foe] <= 0:
		followups.erase(forced)
		return
	var j: int = forced.foe if forced else aims[i]
	if j < 0:
		return
	var shot := false
	if not forced and _shoots(i):
		var close := _threat(i)
		shot = close < 0
		if close >= 0:
			j = close
			aims[i] = j
	elif not forced and _fetch(i):
		return
	var when: float = forced.at if forced else next_attack[i]
	var lead: float = leads[i]
	var draw := 0.0
	var flight := 0.0
	if shot:
		var way: Vector2 = places[j] - places[i]
		if absf(way.x) < 150 or absf(way.x) > 620 or absf(way.y) > absf(way.x) * 0.3:
			return
		draw = maxf(520, js_round((units[i].windup if used_skill[i] else 700) * units[i].draw))
		flight = clampf(way.length() / 4 * 2.1, 170, 410)
		lead = maxf(lead, draw) + flight
	elif not forced and places[i].distance_to(_post(i, j)) > 85:
		ready_at[i] = INF
		return
	if when > clock + lead:
		return
	if ready_at[i] == INF:
		ready_at[i] = 0.0 if combos[i] != null or forced else clock
	# Everyone gets their turn: whoever has waited longest strikes before being struck again.
	if ready_at[j] < ready_at[i] and acts[j] == null and not shot and clock - ready_at[j] < 1500:
		return
	var c := maxf(when, clock + lead)
	c = maxf(c, maxf(struck[j] + BREATHER, own[j] + 230))
	c = maxf(c, struck[i] + (210.0 if not shot else 210 + flight))
	if c > clock + lead + (700 if shot else 120): # a drawn bow waits for a clear moment
		return
	if forced:
		followups.erase(forced)
	ready_at[i] = INF
	_turn(i, j, forced, c, [draw, flight] if shot else null)


## One attack, decided now and landing at `c`. Follows BoutSim.simulate().
func _turn(a: int, b: int, follow, c: float, shot) -> void:
	at = c
	foe[a] = b
	foe[b] = a
	last_contact = maxf(last_touch[a], last_touch[b])
	var step: int = combos[a] if combos[a] != null and not follow else 1
	combos[a] = null
	if counter_until[a] < at:
		counter_opening[a] = false
	threat_at[a] = at
	focused[a] = true
	if not follow:
		_recover(a)
	if used_skill[a] and not mastered[a] and _has(a, "again"):
		if back_at[a] == INF:
			back_at[a] = at + _sum(a, "self", "again")
		elif at >= back_at[a]:
			mastered[a] = true
			used_skill[a] = false
	if shot:
		pending[a] = {"draw": shot[0], "flight": shot[1]}
		next_attack[a] = at + maxf(520, js_round(units[a].recovery * units[a].draw))
	var skill: String = follow.get("skill", "") if follow else ""
	if datu[a] and not used_skill[a] and at >= 6500:
		used_skill[a] = true
		skill = LEADERSHIP[fighters[a].faction]
		if skill != "breakingArc":
			for k in many: # the call reaches everyone nearby
				if side(k) == side(a) and hp[k] > 0 and places[k].distance_to(places[a]) < NEAR:
					if skill == "rally":
						rally_until[k] = at + 6000
					else:
						measured[k] = {"until": at + 8000, "ready": false}
			_record(a, b, "rally", "%s uses %s." % [fighters[a].name, SKILL_NAMES[skill]], {"skill": skill})
			return
		next_attack[a] += 450
	if skill == "" and not follow and not shot and step == 1 and _ready_skill(b, "spear") and units[a].reach < units[b].reach \
			and forced_until[b] <= at and at - last_contact >= 1050 and at - own[b] >= 500 and acts[b] == null:
		used_skill[b] = true
		combos[b] = null
		facing[b] = signf(places[a].x - places[b].x)
		var thrust := _strike(b, a, "spear", 1)
		next_attack[b] = maxf(next_attack[b], at + 1000)
		if hp[a] <= 0:
			return
		if thrust.effect == "hit":
			next_attack[a] += 650
		elif thrust.effect == "dodge" and _ready_skill(a, "skirmisher") and _below_half(a):
			_queue_counter(a, b)
		elif thrust.effect == "dodge" and _trait(a, "skirmisher"):
			_prepare_counter(a)
		return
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
	if swing.effect == "hit" and (opening or skill == "breakingArc"):
		var stun: float = at + (650.0 if opening else units[b].recovery * 0.45)
		combos[b] = null
		next_attack[b] = maxf(next_attack[b], stun)
		forced_until[b] = maxf(forced_until[b], stun)
	if hp[b] <= 0:
		return
	if not follow and not skill and not countering and not swing.has("push") and not swing.has("defense") and not swing.get("stopped", false):
		_consider_combo(a, b, step, swing.effect)
	if swing.effect == "dodge" and _ready_skill(b, "skirmisher") and _below_half(b) and not shot:
		_queue_counter(b, a)
	elif swing.effect == "dodge":
		_prepare_counter(b)


func _queue(action: Dictionary) -> void:
	action.foe = foe[action.actor]
	super(action)


## How far someone can be pushed before the edge of the sand.
func _pushback_room(a: int, b: int) -> float:
	return (SAND.end.x - places[b].x if places[b].x > places[a].x else places[b].x - SAND.position.x) / 4


## In a duel this also puts both in their places. Here they walk there.
func _record(a: int, b: int, effect: String, text: String, detail := {}) -> void:
	if effect in ["block", "dodge"] and measured[b] and at < measured[b].until:
		measured[b].ready = true
	if effect == "down":
		return
	var e := {"at": at, "actor": a, "target": b, "effect": effect, "text": text, "hp": hp.duplicate(), "n": events.size()}.merged(detail)
	events.append(e)
	if effect in ["spared", "killed", "fatal"]:
		falls[b] = {"t": at, "how": effect, "by": a}
		followups = followups.filter(func(f): return f.actor != b)
		return
	last_touch[a] = at
	last_touch[b] = at
	var s: Dictionary = e
	s.t = at
	s.blow = e.get("damage", 0)
	s.flight = e.projectile.flight if e.has("projectile") else 0.0
	s.cue = at - s.flight
	s.side = signf(places[b].x - places[a].x) if places[b].x != places[a].x else looks[a]
	s.gap = _gap_to(a)
	s.windup = 400.0
	if stage.is_valid():
		stage.call(s)
	strikes.append(s)
	acts[a] = s
	own[a] = maxf(own[a], s.cue)
	if effect in ["hit", "block", "dodge"]:
		struck[b] = maxf(struck[b], at)


# --- Moving ------------------------------------------------------------------

func _top(i: int) -> float:
	return PACE_ * MOVEMENT[fighters[i].type]


func _move(i: int) -> void:
	var was: Vector2 = places[i]
	var dt := STEP / 1000.0
	if falls.has(i) and clock >= falls[i].t + 260:
		return
	var s = acts[i]
	if shoves[i] != null and s != null and clock < s.t and clock > s.t - 160: # back on their feet to strike
		shoves[i] = null
	if shoves[i] != null:
		var g: Dictionary = shoves[i]
		if clock >= g.from:
			var x0 := smoothstep(0, 1, clampf((clock - STEP - g.from) / (g.until - g.from), 0, 1))
			var x1 := smoothstep(0, 1, clampf((clock - g.from) / (g.until - g.from), 0, 1))
			places[i] = _inside(places[i] + g.by * (x1 - x0))
			if clock >= g.until:
				shoves[i] = null
	elif s != null and s.effect in ["hit", "block", "dodge"] and not s.has("projectile"):
		var b: int = s.target
		var held: bool = struck[i] > clock - STEP and struck[i] < s.t # first the blow that is coming
		if clock < s.t and not held: # arrive exactly as the blow does
			var spot: Vector2 = places[b] - Vector2(s.side * s.gap, 0)
			var over := spot.x - _inside(spot).x
			if over and shoves[b] == null: # at the edge of the sand it is the other who gives way
				places[b].x -= signf(over) * minf(absf(over), 14)
				spot.x -= over
			if absf(places[i].y - spot.y) >= 30: # nearly level, so that the weapon meets them
				spot.y += 30 * signf(places[i].y - spot.y)
			else:
				spot.y = places[i].y
			places[i] = _inside(places[i].lerp(spot, clampf(STEP / maxf(STEP, s.t - 20 - clock + STEP), 0, 1)))
	elif s == null and hp[i] > 0 and clock > OPENING:
		_walk_on(i, dt)
	speeds[i] = (places[i] - was) / dt
	_turn_to(i)
	if s != null:
		if not s.has("meets") and clock >= s.cue:
			s.meets = true
			s.from_place = places[i]
		if not s.has("landed") and clock >= s.t:
			s.landed = true
			_lands(s)
		if clock >= s.t + (260 if not s.has("projectile") else 120):
			acts[i] = null
			speeds[i] = Vector2.ZERO


## Where someone wants to be, and a step towards it.
func _walk_on(i: int, dt: float) -> void:
	if struck[i] > clock - 120 and struck[i] < clock + 330: # braced
		speeds[i] = Vector2.ZERO
		return
	if clock < reeling[i]:
		speeds[i] = Vector2.ZERO
		return
	var goal: Vector2 = places[i]
	var j: int = aims[i]
	if errands[i] != null:
		var item: Dictionary = errands[i]
		goal = item.lie - Vector2(looks[i] * 30, -4)
		if places[i].distance_to(goal) < 8:
			_take(i, item)
			return
	elif j < 0:
		return
	elif _shoots(i):
		var way: Vector2 = places[j] - places[i]
		var close := _threat(i)
		if close >= 0 and clock >= retreat_ready[i]: # a few steps back to shoot from
			retreat_ready[i] = clock + 4300
			var back: Vector2 = _inside(places[i] - Vector2(signf(places[close].x - places[i].x) * 110, 0))
			if absf(back.x - places[i].x) > 50:
				shoves[i] = {"by": back - places[i], "from": clock, "until": clock + 480}
				next_attack[i] = maxf(next_attack[i], clock + 480)
			return
		if close >= 0:
			goal = _post(i, close)
		else:
			goal.x = places[j].x - signf(way.x) * clampf(absf(way.x), 260, 520)
			goal.y = places[j].y - clampf(way.y, -absf(way.x) * 0.16, absf(way.x) * 0.16)
	else:
		goal = _post(i, j)
		var here := signf(places[i].x - places[j].x)
		if here != signf(goal.x - places[j].x): # around, not through
			goal.y = places[j].y + (78 if places[i].y >= places[j].y else -78)
			if goal.y > SAND.end.y or goal.y < SAND.position.y:
				goal.y = places[j].y + (78 if goal.y < places[j].y else -78)
		else:
			goal.x += here * 20 # just out of reach until it is time
	goal = _inside(goal)
	var way_: Vector2 = goal - places[i]
	var wish := way_.limit_length(1) * minf(_top(i), way_.length() * 7)
	if way_.length() < 5:
		wish = Vector2.ZERO
	var v: Vector2 = (speeds[i] as Vector2).lerp(wish, 1 - exp(-dt * 9))
	places[i] += v * dt


func _inside(p: Vector2) -> Vector2:
	return p.clamp(SAND.position, SAND.end)


## Nobody stands in somebody else.
func _part() -> void:
	for i in many:
		for j in range(i + 1, many):
			if hp[i] <= 0 or hp[j] <= 0:
				continue
			var way: Vector2 = places[j] - places[i]
			if absf(way.x) > 84 or absf(way.y) > 50:
				continue
			var push := (1.0 if way.y > 0 or way.y == 0 and i % 2 else -1.0) * minf(2.2, (50 - absf(way.y)) * 0.15)
			for k in [i, j]:
				if acts[k] == null and shoves[k] == null:
					places[k] = _inside(places[k] + Vector2(0, push if k == j else -push))


func _turn_to(i: int) -> void:
	if falls.has(i) and clock > falls[i].t - 250:
		return
	var s = acts[i]
	if s != null and s.effect != "pickup":
		looks[i] = s.side
	else:
		var from := aims[i] as int
		for k in range(strikes.size() - 1, maxi(-1, strikes.size() - 14), -1): # towards the blow that is coming
			var other: Dictionary = strikes[k]
			if other.target == i and other.actor != i and clock > other.t - 260 and clock < other.t + 300:
				from = other.actor
		if from >= 0 and absf(places[from].x - places[i].x) > 14:
			looks[i] = signf(places[from].x - places[i].x)
	facing[i] = looks[i]


## What a blow does to where they stand; the sizes are those of a duel.
func _lands(s: Dictionary) -> void:
	var b: int = s.target
	s.at_place = places[b]
	var small := Fighter.SIZE
	var by := Vector2(s.side * 12, 0) * small
	var lasts := 110.0
	if s.has("projectile"):
		s.lie = _resting(s)
		loose.append(s)
	if s.effect == "dodge":
		by = Vector2(s.side * 50, 0) * small
		if s.get("reaction", "") == "hop":
			return
		if s.get("reaction", "") == "slip":
			by = Vector2(s.side * 32, 40 if places[b].y < 700 else -40) * small
		elif s.get("reaction", "") == "duck":
			by *= 0.24
	elif s.effect == "hit" and s.has("shove"):
		by = Vector2(s.side * maxf(24, s.shove.length() * 4) * small, 0)
		lasts = 230.0
	elif s.effect == "hit":
		by = Vector2(s.side * (s.pushback * 4 if s.has("pushback") else 16.0) * small, 0)
		lasts = 280.0 if s.has("pushback") else 160.0
	if s.effect == "hit" and s.has("pushback") and _ranged(s.actor):
		reeling[b] = clock + REEL
	if acts[b] == null or clock > acts[b].t:
		shoves[b] = {"by": by, "from": clock, "until": clock + lasts}


## Where a shot that did not hit comes to rest.
func _resting(s: Dictionary) -> Vector2:
	if s.effect == "hit":
		s.taken = true
		return s.at_place
	var caught: bool = s.effect == "block"
	var x: float = s.at_place.x - s.side * minf(150, absf(s.at_place.x - s.from_place.x) * 0.45) if caught else s.at_place.x + s.side * (105 if fighters[s.actor].type == "archer" else 195)
	return Vector2(clampf(x, 250, 1286), clampf(s.at_place.y + (int(s.n) * 37 % 44) - (12 if caught else 26), 500, 790))


## Out of arrows or javelins: get one back if the way is clear.
func _fetch(i: int) -> bool:
	if not _ranged(i) or _threat(i) >= 0:
		return false
	var best = null
	var least := 420.0
	for d in loose:
		if d.has("taken") or fighters[d.actor].type != fighters[i].type:
			continue
		var far: float = (d.lie as Vector2).distance_to(places[i])
		var safe := range(many).all(func(j): return side(j) == side(i) or hp[j] <= 0 or places[j].distance_to(d.lie) > 150)
		if far < least and safe:
			least = far
			best = d
	if best == null:
		return false
	best.taken = INF
	errands[i] = best
	return true


func _take(i: int, item: Dictionary) -> void:
	errands[i] = null
	if struck[i] > clock:
		item.erase("taken")
		return
	at = clock + 450
	item.taken = at
	ammo[i] += 1
	next_attack[i] = maxf(next_attack[i], at + 300)
	_record(i, i, "pickup", fighters[i].name + " retrieves ammunition.", {"pickup": item.projectile.id, "ammo": ammo[i]})
	struck[i] = maxf(struck[i], at - 100)
