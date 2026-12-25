class_name Arena
extends Node2D
## The ring and its crowd, painted on the same pixel grid as the fighters.
## Villagers watch, clap at good blows and leap up when somebody falls.

const GRID := Vector2i(960, 640)
const STEP := 1.0 / 12.0 ## the crowd and flags move on twelve pictures a second, like hand-drawn sprites
const WAVES := 16
const CLOTHS := {"rust": [Color("d8492a"), Color("a93220"), Color("6d1c17")], "cream": [Color("ecd092"), Color("c39a59"), Color("7d5a34")]}

var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/crowd.json"))
var back: Texture2D = load("res://art/arena_back.png")
var front: Texture2D = load("res://art/arena_front.png")
var sheet: Texture2D = load("res://art/crowd.png")
var near: Texture2D = load("res://art/crowd_near.png")
var banners := {}
var people: Array = []
var rows := 2
var events: Array = [] ## what the crowd has seen: clock, place, strength, how long it lasts
var clock := 0.0
var watching := 480.0 ## where the fight is, in art pixels
var _view := SubViewport.new()
var _canvas := Node2D.new()
var _wait := 0.0


func _ready() -> void:
	_view.size = GRID
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_view)
	_canvas.draw.connect(_paint)
	_view.add_child(_canvas)
	var picture := Sprite2D.new()
	var shown := ShaderMaterial.new()
	shown.shader = load("res://scripts/pixel_show.gdshader")
	shown.set_shader_parameter("picture", _view.get_texture())
	picture.texture = _view.get_texture()
	picture.material = shown
	picture.centered = false
	picture.scale = Vector2.ONE * Fighter.ART
	add_child(picture)
	for cloth in CLOTHS:
		banners[cloth] = _weave(CLOTHS[cloth])
	_seat()


## At the harvest nobody stays home.
func fill(more: bool) -> void:
	if (rows == 3) != more:
		rows = 3 if more else 2
		_seat()


## Two rows stand along the fence, the rear one a little higher and in between.
func _seat() -> void:
	people = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var bag: Array = []
	for row in rows:
		var left: float = [17.0, 2.0, 24.0][row]
		for rail in look.rails:
			for k in range(1, rail.size()):
				var a := Vector2(rail[k - 1][0], rail[k - 1][1])
				var b := Vector2(rail[k][0], rail[k][1])
				var side := a.x if b.y > a.y else b.x
				var steep := absf(b.y - a.y) > absf(b.x - a.x) * 1.4
				var gap := 38.0 if steep else 31.0
				var at := left
				while at < a.distance_to(b):
					if bag.is_empty():
						bag = range(look.people)
						for i in range(bag.size() - 1, 0, -1): # shuffle with our own dice
							var j := dice.randi_range(0, i)
							var kept: int = bag[i]
							bag[i] = bag[j]
							bag[j] = kept
					var spot := a.lerp(b, at / a.distance_to(b))
					var out := Vector2(0, (0 if rail[0][1] == 129 else -6) - row * 8)
					if steep:
						out = Vector2((-1 if side < 480 else 1) * (11 + row * 20), 10 - row * 6)
					people.append({"who": bag.pop_back(), "at": (spot + out + Vector2(dice.randf_range(-2, 2), dice.randf_range(-1, 2))).round(),
						"row": row, "phase": dice.randf() * TAU, "pace": dice.randf_range(1.5, 2.4), "calm": dice.randf_range(0.12, 0.8), "facing": 1.0})
					at += gap * dice.randf_range(0.9, 1.12)
				left = at - a.distance_to(b)
	people.sort_custom(func(p, q): return p.at.y - p.row * 40 < q.at.y - q.row * 40)


func clear() -> void:
	events.clear()


## Something worth cheering: strength 0..1 at a place in the arena.
func cheer(place: Vector2, strength: float, lasts := 0.9) -> void:
	events.append({"t": clock, "at": place / Fighter.ART, "strength": strength, "lasts": lasts})
	if events.size() > 8:
		events.pop_front()


func advance(delta: float, middle: float) -> void:
	clock += delta
	watching = middle / Fighter.ART
	_wait -= delta
	if _wait <= 0:
		_wait = STEP
		_canvas.queue_redraw()
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## How moved one villager is now. News travels, so a cheer runs along the fence.
func thrill(p: Dictionary) -> float:
	var most := 0.0
	for e in events:
		var age: float = clock - e.t - (p.at as Vector2).distance_to(e.at) / 1500.0 - p.calm * 0.12
		if age > 0:
			most = maxf(most, e.strength * clampf(1.0 - (age - e.lasts) / 0.7, 0, 1))
	return most


## Picture and lift of one villager.
func act(p: Dictionary) -> Array:
	var t: float = clock * p.pace + p.phase
	var moved := thrill(p)
	if moved > 0.3 + p.calm * 0.6: # up on their toes with both arms in the air
		var beat := fposmod(t * 1.5, 1.0)
		return [4 if beat < 0.5 else 5, roundf((2.0 if p.get("row", 0) else 5.0) * absf(sin(beat * PI)))]
	if moved > p.calm * 0.42: # clapping
		return [2 if fposmod(t * 2.0, 1.0) < 0.5 else 3, 1.0 if fposmod(t, 1.0) < 0.5 else 0.0]
	if p.calm < 0.2 and fposmod(t * 0.13, 1.0) < 0.25: # some clap along between the blows
		return [2 if fposmod(t * 1.6, 1.0) < 0.5 else 3, 0.0]
	return [1 if fposmod(t * 0.45, 1.0) < 0.05 else 0, 1.0 if sin(t) > 0.2 else 0.0]


func _paint() -> void:
	_canvas.draw_texture(back, Vector2.ZERO)
	_glints()
	var cell := Vector2(look.cell[0], look.cell[1])
	for p in people:
		if absf(watching - p.at.x) > 14: # turn round only once the fight has clearly passed
			p.facing = signf(watching - p.at.x)
		var now := act(p)
		var sway := roundf(sin(clock * p.pace * 0.5 + p.phase) * 1.2)
		_canvas.draw_set_transform(p.at + Vector2(sway, -now[1]), 0, Vector2(p.facing, 1))
		var tint := Color(0.46, 0.45, 0.56) if p.row == 2 else Color(0.62, 0.62, 0.72) if p.row else Color(1.28, 1.24, 1.18)
		_canvas.draw_texture_rect_region(sheet, Rect2(-Vector2(look.foot[0], look.foot[1]), cell), Rect2(Vector2(now[0], p.who) * cell, cell), tint)
	_canvas.draw_set_transform(Vector2.ZERO)
	_canvas.draw_texture(front, Vector2.ZERO)
	for i in look.near.size(): # the bottom row, seen from behind
		var n: Array = look.near[i]
		var p := {"at": Vector2(n[0] + n[2] / 2.0, n[1]), "calm": 0.15 + 0.6 * fposmod(i * 0.37, 1.0), "pace": 1.6 + 0.7 * fposmod(i * 0.61, 1.0), "phase": i * 2.1}
		var now := act(p)
		_canvas.draw_texture_rect_region(near, Rect2(n[0], n[1] - now[1], n[2], n[3]), Rect2(n[4], 0, n[2], n[3]))
	for f in look.flags:
		var n := int(fposmod((clock * 4.2 + f[0] * 0.37) / TAU, 1.0) * WAVES)
		_canvas.draw_texture_rect_region(banners[f[2]], Rect2(f[0] + 1, f[1] - 5, 24, 48), Rect2(n * 24, 0, 24, 48))


## A long village banner in sixteen pictures of one wave, painted once at the start.
func _weave(tones: Array) -> ImageTexture:
	var im := Image.create_empty(WAVES * 24, 48, false, Image.FORMAT_RGBA8)
	for n in WAVES:
		for ink in [true, false]:
			for x in 20:
				var free := x / 19.0
				var turn := TAU * n / WAVES - x * 0.42
				var fold := cos(turn)
				var tall := int(roundf(34 - absf(free - 0.5) * 6 - (7.0 if x > 14 else 0.0) * (x - 14) / 5.0))
				var at := Vector2i(n * 24 + 2 + x, 5 + int(roundf(sin(turn) * 2.6 * free + free * 3)))
				if ink:
					im.fill_rect(Rect2i(at - Vector2i.ONE, Vector2i(3, tall + 2)), Color("080608"))
					continue
				im.fill_rect(Rect2i(at, Vector2i(1, tall)), tones[0 if fold > 0.35 else (1 if fold > -0.55 else 2)])
				var band: Color = tones[2 if fold > -0.55 else 1]
				for stripe in [[5, 2], [14 + absi(x % 8 - 4), 3], [tall - 6, 2]]:
					im.fill_rect(Rect2i(at + Vector2i(0, stripe[0]), Vector2i(1, stripe[1])), band)
	return ImageTexture.create_from_image(im)


## Light on the river.
func _glints() -> void:
	for i in 26:
		var spot := Vector2(596 + fposmod(i * 83.7, 180), 22 + fposmod(i * 31.3, 66))
		var on := sin(clock * (0.9 + i % 5 * 0.23) + i * 1.9)
		if on > 0.35 and back_is_water(spot):
			_canvas.draw_rect(Rect2(spot.floor(), Vector2(3 + i % 4, 1)), Color("bfe0d8") if on > 0.75 else Color("6fa9ab"))


var _pixels: Image
func back_is_water(spot: Vector2) -> bool:
	if not _pixels:
		_pixels = back.get_image()
	var c := _pixels.get_pixelv(Vector2i(spot))
	return c.b > c.r * 1.15 and c.b > 0.25
