extends Node2D
## Paints every body part in its own flat colour, through every move of every
## fighter, so tests/limbs.py can count how much of each one is on show.
## [RANDOM=1] godot --path . res://tests/limbs.tscn -- folder first last

const STEP := 60.0
const CELL := Vector2i(200, 190)
const ACROSS := 10
const IDS := ["far_upper", "far_fore", "far_fist", "near_upper", "near_fore", "near_fist", "far_thigh", "far_shin", "far_foot", "near_thigh", "near_shin", "near_foot", "chest", "head", "weapon", "shield"]
const SHADER := "shader_type canvas_item;
varying flat vec4 id;
void vertex() { id = COLOR; }
void fragment() { COLOR = vec4(id.rgb, step(0.5, texture(TEXTURE, UV).a)); }"


class Marked extends Puppet:
	static func code(part: String) -> Color:
		var n := IDS.find(part) + 1
		return Color8(n * 12, 0, 0)

	func _part(part: String, layer: String, a: Vector2, b: Vector2, tint: Color, stretch: bool) -> void:
		var part_name := part
		if part in ["thigh", "shin", "foot"]:
			part_name = ("near_" if tint.r > 0.95 else "far_") + part
		elif part.begins_with("head_"):
			part_name = "head"
		super(part, layer, a, b, code(part_name) if layer == "fill" else Color.BLACK, stretch)
		if layer == "fill" and part.ends_with("_fore"):
			super._fist(part, a, b, code(part.replace("fore", "fist")))

	func _fist(part: String, elbow: Vector2, hand: Vector2, _tint: Color) -> void:
		super(part, elbow, hand, code(part.replace("fore", "fist")))


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Fighter.data = JSON.parse_string(FileAccess.get_file_as_string("res://art/parts.json"))
	Fighter.open()
	var view := SubViewport.new()
	view.size = Vector2i(CELL.x * ACROSS, CELL.y * ACROSS)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(view)
	var flat := ShaderMaterial.new()
	flat.shader = Shader.new()
	flat.shader.code = SHADER
	var shots := []
	var ids: Array = Fighter.data.bodies.keys()
	ids.sort()
	if OS.has_environment("RANDOM"): # people nobody has ever met, from every village and class
		ids = []
		for n in 400:
			ids.append("new-%d-%s-%d" % [n % 3, Poses.GUARD.keys()[n % 9], 5000 + n])
	for id in ids.slice(int(a[1]), int(a[2])):
		var style: String = _style(id)
		var way := Poses.way_of(id, style)
		var moves := {"guard": 1, "victory": 1}
		for list in [Poses.MOVES[style].keys(), Poses.MOVES[Poses.LIKE.get(style, style)].keys(), Poses.REACTIONS.keys()]:
			for move in list:
				moves[move] = 1
		for move in moves:
			if move in ["guard", "victory"]:
				shots.append([id, move, 0.0])
				continue
			var ms := Poses.start_of(way, move)
			while ms <= Poses.end_of(way, move):
				shots.append([id, move, ms])
				ms += STEP
	var look: bool = a.size() > 3 # the real colours, to judge outlines
	var pixels := ShaderMaterial.new()
	pixels.shader = load("res://scripts/pixel_part.gdshader")
	var cells := []
	for i in ACROSS * ACROSS:
		var cell := Control.new()
		cell.clip_contents = true
		cell.size = CELL
		cell.position = Vector2(CELL.x * (i % ACROSS), CELL.y * (i / ACROSS))
		view.add_child(cell)
		var puppet: Puppet = Puppet.new() if look else Marked.new()
		puppet.material = pixels if look else flat
		cell.add_child(puppet)
		cells.append(puppet)
	var rows := []
	for page in ceili(shots.size() / float(cells.size())):
		for i in cells.size():
			var n: int = page * cells.size() + i
			cells[i].visible = n < shots.size()
			if n < shots.size():
				rows.append(_show(cells[i], shots[n]))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		var file := "%s/%s_%03d" % [a[0], a[1], page]
		if look:
			picture.save_png(file + "_look.png")
			continue
		picture.convert(Image.FORMAT_R8)
		var raw := FileAccess.open(file + ".gz", FileAccess.WRITE)
		raw.store_buffer(picture.get_data().compress(FileAccess.COMPRESSION_GZIP))
		raw.close()
	var out := FileAccess.open("%s/%s.json" % [a[0], a[1]], FileAccess.WRITE)
	out.store_string(JSON.stringify({"ids": IDS, "shots": rows}))
	out.close()
	get_tree().quit()


func _style(id: String) -> String:
	return id.split("-")[2] if id.begins_with("new-") else Fighter.data.bodies[id].style


var dressed := {}


func _show(puppet: Puppet, shot: Array) -> Array:
	if not dressed.has(shot[0]):
		var f := Fighter.new()
		var tier := int(hash(shot[0]) % 4)
		f.setup(shot[0], 1.0, {"weapon": tier, "shield": tier, "armor": tier})
		dressed[shot[0]] = [f.body.duplicate(), f.puppet.parts, f.puppet.sheets, f.puppet.grain]
		f.free()
	var body: Dictionary = dressed[shot[0]][0]
	var style: String = body.style
	var way := Poses.way_of(shot[0], style)
	var p: Dictionary = Poses.guard(way) if shot[1] == "guard" else (Poses.victory(way) if shot[1] == "victory" else Poses.sample(way, shot[1], shot[2]))
	puppet.type = style
	puppet.body = body
	puppet.parts = dressed[shot[0]][1]
	puppet.sheets = dressed[shot[0]][2]
	puppet.grain = dressed[shot[0]][3]
	puppet.held = "" if style == "brawler" or (style == "javelin" and shot[1] in ["cast", "hopCast", "skill"] and shot[2] > 0 and shot[2] < 400) else ("sidearm" if shot[1].begins_with("side") else "weapon")
	puppet.carried = 2
	puppet.pose = p
	for i in 2:
		puppet.ankles[i] = Vector2(p.feet[i], (-1.6 if i == 0 else 1.6) - Puppet.ANKLE - p.air)
	puppet.rotation = -TAU * fmod(p.flip, 1.0)
	puppet.position = Vector2(95, 150) + p.hip - (p.hip as Vector2).rotated(puppet.rotation)
	puppet.queue_redraw()
	var turn := deg_to_rad(p.lean)
	var far: float = Puppet.weapon_hand(p, body, turn).distance_to(Puppet.far_shoulder(p, body, turn)) / (body.upper + body.fore)
	return [shot[0], shot[1], shot[2], p.flat, p.drop, p.spin, far, (p.off as Vector2).length() / (body.upper + body.fore), way]
