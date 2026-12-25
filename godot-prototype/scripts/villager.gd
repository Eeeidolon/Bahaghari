class_name Villager
extends Node2D
## Someone in the village. The node sits on the ground between the feet. There are no
## walking pictures to flip through: one full-size picture per view, bent a little at
## every frame, and in the side view a leg that swings from the hip and bends at the knee
## (parts and joints from tools/make_walkers.py).

const TALL := 64.0 ## how high a grown person stands beside the houses
const CELL := Vector2(208, 232)
const GROUND := 222.0 ## the soles, in a cell
const STANCE := 0.54 ## the part of a stride each foot spends on the ground

static var figures: Dictionary = {}

var id := ""
var worker := false
var title := "" ## for people without a name of their own
var lines := [] ## what they say, when it is not their class speaking
var post := Vector2.INF ## stays here, facing this way, unless spoken to
var pace := 70.0
var velocity := Vector2.ZERO
var view := 0 ## front, back, side
var side := 1.0
var size := 1.0 ## larger indoors
var phase := 0.0 ## of a whole stride: two steps
var going := 0.0 ## 0 standing, 1 walking, and everything between
var reach := 0.0 ## how far a foot goes ahead of the hip, as a part of the height
var busy := 0.0
var clock := randf() * 9.0
var path: PackedVector2Array = []
var state := "stand"
var wait := randf_range(0.5, 5.0)
var friend: Villager
var working := false
var lying := false ## in a bed: only the head shows above the blanket
var pillow := Vector2.ZERO ## the chin, from the foot of the bed
var said := ""
var said_for := 0.0
var stuck := 0.0
var sheet: Texture2D
var plan: Dictionary
var tall := 185.0
var points := PackedVector2Array()
var cuts := PackedVector2Array()
var links := PackedInt32Array()


static func open() -> void:
	if figures.is_empty():
		figures = JSON.parse_string(FileAccess.get_file_as_string("res://art/village/figures.json"))


func setup(who: String, is_worker := false) -> void:
	open()
	id = who
	worker = is_worker
	if People.is_new(who):
		var made := Wardrobe.walker(People.look(who))
		sheet = made[0]
		plan = made[1]
	else:
		plan = figures[who].duplicate()
		if Fighter.data.bodies.has(who):
			plan["size"] = Wardrobe.stature(who, Wardrobe.height(who))
		sheet = load("res://art/village/%s.png" % who)
	tall = plan.tall
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()


func look(at: Vector2) -> void:
	var to := at - position
	if absf(to.x) > absf(to.y) * 0.8:
		view = 2
		side = signf(to.x)
	else:
		view = 0 if to.y >= 0 else 1


## Ground covered in one stride, so that a planted foot stays where it is.
func stride() -> float:
	return 2 * reach / STANCE * TALL * size


func animate(delta: float, moved: Vector2) -> void:
	clock += delta
	said_for = maxf(0, said_for - delta)
	var speed := moved.length() / maxf(delta, 0.0001)
	if speed > 6 * size:
		# Keep the present view on a near-diagonal, so nobody flickers between two.
		var bias := 1.25 if view == 2 else 0.8
		if absf(moved.x) * bias > absf(moved.y):
			view = 2
			side = signf(moved.x)
		else:
			view = 0 if moved.y > 0 else 1
	reach = lerpf(0.17, 0.3, clampf(speed / size / 158.0, 0, 1)) if delta > 0 else maxf(reach, 0.17)
	phase = fposmod(phase + moved.length() / stride(), 1.0)
	going = move_toward(going, clampf(speed / size / 34.0, 0, 1), delta * 5.0)
	busy = move_toward(busy, 1.0 if working else 0.0, delta * 2.5)
	queue_redraw()


# --- Drawing ----------------------------------------------------------------

func _draw() -> void:
	var by: float = TALL * size / 190.0 * plan.get("size", 1.0)
	if lying:
		var part := Rect2(CELL.x / 2 - 0.2 * tall, GROUND - 1.12 * tall, 0.4 * tall, 0.485 * tall)
		var breath := sin(clock * 1.5) * 0.7
		var small := by * 0.86
		draw_texture_rect_region(sheet, Rect2(pillow + Vector2(-0.2 * tall * small, -part.size.y * small * 0.9 + breath), part.size * Vector2(small, small * 0.9)), part)
		return
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.34))
	draw_circle(Vector2.ZERO, 17 * size, Color(0.16, 0.05, 0.08, 0.32))
	draw_set_transform(Vector2.ZERO, 0, Vector2((side if view == 2 else 1.0) * by, by))
	if view == 2:
		_leg(phase + 0.5, -0.055, Color(0.7, 0.66, 0.7))
		_leg(phase, 0.03, Color.WHITE)
		_sheet_of([-0.5, -0.34, -0.2, -0.08, 0.04, 0.16, 0.28, 0.5], [0.0, 0.12, 0.2, 0.28, 0.36, 0.44, 0.52, 0.62, 0.75, 1.0, 1.24], _side_bend)
	else:
		_sheet_of([-0.56, -0.26, -0.18, -0.15, -0.12, -0.0001], [0.0, 0.05, 0.1, 0.16, 0.24, 0.32, 0.4, 0.5, 0.62, 0.8, 1.24], _front_bend)
		_sheet_of([0.0001, 0.12, 0.15, 0.18, 0.26, 0.56], [0.0, 0.05, 0.1, 0.16, 0.24, 0.32, 0.4, 0.5, 0.62, 0.8, 1.24], _front_bend)


## The picture of this view on a net of points, each moved by `bend`. Columns and rows
## are parts of the height, from the middle and from the ground.
func _sheet_of(columns: Array, rows: Array, bend: Callable) -> void:
	points.clear()
	cuts.clear()
	links.clear()
	var wide := columns.size()
	for r in rows.size():
		for c in wide:
			var at := Vector2(clampf(columns[c] * tall, -CELL.x / 2, CELL.x / 2), maxf(-rows[r] * tall, -GROUND) if r else CELL.y - GROUND)
			points.append(at + bend.call(columns[c], rows[r]))
			cuts.append(Vector2((at.x + CELL.x / 2 + CELL.x * view) / (CELL.x * 4), (at.y + GROUND) / CELL.y))
	_link(rows.size(), wide)
	_put(Color.WHITE)


func _link(high: int, wide: int) -> void:
	for r in high - 1:
		for c in wide - 1:
			var k := r * wide + c
			links.append_array([k, k + 1, k + wide, k + 1, k + wide + 1, k + wide])


func _put(color: Color) -> void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), links, points, PackedColorArray([color]), cuts, PackedInt32Array(), PackedFloat32Array(), sheet.get_rid())


## The body rises over the planted leg and sinks as the feet part.
func _bob() -> float:
	return (cos(phase * TAU * 2) * 0.5 + 0.5) * 0.017 * tall * going * (reach / 0.23)


func _front_bend(x: float, h: float) -> Vector2:
	var out := Vector2.ZERO
	var beat := phase * TAU + (PI if x > 0 else 0.0)
	var up := smoothstep(0.1, 0.3, h) # legs below, body above
	out.y += _bob() * up
	# A foot comes off the ground, the shin folding up under the hem.
	var foot := 1.0 - (smoothstep(0.12, 0.15, absf(x)) if plan.staff else smoothstep(0.18, 0.26, absf(x)))
	var lift := maxf(0, sin(beat)) * 0.07 - maxf(0, cos(beat)) * 0.012
	out.y -= lift * tall * going * foot * (1.0 - smoothstep(0.0, 0.27, h))
	out.x -= signf(x) * maxf(0, sin(beat)) * 0.012 * tall * going * foot * (1.0 - smoothstep(0.0, 0.27, h))
	# Weight goes from foot to foot, and arms swing against the legs.
	out.x += sin(phase * TAU) * 0.011 * tall * going * up * (1 - 0.4 * smoothstep(0.6, 1.0, h))
	if not plan.staff:
		var arm := smoothstep(0.1, 0.18, absf(x)) * smoothstep(0.24, 0.34, h) * (1 - smoothstep(0.42, 0.66, h))
		out.y += sin(beat) * 0.03 * tall * going * arm
		out.y += sin(clock * 5.0 + (PI if x > 0 else 0.0)) * 0.03 * tall * busy * arm
	out.y -= sin(clock * 2.6) * 0.006 * tall * (1 - going) * smoothstep(0.3, 0.7, h)
	return out


func _side_bend(x: float, h: float) -> Vector2:
	var out := Vector2(0, _bob())
	if not plan.staff:
		out.x += 0.05 * tall * going * (reach - 0.12) * 4 * maxf(0, h - 0.3) # leaning into it
		# The near arm swings against the near leg, taking the cloth with it.
		var arm := smoothstep(0.2, 0.36, h) * (1 - smoothstep(0.4, 0.68, h)) * (1 - smoothstep(0.08, 0.3, absf(x - 0.02)))
		out.x -= cos(phase * TAU) * 0.055 * tall * going * arm
		out.y -= absf(cos(phase * TAU)) * 0.008 * tall * going * arm
		# At work: bent forward, one hand busy.
		out.x += busy * tall * (0.16 * smoothstep(0.35, 1.0, h) + (0.05 + sin(clock * 4.4) * 0.05) * arm)
		out.y += busy * tall * (0.05 * smoothstep(0.35, 1.0, h) + (sin(clock * 4.4 + 1.2) * 0.03) * arm)
	# Capes, hair and hems trail a little behind.
	var loose := smoothstep(0.1, 0.4, -x) * (1 - smoothstep(0.5, 1.1, h))
	out += Vector2(-0.02 * going + sin(phase * TAU * 2 - 1.2) * 0.012 * going + sin(clock * 1.7) * 0.004, sin(phase * TAU * 2 - 2.0) * 0.012 * going) * tall * loose
	out.y -= sin(clock * 2.6) * 0.006 * tall * (1 - going) * smoothstep(0.4, 0.7, h)
	return out


## One leg from hip to toe. `at` is its place in the stride, `rest` where the foot is
## when standing still.
func _leg(at: float, rest: float, color: Color) -> void:
	var t := fposmod(at, 1.0)
	var ahead := 0.0
	var lift := 0.0
	var tip := 0.0 ## toes down is positive
	if t < STANCE: # planted, the body passing over it
		var s := t / STANCE
		ahead = 1 - 2 * s
		tip = -0.32 * (1 - smoothstep(0.0, 0.22, s)) + 0.6 * smoothstep(0.7, 1.0, s)
	else:
		var s := (t - STANCE) / (1 - STANCE)
		ahead = -cos(s * PI)
		lift = sin(s * PI) * 0.075
		tip = lerpf(0.6, -0.32, smoothstep(0.0, 0.8, s))
	ahead = lerpf(rest, ahead * reach, going)
	lift *= going * reach / 0.23
	tip *= going * minf(1, reach / 0.23)
	var joint: Array = plan.ankle ## ankle, shin x at the top, heel, toe
	var ankle := Vector2(joint[0], joint[1])
	var heel := Vector2(joint[3], joint[4]) - ankle
	var toe := Vector2(joint[5], joint[6]) - ankle
	tip -= clampf((toe - heel).angle(), -0.6, 0.6) # as if it had been drawn flat
	var hip := Vector2(plan.hip - CELL.x / 2, -0.4 * tall + _bob())
	var foot := Vector2(hip.x + ahead * tall, -lift * tall - maxf(heel.rotated(tip).y, toe.rotated(tip).y))
	var whole := 0.4 * tall - (GROUND - ankle.y)
	var gap := hip - foot
	var knee := sqrt(maxf(0, whole * whole - gap.length_squared())) * 0.5
	var forward := gap.normalized().orthogonal()
	if forward.x < 0:
		forward = -forward
	var top: float = plan.top ## where the drawn shin begins; above it only thigh, under the cloth
	var lean := atan2(joint[2] - joint[0], ankle.y - top)
	points.clear()
	cuts.clear()
	links.clear()
	var steps := 9
	for k in steps + 2:
		var y := lerpf(ankle.y - whole, ankle.y, sqrt(float(k) / steps)) if k <= steps else CELL.y
		var middle: float = ankle.x + (joint[2] - joint[0]) * clampf((ankle.y - y) / maxf(1, ankle.y - top), 0, 1)
		var u := (ankle.y - y) / whole
		for edge in [-42.0, 62.0]:
			var p: Vector2
			if k > steps:
				p = foot + (Vector2(ankle.x + edge, y) - ankle).rotated(tip)
			else:
				var bow := 4 * u * (1 - u)
				var along := gap + forward * knee * 4 * (1 - 2 * u)
				var turn := along.angle() + PI / 2 - lean * (1 - smoothstep(0.5, 0.9, u))
				turn = lerp_angle(tip, turn, smoothstep(0.0, 0.15, u))
				p = foot + gap * u + forward * knee * bow + Vector2(edge, 0).rotated(turn)
			points.append(p)
			cuts.append(Vector2((middle * float(k <= steps) + ankle.x * float(k > steps) + edge + CELL.x * 3) / (CELL.x * 4), y / CELL.y))
	_link(steps + 2, 2)
	_put(color)
