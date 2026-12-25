class_name Wardrobe
extends RefCounted
## What everyone is drawn with. The 57 known people are cut from their own sprites
## (tools/cut_parts.py). A random mandirigma is mixed from the same cuts: the head of one,
## the body of another, the skirt and legs of a third and the weapon of a fourth, all from
## one village. Nothing is drawn anew, so the art style cannot change.

const VILLAGES := ["olive-rattan", "indigo-clay", "rust-sand"]
const TIERS := ["Plain", "Fine", "Master", "Heirloom"]
const TALL := {"heavy": 1.15, "shield": 1.03, "brawler": 1.02, "blade": 1.01, "javelin": 1.0, "spear": 1.0, "staff": 0.99, "archer": 0.99, "skirmisher": 0.98}
## The known Heavy Fighters stand a head above the rest. Their sprites are not equally tall, so
## each has a size of their own: in the arena, and in the village.
const HEAVIES := {"olive-rattan-heavy-a": [1.13, 1.23], "olive-rattan-heavy-b": [1.15, 1.25], "indigo-clay-heavy-a": [1.19, 1.25], "indigo-clay-heavy-b": [1.24, 1.21],
	"rust-sand-heavy-a": [1.2, 1.23], "rust-sand-heavy-b": [1.15, 1.17]}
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
	if HEAVIES.has(who):
		body["tall"] = HEAVIES[who][0]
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
	body["tall"] = look.tall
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
	if chins.is_empty():
		Villager.open()
		chins = JSON.parse_string(FileAccess.get_file_as_string("res://art/village/heads.json"))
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
	plan["size"] = plan.get("size", 1.0) * look.tall
	var made := [ImageTexture.create_from_image(out), plan]
	strolls[name_] = made
	return made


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
	busts[name_] = ImageTexture.create_from_image(cut)
	return busts[name_]
