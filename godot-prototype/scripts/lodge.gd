class_name Lodge
extends Control
## The village hall: everyone's portrait, attributes, attacks and talent tree.
## The tree is three hanging weavings. Skills are carved shields sewn onto the
## cloth, the small steps between them are beads.

signal wanted(id: String, side: int) ## send this fighter into the arena
signal closed

const ICONS := ["talas", "liksi", "bagsik", "loob_", "lakas", "tatag", "dugo", "lawin", "loob", "dalubhasa", "tindig", "ganti", "kalabaw", "hininga",
	"paa", "bawi", "bugso", "bagyo", "cut", "thrust", "blunt", "unarmed", "shot", "blade", "spear", "shield", "skirmisher", "heavy", "brawler", "staff",
	"archer", "javelin", "datu", "lock", "wall", "target", "skull", "hand", "bolt", "wave", "moon", "snake", "croc", "star", "quake", "tree", "rain"]
const ATTRIBUTE_ICONS := ["talas", "liksi", "bagsik", "loob_", "lakas", "tatag"]
## Moves as shown on the fighter's page: name and kind.
const ATTACKS := {
	"shieldBash": ["Shield bash", "blunt"], "shieldCut": ["Sword cut", "cut"], "knifeJab": ["Knife jab", "thrust"], "knifeCut": ["Knife cut", "cut"], "knifeLunge": ["Lunge", "thrust"],
	"spearThrust": ["Long thrust", "thrust"], "spearSweep": ["Sweep", "cut"], "spearJab": ["Close jab", "thrust"],
	"bladeCut": ["Cut", "cut"], "bladeLunge": ["Lunge", "thrust"], "bladeThrust": ["Thrust", "thrust"], "bladeSweep": ["Sweep", "cut"],
	"chop": ["Chop", "cut"], "haft": ["Haft strike", "blunt"], "overhead": ["Overhead", "cut"], "punch": ["Punch", "unarmed"], "body": ["Body blow", "unarmed"], "elbow": ["Elbow", "unarmed"], "kick": ["Kick", "unarmed"],
	"staffJab": ["Jab", "blunt"], "staffSwing": ["Swing", "blunt"], "butt": ["Butt strike", "blunt"], "staffSweep": ["Low sweep", "blunt"],
	"aim": ["Aimed shot", "shot"], "quickShot": ["Quick shot", "shot"], "shove": ["Bow shove", "blunt"], "cast": ["Throw", "shot"], "shortThrust": ["Thrust", "thrust"], "sidearm": ["Sidearm", "cut"]}
const MOVES := {"shield": ["shieldBash", "shieldCut"], "skirmisher": ["knifeJab", "knifeCut", "knifeLunge"], "spear": ["spearThrust", "spearSweep", "spearJab"],
	"blade": ["bladeCut", "bladeThrust", "bladeSweep", "bladeLunge"], "heavy": ["chop", "haft", "overhead"], "brawler": ["punch", "body", "elbow", "kick"],
	"staff": ["staffJab", "staffSwing", "butt", "staffSweep"], "archer": ["aim", "quickShot", "shove"], "javelin": ["cast", "shortThrust", "sidearm"]}
const IVORY := Color("fbeed0")
const STRAW := Color("e6c78f")
const GOLD := Color("ffd873")
const INK := Color("2a150c")
const FINE := 4 ## the artwork is drawn this many times larger than its units
const FACE := 88 ## pixels across one portrait
const SOFT := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
const PLAIN := preload("res://fonts/AlegreyaSans-Medium.ttf")
const BOLD := preload("res://fonts/AlegreyaSans-ExtraBold.ttf")

var names := {}
var titles := {}
var factions := []
var faction := 0
var who := ""
var page := "tree"
var chosen := "0.0.s"
var fresh := "" ## learned a moment ago
var sure := false ## asked once before taking all points back
var list: VBoxContainer
var scroll: ScrollContainer
var body: Control
var mat: TextureRect
var tabs := []


static func art(what: String) -> Texture2D:
	return load("res://art/ui/%s.png" % what)


static func icon(what: String) -> AtlasTexture:
	var t := AtlasTexture.new()
	var n := 18 * FINE
	var k := ICONS.find(what)
	t.atlas = art("icons")
	t.region = Rect2(k % 8 * n, k / 8 * n, n, n)
	return t


static func portrait(id: String) -> Texture2D:
	if People.redrawn(id):
		return Wardrobe.bust(People.look(id), People.gear(id))
	var t := AtlasTexture.new()
	var k: int = Fighter.data.order.find(id)
	t.atlas = art("faces")
	t.region = Rect2(k % 10 * FACE, k / 10 * FACE, FACE, FACE)
	return t


static func cloth(of_faction: int) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = art("weave%d0" % of_faction)
	t.region = Rect2(Vector2(20, 20) * FINE, Vector2(60, 60) * FINE)
	return t


static func faction_of(id: String) -> int:
	return People.village(id)


## A board whose middle repeats to fill any size. Buttons stretch, being smooth.
static func skin(what: String, edge: int, pad := 10) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = art(what)
	s.set_texture_margin_all(edge * 2)
	s.set_content_margin_all(pad)
	if not what.begins_with("button"):
		s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return s


func _picture(on: Node, texture: Texture2D, at: Vector2, times: float, tint := Color.WHITE) -> TextureRect:
	var p := TextureRect.new()
	p.texture = texture
	# Portraits keep their crisp pixels where they are shown large, everything else is smooth.
	var face: bool = texture is ImageTexture or texture is AtlasTexture and texture.atlas == art("faces")
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if face and times >= 1 else SOFT
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.position = at
	p.size = texture.get_size() * times / (1 if face else FINE)
	p.modulate = tint
	p.mouse_filter = MOUSE_FILTER_IGNORE
	on.add_child(p)
	return p


func _text(on: Node, box: Rect2, words: String, size_ := 18, color := IVORY, font: Font = PLAIN, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.position = box.position
	l.size = box.size
	on.add_child(l)
	return l


func _board(on: Node, box: Rect2, what := "panel") -> Panel:
	var p := Panel.new()
	p.position = box.position
	p.size = box.size
	p.add_theme_stylebox_override("panel", skins[what])
	p.mouse_filter = MOUSE_FILTER_IGNORE
	on.add_child(p)
	return p


func _press(on: Node, box: Rect2, words: String, action: Callable, look := "button") -> Button:
	var b := Button.new()
	b.text = words
	b.position = box.position
	b.size = box.size
	b.add_theme_font_override("font", BOLD)
	b.add_theme_font_size_override("font_size", 19)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, INK if look == "button_on" else IVORY)
	b.add_theme_color_override("font_disabled_color", Color("b39a78"))
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, skins[look if state == "normal" else "button_on" if look == "button_on" else "button"])
	b.add_theme_stylebox_override("disabled", skins.button_off)
	b.add_theme_stylebox_override("focus", _outline())
	b.pressed.connect(action)
	on.add_child(b)
	return b


func _outline() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = GOLD
	s.set_border_width_all(3)
	return s


var skins := {}


func _ready() -> void:
	size = Vector2(1280, 720)
	texture_filter = TEXTURE_FILTER_LINEAR # smaller copies of a repeating board show its seams
	for what in [["panel", 17], ["frame", 13], ["button", 4], ["button_on", 4], ["button_off", 4]]:
		skins[what[0]] = skin(what[0], what[1])
	mat = TextureRect.new()
	mat.texture_filter = SOFT
	mat.stretch_mode = TextureRect.STRETCH_TILE
	mat.size = Vector2(2560, 1440)
	mat.scale = Vector2(0.5, 0.5)
	add_child(mat)
	_board(self, Rect2(12, 12, 276, 696))
	for k in 3:
		var tab := _press(self, Rect2(32 + k * 80, 32, 76, 44), ["Olive", "Indigo", "Rust"][k], func(): _show_faction(k))
		tab.add_theme_font_size_override("font_size", 17)
		tabs.append(tab)
	scroll = ScrollContainer.new()
	scroll.position = Vector2(36, 84)
	scroll.size = Vector2(230, 596)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	body = Control.new()
	add_child(body)


func open(id: String, on_page := "tree") -> void:
	page = on_page
	_choose(id)
	_show_faction(faction_of(id))
	show()


func _show_faction(k: int) -> void:
	faction = k
	for i in 3:
		tabs[i].visible = not Season.on # the others keep their secrets
		tabs[i].modulate = Color.WHITE if i == k else Color(0.72, 0.68, 0.64)
	_fill_list()
	scroll.scroll_vertical = 0


func _fill_list() -> void:
	var kept := scroll.scroll_vertical
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var ids: Array = Fighter.data.order.slice(faction * 19, faction * 19 + 19)
	ids.push_front(ids.pop_back()) # the Datu first
	ids += People.favorites.filter(func(id): return faction_of(id) == faction)
	if People.is_new(who) and faction_of(who) == faction and not who in ids:
		ids.append(who)
	if Season.on:
		ids = [Season.datu()] + Season.s.team
	for id in ids:
		var b := Button.new()
		b.custom_minimum_size = Vector2(212, 78)
		b.mouse_filter = MOUSE_FILTER_PASS # so a finger can drag the list
		b.add_theme_stylebox_override("normal", skins.button if id == who else skins.button_off)
		b.add_theme_stylebox_override("hover", skins.button)
		b.add_theme_stylebox_override("pressed", skins.button)
		b.add_theme_stylebox_override("focus", _outline())
		b.pressed.connect(_choose.bind(id))
		list.add_child(b)
		_cloth(b, Rect2(6, 6, 66, 66), faction)
		_picture(b, portrait(id), Vector2(9, 9), 60.0 / FACE)
		_text(b, Rect2(80, 6, 128, 26), names[id], 20, GOLD if id == who else IVORY, BOLD)
		_text(b, Rect2(80, 30, 128, 22), "Leader" if id.begins_with("datu") else titles[Tribe.kind(id)], 15, STRAW)
		_text(b, Rect2(80, 50, 90, 22), "Level %d%s" % [Tribe.of(id).level, ", hurt" if Care.is_hurt(id) else ""], 15, STRAW)
		var free := Tribe.points(id)
		if free > 0:
			_picture(b, art("bead%d2" % faction), Vector2(172, 42), 1.6)
			_text(b, Rect2(172, 44, 30, 24), str(free), 16, GOLD, BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	scroll.set_deferred("scroll_vertical", kept)


## A square of the faction's cloth, for behind a face.
func _cloth(on: Node, box: Rect2, of_faction: int) -> void:
	var p := _picture(on, cloth(of_faction), box.position, 1.0)
	p.size = box.size
	var rim := Panel.new()
	rim.position = box.position
	rim.size = box.size
	rim.mouse_filter = MOUSE_FILTER_IGNORE
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = INK
	line.set_border_width_all(3)
	rim.add_theme_stylebox_override("panel", line)
	on.add_child(rim)


func _choose(id: String) -> void:
	who = id
	sure = false
	if Tribe.of(id).learned.has(chosen) or Tribe.blocked(id, chosen):
		chosen = "0.0.s"
		for node in Tribe.nodes(): # start on something that can be learned
			if not Tribe.blocked(id, node):
				chosen = node
				break
	mat.texture = art("banig%d" % faction_of(id))
	_fill_list()
	_draw_page()


func _turn(to: String) -> void:
	page = to
	sure = false
	_draw_page()


func _draw_page() -> void:
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	_press(body, Rect2(300, 14, 150, 48), "Fighter", _turn.bind("fighter"), "button_on" if page == "fighter" else "button")
	_press(body, Rect2(456, 14, 150, 48), "Talent tree", _turn.bind("tree"), "button_on" if page == "tree" else "button")
	_press(body, Rect2(1128, 14, 140, 48), "Close", func(): hide(); closed.emit())
	if page == "tree":
		_tree_page()
	else:
		_fighter_page()


func _title() -> String:
	return "%s Datu" % factions[faction_of(who)] if who.begins_with("datu") else "%s, %s" % [titles[Tribe.kind(who)], factions[faction_of(who)]]


# --- The talent tree ---------------------------------------------------------

## Where each place sits on its weaving, from the top.
static func spot(node: String) -> Vector2:
	var p := node.split(".")
	var tier := int(p[1])
	var y := 70.0 + tier * 141
	if p[2] == "s":
		return Vector2(100, y)
	return Vector2(100 + (-30 if p[2] == "0" else 30), y + 50 + int(p[3]) * 41)


func _tree_page() -> void:
	var f := faction_of(who)
	var tree: Array = Talents.TREES[Tribe.kind(who)]
	for path in 3:
		var x := 308.0 + path * 210
		var plaque := _press(body, Rect2(x, 70, 200, 58), "", func(): pass)
		plaque.mouse_filter = MOUSE_FILTER_IGNORE
		plaque.focus_mode = FOCUS_NONE
		_text(plaque, Rect2(0, 6, 200, 28), tree[path][0], 23, GOLD, BOLD, HORIZONTAL_ALIGNMENT_CENTER)
		_text(plaque, Rect2(0, 32, 200, 22), tree[path][1], 16, IVORY, PLAIN, HORIZONTAL_ALIGNMENT_CENTER)
		var cloth := _picture(body, art("weave%d%d" % [f, path]), Vector2(x, 130), 2)
		var threads := Threads.new()
		threads.id = who
		threads.path = path
		cloth.add_child(threads)
		for node in Tribe.nodes():
			if int(node[0]) == path:
				_node(cloth, node, f)
	_details(f)


func _node(cloth: Control, node: String, f: int) -> void:
	var skill := Tribe.skill_at(who, node)
	var why := Tribe.blocked(who, node)
	var state := 2 if why == "Learned" else (1 if why == "" or why.begins_with("No skill") else 0)
	var look := art(("shield%d%d" if skill else "bead%d%d") % [f, state])
	var big := look.get_size() * 2 / FINE
	var at := spot(node)
	var b := Button.new()
	b.name = node.replace(".", "_")
	var reach := Vector2(maxf(big.x, 56), maxf(big.y, 40)) # easy to hit with a finger
	b.position = at - reach / 2
	b.size = reach
	b.flat = true
	b.focus_mode = FOCUS_ALL
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.pressed.connect(func():
		chosen = node
		sure = false
		_draw_page())
	cloth.add_child(b)
	var place := (reach - big) / 2
	if node == chosen: # a glow behind it
		var ring := _picture(b, art("glow"), Vector2.ZERO, 1, Color(1, 0.88, 0.5))
		ring.size = big * 1.5
		ring.position = place - big * 0.25
		var beat := ring.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		beat.tween_property(ring, "modulate:a", 0.45, 0.8)
		beat.tween_property(ring, "modulate:a", 1.0, 0.8)
	if node == fresh: # what was just learned swells once
		fresh = ""
		b.pivot_offset = reach / 2
		b.scale = Vector2.ONE * 0.7
		b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE, 0.35)
	_picture(b, look, place, 2)
	var tint: Color = [Color("8d6d4c"), IVORY, Color("ffe9b0")][state]
	if skill:
		_picture(b, icon(skill[2]), place + big / 2 - Vector2(18, 18), 2, tint)
		if state == 0 and Tribe.spent(who) < Tribe.GATES[int(node[2])]:
			_picture(b, icon("lock"), place + Vector2(big.x - 21, big.y - 24), 1.3, STRAW)
	else:
		_picture(b, icon(ATTRIBUTE_ICONS[Tribe.attribute_at(who, node)]), place + big / 2 - Vector2(10.5, 10.5), 1.17, tint)


func _details(f: int) -> void:
	_board(body, Rect2(944, 70, 324, 638))
	_cloth(body, Rect2(976, 100, 88, 88), f)
	_picture(body, portrait(who), Vector2(976, 100), 1)
	_text(body, Rect2(1076, 98, 168, 32), names[who], 26, GOLD, BOLD)
	_text(body, Rect2(1076, 130, 168, 44), _title(), 16, STRAW)
	var free := Tribe.points(who)
	_text(body, Rect2(976, 200, 264, 28), "%d skill point%s left" % [free, "" if free == 1 else "s"], 21, IVORY if free else STRAW, BOLD)
	var line := ColorRect.new()
	line.color = Color("8a5a34")
	line.position = Vector2(976, 234)
	line.size = Vector2(260, 2)
	body.add_child(line)
	var skill := Tribe.skill_at(who, chosen)
	var why := Tribe.blocked(who, chosen)
	if skill:
		_text(body, Rect2(976, 246, 264, 34), skill[0], 27, GOLD, BOLD)
		_text(body, Rect2(976, 278, 264, 26), skill[1], 18, STRAW)
		_text(body, Rect2(976, 312, 264, 130), Talents.describe(Tribe.kind(who), skill[3]), 20)
	else:
		var a: int = Tribe.attribute_at(who, chosen)
		_text(body, Rect2(976, 246, 264, 34), "%s +1" % Tribe.ATTRIBUTES[a][0], 27, GOLD, BOLD)
		_text(body, Rect2(976, 278, 264, 26), Tribe.ATTRIBUTES[a][1], 18, STRAW)
		var leads := who.begins_with("datu")
		var type: String = "blade" if leads else Tribe.kind(who)
		var had: bool = Tribe.of(who).learned.has(chosen)
		_text(body, Rect2(976, 312, 264, 56), ("Draws faster, shoots harder" if a == 2 and BoutSim.RANGED.has(type) else Tribe.ATTRIBUTES[a][2]) + ".", 20)
		_text(body, Rect2(976, 370, 264, 28), "Now %s" % Tribe.worth(who, type, leads, a), 18, STRAW)
		if not had:
			_text(body, Rect2(976, 396, 264, 28), "Then %s" % Tribe.worth(who, type, leads, a, 1), 18, GOLD)
	var learn := _press(body, Rect2(976, 448, 260, 54), "Learn for 1 point" if why == "" else why, _learn, "button_on")
	learn.disabled = why != ""
	if why.length() > 26:
		learn.add_theme_font_size_override("font_size", 16)
	var undo := _press(body, Rect2(976, 510, 260, 44), "Tap again to take back all" if sure else "Take points back", _forget)
	undo.disabled = Tribe.spent(who) == 0
	_send(976, 604)


func _send(x: float, y: float) -> void:
	if Season.on: # the messengers decide who fights
		return
	_text(body, Rect2(x, y - 34, 260, 26), Care.words(who) if Care.is_hurt(who) else "Send to the arena", 17, STRAW)
	var left := _press(body, Rect2(x, y, 126, 50), "Left side", func(): wanted.emit(who, 0))
	var right := _press(body, Rect2(x + 134, y, 126, 50), "Right side", func(): wanted.emit(who, 1))
	left.disabled = Care.unfit(who)
	right.disabled = left.disabled


func _learn() -> void:
	if Tribe.learn(who, chosen):
		fresh = chosen
		sure = false
		_fill_list()
		_draw_page()


func _forget() -> void:
	if sure:
		Tribe.forget(who)
		chosen = "0.0.s"
		_fill_list()
	sure = not sure
	_draw_page()


## The sewn lines between the shields and beads.
class Threads extends Control:
	var id := ""
	var path := 0

	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for node in Tribe.nodes():
			if int(node[0]) != path:
				continue
			for before in Tribe.needs(node):
				var done: bool = Tribe.of(id).learned.has(before)
				var a := Lodge.spot(before)
				var b := Lodge.spot(node)
				draw_line(a, b, Color(Lodge.INK, 0.85), 6.5, true)
				var steps := int(a.distance_to(b) / 9)
				for k in steps: # stitches, with round ends
					var from := a.lerp(b, (k + 0.22) / steps)
					var to := a.lerp(b, (k + 0.70) / steps)
					var tone: Color = Lodge.GOLD if done else Color("a98a62")
					draw_line(from, to, tone, 2.6, true)
					draw_circle(from, 1.4, tone, true, -1, true)
					draw_circle(to, 1.4, tone, true, -1, true)


# --- The fighter's page ------------------------------------------------------

func _fighter_page() -> void:
	var f := faction_of(who)
	var leads := who.begins_with("datu")
	var type: String = "blade" if leads else Tribe.kind(who)
	var me := Tribe.of(who)
	_board(body, Rect2(300, 70, 330, 638))
	if People.is_new(who): # who they are, beside a smaller picture
		var one := People.of(who)
		var nature := People.trait_of(who)
		_cloth(body, Rect2(330, 100, 136, 136), f)
		_picture(body, portrait(who), Vector2(332, 102), 1.5)
		_text(body, Rect2(474, 98, 130, 56), one.name, 24 if one.name == one.first else 20, GOLD, BOLD)
		_text(body, Rect2(474, 152, 130, 44), _title(), 15, STRAW)
		_text(body, Rect2(474, 198, 130, 40), nature[0], 17, IVORY, BOLD)
		_text(body, Rect2(330, 242, 270, 42), "%s, but %s." % [nature[1], nature[2]], 15, GOLD)
		_text(body, Rect2(330, 282, 270, 118), one.story, 15)
	else:
		_cloth(body, Rect2(330, 100, 270, 270), f)
		_picture(body, portrait(who), Vector2(333, 103), 3)
		_text(body, Rect2(330, 378, 270, 40), names[who], 32, GOLD, BOLD, HORIZONTAL_ALIGNMENT_CENTER)
		_text(body, Rect2(330, 416, 270, 26), _title(), 17, STRAW, PLAIN, HORIZONTAL_ALIGNMENT_CENTER)
	if Season.on and not leads: # what they carry
		for k in 2:
			var what: String = Season.SLOTS[k]
			var tier := Tribe.tier(who, what)
			var boon: String = Tribe.of(who).get("heir", {}).get(what, "") if tier == 3 else ""
			_text(body, Rect2(330, 560 + k * 26, 270, 26), "%s: %s" % [["Weapon", "Shield" if type == "shield" else "Armor"][k], boon if boon else Wardrobe.TIERS[tier]], 18, [IVORY, IVORY, GOLD, GOLD][tier], BOLD)
		var next := Tribe.opened(who) + 1
		_text(body, Rect2(330, 614, 270, 44), "%s from %d points spent; the smith needs gold for it." % [Wardrobe.TIERS[next], Tribe.GATES[next]] if next < 3 else "Heirlooms are earned, never sold.", 15, STRAW)
	elif People.is_new(who):
		var kept := who in People.favorites
		_press(body, Rect2(336, 408, 260, 38), "Let them go" if kept else "Keep for Quick Fight", func():
			People.keep(who, not kept)
			_fill_list()
			_draw_page())
	_text(body, Rect2(330, 456, 130, 28), "Level %d" % me.level, 21, IVORY, BOLD)
	var goal := Tribe.xp_needed(me.level)
	var top: bool = me.level >= Tribe.TOP
	_text(body, Rect2(430, 459, 170, 26), "Highest level" if top else "%d of %d honor" % [me.xp, goal], 16, STRAW, PLAIN, HORIZONTAL_ALIGNMENT_RIGHT)
	var groove := ColorRect.new()
	groove.color = INK
	groove.position = Vector2(330, 488)
	groove.size = Vector2(270, 16)
	body.add_child(groove)
	var fill := ColorRect.new()
	fill.color = [Color("8a9447"), Color("7280ad"), Color("bd5f38")][f]
	fill.position = Vector2(3, 3)
	fill.size = Vector2(264 * (1.0 if top else float(me.xp) / goal), 10)
	groove.add_child(fill)
	_text(body, Rect2(330, 510, 270, 48), "Fights earn honor: 25 for a win, 18 for a loss. Each level gives %d skill points." % Tribe.PER_LEVEL, 15, STRAW)
	_send(336, 620)

	_board(body, Rect2(640, 70, 628, 318))
	_text(body, Rect2(672, 94, 300, 32), "Attributes", 24, GOLD, BOLD)
	if not leads: # what the class is made for
		var order := range(6)
		order.sort_custom(func(p, q): return BoutSim.PROFILES[type][p] > BoutSim.PROFILES[type][q])
		_text(body, Rect2(830, 98, 414, 26), "%ss lead in %s and %s" % [titles[type], Tribe.ATTRIBUTES[order[0]][0], Tribe.ATTRIBUTES[order[1]][0]], 16, STRAW, PLAIN, HORIZONTAL_ALIGNMENT_RIGHT)
	var born := Tribe.born(who, type, leads)
	var now := Tribe.attributes(who, type, leads)
	for row in 6:
		var a: int = Tribe.SHOWN[row]
		var y := 132.0 + row * 39
		_picture(body, icon(ATTRIBUTE_ICONS[a]), Vector2(670, y), 2, STRAW)
		_text(body, Rect2(714, y - 2, 110, 26), Tribe.ATTRIBUTES[a][0], 20, IVORY, BOLD)
		_text(body, Rect2(714, y + 18, 110, 20), Tribe.ATTRIBUTES[a][1], 14, STRAW)
		for k in maxi(10, now[a]): # beads: those earned in the tree are gold
			_picture(body, art("pip" if k >= now[a] else ("pip_gold" if k >= born[a] else "pip%d" % f)), Vector2(816 + k * 200.0 / maxi(10, now[a]), y + 8), 1.9)
		_text(body, Rect2(1016, y + 2, 34, 28), str(now[a]), 22, GOLD if now[a] > born[a] else IVORY, BOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		_text(body, Rect2(1062, y + 4, 182, 26), Tribe.worth(who, type, leads, a), 18, IVORY)

	_board(body, Rect2(640, 398, 300, 310))
	_text(body, Rect2(672, 422, 240, 32), "Skills", 24, GOLD, BOLD)
	var known := Tribe.skills(who)
	for k in 12:
		var at := Vector2(670 + k % 4 * 62, 458 + k / 4 * 62)
		_picture(body, art("shield%d%d" % [f, 2 if k < known.size() else 0]), at, 1.8)
		if k < known.size():
			_picture(body, icon(known[k][2]), at + Vector2(12, 12), 1.8, Color("ffe9b0"))
	_text(body, Rect2(670, 648, 250, 24), "%s" % (BoutSim.SKILL_NAMES[BoutSim.LEADERSHIP[["olive-rattan", "indigo-clay", "rust-sand"][f]]] if leads else BoutSim.SKILL_NAMES[type]) + ", once per fight", 16, STRAW)

	_board(body, Rect2(950, 398, 318, 310))
	_text(body, Rect2(982, 422, 240, 32), "Attacks", 24, GOLD, BOLD)
	_text(body, Rect2(1072, 426, 172, 26), "Moves like the %s" % Poses.way_name(Poses.way_of(who, type)), 16, STRAW, PLAIN, HORIZONTAL_ALIGNMENT_RIGHT)
	var u := BoutSim.stats({"type": type, "personality": 1, "arms": Tribe.arms(who), "isDatu": leads, "leads" if leads else "attributes": now})
	var force: float = u.attack
	if leads:
		_attack(0, "Leader's strike", "thrust" if Fighter.data.bodies[who].style == "spear" else "cut", force * 0.43)
	else:
		for k in MOVES[type].size():
			var id: String = MOVES[type][k]
			_attack(k, ATTACKS[id][0], ATTACKS[id][1], BoutSim.average(type, id, force) * (u.shot_force if BoutSim.WEAPONS[id].max > 100 else 1.0))


func _attack(row: int, words: String, kind: String, damage: float) -> void:
	var y := 462.0 + row * 50
	_picture(body, icon(kind), Vector2(982, y), 2, IVORY)
	_text(body, Rect2(1030, y - 2, 130, 26), words, 19, IVORY, BOLD)
	_text(body, Rect2(1030, y + 19, 130, 20), {"cut": "Cut", "thrust": "Thrust", "blunt": "Blunt", "unarmed": "Unarmed", "shot": "Shot"}[kind], 14, STRAW)
	_text(body, Rect2(1130, y + 5, 108, 28), "%d to %d" % [maxi(1, BoutSim.js_round(damage * 0.8)), maxi(1, BoutSim.js_round(damage * 1.2))], 20, GOLD, BOLD, HORIZONTAL_ALIGNMENT_RIGHT)
