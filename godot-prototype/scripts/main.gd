extends Node2D
## Fight director. BoutSim decides what happens; this only decides how it looks.

const LEAD_IN := 2700.0 ## walk-on time before the first strike
const UNIT := 4.0 ## arena pixels per rules unit
static var NAMES: Dictionary = People.names ## id -> name; People adds whoever is new
const TITLES := {"blade": "Blade Fighter", "spear": "Spearfighter", "shield": "Shield Fighter", "skirmisher": "Skirmisher",
	"heavy": "Heavy Fighter", "brawler": "Brawler", "staff": "Staff Fighter", "archer": "Archer", "javelin": "Javelin Fighter"}
const RANGED := ["archer", "javelin"]
const FACTIONS := ["Olive Rattan", "Indigo Clay", "Rust Sand"]
const DATU_FACTION := {"datu-0": "olive-rattan", "datu-1": "indigo-clay", "datu-2": "rust-sand"}
const DATU_ATTACKS := { ## the rules give a Datu plain strikes: show ones that suit the weapon
	"blade": ["bladeCut", "bladeThrust", "bladeSweep"], "spear": ["spearThrust", "spearSweep", "spearJab"], "shield": ["shieldCut", "shieldBash", "shieldCut"]}
const BAR := 290.0 ## width of a health bar
const IVORY := Color("f7e7c6")

var fighters: Array[Fighter] = []
var units: Array = []
var strikes: Array = [] ## presentation copies of the contact events
var tracks: Array = [[], []] ## [ms, position, is contact] stops for each fighter
var result: Dictionary
var ending := {}
var time := 0.0
var freeze := 0.0
var speed := 1.0
var matchup := Matchup.new() ## both fighters side by side, before every fight
var unseen := false ## this pair has not been shown there yet
var watching := false ## a quick battle: everyone is lent a level, and nothing is kept
var teams: Array = [] ## who stands on each side when many fight, empty in a duel
var many := TeamView.new()
var quick := QuickBoard.new()
var falls := {} ## who goes down, when and how
var keeps := true ## whether what happens was being written down before
var agreed := [] ## the pair seen when the fight was agreed
var next_strike := 0
var hp := [0.0, 0.0]
var hp_shown := [0.0, 0.0]
var picked := ["olive-rattan-blade-a", "indigo-clay-spear-b"]
var choosing := 0
var shown_action := ["", ""]
var blend_from := [{}, {}]
var blend_age := [1.0, 1.0]
var walked := [0.0, 0.0]
var shake := 0.0
var seed_value := 1
var ended := false
var ammo := [0, 0]
var _aloft := [false, false]

var camera := Camera2D.new()
var arena := Arena.new()
var actors := Node2D.new()
var spent := Shots.new()
var flying := Shots.new()
var effects := Effects.new()
var sound := CombatSound.new()
var puddles := Rain.new()
var rain := Rain.new()
var rain_sound := RainSound.new()
var crowd := CrowdSound.new()
var harvest_night := false
var _petals := 0.0
var bars: Array = []
var titles: Array = []
var picker: Control
var lodge := Lodge.new()
var village := Village.new()
var hud: CanvasLayer
var duel := Control.new() ## the health of two
@export var start_in_village := false ## the game opens there, the tests in the arena
var faces: Array = []
var cloths: Array = []
var sheets: Array = [] ## who is fighting, kept so that a replay shows the same fight
var earning := true
var leaders := {} ## who last fought on the left for each faction
var sheet_hurt := [false, false] ## who came into this fight hurt
var cells := {} ## the picker's buttons, and what is written under each name
var pages: Array = []
var message: Label
var strip: Panel ## behind the message
var trades: Array = [] ## what each one is
var crafts: Array = [] ## the skill of the class, dim once it is used
var quivers: Array = [] ## arrows and javelins left, or that somebody is hurt
var banner: Label
var plaque: Panel
var buttons := {}


func _ready() -> void:
	add_child(arena)
	spent.main = self
	flying.main = self
	flying.flying = true
	puddles.px = Fighter.ART
	for p in [[430, 560, 62], [700, 730, 80], [1010, 600, 70], [1190, 720, 50], [850, 480, 46], [330, 700, 48], [980, 830, 58]]:
		puddles.pools.append([Vector2(p[0], p[1]), float(p[2]), p[2] * 0.3])
	for p in [[768, 660, 330, 74], [520, 790, 210, 46], [1080, 760, 190, 44], [420, 640, 150, 34], [1130, 600, 150, 30], [770, 520, 230, 28]]:
		puddles.mud.append([Vector2(p[0], p[1]), float(p[2]), float(p[3])])
	puddles.hits = Rect2(300, 450, 940, 440)
	add_child(puddles)
	add_child(spent)
	many.main = self
	add_child(many)
	actors.y_sort_enabled = true
	add_child(actors)
	_stand(picked, 1)
	add_child(flying)
	add_child(many.over)
	add_child(effects)
	rain.px = Fighter.ART * 1.25
	rain.area = Rect2(0, 0, 1536, 1024)
	add_child(rain)
	add_child(rain_sound)
	add_child(sound)
	add_child(crowd)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 1536
	camera.limit_bottom = 1024
	add_child(camera)
	Care.on = start_in_village
	People.restore()
	Season.names = NAMES
	Season.factions = FACTIONS
	People.settle()
	Season.restore()
	Season.play(false)
	if Care.lead: # as it was left
		_send_left(Care.lead)
	_build_hud()
	randomize()
	new_fight(int(randi() % 100000))
	if start_in_village:
		_open_village()
		village.season.start()


## Whoever fights next takes their place in the arena, the first `left` of them on the left.
func _stand(ids: Array, left: int) -> void:
	while fighters.size() > ids.size():
		var gone: Fighter = fighters.pop_back()
		actors.remove_child(gone)
		gone.queue_free()
	for i in ids.size():
		var side := 1.0 if i < left else -1.0
		if i == fighters.size():
			fighters.append(Fighter.new())
			fighters[i].setup(ids[i], side)
			actors.add_child(fighters[i])
		elif fighters[i].id != ids[i]:
			fighters[i].setup(ids[i], side)
		fighters[i].facing = side
	for one in [[hp, 0.0], [hp_shown, 0.0], [shown_action, ""], [blend_from, {}], [blend_age, 1.0], [walked, 0.0], [ammo, 0], [_aloft, false]]:
		one[0].resize(ids.size())
		one[0].fill(one[1])


## Many against many. Nothing is ever earned there.
func _clash(value: int, again: bool) -> void:
	var ids: Array = teams[0] + teams[1]
	_stand(ids, teams[0].size())
	unseen = false
	if not again:
		sheets = []
		for i in ids.size():
			sheets.append(Matchup.sheet(ids[i], int(i >= teams[0].size())).merged({"name": NAMES[ids[i]]}))
	many.plan(sheets.duplicate(true), teams[0].size(), value)
	many.fill(ids)
	_begin(again)
	_count()
	_fit(message, "%s against %s." % [many.camp(0), many.camp(1)], 22)
	camera.position = Vector2(768, 560)


## How many are still on their feet.
func _count() -> void:
	plaque.show()
	_fit(banner, "%d  against  %d" % [many.count(0), many.count(1)], 30)


func new_fight(value: int, again := false) -> void:
	seed_value = value
	many.visible = not teams.is_empty()
	many.over.visible = many.visible
	many.hud.visible = many.visible
	duel.visible = not many.visible
	if teams:
		earning = false
		_clash(value, again)
		return
	earning = not again
	var stand_in := "" if again or Season.on else _stand_ins()
	if Care.on and Care.lead != picked[0]:
		Care.lead = picked[0]
		Care.save()
	if not again:
		unseen = true
		sheet_hurt = [Care.is_hurt(picked[0]), Care.is_hurt(picked[1])]
	_stand(picked, 1)
	for i in 2:
		_fit(titles[i], _name(i), 21)
		_fit(trades[i], "Datu" if picked[i] in DATU_FACTION else TITLES[fighters[i].type], 15)
		quivers[i].add_theme_color_override("font_color", Color("ff9c7c") if sheet_hurt[i] else IVORY)
		faces[i].texture = Lodge.portrait(picked[i])
		cloths[i].texture = Lodge.cloth(Lodge.faction_of(picked[i]))
	if not again or sheets.is_empty():
		sheets = [_sheet(0), _sheet(1)]
	var sim := BoutSim.new(sheets.duplicate(true), value)
	result = sim.simulate()
	units = result.units
	_schedule()
	_begin(again)
	_fit(message, stand_in if stand_in else "%s faces %s." % [_name(0), _name(1)], 22)


## Everyone in their places, and the sand swept.
func _begin(again: bool) -> void:
	time = 0
	freeze = 0
	next_strike = 0
	ended = false
	effects.clear()
	arena.clear()
	crowd.clear()
	plaque.hide()
	for i in fighters.size():
		hp[i] = units[i].max_hp
		hp_shown[i] = hp[i]
		shown_action[i] = ""
		blend_age[i] = 1.0
		walked[i] = 0.0
		var f := fighters[i]
		f.position = _place(i, 0)
		f.velocity = Vector2.ZERO
		f.trail = []
		f.pose = Poses.guard(f.way)
		f.plant()
	if not again: # what the light was when the fight began, for its replay too
		harvest_night = Season.autumn() == 1
	arena.fill(Season.autumn() >= 0)
	camera.position = Vector2(768, 440)
	camera.zoom = Vector2.ONE * 0.84
	_show_buttons()


## Both fighters side by side. The fight waits until it is told to begin.
func _face_off() -> void:
	unseen = false
	var does := [["begin", "Begin the fight", func():
		if ended: # these two once more
			new_fight(int(randi() % 100000))
			unseen = false, "button_on"]]
	if watching:
		does = [["back", "Change fighters", quick.open, "button"]] + does
	elif not Season.on:
		does = [["mine", "Change yours", _swap.bind(0), "button"], ["theirs", "Change theirs", _swap.bind(1), "button"]] + does
	matchup.open(picked, Season.s.fight if Season.on else {}, "Face to face", [], does)


## Someone else for one side. Whoever is chosen, or nobody, both are shown again.
func _swap(i: int) -> void:
	unseen = true
	_open_picker(i)


## A quick battle: any mandirigmas of one level, one against one or many against many. What
## was learned, earned or suffered in the campaign and in the free village is put away
## meanwhile and never touched.
func quick_battle() -> void:
	watching = true
	keeps = Tribe.saving
	Season.play(false)
	Tribe.saving = false
	Care.on = false
	village.season.hide()
	village.hide()
	show()
	hud.show()
	crowd.set_enabled(sound.enabled)
	quick.open()


## The two sides that were put together, as the board has them.
func quick_start() -> void:
	var sides: Array = quick.sides
	many.camps = quick.camps.duplicate()
	if sides[0].size() == 1:
		teams = []
		picked = [sides[0][0], sides[1][0]]
	else:
		teams = sides.duplicate(true)
	new_fight(int(randi() % 100000))


## Back to the main menu, with everything as it was left.
func leave_quick() -> void:
	watching = false
	quick.hide()
	teams = []
	Tribe.saving = keeps
	Care.on = true
	Season.play(false)
	picked = ["olive-rattan-blade-a", "indigo-clay-spear-b"]
	if Care.lead:
		_send_left(Care.lead)
	new_fight(int(randi() % 100000))
	_open_village()
	village.season.start()


## Whoever is seriously hurt stays in the Healing House and a clan mate steps in.
func _stand_ins() -> String:
	var said := ""
	for i in 2:
		var id: String = picked[i]
		if not Care.unfit(id):
			continue
		var f := Lodge.faction_of(id)
		var able: Array = Fighter.data.order.slice(f * 19, f * 19 + 19).filter(func(other): return not Care.is_hurt(other) and not other in picked)
		if able.is_empty():
			able = [Fighter.data.order[f * 19 + 18]]
		picked[i] = able.pick_random()
		said += "%s is still healing, so %s steps in. " % [NAMES[id], NAMES[picked[i]]]
	return said.strip_edges()


# --- Timing and footwork -----------------------------------------------------

func _name(i: int) -> String:
	return NAMES[picked[i]] + (" II" if i == 1 and picked[0] == picked[1] else "")


## What the rules need to know about a fighter.
func _sheet(i: int) -> Dictionary:
	var fight: Dictionary = Season.s.fight if Season.on and Season.s.fight else {}
	return Matchup.sheet(picked[i], i, fight).merged({"name": _name(i)}).merged({"dies": fight.get("dies", [false, false])[i]} if fight and not picked[i] in DATU_FACTION else {})


func _move_of(e: Dictionary, roll: int) -> String:
	var type := fighters[e.actor].type
	if e.effect == "rally":
		return "rally"
	if e.effect == "pickup":
		return "pickup"
	if e.skill and (e.has("projectile") or not type in RANGED):
		return "skill" if Poses.MOVES[type].has("skill") else "shieldCut"
	return e.weapon if e.weapon else DATU_ATTACKS[type][roll % 3]


## The defender answers the attack that is really coming. `roll` only varies the look.
func _reaction(s: Dictionary, defender: String, roll: int) -> String:
	var low: bool = s.move in Poses.LOW
	var high: bool = s.move in Poses.HIGH or s.get("skill", "") in ["blade", "breakingArc", "skirmisher"]
	if s.effect in ["rally", "pickup"]:
		return ""
	if s.has("defense"):
		return "hold"
	if s.effect == "dodge":
		if s.has("projectile"):
			return ["duck", "slip", "dodge"][roll % 3]
		if low:
			return "hop"
		if (defender == "blade" and roll % 6 == 0) or (defender in ["skirmisher", "brawler"] and roll % 4 == 0):
			return "backflip"
		if high:
			return "duck" if roll % 3 else "dodge"
		return "slip" if roll % 2 else "dodge"
	if s.effect == "hit":
		if low:
			return "buckle"
		if s.skill or s.has("shove") or s.get("pushback", 0) >= 12 or s.get("damage", 0) >= 7:
			return "stagger"
		return "hurt" if high or roll % 3 == 0 else "gut"
	if defender == "brawler" and fighters[s.actor].type != "brawler" and not low:
		return "parry" # bare arms turn a weapon aside, they never stop its edge
	return "lowBlock" if low else ("parry" if roll % 2 else "block")


## Pick a version of the attack, never the one this fighter used last.
func _variant(base: String, before: String, roll: int) -> String:
	var list: Array = Poses.VARIANTS.get(base, [base])
	var pick: String = list[roll % list.size()]
	return list[(roll + 1) % list.size()] if pick == before and list.size() > 1 else pick


## Turns rules events into a schedule with room for each windup, then plans
## where both fighters stand so the drawn weapon meets the opponent.
func _schedule() -> void:
	strikes = []
	ending = {}
	falls = {}
	tracks = [[], []]
	var last := -INF
	var used := ["", ""]
	var shift := LEAD_IN
	var walks := [] ## a fighter changing places between strikes
	for n in result.events.size():
		var e: Dictionary = result.events[n]
		if e.effect == "reposition":
			if not _goes_to_pick_up(n):
				walks.append({"before": strikes.size(), "actor": e.actor, "t": e.at + shift, "travel": e.travel, "by": (e.end.x - e.start.x) * UNIT})
		elif e.effect in ["hit", "block", "dodge", "rally", "pickup"]:
			var s: Dictionary = e.duplicate()
			var roll := absi(hash([seed_value, strikes.size()])) >> 3
			s.base = _move_of(e, roll)
			s.move = _variant(s.base, used[e.actor], roll)
			used[e.actor] = s.move
			s.reaction = _reaction(s, fighters[1 - e.actor].type, roll >> 5)
			var windup := -Poses.start_of(fighters[e.actor].way, s.move)
			s.windup = windup
			s.flight = clampf(e.projectile.flight, 170, 410) if e.has("projectile") else 0.0
			var t: float = e.at + shift
			# Whoever was just hit must be seen reeling before striking back.
			var reeling: bool = strikes.size() > 0 and strikes[-1].effect == "hit" and strikes[-1].actor != e.actor
			var earliest: float = last + (windup + 70 if reeling else windup * 0.85) + s.flight
			if t < earliest:
				shift += earliest - t
				t = earliest
			s.t = t
			s.blow = e.get("damage", 0)
			s.cue = t - s.flight
			strikes.append(s)
			last = t
		elif e.effect == "decision":
			ending = {"t": e.at + shift + 400, "winner": e.actor, "loser": -1, "how": "decision"}
		elif e.effect in ["spared", "killed", "fatal"]:
			ending = {"t": last, "winner": e.actor, "loser": e.target, "how": e.effect}

	for k in strikes.size() - 1: # a backflip needs time to land
		if strikes[k].reaction == "backflip" and strikes[k + 1].t - strikes[k].t < 850:
			strikes[k].reaction = "dodge"

	var wander := float(seed_value % 628) / 100.0
	var centre := Vector2(768, 560)
	tracks[0].append([0.0, centre + Vector2(-330, -10), true])
	tracks[1].append([0.0, centre + Vector2(330, 10), true])
	var ranged: bool = fighters[0].type in RANGED or fighters[1].type in RANGED
	var extra := 0.0 ## time added so that nobody has to run faster than they can
	var lying := {} ## strikes whose arrow or javelin is still on the ground
	for k in strikes.size():
		for w in walks:
			if w.before == k:
				_walk(w, extra)
		var s: Dictionary = strikes[k]
		s.t += extra
		s.cue += extra
		if s.effect == "rally":
			continue
		if s.effect == "pickup":
			extra += _plan_pickup(s, lying)
			continue
		var a: int = s.actor
		var b := 1 - a
		var side := 1.0 if a == 0 else -1.0
		var actor := fighters[a]
		var tip: Vector2 = actor.arm_points(Poses.sample(actor.way, s.move, 0)).tip
		var room := 7.0 if s.effect == "hit" else 15.0
		var gap := (tip.x + room) * Fighter.ART
		var shot: bool = s.has("projectile")
		if shot:
			gap = clampf(Vector2(s.positions[0].x - s.positions[1].x, s.positions[0].y - s.positions[1].y).length() * UNIT, 240, 540)
		var middle: float = (s.positions[0].x + s.positions[1].x) / 2 * UNIT
		middle = clampf(middle, 330 + gap / 2, 1206 - gap / 2)
		if ranged:
			middle = _middle(s.positions, gap)
		var y := 575 + 62 * sin(k * 0.55 + wander)
		var at_a := Vector2(middle - side * gap / 2, y + 2)
		var at_b := Vector2(middle + side * gap / 2, y)
		s.contact = Vector2(at_a.x + side * tip.x * Fighter.ART, y + tip.y * Fighter.ART)
		if shot:
			s.contact = at_b + Vector2(-side * (22 if s.effect == "block" else 4), -58) * Fighter.ART
		if ranged:
			var late := maxf(_arrival(a, at_a) - (s.cue - (s.windup * 0.8 if shot else 15.0)), _arrival(b, at_b) - s.t)
			if late > 0:
				extra += late
				s.t += late
				s.cue += late
		else: # right after a dodge there may be a gap to close: never faster than a sprint
			var late := maxf(_sprint(a, at_a) + 15 - s.t, _sprint(b, at_b) - s.t)
			if late > 0:
				extra += late
				s.t += late
				s.cue += late
		var t: float = s.t
		if shot:
			s.side = side
			_stop(a, s.cue - s.windup * 0.8, at_a, true)
			_stop(a, s.cue, at_a, true)
			_plan_shot(s, at_a, at_b, k)
			if s.effect != "hit":
				lying[int(s.projectile.id)] = s
		else:
			_stop(a, t - s.windup * 0.45, at_a - Vector2(side * 34 * Fighter.SIZE, 0))
			_stop(a, t - 15, at_a, true)
		_stop(b, t - s.windup * 0.45, at_b)
		if s.effect == "dodge":
			if s.reaction == "hop":
				_stop(b, t, at_b, true)
			elif s.reaction == "slip":
				at_b += Vector2(side * 32, 40) * Fighter.SIZE
				_stop(b, t + 40, at_b, true)
			elif s.reaction == "duck":
				at_b.x += side * 12 * Fighter.SIZE
				_stop(b, t + 60, at_b, true)
			else:
				var flipping: bool = s.reaction == "backflip"
				if flipping:
					_stop(b, t, at_b + Vector2(side * 45 * Fighter.SIZE, 0), true)
				at_b.x += side * (130 if flipping else 50) * Fighter.SIZE
				_stop(b, t + (220 if flipping else 90), at_b, true)
		elif s.has("shove") and s.effect == "hit":
			_stop(b, t, at_b, true)
			at_b.x += side * maxf(24, s.shove.length() * UNIT) * Fighter.SIZE
			_stop(b, t + 230, at_b)
		elif s.effect == "hit":
			_stop(b, t, at_b, true)
			at_b.x += side * (float(s.pushback) * UNIT if s.has("pushback") else 16.0) * Fighter.SIZE
			_stop(b, t + (280 if s.has("pushback") else 160), at_b)
		else:
			_stop(b, t, at_b, true)
			at_b.x += side * 12 * Fighter.SIZE
			_stop(b, t + 110, at_b)
		_stop(a, t + 240, at_a)
		if k + 1 < strikes.size():
			var pause: float = strikes[k + 1].t - strikes[k + 1].windup * 0.45 - t
			if pause > 750: # step out of reach, then come back in
				var out := minf(46, pause * 0.035)
				_stop(a, t + pause * 0.62, at_a - Vector2(side * out, -10))
				_stop(b, t + pause * 0.62, at_b + Vector2(side * out, 8))
		elif ending and ending.loser >= 0 and not shot: # draw the weapon clear of the beaten fighter
			_stop(a, t + 470, at_a - Vector2(side * 110 * Fighter.SIZE, 0))
	for w in walks:
		if w.before == strikes.size():
			_walk(w, extra)
	if ending:
		ending.t += extra
		if ending.loser >= 0:
			falls[ending.loser] = ending


func _goes_to_pick_up(n: int) -> bool:
	for k in range(n + 1, result.events.size()):
		if result.events[k].actor == result.events[n].actor:
			return result.events[k].effect == "pickup"
	return false


## Archers hold their ground, so a bout with one is laid out around them.
func _middle(places: Array, gap: float) -> float:
	var x: float = (places[0].x + places[1].x) / 2 * UNIT
	if (fighters[0].type == "archer") != (fighters[1].type == "archer") and places[1].x > places[0].x:
		x = places[0].x * UNIT + gap / 2 if fighters[0].type == "archer" else places[1].x * UNIT - gap / 2
	return clampf(x, 270 + gap / 2, 1266 - gap / 2)


## The earliest time a fighter can be somewhere at a believable run.
func _arrival(i: int, where: Vector2) -> float:
	var k: int = tracks[i].size() - 1
	while k > 0 and not tracks[i][k][2]:
		k -= 1
	return tracks[i][k][0] + (tracks[i][k][1] as Vector2).distance_to(where) * 2.7


## Where a shot leaves the hand and where it ends up if it does not hit.
func _plan_shot(s: Dictionary, at_a: Vector2, at_b: Vector2, k: int) -> void:
	var actor := fighters[s.actor]
	var p := Poses.sample(actor.way, s.move, 0)
	var pts := actor.arm_points(p)
	var point: Vector2 = pts.tip
	if actor.type == "archer":
		point = pts.hand + Vector2(8, -5)
	s.muzzle = at_a + point * Vector2(s.side, 1) * Fighter.ART
	var caught: bool = s.effect == "block"
	s.settle = Shots.FALL if caught else 150.0
	var x: float = at_b.x - s.side * minf(150, absf(at_b.x - at_a.x) * 0.45) if caught else at_b.x + s.side * (105 if actor.type == "archer" else 195)
	s.lie = Vector2(clampf(x, 305, 1231), at_b.y + (k * 37 % 44) - (12 if caught else 26))
	var slope := 0.07 if caught else 0.42 # knocked flat, or stuck in the sand
	s.rest = slope if s.side > 0 else PI - slope


## Kneel beside a spent shot. The opponent gives ground so nobody walks through them.
func _plan_pickup(s: Dictionary, lying: Dictionary) -> float:
	var i: int = s.actor
	var item: Dictionary = lying[int(s.pickup)]
	var side := 1.0 if i == 0 else -1.0
	var p := Poses.sample(fighters[i].way, "pickup", 0)
	var hand: Vector2 = fighters[i].arm_points(p).near + p.off
	var middle: Vector2 = item.lie - Vector2.from_angle(item.rest) * (18 if fighters[item.actor].type == "archer" else 45) * Fighter.ART
	var spot := Vector2(clampf(middle.x - side * hand.x * Fighter.ART, 195, 1341), item.lie.y + 4)
	var other: Vector2 = tracks[1 - i][-1][1]
	var clear := spot + Vector2(side * 175, 0)
	var moves := (other.x - clear.x) * side < 0
	if moves:
		other = Vector2(clear.x, other.y)
	var late := maxf(0, _arrival(i, spot) - (s.t - 260))
	if moves:
		late = maxf(late, _arrival(1 - i, other) - (s.t - 200))
	s.t += late
	s.cue += late
	if moves:
		_stop(1 - i, s.t - 200, other, true)
	_stop(i, s.t - 260, spot, true)
	_stop(i, s.t + 200, spot, true)
	item.taken = s.t
	return late


func _walk(w: Dictionary, extra: float) -> void:
	var from: Vector2 = tracks[w.actor][-1][1]
	var side := 1.0 if w.actor == 0 else -1.0
	var x: float = from.x + w.by
	var limit: float = tracks[1 - w.actor][-1][1].x - side * 150
	x = minf(x, maxf(limit, from.x)) if side > 0 else maxf(x, minf(limit, from.x))
	_stop(w.actor, w.t + extra, from)
	_stop(w.actor, w.t + extra + w.travel, Vector2(x, from.y))


## Contact stops are exact. The optional ones around them give way when an
## exchange is too quick to fit them, so nobody is ever yanked across the ring.
func _stop(i: int, ms: float, where: Vector2, contact := false) -> void:
	where.x = clampf(where.x, 190, 1346)
	var track: Array = tracks[i]
	if contact:
		while track.size() > 1 and not track[-1][2] and ms - track[-1][0] < maxf(90, track[-1][1].distance_to(where) * 1.8 / Fighter.SIZE):
			track.pop_back()
	elif ms - track[-1][0] < maxf(60, track[-1][1].distance_to(where) * 1.8 / Fighter.SIZE):
		return
	track.append([ms, where, contact])


## The earliest moment a fighter can be there, running flat out from the last blow.
func _sprint(i: int, where: Vector2) -> float:
	for k in range(tracks[i].size() - 1, -1, -1):
		var stop: Array = tracks[i][k]
		if stop[2]:
			return stop[0] + stop[1].distance_to(where) * 2.2
	return -INF


func _place(i: int, ms: float) -> Vector2:
	if teams:
		return many.place(i, ms)
	var track: Array = tracks[i]
	for k in range(1, track.size()):
		if ms < track[k][0]:
			var from: Array = track[k - 1]
			var x: float = (ms - from[0]) / (track[k][0] - from[0])
			return (from[1] as Vector2).lerp(track[k][1], smoothstep(0, 1, x))
	return track[-1][1]


# --- Playback ----------------------------------------------------------------

func _process(delta: float) -> void:
	for sky: Rain in [rain, village.rain]:
		if sky.struck:
			sky.struck = false
			rain_sound.strike()
	rain_sound.advance(delta, Season.painted(), village.visible and village.inside != "")
	if not picker.visible and not lodge.visible and not village.visible and not matchup.visible and not quick.visible:
		if unseen:
			_face_off()
		else:
			step(minf(delta, 0.05))


func step(delta: float) -> void:
	var real := delta
	if freeze > 0:
		freeze -= real
		delta = 0
	delta *= speed
	if ending and ending.loser >= 0 and time > ending.t and time < ending.t + 330:
		delta *= 0.4 # let the final blow land
	time += delta * 1000.0
	while next_strike < strikes.size() and strikes[next_strike].t <= time:
		_impact(strikes[next_strike])
		next_strike += 1
	for s in strikes:
		if s.flight > 0 and s.cue <= time and s.cue > time - delta * 1000.0:
			sound.play("dodge")
	for i in fighters.size():
		if teams:
			fighters[i].facing = many.look(i, time)
		_arm(i)
		_animate(i, delta)
	spent.queue_redraw()
	flying.queue_redraw()
	effects.advance(delta)
	_weather(real)
	arena.advance(real, camera.position.x if teams else (fighters[0].position.x + fighters[1].position.x) / 2)
	crowd.advance(real)
	_camera(real)
	_hud(real)
	if ending and not ended and time > ending.t + (1700 if ending.loser >= 0 else 300):
		ended = true
		if teams:
			var left := many.count(ending.winner)
			_fit(banner, "%s wins" % many.camp(ending.winner), 38)
			_fit(message, "%s still standing." % (["Nobody is", "One is"][left] if left < 2 else "%d are" % left), 22)
			_show_buttons()
			return
		var winner: String = _name(ending.winner)
		_fit(banner, "%s wins" % winner, 38)
		plaque.show()
		_fit(message, result.events[-1].text, 22)
		if Season.on:
			_campaign_end()
		else:
			_show_buttons()
		if not Season.on and earning and not watching: # a replay teaches nothing new
			earning = false
			var before := Care.gold
			var fresh := Care.after_fight(picked, ending.winner, ending.how, randf)
			if Care.on:
				var told := fresh.map(func(id): return "%s is %s hurt." % [NAMES[id], "seriously" if Care.unfit(id) else "lightly"])
				told.append("You earn %d gold." % (Care.gold - before))
				_fit(message, " ".join(told), 22)
			for i in 2:
				var grown := Tribe.gain(picked[i], 25 if i == ending.winner else 18)
				if grown:
					_fit(message, message.text + " %s reaches level %d." % [_name(i), grown], 22)


## Shots left, and what the front hand is holding right now.
func _arm(i: int) -> void:
	var f := fighters[i]
	if not f.type in RANGED:
		return
	var left: int = BoutSim.RANGED[f.type].ammo
	var thrown := INF
	f.pair = false
	f.lifting = false
	for s in strikes:
		if s.actor != i:
			continue
		if s.has("projectile") and time >= s.cue - (350 if f.type == "archer" else 0):
			left = s.projectile.ammo
			thrown = time - s.cue - (420 if s.move == "skill" else 330)
		elif s.effect == "pickup" and time >= s.t:
			left = s.ammo
			thrown = INF
		if s.effect == "pickup" and s.ammo > 1 and f.type == "javelin" and time >= s.t - 430 and time < s.t + 230:
			f.pair = true
			f.lifting = time >= s.t
	ammo[i] = left
	f.carried = left
	if f.type == "javelin":
		f.held = "" if thrown < 0 else ("weapon" if left > 0 else "sidearm")
		if f.held == "weapon":
			f.carried = left - (2 if f.lifting else 1)


func _winners() -> Array:
	return [ending.winner] if teams.is_empty() else range(fighters.size()).filter(func(i): return many.sim.side(i) == ending.winner)


## The newest thing that has started happening to this fighter wins.
func _action(i: int) -> Array:
	if falls.has(i):
		if time >= falls[i].t:
			return ["yield" if falls[i].how == "spared" else "fall", time - falls[i].t, "end"]
	elif ending and i in _winners() and time >= ending.t + (900 if ending.loser >= 0 else 100):
		return ["victory", 0.0, "end"]
	var greeting := time - 520.0 - (i * 160 if teams.is_empty() else i * 97 % 400)
	if greeting > -500 and greeting < 620: # a nod before the bout
		return ["salute", greeting, "salute"]
	var best: Array = ["", 0.0, ""]
	var newest := -INF
	var around := 1 if teams.is_empty() else fighters.size() # how many blows may be under way
	for k in range(maxi(0, next_strike - 4 * around), mini(strikes.size(), next_strike + 3 * around)):
		var s: Dictionary = strikes[k]
		if s.actor != i and s.target != i:
			continue
		var move: String = s.move if s.actor == i else s.reaction
		if move == "":
			continue
		var type := fighters[i].way
		var cue: float = s.cue if s.actor == i else s.t
		var from: float = cue + Poses.start_of(type, move)
		if s.actor == i and time >= from and time <= cue + 50:
			return [move, time - cue, "%d%s" % [k, move]] # an attack is always seen to land
		if time >= from and time <= cue + Poses.end_of(type, move) and from >= newest:
			newest = from
			best = [move, time - cue, "%d%s" % [k, move]]
	return best


func _animate(i: int, delta: float) -> void:
	var f := fighters[i]
	var action := _action(i)
	var target: Dictionary
	if action[0] == "victory":
		target = Poses.victory(f.way)
	elif action[0]:
		target = Poses.sample(f.way, action[0], action[1])
	else:
		target = Poses.guard(f.way)
	if action[0] in ["", "victory"]:
		# Breathing and a loose guard, never a frozen frame.
		var t := f.clock + i * 1.7
		target.hip.y += sin(t * 3.1) * 0.8
		target.lean += sin(t * 3.1 + 0.6) * 1.1
		target.hand += Vector2(sin(t * 2.3) * 1.1, sin(t * 3.1 + 0.9) * 1.2)
		target.aim += sin(t * 2.0) * 2.6
		var stride := clampf(f.velocity.x * f.facing / (260.0 * Fighter.SIZE), -1, 1)
		target.lean += stride * 5.0
		target.hip.y += absf(stride) * (1.2 + sin(walked[i] * 0.09 / Fighter.SIZE) * 1.3)
		target.off.x -= stride * 5.0
		if action[0] == "victory": # pump the weapon at the crowd, then settle
			var cheer := maxf(0, time - ending.t - 1100) / 1000.0
			var pump := absf(sin(cheer * 6.5)) * exp(-cheer * 0.9)
			target.hand.y += pump * 9.0
			target.hip.y += pump * 3.5
	_answer(i, action, target)
	if action[2] != shown_action[i]:
		blend_from[i] = f.pose.duplicate()
		# Take the short way round, and count a finished turn as none.
		blend_from[i].aim = target.aim + wrapf(blend_from[i].aim - target.aim, -180, 180)
		for turn in ["spin", "flip"]:
			blend_from[i][turn] = 0.0 if blend_from[i][turn] > 0.5 else blend_from[i][turn]
		blend_age[i] = 0.0
		shown_action[i] = action[2]
	var blend_time := 0.045 if action[0] in Poses.HURT + ["fall", "yield"] else (0.3 if action[0] == "victory" else 0.11)
	blend_age[i] = minf(1, blend_age[i] + delta / blend_time)
	f.pose = Poses.blend(blend_from[i], target, smoothstep(0, 1, blend_age[i])) if blend_age[i] < 1 else target
	f.face = _face(i, action)
	var before := f.position
	var airborne: bool = f.pose.air > 0.5
	_trail(i, action)
	if airborne != _aloft[i]:
		_aloft[i] = airborne
		_kick(f.position, 7, 0.3, 110)
	f.animate(delta, _place(i, time))
	var was: float = walked[i]
	walked[i] += f.position.distance_to(before)
	if not airborne and int(walked[i] / 38) != int(was / 38): # left foot, right foot
		puddles.step_on(f.position + Vector2(0, -7 if int(walked[i] / 38) % 2 else 3))


## The target pushes back: a caught weapon springs off, a missed one carries on.
func _answer(i: int, action: Array, target: Dictionary) -> void:
	if not action[2].left(1).is_valid_int():
		return
	var s: Dictionary = strikes[int(action[2])]
	var ms: float = action[1]
	if s.actor != i or ms < 0 or ms > 380 or s.flight > 0:
		return
	var amount := sin(PI * smoothstep(0, 380, ms))
	if s.effect == "block":
		target.lean -= amount * 9.0
		target.hip.x -= amount * 4.0
		target.head += amount * 4.0
		if target.lead > 0.5:
			target.off -= Vector2(9, 1) * amount
		else:
			target.hand -= Vector2(8, 6) * amount
			if absf(target.aim) < 100:
				target.aim -= amount * 20.0
	elif s.effect == "dodge":
		target.lean += amount * 6.0
		target.hip += Vector2(4, 1.5) * amount
		target.head += amount * 5.0


## Mouths stay shut unless something opens them: a shout into the heavy skill,
## clenched teeth on contact, one cheer after winning, slow breaths when beaten.
func _face(i: int, action: Array) -> String:
	var ms: float = action[1]
	var beat := fighters[i].clock + i * 1.37
	var rest := "blink" if fmod(beat, 3.4) < 0.12 else "calm"
	match action[0]:
		"victory":
			var since: float = time - ending.t - (900 if ending.loser >= 0 else 100) - (0 if teams.is_empty() else i * 83 % 500)
			return "cheer" if since > 150 and since < 1000 else rest
		"hurt", "gut", "buckle", "stagger": return "hurt" if ms < 240 else rest
		"fall": return "hurt" if ms < 640 else "ko"
		"yield": return "hurt" if ms < 500 else ("ko" if fmod(beat, 2.6) < 1.1 else "blink")
		"rally": return "shout" if ms > -60 and ms < 620 else rest
		"block", "lowBlock", "parry", "hold": return "grit" if ms > -40 and ms < 180 else rest
		"skill": return "shout" if ms > -90 and ms < 200 else rest
		"", "salute", "dodge", "slip", "duck", "hop", "backflip": return rest
	return "grit" if ms > -60 and ms < 110 else rest


func _trail(i: int, action: Array) -> void:
	var f := fighters[i]
	f.trail_alpha = 0.0
	if not action[0] or action[2] in ["end", "salute"] or action[0] in ["rally", "pickup"] or strikes[int(action[2])].actor != i or strikes[int(action[2])].flight > 0:
		return
	var ms: float = action[1]
	if ms < -110 or ms > 170:
		return
	var landing := Poses.sample(f.way, action[0], 0)
	if f.type == "shield" and landing.lead > 0.5:
		return # a shield leaves no edge behind it
	f.trail_alpha = 1.0 - smoothstep(20, 150, ms)
	f.trail = []
	for k in 13:
		var at := maxf(-110, ms - 85 + k * 85 / 12.0)
		var swung := Poses.sample(f.way, action[0], at)
		for flag in ["lead", "short", "kick", "butt"]:
			swung[flag] = landing[flag]
		var pts := f.arm_points(swung)
		var root := _place(i, time - ms + at)
		var inner: Vector2 = pts.tip - pts.dir * {"blade": 22, "shield": 17, "skirmisher": 14, "spear": 9, "heavy": 16, "brawler": 9, "staff": 12, "archer": 12, "javelin": 12}[f.type] * (-1.0 if landing.butt > 0.5 else 1.0)
		var flip := Vector2(f.facing, 1) * Fighter.ART
		f.trail.append([root + pts.tip * flip, root + inner * flip])


## Words and numbers over somebody's head, smaller where many fight.
func _call(at: Vector2, words: String, color: Color, size: int) -> void:
	if words:
		effects.number(at, words, color, size if teams.is_empty() else int(size * 0.72))


func _impact(s: Dictionary) -> void:
	var b: int = s.target
	var side := fighters[s.actor].facing
	var calm := 1.0 if teams.is_empty() else 0.35 # one blow among many stops nobody else
	var heading := 0.0 if side > 0 else PI
	if teams.is_empty():
		_fit(message, s.text, 22)
	elif s.effect == "hit" and s.hp[b] <= 0:
		_fit(message, "%s brings down %s." % [NAMES[fighters[s.actor].id], NAMES[fighters[b].id]], 22)
	elif s.skill if s.has("skill") else false:
		_fit(message, "%s uses %s." % [NAMES[fighters[s.actor].id], BoutSim.SKILL_NAMES[s.skill]], 22)
	if s.effect == "pickup":
		return
	if s.effect == "rally":
		_call(fighters[s.actor].position + Vector2(0, -335) * Fighter.SIZE, BoutSim.SKILL_NAMES[s.skill], Color("ffcf5e"), 34)
		effects.burst(fighters[s.actor].position + Vector2(0, -150) * Fighter.SIZE, 14, Color("ffcf5e"), 300, -PI / 2, 3.0)
		arena.cheer(fighters[s.actor].position, 0.8, 1.2)
		crowd.react("cheer")
		return
	if s.effect == "hit" and s.has("shove"):
		freeze = 0.05 * calm
		shake = 5.0 * calm
		effects.burst(s.contact, 9, Color("ffe2ad"), 420, heading, 0.9)
		_call(fighters[b].position + Vector2(0, -292) * Fighter.SIZE, "Shoved", Color("ffd98a"), 28)
		sound.play("block")
	elif s.effect == "hit":
		hp[b] = s.hp[b]
		var final: bool = s.hp[b] <= 0
		var strong: bool = final or s.blow >= 7 or s.skill != ""
		fighters[b].flash = 1.0
		freeze = (0.13 if final else (0.085 if strong else 0.055)) * calm
		shake = (9.0 if strong else 4.0) * calm
		if final and teams:
			_count()
		effects.burst(s.contact, 16 if strong else 9, Color("ffe2ad"), 620, heading, 0.9)
		effects.burst(s.contact, 5, Color("a8332a"), 330 * Fighter.SIZE, heading, 0.7)
		var called: Array = s.get("boosts", [])
		for k in called.size():
			_call(fighters[s.actor].position + Vector2(0, -335 - 44 * k) * Fighter.SIZE, called[k], Color("ffcf5e"), 30)
		if s.has("saved"):
			_call(fighters[b].position + Vector2(0, -345) * Fighter.SIZE, s.saved, Color("d8e8b0"), 34)
		_call(fighters[b].position + Vector2(0, -292) * Fighter.SIZE, str(s.blow), Color("fff3d6") if not strong else Color("ffc247"), clampi(30 + int(s.blow) * 2, 34, 60))
		sound.play("finish" if final else ("heavy" if strong else "hit"))
		arena.cheer(s.contact, 1.0 if final else (0.75 if strong else 0.34), 9.0 if final else (1.1 if strong else 0.6))
		crowd.react("roar" if final else ("cheer" if strong else "clap"))
	elif s.effect == "block":
		freeze = 0.04 * calm
		shake = 2.5 * calm
		effects.burst(s.contact, 13, Color("fff3c4"), 520, heading + PI, 1.3)
		_call(fighters[b].position + Vector2(0, -292) * Fighter.SIZE, BoutSim.SKILL_NAMES[s.defense] if s.has("defense") else "Block" if teams.is_empty() else "", Color("ffcf5e") if s.has("defense") else Color("cfe3ea"), 34 if s.has("defense") else 28)
		sound.play("block")
	else:
		_call(fighters[b].position + Vector2(0, -292) * Fighter.SIZE, "Dodge" if teams.is_empty() else "", Color("d8e8b0"), 28)
		sound.play("dodge")
		crowd.react("ooh")
	if s.skill and s.skill != "staff": # Turning Guard was named when it caught the blow
		_call(fighters[s.actor].position + Vector2(0, -335) * Fighter.SIZE, BoutSim.SKILL_NAMES[s.skill], Color("ffcf5e"), 34)
	for i in [s.actor, b]:
		_kick(fighters[i].position + Vector2(-20 * fighters[i].facing, 0) * Fighter.SIZE, 3, 0.2, 60)


## Feet raise dust, or in the rain splash mud and water.
func _kick(at: Vector2, count: int, strength: float, speed_: float) -> void:
	if Season.painted() < 0:
		effects.burst(at, count, Color(0.93, 0.72, 0.52, strength), speed_ * Fighter.SIZE, -PI / 2, 1.5, -10)
		return
	effects.burst(at, count * 2, Color(0.8, 0.9, 0.97, 0.95), (speed_ + 260) * Fighter.SIZE, -PI / 2, 1.15, 800, 3.6)
	effects.burst(at, count * 3, Color(0.33, 0.19, 0.13, 1.0), (speed_ + 220) * Fighter.SIZE, -PI / 2, 1.3, 800, 4.2)


func _weather(delta: float) -> void:
	for one in [puddles, rain]:
		one.sky = Season.painted()
		one.advance(delta)
	var light := Rain.tint(rain.sky)
	if Season.autumn() >= 0: # golden days, and torches on the last evening
		light = Village.DUSK if harvest_night else Village.GOLDEN.lerp(Color.WHITE, 0.6)
	arena.modulate = light
	actors.modulate = light.lerp(Color.WHITE, 0.55) # the fighters stay easy to see
	crowd.drums = -80.0 if Season.autumn() < 0 else -9.0 if harvest_night else -17.0
	if harvest_night and ended and time < ending.t + 9000:
		_petals -= delta
		while _petals <= 0:
			_petals += 0.022
			effects.petal(Vector2(randf_range(260, 1280), randf_range(60, 260)))


func _camera(delta: float) -> void:
	var a := fighters[0].position
	var b := fighters[1].position
	if teams: # everyone who still stands
		var standing := range(fighters.size()).filter(many.up).map(func(i): return fighters[i].position)
		a = standing[0]
		b = standing[0]
		for p in standing:
			a = a.min(p)
			b = b.max(p)
	var spread := absf(a.x - b.x)
	var zoom := clampf(760.0 / maxf(spread + 480, 1), 0.86, 1.0)
	if ended:
		zoom = 0.92
	var w := 1.0 - exp(-delta * 2.6)
	camera.zoom = camera.zoom.lerp(Vector2.ONE * zoom, w)
	camera.position = camera.position.lerp((a + b) / 2 + Vector2(0, -150 if teams.is_empty() else -80), w)
	shake = maxf(0, shake - delta * 40)
	var half := Vector2(640, 360) / camera.zoom # never past the edge of the arena
	var most := Vector2(1536, 1024) - half
	var middle := camera.position.clamp(half, most)
	camera.offset = (middle + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake).clamp(half, most) - middle


# --- Interface ---------------------------------------------------------------

func _box(color: Color, border := Color(0, 0, 0, 0), radius := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(2 if border.a > 0 else 0)
	s.set_content_margin_all(10)
	return s


func _label(parent: Node, rect: Rect2, size: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Lodge.PLAIN)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", IVORY)
	l.add_theme_color_override("font_outline_color", Color("24130d"))
	l.add_theme_constant_override("outline_size", 7)
	parent.add_child(l)
	return l


## Writes the words as large as they fit on one line.
func _fit(l: Label, words: String, size: int) -> void:
	if l.text == words:
		return
	var font := l.get_theme_font("font")
	while size > 13 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > l.size.x - 4:
		size -= 1
	l.text = "" # a label never shrinks back once old words in a new size have stretched it
	l.add_theme_font_size_override("font_size", size)
	l.text = words
	if l == message: # its strip is as long as the words
		strip.visible = words != ""
		strip.size = Vector2(minf(1240, font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 48), 36)
		strip.position = Vector2(640 - strip.size.x / 2, 600)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	hud = layer
	add_child(layer)
	layer.add_child(duel)
	layer.add_child(many.hud)
	for i in 2:
		var align := HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		var other := HORIZONTAL_ALIGNMENT_RIGHT if i == 0 else HORIZONTAL_ALIGNMENT_LEFT
		var plate := Panel.new() # name, health and skill on carved wood, beside the face
		plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		plate.position = Vector2(116 if i == 0 else 834, 12)
		plate.size = Vector2(330, 104)
		plate.add_theme_stylebox_override("panel", Lodge.skin("frame", 13))
		duel.add_child(plate)
		var frame := Panel.new()
		frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		frame.position = Vector2(16 if i == 0 else 1160, 12)
		frame.size = Vector2(104, 104)
		frame.add_theme_stylebox_override("panel", Lodge.skin("frame", 13))
		duel.add_child(frame)
		var cloth := TextureRect.new() # the face stands on its faction's cloth, inside the wood
		cloth.texture_filter = Lodge.SOFT
		cloth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cloth.position = Vector2(16, 16)
		cloth.size = Vector2(72, 72)
		frame.add_child(cloth)
		cloths.append(cloth)
		var who := TextureRect.new()
		who.texture_filter = Lodge.SOFT
		who.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		who.position = Vector2(16, 16)
		who.size = Vector2(72, 72)
		who.flip_h = i == 1
		frame.add_child(who)
		faces.append(who)
		titles.append(_label(plate, Rect2(20 if i == 0 else 140, 15, 170, 26), 21, align))
		titles[i].add_theme_font_override("font", Lodge.BOLD)
		titles[i].add_theme_color_override("font_color", Lodge.GOLD)
		trades.append(_label(plate, Rect2(194 if i == 0 else 20, 15, 116, 26), 15, other))
		var back := Panel.new()
		back.position = Vector2(20, 43)
		back.size = Vector2(BAR, 22)
		back.add_theme_stylebox_override("panel", _box(Color("150a06"), Color("8a5a35"), 4))
		plate.add_child(back)
		var ghost := ColorRect.new()
		ghost.color = Color("f0c987")
		back.add_child(ghost)
		var fill := ColorRect.new()
		back.add_child(fill)
		var number := _label(back, Rect2(8, 0, BAR - 16, 22), 16, align)
		number.add_theme_font_override("font", Lodge.BOLD)
		bars.append([fill, ghost, number])
		crafts.append(_label(plate, Rect2(20 if i == 0 else 130, 66, 180, 24), 15, align))
		quivers.append(_label(plate, Rect2(204 if i == 0 else 20, 66, 106, 24), 15, other))
	strip = Panel.new() # what just happened, readable on sand, mud and crowd alike
	strip.add_theme_stylebox_override("panel", _box(Color("1d100bc8"), Color(0, 0, 0, 0), 8))
	layer.add_child(strip)
	message = _label(layer, Rect2(20, 600, 1240, 36), 21, HORIZONTAL_ALIGNMENT_CENTER)
	plaque = Panel.new() # between the health bars, clear of the crowd and the buttons
	plaque.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	plaque.position = Vector2(476, 10)
	plaque.size = Vector2(328, 84)
	plaque.add_theme_stylebox_override("panel", Lodge.skin("frame", 13))
	layer.add_child(plaque)
	banner = _label(plaque, Rect2(22, 16, 284, 52), 38, HORIZONTAL_ALIGNMENT_CENTER)
	banner.add_theme_font_override("font", Lodge.BOLD)
	banner.add_theme_color_override("font_color", Lodge.GOLD)
	var row := HBoxContainer.new()
	row.position = Vector2(20, 648)
	row.size = Vector2(1240, 52)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	layer.add_child(row)
	_button(row, "help", "Help them up: +1 honor", _reply.bind("help"))
	_button(row, "boast", "Boast to the crowd: +10 gold", _reply.bind("boast"))
	_button(row, "home", "Back to the village", _reply.bind(""))
	_button(row, "fight", "New fight", func():
		new_fight(int(randi() % 100000))
		if watching: # both were seen already
			unseen = false)
	_button(row, "pair", "Change fighters", quick.open)
	_button(row, "tribe", "Mandirigmas", _open_lodge)
	_button(row, "random", "Random pair", random_pair)
	_button(row, "replay", "Replay", func(): new_fight(seed_value, true))
	_button(row, "slow", "Slow motion: off", toggle_slow)
	_button(row, "village", "Village", func():
		if watching:
			leave_quick()
		else:
			_open_village())
	_button(row, "sound", "Sound: on", toggle_sound)
	lodge.names = NAMES
	lodge.titles = TITLES
	lodge.factions = FACTIONS
	var above := CanvasLayer.new() # the hall opens over the arena and over the village
	above.layer = 10
	add_child(above)
	matchup.lodge = lodge
	above.add_child(matchup)
	quick.main = self
	above.add_child(quick)
	_build_picker(above)
	above.add_child(lodge)
	lodge.hide()
	village.main = self
	village.lodge = lodge
	add_child(village)
	village.to_hall.connect(func(id: String, page: String): lodge.open(id, page))
	village.to_arena.connect(_leave_village)
	village.to_faction.connect(_lead_faction)
	village.to_play.connect(_play)
	village.to_bout.connect(_campaign_fight)
	_show_buttons()
	lodge.wanted.connect(func(id: String, side: int):
		picked[side] = id
		lodge.hide()
		_leave_village("")
		new_fight(int(randi() % 100000)))


func _button(row: Node, id: String, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(140, 52)
	b.add_theme_font_size_override("font_size", 19)
	var main_one := id in ["help", "home", "fight"] # the one most wanted now is gold
	b.add_theme_font_override("font", Lodge.BOLD)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Lodge.INK if main_one else IVORY)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, Lodge.skin("button_on" if main_one else "button", 4))
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), Color("fff0c8")))
	b.mouse_entered.connect(func(): b.modulate = Color(1.12, 1.1, 1.05))
	b.mouse_exited.connect(func(): b.modulate = Color.WHITE)
	b.pressed.connect(action)
	row.add_child(b)
	buttons[id] = b
	return b


## Other levels, other gold: the campaign as it was left, or Quick Fight.
func _play(campaign: bool) -> void:
	Season.play(campaign)
	if campaign and Season.s.fight:
		_campaign_fight()
		return
	picked = [Season.s.team[0], Season.s.rivals[Season.others()[0]][0]] if campaign else ["olive-rattan-blade-a", "indigo-clay-spear-b"]
	if not campaign and Care.lead:
		_send_left(Care.lead)
	new_fight(int(randi() % 100000))
	_open_village()
	if campaign:
		village.season.now()


func _campaign_fight() -> void:
	var f: Dictionary = Season.s.fight
	picked = [f.id, f.foe]
	village.hide()
	show()
	hud.show()
	crowd.set_enabled(sound.enabled)
	new_fight(f.seed)
	unseen = agreed != picked
	agreed = []
	puddles.prints.clear()
	_fit(message, ("Datu against Datu. The whole valley is watching." if f.has("final") else "The feast is watching." if f.feast else "A fight to the death against %s, for %d honor." % [FACTIONS[f.from], Season.prize(f)] if f.has("death") else "Your honor is staked: %d more, or %d lost." % [Season.prize(f) * 2, Season.prize(f)] if f.has("stake") else "%s fight against %s, for %d honor." % [Season.GRADES[f.grade], FACTIONS[f.from], Season.prize(f)]) + _underfoot(), 22)


## What the mud means for these two.
func _underfoot() -> String:
	if not Season.mud():
		return ""
	var firm := []
	var slips := []
	for i in 2:
		var foot := Season.footing(picked[i])
		if foot:
			(firm if foot > 0 else slips).append(_name(i))
	var words := ""
	if firm:
		words += " %s %s firm in the mud." % [" and ".join(firm), "stands" if firm.size() == 1 else "stand"]
	if slips:
		words += " %s %s in the mud." % [" and ".join(slips), "slips" if slips.size() == 1 else "slip"]
	return words if words else " The mud troubles neither of them."


var outcome := "" ## what a campaign fight brought, shown again after a replay


func _campaign_end() -> void:
	if earning:
		earning = false
		var won: bool = ending.winner == 0
		var foe := _name(1)
		outcome = " ".join(Season.fought(won, ending.how, randf))
		var grown := Season.xp(picked[0], won)
		if grown and picked[0] in [Season.datu()] + Season.s.team:
			outcome += " %s reaches level %d." % [_name(0), grown]
		if Season.s.after.has("final"):
			outcome += "" if Season.s.after.won else " The year goes to %s." % foe if not won else " You stood beside the winner."
		elif won and Season.s.after.has("dead"):
			outcome += " %s did not get up again." % foe
		elif won:
			outcome += " Now share the meal." if Season.rains() and Season.s.after.feast else " What now for %s?" % foe
	_fit(message, outcome, 22)
	_show_buttons()


## The answer to the crowd ends the day.
func _reply(what: String) -> void:
	if Season.s.after.is_empty():
		return
	if not (what == "" and (Season.s.after.won or Season.s.after.has("dead"))): # who eats first is asked at home, and a farewell takes its time
		Season.answer(what)
	_open_village()
	village.season.now()


## Quick Fight has every button. In the campaign the fight is what was agreed.
func _show_buttons() -> void:
	for id in ["fight", "random", "village", "tribe"]:
		buttons[id].visible = not Season.on
	for id in ["random", "tribe"]: # while they fight only what is of use then
		buttons[id].visible = not Season.on and ended and not watching
	buttons.pair.visible = watching and ended
	if watching:
		buttons.fight.visible = ended
	buttons.fight.text = "Fight again" if watching else "New fight"
	buttons.village.text = "Main menu" if watching else "Village"
	buttons.replay.visible = ended
	var after: Dictionary = Season.s.get("after", {}) if Season.on and ended else {}
	var meal: bool = after.get("feast", false) and Season.rains()
	buttons.help.visible = after.get("won", false) and not meal
	buttons.boast.visible = buttons.help.visible
	buttons.help.text = "Honor the fallen: +1 honor" if after.has("dead") else "Help them up: +1 honor"
	buttons.home.visible = not after.is_empty() and (not after.won or meal)
	buttons.home.text = "Carry them home" if after.has("dead") and not after.won else "Choose who eats first" if meal and after.won else "To the last table" if after.get("final", false) else "Back to the village"


func random_pair() -> void:
	var all: Array = Fighter.data.order.filter(func(id): return not Care.unfit(id))
	all.shuffle()
	picked = [all[0], all[1]]
	if Care.on: # your own faction stays yours
		var ours := func(id): return Lodge.faction_of(id) == Lodge.faction_of(Care.lead)
		picked = [all.filter(ours)[0], all.filter(func(id): return not ours.call(id))[0]]
	new_fight(int(randi() % 100000))


## One page for each faction, its Datu last, and one for the random people you kept.
func _build_picker(layer: CanvasLayer) -> void:
	picker = Panel.new()
	picker.size = Vector2(1280, 720)
	picker.add_theme_stylebox_override("panel", _box(Color("1d100bf5"), Color(0, 0, 0, 0), 0))
	layer.add_child(picker)
	var heading := _label(picker, Rect2(140, 14, 1000, 44), 30, HORIZONTAL_ALIGNMENT_CENTER)
	heading.name = "Heading"
	for k in 4 if People.random else 3:
		var page := Control.new()
		picker.add_child(page)
		pages.append(page)
		var tab := _button(picker, "tab%d" % k, FACTIONS[k] if k < 3 else "Favorites", _show_page.bind(k))
		tab.position = Vector2((242 if People.random else 343) + k * 202, 64)
		tab.custom_minimum_size = Vector2(190, 48)
	var order: Array = Fighter.data.order
	for k in order.size():
		_cell(pages[k / 19], k % 19, order[k])
	var row := [["close", "Back to the fight", func(): picker.hide()]] if not People.random else [["stranger", "Random mandirigma", _choose_stranger], ["keep", "Keep", _keep], ["close", "Back to the fight", func(): picker.hide()]]
	for k in row.size():
		var b := _button(picker, row[k][0], row[k][1], row[k][2])
		b.position = Vector2(646 - row.size() * 132 + k * 264, 656)
		b.custom_minimum_size = Vector2(252, 48)
	picker.hide()


func _cell(page: Control, k: int, id: String) -> void:
	var cell := Button.new()
	cell.position = Vector2(14 + (k % 10) * 126, 132 + (k / 10) * 256)
	cell.size = Vector2(120, 246)
	var faction := Lodge.faction_of(id)
	cell.add_theme_stylebox_override("normal", _box([Color("5d6b33"), Color("4a4768"), Color("7d3f2a")][faction]))
	cell.add_theme_stylebox_override("hover", _box([Color("76883f"), Color("5f5b85"), Color("a05136")][faction], Color("f3cf86")))
	cell.add_theme_stylebox_override("pressed", _box(Color("24130d"), Color("f3cf86")))
	cell.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), Color("fff0c8")))
	cell.pressed.connect(_choose.bind(id))
	page.add_child(cell)
	var face := Sprite2D.new()
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.position = Vector2(60, 84)
	cell.add_child(face)
	_label(cell, Rect2(0, 166, 120, 26), 16, HORIZONTAL_ALIGNMENT_CENTER).text = NAMES[id]
	var under := _label(cell, Rect2(0, 194, 120, 24), 13, HORIZONTAL_ALIGNMENT_CENTER)
	under.text = "Leader" if id in DATU_FACTION else TITLES[Tribe.kind(id)]
	cells[id] = [cell, under, under.text, face]


## The portrait of someone random, or the picture of someone known.
func _show_face(id: String) -> void:
	var face: Sprite2D = cells[id][3]
	face.region_enabled = not People.is_new(id)
	if face.region_enabled:
		var k: int = Fighter.data.order.find(id)
		face.texture = load("res://art/portraits.png")
		face.region_rect = Rect2(k % 19 % 10 * 112, (k / 19 * 2 + k % 19 / 10) * 112, 112, 112)
		face.scale = Vector2.ONE * 1.04
	else:
		face.texture = Lodge.portrait(id)
		face.scale = Vector2.ONE * 1.25


## Somebody nobody has seen before, from the village on the open page.
func _choose_stranger() -> void:
	var faction := pages.find_custom(func(p): return p.visible)
	_choose(People.someone(faction if faction < 3 else randi() % 3, People.CLASSES.pick_random(), randf, picked + People.favorites))


func _keep() -> void:
	var id: String = picked[choosing]
	People.keep(id, not id in People.favorites)
	_open_picker(choosing)
	_show_page(3)


func _show_page(faction: int) -> void:
	for k in pages.size():
		pages[k].visible = k == faction
		buttons["tab%d" % k].modulate = Color.WHITE if k == faction else Color(1, 1, 1, 0.55)


func _fill_favorites() -> void:
	for c in pages[3].get_children():
		pages[3].remove_child(c)
		c.queue_free()
	for id in cells.keys():
		if People.is_new(id):
			cells.erase(id)
	for k in People.favorites.size():
		_cell(pages[3], k, People.favorites[k])
	if People.favorites.is_empty():
		_label(pages[3], Rect2(140, 320, 1000, 60), 22, HORIZONTAL_ALIGNMENT_CENTER).text = "Nobody yet. Meet a random mandirigma, and keep the ones you like, up to ten."
	var now: String = picked[choosing]
	buttons.keep.disabled = not People.is_new(now)
	buttons.keep.text = "Keep %s" % NAMES[now] if not now in People.favorites else "Let %s go" % NAMES[now]


func _open_picker(i: int) -> void:
	choosing = i
	if People.random:
		_fill_favorites()
	for id in cells: # the seriously hurt cannot be chosen
		cells[id][0].disabled = Care.unfit(id)
		cells[id][0].modulate = Color(0.6, 0.55, 0.55) if Care.unfit(id) else Color.WHITE
		cells[id][1].text = "Healing" if Care.unfit(id) else cells[id][2] + (", hurt" if Care.is_hurt(id) else "")
		if quick.visible and quick.taken(id):
			cells[id][0].disabled = true
			cells[id][0].modulate = Color(0.6, 0.55, 0.55)
			cells[id][1].text = "Already chosen"
	picker.get_node("Heading").text = "Choose the %s fighter" % ["left", "right"][i]
	buttons.close.text = "Back" if quick.visible else "Back to the fight"
	for id in cells:
		_show_face(id)
	_show_page(Lodge.faction_of(quick.now() if quick.visible else picked[i]))
	picker.show()


func _choose(id: String) -> void:
	picker.hide()
	if quick.visible:
		quick.put(id)
		return
	picked[choosing] = id
	new_fight(int(randi() % 100000))


## The fight waits while the village hall is open.
func _open_lodge() -> void:
	lodge.open(picked[0])


func toggle_slow() -> void:
	speed = 0.3 if speed == 1.0 else 1.0
	buttons.slow.text = "Slow motion: %s" % ("on" if speed < 1 else "off")


## The fight waits while you are in the village.
func _open_village() -> void:
	village.news = ""
	if ended and ending.winner >= 0:
		village.news = "Did you see it? %s beat %s in the arena." % [_name(ending.winner), _name(1 - ending.winner)]
		village.guests = {}
		if not picked[ending.winner] in DATU_FACTION and not Care.is_hurt(picked[ending.winner]):
			village.guests.requests = picked[ending.winner]
	crowd.set_enabled(false)
	hide()
	hud.hide()
	village.enter(Season.ours() if Season.on else Lodge.faction_of(picked[0]))


## Puts someone on the left. A clan mate who stood on the right changes places with whoever leaves.
func _send_left(id: String) -> void:
	if Lodge.faction_of(id) == Lodge.faction_of(picked[1]) and Lodge.faction_of(picked[0]) != Lodge.faction_of(id):
		picked[1] = picked[0]
	picked[0] = id


## Another faction to lead: its village, and whoever last fought for it on the left.
func _lead_faction(which: int) -> void:
	leaders[Lodge.faction_of(picked[0])] = picked[0]
	_send_left(leaders.get(which, Fighter.data.order[which * 19]))
	new_fight(int(randi() % 100000))
	_open_village()


## Back to the arena, with someone from the village if one was chosen.
func _leave_village(id: String) -> void:
	if not village.visible:
		return
	village.hide()
	show()
	hud.show()
	crowd.set_enabled(sound.enabled)
	if id:
		picked[0] = id
	if id or ended:
		new_fight(int(randi() % 100000))


func toggle_sound() -> void:
	sound.enabled = not sound.enabled
	rain_sound.enabled = sound.enabled
	crowd.set_enabled(sound.enabled)
	buttons.sound.text = "Sound: %s" % ("on" if sound.enabled else "off")


func _hud(delta: float) -> void:
	for i in fighters.size():
		hp_shown[i] = maxf(hp[i], hp_shown[i] - delta * 14) if hp_shown[i] > hp[i] else hp[i]
	if teams:
		many.advance()
		return
	for i in 2:
		var full: float = units[i].max_hp
		for k in 2:
			var bar: ColorRect = bars[i][k]
			var width: float = (BAR - 6) * (hp[i] if k == 0 else hp_shown[i]) / full
			bar.size = Vector2(width, 16)
			bar.position = Vector2(3 if i == 0 else BAR - 3 - width, 3)
		var low: bool = hp[i] > 0 and hp[i] * 4 <= full # a last quarter that beats like a heart
		bars[i][0].color = Matchup.TINTS[Lodge.faction_of(picked[i])].lerp(Color("ff8a5c"), (0.5 + 0.5 * sin(time / 130.0)) * 0.7 if low else 0.0)
		bars[i][2].text = "%d / %d" % [hp[i], full]
		var ready_ := _skill_left(i)
		_fit(crafts[i], _craft(i) + ("" if ready_ else ", used"), 15)
		crafts[i].modulate = Color.WHITE if ready_ else Color(1, 1, 1, 0.62)
		if fighters[i].type in RANGED and not picked[i] in DATU_FACTION:
			_fit(quivers[i], "%d %s%s" % [ammo[i], "arrow" if fighters[i].type == "archer" else "javelin", "" if ammo[i] == 1 else "s"], 15)
		else:
			_fit(quivers[i], "Hurt" if sheet_hurt[i] else "", 15)


## The skill everyone has once in a fight.
func _craft(i: int) -> String:
	return BoutSim.SKILL_NAMES[BoutSim.LEADERSHIP[DATU_FACTION[picked[i]]] if picked[i] in DATU_FACTION else fighters[i].type]


## Whether it can still come, as far as the fight has been shown.
func _skill_left(i: int) -> bool:
	var uses := 0
	var guards: bool = fighters[i].type in ["shield", "staff"] and not picked[i] in DATU_FACTION # theirs answers an attack
	for k in next_strike:
		var s: Dictionary = strikes[k]
		uses += int(s.actor != i and s.has("defense") if guards else s.actor == i and s.get("skill", "") != "")
	return uses < (2 if sheets[i].skills.any(func(t): return t[3].has("again")) else 1)
