extends Node2D
## Fight director. BoutSim decides what happens; this only decides how it looks.

const LEAD_IN := 2700.0 ## walk-on time before the first strike
const UNIT := 4.0 ## arena pixels per rules unit
const NAMES := {"blade": "Lakan", "spear": "Dakila"}
const TITLES := {"blade": "Blade Fighter", "spear": "Spearfighter"}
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
var next_strike := 0
var hp := [0.0, 0.0]
var hp_shown := [0.0, 0.0]
var shown_action := ["", ""]
var blend_from := [{}, {}]
var blend_age := [1.0, 1.0]
var walked := [0.0, 0.0]
var shake := 0.0
var seed_value := 1
var ended := false
var _aloft := [false, false]

var camera := Camera2D.new()
var actors := Node2D.new()
var effects := Effects.new()
var sound := CombatSound.new()
var bars: Array = []
var message: Label
var banner: Label
var buttons := {}


func _ready() -> void:
	var ring := Sprite2D.new()
	ring.texture = load("res://art/arena.webp")
	ring.centered = false
	add_child(ring)
	actors.y_sort_enabled = true
	add_child(actors)
	for i in 2:
		var f := Fighter.new()
		f.setup(["blade", "spear"][i], 1.0 if i == 0 else -1.0)
		actors.add_child(f)
		fighters.append(f)
	add_child(effects)
	add_child(sound)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 1536
	camera.limit_bottom = 1024
	add_child(camera)
	_build_hud()
	randomize()
	new_fight(int(randi() % 100000))


func new_fight(value: int) -> void:
	seed_value = value
	var sim := BoutSim.new([
		{"name": NAMES.blade, "type": "blade", "personality": 1, "stance": "balanced", "attributes": BoutSim.BASELINES.blade},
		{"name": NAMES.spear, "type": "spear", "personality": 1, "stance": "balanced", "attributes": BoutSim.BASELINES.spear}], value)
	result = sim.simulate()
	units = result.units
	_schedule()
	time = 0
	freeze = 0
	next_strike = 0
	ended = false
	effects.clear()
	banner.hide()
	for i in 2:
		hp[i] = units[i].max_hp
		hp_shown[i] = hp[i]
		shown_action[i] = ""
		blend_age[i] = 1.0
		walked[i] = 0.0
		var f := fighters[i]
		f.position = _place(i, 0)
		f.velocity = Vector2.ZERO
		f.trail = []
		f.pose = Poses.guard(f.type)
		f.plant()
	message.text = "%s faces %s." % [NAMES.blade, NAMES.spear]
	camera.position = Vector2(768, 560)
	camera.zoom = Vector2.ONE * 0.84


# --- Timing and footwork -----------------------------------------------------

func _move_of(e: Dictionary) -> String:
	return "skill" if e.skill else e.weapon


## The defender answers the attack that is really coming. `roll` only varies the look.
func _reaction(s: Dictionary, defender: String, roll: int) -> String:
	var low: bool = s.move in Poses.LOW
	var high: bool = s.move in Poses.HIGH or s.skill == "blade"
	if s.effect == "dodge":
		if low:
			return "hop"
		if defender == "blade" and roll % 5 == 0:
			return "backflip"
		if high:
			return "duck" if roll % 3 else "dodge"
		return "slip" if roll % 2 else "dodge"
	if s.effect == "hit":
		if low:
			return "buckle"
		if s.skill or s.get("damage", 0) >= 7:
			return "stagger"
		return "hurt" if high or roll % 3 == 0 else "gut"
	return "lowBlock" if low else ("parry" if roll % 2 else "block")


## Pick a version of the attack, never the one this fighter used last.
func _variant(base: String, before: String, roll: int) -> String:
	var list: Array = Poses.VARIANTS.get(base, [base])
	var pick: String = list[roll % list.size()]
	return list[(roll + 1) % list.size()] if pick == before and list.size() > 1 else pick


## Turns rules events into a schedule with room for each windup, then plans
## where both fighters stand so the drawn weapon meets the opponent.
func _schedule() -> void:
	strikes.clear()
	ending = {}
	tracks = [[], []]
	var last := -INF
	var used := ["", ""]
	var shift := LEAD_IN
	for e in result.events:
		if e.effect in ["hit", "block", "dodge"]:
			var s: Dictionary = e.duplicate()
			var roll := absi(hash([seed_value, strikes.size()])) >> 3
			s.base = _move_of(e)
			s.move = _variant(s.base, used[e.actor], roll)
			used[e.actor] = s.move
			s.reaction = _reaction(s, fighters[1 - e.actor].type, roll >> 5)
			var windup := -Poses.start_of(fighters[e.actor].type, s.move)
			s.windup = windup
			var t: float = e.at + shift
			# Whoever was just hit must be seen reeling before striking back.
			var reeling: bool = strikes.size() > 0 and strikes[-1].effect == "hit" and strikes[-1].actor != e.actor
			var earliest := last + (windup + 70 if reeling else windup * 0.85)
			if t < earliest:
				shift += earliest - t
				t = earliest
			s.t = t
			s.blow = e.get("damage", 0)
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
	for k in strikes.size():
		var s: Dictionary = strikes[k]
		var a: int = s.actor
		var b := 1 - a
		var side := 1.0 if a == 0 else -1.0
		var actor := fighters[a]
		var tip: Vector2 = actor.arm_points(Poses.sample(actor.type, s.move, 0)).tip
		var room := 7.0 if s.effect == "hit" else 15.0
		var gap := (tip.x + room) * Fighter.ART
		var middle: float = (s.positions[0].x + s.positions[1].x) / 2 * UNIT
		middle = clampf(middle, 330 + gap / 2, 1206 - gap / 2)
		var y := 575 + 62 * sin(k * 0.55 + wander)
		var at_a := Vector2(middle - side * gap / 2, y + 2)
		var at_b := Vector2(middle + side * gap / 2, y)
		s.contact = Vector2(at_a.x + side * tip.x * Fighter.ART, y + tip.y * Fighter.ART)
		var t: float = s.t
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
		elif ending and ending.loser >= 0: # draw the weapon clear of the beaten fighter
			_stop(a, t + 470, at_a - Vector2(side * 110 * Fighter.SIZE, 0))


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


func _place(i: int, ms: float) -> Vector2:
	var track: Array = tracks[i]
	for k in range(1, track.size()):
		if ms < track[k][0]:
			var from: Array = track[k - 1]
			var x: float = (ms - from[0]) / (track[k][0] - from[0])
			return (from[1] as Vector2).lerp(track[k][1], smoothstep(0, 1, x))
	return track[-1][1]


# --- Playback ----------------------------------------------------------------

func _process(delta: float) -> void:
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
	for i in 2:
		_animate(i, delta)
	effects.advance(delta)
	_camera(real)
	_hud(real)
	if ending and not ended and time > ending.t + (1500 if ending.loser >= 0 else 300):
		ended = true
		var winner: String = NAMES[fighters[ending.winner].type]
		banner.text = "%s wins" % winner
		banner.show()
		message.text = result.events[-1].text


## The newest thing that has started happening to this fighter wins.
func _action(i: int) -> Array:
	if ending:
		if i == ending.loser and time >= ending.t:
			return ["yield" if ending.how == "spared" else "fall", time - ending.t, "end"]
		if i == ending.winner and time >= ending.t + (900 if ending.loser >= 0 else 100):
			return ["victory", 0.0, "end"]
	var best: Array = ["", 0.0, ""]
	var newest := -INF
	for k in range(maxi(0, next_strike - 4), mini(strikes.size(), next_strike + 3)):
		var s: Dictionary = strikes[k]
		var move: String = s.move if s.actor == i else s.reaction
		var type := fighters[i].type
		var from: float = s.t + Poses.start_of(type, move)
		if s.actor == i and time >= from and time <= s.t + 50:
			return [move, time - s.t, "%d%s" % [k, move]] # an attack is always seen to land
		if time >= from and time <= s.t + Poses.end_of(type, move) and from >= newest:
			newest = from
			best = [move, time - s.t, "%d%s" % [k, move]]
	return best


func _animate(i: int, delta: float) -> void:
	var f := fighters[i]
	var action := _action(i)
	var target: Dictionary
	if action[0] == "victory":
		target = Poses.victory(f.type)
	elif action[0]:
		target = Poses.sample(f.type, action[0], action[1])
	else:
		target = Poses.guard(f.type)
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
		effects.burst(f.position, 7, Color(0.93, 0.72, 0.52, 0.3), 110 * Fighter.SIZE, -PI / 2, 1.5, -10)
	f.animate(delta, _place(i, time))
	walked[i] += f.position.distance_to(before)
	if f.show_original:
		f.show_original_pose(_original_pose(i, action), action[0] != "" and absf(action[1]) < 34)


## Mouths stay shut unless something opens them: a shout into the heavy skill,
## clenched teeth on contact, one cheer after winning, slow breaths when beaten.
func _face(i: int, action: Array) -> String:
	var ms: float = action[1]
	var beat := fighters[i].clock + i * 1.37
	var rest := "blink" if fmod(beat, 3.4) < 0.12 else "calm"
	match action[0]:
		"victory":
			var since: float = time - ending.t - (900 if ending.loser >= 0 else 100)
			return "cheer" if since > 150 and since < 1000 else rest
		"hurt", "gut", "buckle", "stagger": return "hurt" if ms < 240 else rest
		"fall": return "hurt" if ms < 480 else "ko"
		"yield": return "hurt" if ms < 500 else ("ko" if fmod(beat, 2.6) < 1.1 else "blink")
		"block", "lowBlock", "parry": return "grit" if ms > -40 and ms < 180 else rest
		"skill": return "shout" if ms > -90 and ms < 200 else rest
		"", "dodge", "slip", "duck", "hop", "backflip": return rest
	return "grit" if ms > -60 and ms < 110 else rest


func _trail(i: int, action: Array) -> void:
	var f := fighters[i]
	f.trail_alpha = 0.0
	if not action[0] or action[2] == "end" or strikes[int(action[2])].actor != i:
		return
	var ms: float = action[1]
	if ms < -110 or ms > 170:
		return
	f.trail_alpha = 1.0 - smoothstep(20, 150, ms)
	f.trail = []
	for k in 13:
		var at := maxf(-110, ms - 85 + k * 85 / 12.0)
		var pts := f.arm_points(Poses.sample(f.type, action[0], at))
		var root := _place(i, time - ms + at)
		var inner: Vector2 = pts.tip - pts.dir * (22 if f.type == "blade" else 9) * (1.0 if ms < -60 or action[0] != "buttStrike" else -1.0)
		var flip := Vector2(f.facing, 1) * Fighter.ART
		f.trail.append([root + pts.tip * flip, root + inner * flip])


func _impact(s: Dictionary) -> void:
	var b: int = 1 - s.actor
	var side := 1.0 if s.actor == 0 else -1.0
	var heading := 0.0 if side > 0 else PI
	message.text = s.text
	if s.effect == "hit":
		hp[b] = s.hp[b]
		var final: bool = s.hp[b] <= 0
		var strong: bool = final or s.blow >= 7 or s.skill != ""
		fighters[b].flash = 1.0
		freeze = 0.13 if final else (0.085 if strong else 0.055)
		shake = 9.0 if strong else 4.0
		effects.burst(s.contact, 16 if strong else 9, Color("ffe2ad"), 620, heading, 0.9)
		effects.burst(s.contact, 5, Color("a8332a"), 330 * Fighter.SIZE, heading, 0.7)
		effects.number(fighters[b].position + Vector2(0, -292) * Fighter.SIZE, str(s.blow), Color("ffd98a") if not strong else Color("ff9d5c"), 46 if strong else 36)
		sound.play("finish" if final else ("heavy" if strong else "hit"))
	elif s.effect == "block":
		freeze = 0.04
		shake = 2.5
		effects.burst(s.contact, 13, Color("fff3c4"), 520, heading + PI, 1.3)
		effects.number(fighters[b].position + Vector2(0, -292) * Fighter.SIZE, "Block", Color("cfe3ea"), 28)
		sound.play("block")
	else:
		effects.number(fighters[b].position + Vector2(0, -292) * Fighter.SIZE, "Dodge", Color("d8e8b0"), 28)
		sound.play("dodge")
	if s.skill:
		effects.number(fighters[s.actor].position + Vector2(0, -335) * Fighter.SIZE, BoutSim.SKILL_NAMES[s.skill], Color("ffcf5e"), 34)
	for i in 2:
		effects.burst(fighters[i].position + Vector2(-20 * fighters[i].facing, 0) * Fighter.SIZE, 3, Color(0.93, 0.72, 0.52, 0.2), 60 * Fighter.SIZE, -PI / 2, 1.4, -10)


## The live game's pose picker (roster/playback.js) for the same moment.
func _original_pose(i: int, action: Array) -> int:
	var ms: float = action[1]
	var blade := fighters[i].type == "blade"
	match action[0]:
		"":
			if fighters[i].velocity.length() > 30:
				var forward := fighters[i].velocity.x * fighters[i].facing >= 0
				return ([1, 2, 1, 0] if forward else [3, 4, 3, 0])[int(walked[i] / (26 * Fighter.SIZE)) % 4]
			return 0
		"victory": return 0
		"fall", "yield": return 17 if ms < 160 else (20 if ms < 450 else 21)
		"hurt", "gut", "buckle", "stagger": return 16 if ms < 90 else (17 if ms < 220 else 0)
		"block", "lowBlock", "parry": return 5 if ms < 0 else (12 if ms < 110 else (19 if ms < 260 else 0))
		"dodge", "slip", "duck", "hop", "backflip": return 5 if ms < -60 else (14 if ms < 110 else (15 if ms < 260 else 0))
	var hit: int = {"bladeCut": 7, "bladeSweep": 8, "bladeThrust": 7, "bladeLunge": 7, "skill": 11, "spearThrust": 7, "spearSweep": 9, "spearJab": 7, "spearCloseJab": 7}[strikes[int(action[2])].base]
	if ms < 0:
		return 5 if ms < -240 and action[0] != "skill" else (10 if action[0] == "skill" else 6)
	return hit if ms < 90 else (18 if ms < 260 else 0)


func _camera(delta: float) -> void:
	var a := fighters[0].position
	var b := fighters[1].position
	var spread := absf(a.x - b.x)
	var zoom := clampf(760.0 / maxf(spread + 480, 1), 0.86, 1.0)
	if ended:
		zoom = 0.92
	var w := 1.0 - exp(-delta * 2.6)
	camera.zoom = camera.zoom.lerp(Vector2.ONE * zoom, w)
	camera.position = camera.position.lerp((a + b) / 2 + Vector2(0, -110), w)
	shake = maxf(0, shake - delta * 40)
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake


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
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", IVORY)
	l.add_theme_color_override("font_outline_color", Color("24130d"))
	l.add_theme_constant_override("outline_size", 7)
	parent.add_child(l)
	return l


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	for i in 2:
		var x := 24.0 if i == 0 else 816.0
		var align := HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		var type: String = ["blade", "spear"][i]
		_label(layer, Rect2(x, 14, 440, 30), 24, align).text = "%s, %s" % [NAMES[type], TITLES[type]]
		var back := Panel.new()
		back.position = Vector2(x, 50)
		back.size = Vector2(440, 26)
		back.add_theme_stylebox_override("panel", _box(Color("24130d"), Color("d9ad62"), 6))
		layer.add_child(back)
		var ghost := ColorRect.new()
		ghost.color = Color("f0c987")
		back.add_child(ghost)
		var fill := ColorRect.new()
		fill.color = Color("7f9440") if i == 0 else Color("b5492f")
		back.add_child(fill)
		var number := _label(back, Rect2(8, 0, 424, 26), 17, align)
		bars.append([fill, ghost, number])
	message = _label(layer, Rect2(140, 596, 1000, 40), 22, HORIZONTAL_ALIGNMENT_CENTER)
	banner = _label(layer, Rect2(140, 84, 1000, 80), 58, HORIZONTAL_ALIGNMENT_CENTER)
	banner.add_theme_constant_override("outline_size", 16)
	var row := HBoxContainer.new()
	row.position = Vector2(140, 648)
	row.size = Vector2(1000, 52)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	layer.add_child(row)
	_button(row, "fight", "New fight", func(): new_fight(int(randi() % 100000)))
	_button(row, "replay", "Replay", func(): new_fight(seed_value))
	_button(row, "slow", "Slow motion: off", toggle_slow)
	_button(row, "art", "Showing: new", toggle_art)
	_button(row, "sound", "Sound: on", toggle_sound)


func _button(row: Node, id: String, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 52)
	b.add_theme_font_size_override("font_size", 19)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, IVORY)
	b.add_theme_stylebox_override("normal", _box(Color("3a2015e6"), Color("d9ad62")))
	b.add_theme_stylebox_override("hover", _box(Color("5a3320f2"), Color("f3cf86")))
	b.add_theme_stylebox_override("pressed", _box(Color("24130d"), Color("f3cf86")))
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), Color("fff0c8")))
	b.pressed.connect(action)
	row.add_child(b)
	buttons[id] = b


func toggle_slow() -> void:
	speed = 0.3 if speed == 1.0 else 1.0
	buttons.slow.text = "Slow motion: %s" % ("on" if speed < 1 else "off")


func toggle_art() -> void:
	for f in fighters:
		f.show_original = not f.show_original
	buttons.art.text = "Showing: %s" % ("old" if fighters[0].show_original else "new")


func toggle_sound() -> void:
	sound.enabled = not sound.enabled
	buttons.sound.text = "Sound: %s" % ("on" if sound.enabled else "off")


func _hud(delta: float) -> void:
	for i in 2:
		hp_shown[i] = maxf(hp[i], hp_shown[i] - delta * 14) if hp_shown[i] > hp[i] else hp[i]
		var full: float = units[i].max_hp
		for k in 2:
			var bar: ColorRect = bars[i][k]
			var width: float = 434 * (hp[i] if k == 0 else hp_shown[i]) / full
			bar.size = Vector2(width, 20)
			bar.position = Vector2(3 if i == 0 else 437 - width, 3)
		bars[i][2].text = "%d / %d" % [hp[i], full]
