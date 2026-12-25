class_name Wardrobe
extends RefCounted
## Dresses a person from the piece library (tools/make_pieces.py). Pieces are laid over
## each other pixel for pixel, outlined, and handed to the Puppet as one sheet.
## A look says which pieces; gear says the tier of the weapon, the shield and the armor:
## 0 Plain, 1 Fine, 2 Master, 3 Heirloom. Hands, reach and joints never depend on gear.

const VILLAGES := ["olive-rattan", "indigo-clay", "rust-sand"]
const TIERS := ["Plain", "Fine", "Master", "Heirloom"]
const FACES := ["blink", "talk", "grit", "shout", "hurt", "ko", "pant", "happy", "cheer"]
const HEAVY := ["heavy", "shield"] ## who wears the whole armor; the others stay light
const FINE := 3 ## outlines are kept at three times the size of a pixel
const INK := Color8(6, 4, 6)
const TALL := {"heavy": 1.17, "shield": 1.03, "brawler": 1.02, "blade": 1.01, "javelin": 1.0, "spear": 1.0, "staff": 0.99, "archer": 0.99, "skirmisher": 0.98}

static var book := {} ## what pieces.json says
static var sheet: Image
static var worn := {} ## dressed people, the latest ones
static var busts := {}
static var strolls := {}


static func open() -> void:
	if book.is_empty():
		book = JSON.parse_string(FileAccess.get_file_as_string("res://art/pieces.json"))
		sheet = (load("res://art/pieces.png") as Texture2D).get_image()
		if sheet.is_compressed():
			sheet.decompress()
		sheet.convert(Image.FORMAT_RGBA8)


static func plain() -> Dictionary:
	return {"weapon": 0, "shield": 0, "armor": 0}


## Every part with the pieces it is made of, lowest first.
static func plan(look: Dictionary, gear: Dictionary) -> Dictionary:
	var f: String = VILLAGES[look.faction] + "/"
	var arms: String = VILLAGES[look.get("arms", look.faction)] + "/" # a weapon from another village
	var b: String = look.build
	var style: String = look.style
	var heavy := int(style in HEAVY)
	var shade: int = look.get("shade", 0)
	var armor: int = gear.armor
	var out := {
		"neck": ["neck/" + b],
		"chest": ["%schest/%s/%s/%d" % [f, b, look.top, shade]],
		"skirt": ["%sskirt/%s/%s/%d" % [f, b, look.skirt, shade]],
		"near_upper": ["upper/" + b], "near_fore": ["fore/" + b], "thigh": ["thigh/" + b], "shin": ["shin/" + b],
		"foot": [("sandal/" if book.packs[VILLAGES[look.faction]].shoe else "foot/") + b],
	}
	if look.get("necklace") and not (armor and heavy):
		out.chest.append("%snecklace/%s/%s" % [f, b, look.necklace])
	if armor:
		out.chest.append("%sarmor/%s/%d/%d" % [f, b, heavy, armor])
	if look.get("armband"):
		out.near_upper.append("%sarmband/%s/%s" % [f, b, look.armband])
	out.near_fore.append("%scuff/%s/%s" % [f, b, look.cuff])
	out.shin.append("%sanklet/%s/%s" % [f, b, look.anklet])
	for pair in [["near_upper", "shoulder"], ["near_fore", "bracer"]]:
		var key := "%s%s/%s/%d/%d" % [f, pair[1], b, heavy, armor]
		if book.pieces.has(key):
			out[pair[0]].append(key)
	if style == "brawler":
		out.near_fore.append("%sfist/%s/%d" % [arms, b, gear.weapon])
	else:
		out["weapon"] = ["%s%s/%d" % [arms, style, gear.weapon]]
	if style == "shield":
		out["shield"] = ["%sboard/%d" % [f, gear.shield]]
	if style == "javelin":
		for key in ["sidearm", "spare1", "spare2"]:
			out[key] = ["%s%s/%d" % [arms, key, gear.weapon]]
	if style == "archer":
		for key in ["quiver", "quiver_empty", "arrow"]:
			out[key] = ["%s%s/%d" % [arms, key, gear.weapon]]
	if look.get("mantle") and not (armor >= 2 and heavy): # it would hide the armor
		out["mantle"] = ["%smantle/%s" % [f, b]]
	if look.get("cape"):
		out["back"] = ["%scape/%s" % [f, b]]
	return out


static func body(look: Dictionary) -> Dictionary:
	var out: Dictionary = (book.builds[look.build] as Dictionary).duplicate()
	var style: String = look.style
	out["style"] = style
	out["tip"] = 8.0
	out["tall"] = look.get("tall", TALL[style])
	var frames: Dictionary = book.frames[VILLAGES[look.get("arms", look.faction)]]
	if frames.has(style):
		out.merge(frames[style][0], true)
	if style == "shield":
		out.merge(book.frames[VILLAGES[look.faction]].board[0], true)
	if style == "javelin":
		out["short"] = frames.sidearm[0].tip
	if look.get("cape"):
		out["hang"] = 0
	return out


## The parts, the frame and the two pictures of one person.
static func dress(look: Dictionary, gear: Dictionary) -> Dictionary:
	open()
	var name_ := str(look) + str(gear)
	if worn.has(name_):
		var kept: Dictionary = worn[name_]
		worn.erase(name_) # the newest is last
		worn[name_] = kept
		return kept
	var pieces: Dictionary = book.pieces
	var cells := [] # [part, layers, left, top, width, height, anchor, bone]
	var wanted := plan(look, gear)
	for part in wanted:
		cells.append(_cell(part, wanted[part]))
	var head := "head/" + str(look.head)
	cells.append(_cell("head_calm", [head]))
	for face in FACES:
		cells.append(_cell("head_" + face, [head, head + "/" + face]))
	cells.sort_custom(func(a, b): return a[5] > b[5])
	const WIDE := 320
	var x := 0
	var y := 0
	var row := 0
	var parts := {}
	for c in cells:
		if x + c[4] > WIDE:
			x = 0
			y += row
			row = 0
		c.append(Vector2i(x, y))
		x += c[4]
		row = maxi(row, c[5])
	var fill := Image.create(WIDE, y + row, false, Image.FORMAT_RGBA8)
	for c in cells:
		var at: Vector2i = c[8]
		for i in c[1].size():
			var p: Array = pieces[c[1][i]]
			var spot := at + Vector2i(roundi(c[6].x - p[4]), roundi(c[6].y - p[5]))
			var from := Rect2i(p[0], p[1], p[2], p[3])
			if c[0].begins_with("head_") and i == 1: # another face takes the place of the calm one
				fill.blit_rect(sheet, from, spot)
			else:
				fill.blend_rect(sheet, from, spot)
		parts[c[0]] = {"size": [c[4] * 6, c[5] * 6], "a": [c[6].x * 6, c[6].y * 6], "b": [(c[6].x + c[7].x) * 6, (c[6].y + c[7].y) * 6],
			"fill": [at.x, at.y], "ink": [at.x * FINE, at.y * FINE]}
	var ink := _outline(fill, FINE)
	var n: Dictionary = parts.neck # runs into the chest without a line
	var open_from := int(n.a[1] / 6 - 4) * FINE
	ink.fill_rect(Rect2i(int(n.ink[0]), int(n.ink[1]) + open_from, int(n.size[0] / 6) * FINE, int(n.size[1] / 6) * FINE - open_from), Color(0, 0, 0, 0))
	parts["far_upper"] = parts.near_upper
	parts["far_fore"] = parts.near_fore
	var made := {"parts": parts, "body": body(look), "fill": ImageTexture.create_from_image(fill), "ink": ImageTexture.create_from_image(ink)}
	worn[name_] = made
	if worn.size() > 40:
		worn.erase(worn.keys()[0])
	return made


static func _cell(part: String, layers: Array) -> Array:
	var box := Rect2()
	for k in layers:
		var p: Array = book.pieces[k]
		var one := Rect2(-roundf(p[4]), -roundf(p[5]), p[2], p[3])
		box = one if box.size == Vector2.ZERO else box.merge(one)
	var first: Array = book.pieces[layers[0]]
	var part_of := Vector2(first[4] - roundf(first[4]), first[5] - roundf(first[5]))
	var bone := Vector2(first[6], first[7]) if first.size() > 6 else Vector2(0, 20 if part == "skirt" else -20)
	return [part, layers, 0, 0, int(box.size.x) + 6, int(box.size.y) + 6, Vector2(3, 3) - box.position + part_of, bone]


## Everything within two pixels of the shape, at a finer grid.
static func _outline(of: Image, fine: int) -> Image:
	var mask := of.duplicate() as Image
	mask.resize(of.get_width() * fine, of.get_height() * fine, Image.INTERPOLATE_NEAREST)
	var ink := Image.create(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGBA8)
	var flat := Image.create(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGBA8)
	flat.fill(INK)
	var all := Rect2i(Vector2i.ZERO, mask.get_size())
	for ring in [[0, 1], [fine, 8], [fine * 2, 20]]:
		for k in ring[1]:
			ink.blit_rect_mask(flat, mask, all, Vector2i((Vector2.from_angle(TAU * k / ring[1]) * ring[0]).round()))
	ink.convert(Image.FORMAT_LA8)
	return ink


## Lays pieces on a picture with a line round them but not between them.
static func _lay(on: Image, keys: Array, at: Vector2, flip := false, dark := false) -> void:
	var size := on.get_size()
	var all := Rect2i(Vector2i.ZERO, size)
	var one := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for k in keys:
		var p: Array = book.pieces[k]
		var from := sheet.get_region(Rect2i(p[0], p[1], p[2], p[3]))
		if flip:
			from.flip_x()
		one.blend_rect(from, Rect2i(0, 0, p[2], p[3]), Vector2i(roundi(at.x - (p[2] - p[4] if flip else p[4])), roundi(at.y - p[5])))
	var flat := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	flat.fill(INK)
	for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		on.blit_rect_mask(flat, one, all, step)
	if dark:
		one.adjust_bcs(0.78, 1, 1)
	on.blend_rect(one, all, Vector2i.ZERO)


## Head and shoulders at the size of the other portraits; every head the same size.
static func bust(look: Dictionary, gear: Dictionary) -> Texture2D:
	open()
	var name_ := str(look) + str(gear.armor)
	if busts.has(name_):
		return busts[name_]
	const N := 44
	var small := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var joint := Vector2(20, 36)
	var frame: Dictionary = book.builds[look.build]
	var wanted := plan(look, gear)
	var hip := joint - Vector2(frame.neck[0], frame.neck[1])
	if wanted.has("back"):
		_lay(small, wanted.back, hip)
	_lay(small, wanted.chest, hip)
	_lay(small, wanted.near_upper, hip + Vector2(frame.near[0], frame.near[1]))
	if wanted.has("mantle"):
		_lay(small, wanted.mantle, hip)
	_lay(small, wanted.neck, joint + Vector2(0, 4))
	var head := "head/%s/small" % look.head
	_lay(small, [head if book.pieces.has(head) else "head/" + str(look.head)], joint)
	var out := ImageTexture.create_from_image(_twice(small))
	busts[name_] = out
	return out


## The four pictures Villager bends into a walk: front, back, side without legs, one leg.
## Returns [texture, plan]. Weapons stay at home.
static func walker(look: Dictionary, gear: Dictionary) -> Array:
	open()
	var name_ := str(look) + str(gear.armor)
	if strolls.has(name_):
		return strolls[name_]
	const W := 120
	const H := 134
	const FLOOR := 128.0
	const BY := 232.0 / H
	var frame: Dictionary = book.builds[look.build]
	var f: String = VILLAGES[look.faction]
	var b: String = look.build
	var wanted := plan(look, gear)
	var hip := FLOOR - 48
	var knee := hip + 24
	var ankle := FLOOR - 7
	var neck := Vector2(frame.neck[0], frame.neck[1])
	var small := "head/%s/%%s" % look.head
	var cells := []
	for back in 2:
		var im := Image.create(W, H, false, Image.FORMAT_RGBA8)
		var apart: float = {"slim": 6.0, "medium": 7.0, "big": 10.0}[b]
		for s in [-1, 1]:
			_lay(im, ["foot_front/" + b], Vector2(60 + s * apart, ankle), s > 0)
			_lay(im, wanted.shin, Vector2(60 + s * apart, knee), s > 0)
			_lay(im, wanted.thigh, Vector2(60 + s * apart, hip + 5), s > 0)
		if wanted.has("back") and not back:
			_lay(im, wanted.back, Vector2(74, hip))
		var out: float = frame.waist + 4.5
		for s in [-1, 1]:
			_lay(im, wanted.near_fore, Vector2(60 + s * (out + 1.5), hip - 19 + frame.upper), s > 0)
			_lay(im, wanted.near_upper, Vector2(60 + s * out, hip - 19), s > 0)
		var chest := ["%s/%s/%s/%s" % [f, "back" if back else "front", b, look.top]]
		if gear.armor:
			chest.append("%s/armor_front/%s/%d/%d" % [f, b, int(look.style in HEAVY), gear.armor])
		_lay(im, ["neck/" + b], Vector2(60, hip + neck.y + 4))
		_lay(im, chest, Vector2(60, hip))
		_lay(im, wanted.skirt, Vector2(60 - (2 if b != "big" else 3), hip))
		if back and wanted.has("back"):
			_lay(im, wanted.back, Vector2(75, hip))
		if back:
			_lay(im, [small % "back"], Vector2(60, hip + neck.y))
		else:
			_lay(im, [small % "front"], Vector2(60, hip + neck.y))
		cells.append(im)
	var side := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var middle := Vector2(60, hip)
	var hang := func(at: Array, dark: bool) -> void:
		var from := middle + Vector2(at[0] * 0.55, at[1])
		_lay(side, wanted.near_fore, from + Vector2(0.5, frame.upper), false, dark)
		_lay(side, wanted.near_upper, from, false, dark)
	hang.call(frame.far, true)
	if wanted.has("back"):
		_lay(side, wanted.back, middle)
	_lay(side, wanted.chest, middle)
	_lay(side, wanted.skirt, middle)
	_lay(side, wanted.neck, middle + neck + Vector2(0, 4))
	_lay(side, ["head/" + str(look.head)] if look.build != "big" else [small % "small"], middle + neck)
	hang.call(frame.near, false)
	if wanted.has("mantle"):
		_lay(side, wanted.mantle, middle)
	cells.append(side)
	var leg := Image.create(W, H, false, Image.FORMAT_RGBA8)
	_lay(leg, wanted.foot, Vector2(60, ankle))
	_lay(leg, wanted.shin, Vector2(60, knee))
	_lay(leg, wanted.thigh, Vector2(60, hip + 5))
	cells.append(leg)
	var whole := Image.create(W * 4, H, false, Image.FORMAT_RGBA8)
	for k in 4:
		whole.blit_rect(cells[k], Rect2i(0, 0, W, H), Vector2i(W * k, 0))
	whole.resize(W * 8, H * 2, Image.INTERPOLATE_NEAREST)
	whole.resize(832, 232, Image.INTERPOLATE_BILINEAR)
	whole.generate_mipmaps()
	var tall := (FLOOR - hip - neck.y + 26) * BY
	var made := [ImageTexture.create_from_image(whole), {"staff": false, "tall": tall, "top": knee * BY, "ankle": [104.0, ankle * BY, 104.0, 94.0, FLOOR * BY, 126.0, FLOOR * BY], "hip": 104.0,
		"size": look.get("tall", TALL[look.style]) * 190.0 / 178.0}]
	strolls[name_] = made
	return made


## Double the pixels but keep slanted edges smooth.
static func _twice(im: Image) -> Image:
	var w := im.get_width()
	var h := im.get_height()
	var out := Image.create(w * 2, h * 2, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var m := im.get_pixel(x, y)
			var t := im.get_pixel(x, maxi(y - 1, 0))
			var l := im.get_pixel(maxi(x - 1, 0), y)
			var r := im.get_pixel(mini(x + 1, w - 1), y)
			var d := im.get_pixel(x, mini(y + 1, h - 1))
			out.set_pixel(x * 2, y * 2, t if t == l and t != r and l != d else m)
			out.set_pixel(x * 2 + 1, y * 2, t if t == r and t != l and r != d else m)
			out.set_pixel(x * 2, y * 2 + 1, d if d == l and d != r and l != t else m)
			out.set_pixel(x * 2 + 1, y * 2 + 1, d if d == r and d != l and r != t else m)
	return out
