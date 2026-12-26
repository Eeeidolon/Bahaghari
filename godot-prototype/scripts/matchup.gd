class_name Matchup
extends Control
## Both fighters side by side before a fight: attributes, and what they come to against
## each other. The numbers are those BoutSim fights with, so hunger, wounds, mud and
## better weapons are already in them.

const ROWS := [4, 5, 1, 0, 2, 3] ## attributes, in the order of the village hall
const MIDDLE := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const TINTS := [Color("8a9447"), Color("7280ad"), Color("bd5f38")]

var lodge: Lodge ## lends its boards, letters and pictures
var body: Control


func _ready() -> void:
	size = Vector2(1280, 720)
	texture_filter = TEXTURE_FILTER_LINEAR # as in the village hall, against seams in the boards
	var shade := ColorRect.new()
	shade.color = Color("120904d9")
	shade.size = Vector2(1280, 720)
	add_child(shade)
	body = Control.new()
	add_child(body)
	hide()


## What the rules need to know about someone on `side` 0, ours, or 1. `o` is the fight in
## a campaign, agreed or only offered, and empty in Quick Fight.
static func sheet(id: String, side: int, o := {}) -> Dictionary:
	var leads := id.begins_with("datu")
	var type: String = "blade" if leads else Tribe.kind(id)
	var own := Tribe.attributes(id, type, leads)
	var f := {"type": type, "personality": 1, "stance": "balanced", "skills": Tribe.skills(id),
		"force": Season.force(o.grade) if side == 1 and o else Season.HUNGRY if side == 0 and Season.on and Season.s.hungry else 1.0}
	if leads:
		return f.merged({"isDatu": true, "faction": ["olive-rattan", "indigo-clay", "rust-sand"][int(id.right(1))], "leads": Season.backed(side, own) if o.has("final") else own})
	return f.merged({"attributes": own, "arms": Tribe.arms(id), "hurt": Care.is_hurt(id), "mud": Season.on and Season.mud()})


## A rival as they will stand in the arena, without changing anything yet.
static func rival(id: String, o: Dictionary) -> Dictionary:
	if not o:
		return {"sheet": sheet(id, 1), "level": Tribe.of(id).level, "arms": Tribe.arms(id)}
	var was: Dictionary = Tribe.of(id).duplicate(true)
	var saving := Tribe.saving
	Tribe.saving = false
	Season.ready_foe(id, Season.level_for(o))
	var one := {"sheet": sheet(id, 1, o), "level": Tribe.of(id).level, "arms": Tribe.arms(id)}
	Tribe.folk[id] = was
	Tribe.saving = saving
	return one


## The damage of a usual hit, and for bows and javelins that of a shot before it.
static func hits(f: Dictionary, u: Dictionary) -> Array:
	if f.get("isDatu", false):
		return [u.attack * 0.43]
	var moves: Array = BoutSim.CYCLES[f.type]
	var sum := 0.0
	for id in moves:
		sum += BoutSim.average(f.type, id, u.attack) * u.shot_force ** int(BoutSim.RANGED.has(f.type))
	var all := [sum / moves.size()]
	if BoutSim.RANGED.has(f.type):
		all.append(BoutSim.average(f.type, "shove" if f.type == "archer" else "shortThrust", u.attack))
	return all


static func _span(damage: float) -> String:
	var low := maxi(1, roundi(damage * 0.8))
	var high := maxi(1, roundi(damage * 1.2))
	return "%d" % low if low == high else "%d to %d" % [low, high]


## What it comes to: [what, words for each side, number for each side, whether less is better].
static func facts(pair: Array) -> Array:
	var u := pair.map(BoutSim.stats)
	var out := [["Health", [], [], false], ["Damage a hit", [], [], false], ["Attacks every", [], [], true], ["Lands", [], [], false]]
	for i in 2:
		var me: Dictionary = u[i]
		var foe: Dictionary = u[1 - i]
		out[0][1].append(str(me.max_hp))
		out[0][2].append(me.max_hp)
		var hit := hits(pair[i], me)
		out[1][1].append(_span(hit[0]) + (", %s up close" % _span(hit[1]) if hit.size() > 1 else ""))
		out[1][2].append(roundi(hit[0] * 10))
		var wait: float = me.recovery + maxf(150, me.interval - me.recovery) * 0.975
		if BoutSim.RANGED.has(pair[i].type) and not pair[i].get("isDatu", false): # draw, flight and rest
			wait = 700 * me.draw + 200 + maxf(520, me.recovery * me.draw)
		for t in pair[i].skills:
			wait = me.recovery + (wait - me.recovery) * t[3].get("tempo", 1.0) if wait > me.recovery else wait
		var dodged: float = maxf(0.03, foe.dodge - me.accuracy)
		var wary := 0.0 # some know how to meet an arrow or a javelin
		if BoutSim.RANGED.has(pair[i].type) and not pair[i].get("isDatu", false) and not pair[1 - i].get("isDatu", false):
			wary = BoutSim.AGAINST_SHOTS.get(pair[1 - i].type, 0.0)
		var lands := roundi(100 * (1 - dodged - maxf(0.03, foe.guard) - wary))
		if not BoutSim.RANGED.has(pair[i].type) or pair[i].get("isDatu", false): # combos fill the wait
			var more: float = 0.0035 * lands + me.pressure + (0.12 if pair[i].type == "blade" and not pair[i].get("isDatu", false) else 0.0)
			for t in pair[i].skills:
				more += t[3].get("combo", 0.0)
			more = clampf(more, 0.0, 0.9)
			wait = (wait + 520 * more) / (1 + more)
		out[2][1].append("%.1f seconds" % (wait / 1000))
		out[2][2].append(roundi(wait / 100))
		out[3][1].append("%d%% of attacks" % lands)
		out[3][2].append(lands)
	return out


## `notes` is [words, colour] under the table, `does` the buttons: [name, words, action, look].
func open(ids: Array, o: Dictionary, title: String, notes: Array, does: Array) -> void:
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	var l := lodge
	var them := rival(ids[1], o)
	var pair := [sheet(ids[0], 0, o), them.sheet]
	var levels := [Tribe.of(ids[0]).level, them.level]
	var arms := [Tribe.arms(ids[0]), them.arms]
	l._board(body, Rect2(20, 16, 1240, 688))
	l._text(body, Rect2(320, 42, 640, 44), title, 32, Lodge.GOLD, Lodge.BOLD, MIDDLE)
	for i in 2:
		_person(ids[i], 56 if i == 0 else 984, pair[i], levels[i], arms[i], o)
	for row in 6:
		var a: int = ROWS[row]
		var y := 100.0 + row * 39
		var has := pair.map(func(f): return int(f.get("leads", f.get("attributes"))[a]))
		l._text(body, Rect2(550, y - 3, 180, 26), Tribe.ATTRIBUTES[a][0], 20, Lodge.IVORY, Lodge.BOLD, MIDDLE)
		l._text(body, Rect2(550, y + 17, 180, 20), Tribe.ATTRIBUTES[a][1], 14, Lodge.STRAW, Lodge.PLAIN, MIDDLE)
		for i in 2: # the bars grow away from the middle
			var full := minf(1, has[i] / 14.0) * 150
			for part in [[150.0, Lodge.INK], [full, TINTS[Lodge.faction_of(ids[i])]]]:
				var bar := ColorRect.new()
				bar.color = part[1]
				bar.size = Vector2(part[0], 14)
				bar.position = Vector2(540 - part[0] if i == 0 else 740, y + 10)
				bar.mouse_filter = MOUSE_FILTER_IGNORE
				body.add_child(bar)
			l._text(body, Rect2(336 if i == 0 else 900, y + 1, 44, 30), str(has[i]), 23, Lodge.GOLD if has[i] > has[1 - i] else Lodge.IVORY, Lodge.BOLD, RIGHT if i == 0 else HORIZONTAL_ALIGNMENT_LEFT)
	l._board(body, Rect2(310, 340, 660, 168), "frame")
	var known := facts(pair)
	for row in known.size():
		var one: Array = known[row]
		var y := 361.0 + row * 33
		l._text(body, Rect2(560, y + 2, 160, 26), one[0], 17, Lodge.STRAW, Lodge.PLAIN, MIDDLE)
		for i in 2:
			var ahead: bool = one[1][0] != one[1][1] and (one[2][i] < one[2][1 - i] if one[3] else one[2][i] > one[2][1 - i])
			l._text(body, Rect2(326 if i == 0 else 724, y, 230, 28), one[1][i], 18, Lodge.GOLD if ahead else Lodge.IVORY, Lodge.BOLD, RIGHT if i == 0 else HORIZONTAL_ALIGNMENT_LEFT)
	for k in notes.size():
		l._text(body, Rect2(310, 516 + k * 28, 660, 28), notes[k][0], 18, notes[k][1], Lodge.BOLD, MIDDLE)
	l._text(body, Rect2(310, 580, 660, 24), "Gold marks the better side.", 15, Lodge.STRAW, Lodge.PLAIN, MIDDLE)
	var wide := 660.0 / does.size()
	for k in does.size():
		var act: Callable = does[k][2]
		l._press(body, Rect2(310 + k * wide + 5, 616, wide - 10, 56), does[k][1], func():
			hide()
			act.call(), does[k][3]).name = does[k][0]
	show()


func _person(id: String, x: float, f: Dictionary, level: int, arms: Array, o: Dictionary) -> void:
	var l := lodge
	var leads := id.begins_with("datu")
	var side := Lodge.faction_of(id)
	l._cloth(body, Rect2(x + 20, 46, 200, 200), side)
	l._picture(body, Lodge.portrait(id), Vector2(x + 23, 49), 194.0 / Lodge.FACE)
	l._text(body, Rect2(x, 252, 240, 38), l.names[id], 28, Lodge.GOLD, Lodge.BOLD, MIDDLE)
	l._text(body, Rect2(x, 288, 240, 26), "%s, level %d" % ["Datu" if leads else l.titles[f.type], level], 18, Lodge.IVORY, Lodge.PLAIN, MIDDLE)
	l._text(body, Rect2(x, 312, 240, 24), l.factions[side], 16, Lodge.STRAW, Lodge.PLAIN, MIDDLE)
	var y := 340.0
	var lines := []
	if Care.is_hurt(id):
		lines.append(["Hurt: fights weaker", Color("ff9c7c")])
	if f.force == Season.HUNGRY and Season.on and Season.s.hungry:
		lines.append(["Hungry: fights weaker", Color("ff9c7c")])
	if Season.on and Season.mud() and not leads and Season.footing(id):
		lines.append(["Firm in the mud", Lodge.GOLD] if Season.footing(id) > 0 else ["Slips in the mud", Color("ff9c7c")])
	if Season.on and not leads:
		lines.append(["Weapon: %s" % Wardrobe.TIERS[arms[0]], Lodge.IVORY])
		lines.append(["%s: %s" % ["Shield" if f.type == "shield" else "Armor", Wardrobe.TIERS[arms[1]]], Lodge.IVORY])
	for one in lines:
		l._text(body, Rect2(x, y, 240, 24), one[0], 16, one[1], Lodge.PLAIN, MIDDLE)
		y += 24
	y += 8
	var many: int = f.skills.size()
	l._text(body, Rect2(x, y, 240, 24), "No talents yet" if many == 0 else "Talents", 16, Lodge.STRAW, Lodge.PLAIN, MIDDLE)
	y += 26
	if many <= 5: # few enough to name them
		for t in f.skills:
			l._text(body, Rect2(x, y, 240, 24), t[1], 17, Lodge.IVORY, Lodge.BOLD, MIDDLE)
			y += 24
	else:
		var tall := ceili(many / 2.0)
		for k in many:
			l._text(body, Rect2(x + k / tall * 122, y + k % tall * 22, 118, 22), f.skills[k][1], 14, Lodge.IVORY, Lodge.PLAIN, MIDDLE)
