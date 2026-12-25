class_name Wardrobe
extends RefCounted
## What everyone is drawn with. The 57 known people are cut from their own sprites
## (tools/cut_parts.py). A random mandirigma is mixed from the same cuts: the head of one,
## the body of another, the skirt and legs of a third and the weapon of a fourth, all from
## one village. Nothing is drawn anew, so the art style cannot change.

const VILLAGES := ["olive-rattan", "indigo-clay", "rust-sand"]
const TIERS := ["Plain", "Fine", "Master", "Heirloom"]
## Height next to the others, measured on the body and not guessed from the class: Heavy
## Fighters stand well above everyone, the rest differ a little.
const TALL := {"heavy": 1.2, "shield": 1.015, "brawler": 1.01, "blade": 1.005, "javelin": 1.0, "spear": 1.0, "staff": 0.995, "archer": 0.995, "skirmisher": 0.985, "datu": 1.03}
const HEIGHT := 98.0 ## from the ground to the top of the head for someone of height 1, in art pixels
const HIP := 45.0
## From the neck joint to the top of the head, without knots, fans and hats.
const CROWN := {"olive-rattan-blade-a": 29, "olive-rattan-blade-b": 28, "olive-rattan-spear-a": 24, "olive-rattan-spear-b": 22, "olive-rattan-shield-a": 26,
	"olive-rattan-shield-b": 25, "olive-rattan-skirmisher-a": 29, "olive-rattan-skirmisher-b": 29, "olive-rattan-heavy-a": 27, "olive-rattan-heavy-b": 29,
	"olive-rattan-brawler-a": 32, "olive-rattan-brawler-b": 29, "olive-rattan-staff-a": 22, "olive-rattan-staff-b": 24, "olive-rattan-archer-a": 26,
	"olive-rattan-archer-b": 28, "olive-rattan-javelin-a": 25, "olive-rattan-javelin-b": 28, "datu-0": 23, "indigo-clay-blade-a": 29,
	"indigo-clay-blade-b": 27, "indigo-clay-spear-a": 24, "indigo-clay-spear-b": 23, "indigo-clay-shield-a": 24, "indigo-clay-shield-b": 27,
	"indigo-clay-skirmisher-a": 28, "indigo-clay-skirmisher-b": 26, "indigo-clay-heavy-a": 27, "indigo-clay-heavy-b": 27, "indigo-clay-brawler-a": 26,
	"indigo-clay-brawler-b": 27, "indigo-clay-staff-a": 29, "indigo-clay-staff-b": 24, "indigo-clay-archer-a": 26, "indigo-clay-archer-b": 27,
	"indigo-clay-javelin-a": 26, "indigo-clay-javelin-b": 28, "datu-1": 30, "rust-sand-blade-a": 21, "rust-sand-blade-b": 28,
	"rust-sand-spear-a": 23, "rust-sand-spear-b": 20, "rust-sand-shield-a": 24, "rust-sand-shield-b": 29, "rust-sand-skirmisher-a": 24,
	"rust-sand-skirmisher-b": 20, "rust-sand-heavy-a": 25, "rust-sand-heavy-b": 24, "rust-sand-brawler-a": 25, "rust-sand-brawler-b": 25,
	"rust-sand-staff-a": 19, "rust-sand-staff-b": 21, "rust-sand-archer-a": 25, "rust-sand-archer-b": 28, "rust-sand-javelin-a": 24,
	"rust-sand-javelin-b": 25, "datu-2": 26}
const WOMEN := ["olive-rattan-spear-b", "olive-rattan-shield-a", "olive-rattan-skirmisher-a", "olive-rattan-skirmisher-b", "olive-rattan-heavy-b", "olive-rattan-brawler-a", "olive-rattan-staff-b", "olive-rattan-archer-a", "olive-rattan-javelin-a",
	"indigo-clay-blade-a", "indigo-clay-blade-b", "indigo-clay-shield-b", "indigo-clay-skirmisher-b", "indigo-clay-heavy-b", "indigo-clay-staff-a", "indigo-clay-archer-a",
	"rust-sand-blade-b", "rust-sand-shield-a", "rust-sand-shield-b", "rust-sand-brawler-a", "rust-sand-brawler-b", "rust-sand-archer-b", "rust-sand-javelin-a"]
const HATS := ["indigo-clay-archer-a", "olive-rattan-javelin-b"] ## in the way of a bow string
const BIG := ["olive-rattan-shield-b", "olive-rattan-brawler-b", "olive-rattan-heavy-a", "olive-rattan-heavy-b", "indigo-clay-shield-a", "indigo-clay-brawler-a", "indigo-clay-heavy-a", "indigo-clay-heavy-b", "rust-sand-heavy-a", "rust-sand-heavy-b"]
## Which of the four a part comes from.
const HEAD := ["head", "neck", "tails"]
const LEGS := ["skirt", "thigh", "shin", "foot"]
const ARMS := ["weapon", "sidearm", "spare", "shield", "quiver", "arrow"]


## The parts, the frame and the picture of one person.
static func dress(who: String) -> Dictionary:
	Fighter.open()
	if People.is_new(who):
		return mix(People.look(who))
	var body: Dictionary = Fighter.data.bodies[who].duplicate(true)
	# The 57 keep the differences they were drawn with, only much smaller.
	body["tall"] = height(who) * HEIGHT / (HIP - body.neck[1] + CROWN[who])
	return {"parts": Fighter.data.parts[who], "body": body, "sheet": picture(who)}


static func picture(who: String) -> Texture2D:
	return load("res://art/%s_parts.png" % who)


## Which cut a part is taken from.
static func source(part: String, look: Dictionary) -> String:
	for pair in [[HEAD, look.head], [LEGS, look.legs], [ARMS, look.arms]]:
		if pair[0].any(func(p): return part.begins_with(p)):
			return pair[1]
	return look.fore if part.ends_with("_fore") else look.body


static func mix(look: Dictionary) -> Dictionary:
	var frames: Dictionary = Fighter.data.bodies
	var all: Dictionary = Fighter.data.parts
	var body: Dictionary = frames[look.body].duplicate(true)
	for key in ["style", "tip", "edge", "string", "shield", "carry", "short", "tail"]:
		body.erase(key)
		if key != "tail" and frames[look.arms].has(key):
			body[key] = frames[look.arms][key]
	body["fore"] = frames[look.fore].fore
	body["tall"] = look.tall * HEIGHT / (HIP - body.neck[1] + CROWN[look.head] * look.grow)
	var tail: Dictionary = frames[look.head].get("tail", {})
	if tail.get("on", "") == "head": # a braid belongs to the head, a scarf to its own chest
		body["tail"] = tail.duplicate()
	var parts := {}
	for owner in [look.head, look.body, look.legs, look.fore, look.arms]:
		for part in all[owner]:
			if parts.has(part) or source(part, look) != owner or part == "tails" and not body.has("tail"):
				continue
			var one: Dictionary = all[owner][part].duplicate()
			one["sheet"] = picture(owner)
			if part.begins_with("head") or part == "tails":
				one["grow"] = look.grow
			parts[part] = one
	return {"parts": parts, "body": body, "sheet": picture(look.body)}


# --- The village and the portraits -------------------------------------------

## Village figures whose hair hides too much of them to wear another head.
const HAIRY := ["olive-rattan-spear-b", "olive-rattan-staff-a", "olive-rattan-skirmisher-b", "olive-rattan-javelin-a", "olive-rattan-heavy-b", "indigo-clay-heavy-a", "indigo-clay-staff-a", "indigo-clay-archer-a",
	"rust-sand-blade-b", "rust-sand-shield-b", "rust-sand-heavy-a", "rust-sand-brawler-b", "rust-sand-staff-b"]
const CELL := Vector2i(208, 125) ## the part of a village cell where heads are

static var chins := {}
static var images := {} ## pictures as Image, small ones only
static var strolls := {}
static var busts := {}
static var fronts := {}


static func image(path: String) -> Image:
	if not images.has(path):
		var im := (load("res://art/%s.png" % path) as Texture2D).get_image()
		if im.is_compressed():
			im.decompress()
		im.clear_mipmaps()
		im.convert(Image.FORMAT_RGBA8)
		images[path] = im
	return images[path]


## A village figure of the right class with the right head: [picture, joints] for Villager.
static func walker(look: Dictionary) -> Array:
	var name_ := str(look)
	if strolls.has(name_):
		return strolls[name_]
	Villager.open()
	_measure()
	var other: String = look.arms.left(-1) + ("b" if look.arms.ends_with("a") else "a")
	var from: String = other if look.arms in HAIRY else look.arms
	if (from in WOMEN) != (look.body in WOMEN) and not other in HAIRY and (other in WOMEN) == (look.body in WOMEN):
		from = other
	var bare := "village/%s_bare" % from
	var out := image(bare if ResourceLoader.exists("res://art/%s.png" % bare) else "village/" + from).duplicate() as Image
	var heads := image("village/" + look.head)
	var mine: Dictionary = chins[from]
	var theirs: Dictionary = chins[look.head]
	for view in 3:
		var cell := Vector2i(view * CELL.x, 0)
		var alone := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
		alone.blit_rect_mask(heads, _over(heads.get_size(), "village/heads", theirs.at, cell), Rect2i(cell, CELL), Vector2i.ZERO)
		out.blit_rect_mask(Image.create(out.get_width(), out.get_height(), false, Image.FORMAT_RGBA8), _over(out.get_size(), "village/bodies", mine.at, cell), Rect2i(cell, CELL), cell)
		var shift := Vector2i(roundi(mine.chin[view][0] - theirs.chin[view][0]), int(mine.chin[view][1] - theirs.chin[view][1]))
		out.blend_rect(alone, Rect2i(Vector2i.ZERO, CELL), cell + shift)
	var front := Image.create(CELL.x, 232, false, Image.FORMAT_RGBA8)
	front.blit_rect(out, Rect2i(0, 0, CELL.x, 232), Vector2i.ZERO)
	fronts[name_] = front
	var chin := Vector2(mine.chin[0][0], mine.chin[0][1])
	fronts[name_ + "at"] = {"chin": chin, "unit": theirs.unit, "top": theirs.top + chin.y - theirs.chin[0][1]}
	out.generate_mipmaps()
	var plan: Dictionary = Villager.figures[from].duplicate()
	plan["size"] = stature(from, look.tall)
	var made := [ImageTexture.create_from_image(out), plan]
	strolls[name_] = made
	return made


static func _measure() -> void:
	if chins.is_empty():
		chins = JSON.parse_string(FileAccess.get_file_as_string("res://art/village/heads.json"))


## How much larger to draw a village figure, so that people are as tall there as in the arena.
static func stature(who: String, height: float) -> float:
	_measure()
	if not chins.has(who): # the Datus
		return 1.0
	return height * 182.0 / (Villager.GROUND - chins[who].chin[0][1] + 45.0)


## How tall one of the 57 is next to the others.
static func height(who: String) -> float:
	var natural: float = HIP - Fighter.data.bodies[who].neck[1] + CROWN[who]
	return TALL[Fighter.data.bodies[who].style] * clampf(natural / 97.0, 0.98, 1.02)


## A mask as large as the picture it is for, as Image wants it.
static func _over(size: Vector2i, sheet: String, at: Array, cell: Vector2i) -> Image:
	var mask := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	mask.blit_rect(image(sheet), Rect2i(Vector2i(int(at[0]), int(at[1])) + cell, CELL), cell)
	return mask


## Head and shoulders from the front, every face the same size as in the other portraits.
static func bust(look: Dictionary) -> Texture2D:
	var name_ := str(look)
	if busts.has(name_):
		return busts[name_]
	const N := 88
	walker(look) # leaves its picture in `fronts`
	var front: Image = fronts[name_]
	var it: Dictionary = fronts[name_ + "at"]
	var unit: float = it.unit
	var line := clampf((it.chin.y - it.top) / unit + 3, 67, 82) # tall hair moves the face down a little
	var wide := roundi(N * unit)
	var cut := Image.create(wide, wide, false, Image.FORMAT_RGBA8)
	cut.blit_rect(front, Rect2i(roundi(it.chin.x - wide / 2.0), roundi(it.chin.y - line * unit), wide, wide), Vector2i.ZERO)
	cut.resize(N, N, Image.INTERPOLATE_LANCZOS)
	for y in N:
		for x in N:
			var c := cut.get_pixel(x, y)
			c.a = 1.0 if c.a > 0.5 else 0.0
			cut.set_pixel(x, y, c)
	for side in [0, N - 1]: # no slivers of a staff or a bow at the edge
		var runs := {}
		for y in N:
			var run := 0
			while run < 14 and cut.get_pixel(absi(side - run), y).a > 0:
				run += 1
			if run > 0 and run < 14:
				runs[y] = run
		var wide_ones := runs.values().filter(func(run): return run > 8).size()
		for y in runs if wide_ones * 2 < runs.size() else {}:
			for x in runs[y]:
				cut.set_pixel(absi(side - x), y, Color(0, 0, 0, 0))
	_tidy(cut)
	busts[name_] = ImageTexture.create_from_image(cut)
	return busts[name_]


## Takes away what hangs in the air: only the largest piece of the picture stays.
static func _tidy(im: Image) -> void:
	var size := im.get_size()
	var seen := {}
	var pieces := []
	for y in size.y:
		for x in size.x:
			var first := Vector2i(x, y)
			if seen.has(first) or im.get_pixelv(first).a == 0:
				continue
			seen[first] = true
			var piece := [first]
			var k := 0
			while k < piece.size():
				for step in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var at: Vector2i = piece[k] + step
					if Rect2i(Vector2i.ZERO, size).has_point(at) and not seen.has(at) and im.get_pixelv(at).a > 0:
						seen[at] = true
						piece.append(at)
				k += 1
			pieces.append(piece)
	pieces.sort_custom(func(a, b): return a.size() > b.size())
	for piece in pieces.slice(1):
		for at in piece:
			im.set_pixelv(at, Color(0, 0, 0, 0))
