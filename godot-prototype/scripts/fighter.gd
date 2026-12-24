class_name Fighter
extends Node2D
## Draws one fighter as a jointed puppet from the parts in tools/draw_parts.py.
## The node sits on the ground between the feet; +x is always "forward".

const ART := 2.4 ## arena pixels per drawing unit
const ORIGINAL_ART := 2.56 ## the live game draws its sprites at this size
const TEXEL := 1.0 / 6.0 ## parts are stored at 6x
const FAR := Color(0.76, 0.73, 0.76)
const THIGH := 25.0
const SHIN := 23.0
const ANKLE := 7.0
const BODY := {
	"blade": {"near": Vector2(-12.5, -21), "far": Vector2(11.5, -21.5), "neck": Vector2(1.5, -31.5), "upper": 18.0, "fore": 17.4, "tip": 47.0},
	"spear": {"near": Vector2(-9.5, -19), "far": Vector2(9, -19.5), "neck": Vector2(0.6, -29.5), "upper": 18.0, "fore": 17.4, "tip": 122.0},
}

static var data: Dictionary = {}

var type := "blade"
var facing := 1.0
var parts: Dictionary
var body: Dictionary
var atlas: Texture2D
var original: Texture2D
var show_original := false
var original_pose := 0
var pose: Dictionary
var flash := 0.0
var trail: Array = [] ## pairs of arena points: tip and mid-weapon
var trail_alpha := 0.0
var feet := [Vector2.ZERO, Vector2.ZERO] ## planted places in arena space
var swing := [null, null]
var velocity := Vector2.ZERO
var settle := 0.0
var clock := 0.0
var cloth := 0.0
var cloth_speed := 0.0
var _old_pose := 0
var _old_mix := 1.0


func setup(fighter_type: String, side: float) -> void:
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string("res://art/parts.json"))
	type = fighter_type
	facing = side
	parts = data.parts[type]
	body = BODY[type]
	atlas = load("res://art/%s_parts.png" % type)
	original = load("res://art/%s_original.png" % type)
	pose = Poses.guard(type)


func plant() -> void:
	for i in 2:
		feet[i] = _home(i)
		swing[i] = null


func _home(i: int) -> Vector2:
	return position + Vector2(facing * pose.feet[i], -1.6 if i == 0 else 1.6) * ART


## Feet stay planted on the ground and only travel by stepping.
func animate(delta: float, next_position: Vector2) -> void:
	if delta <= 0:
		return
	var v := (next_position - position) / delta
	velocity = velocity.lerp(v, 1.0 - exp(-delta * 18.0))
	position = next_position
	clock += delta
	var speed := velocity.length()
	settle = 0.0 if speed > 25 else settle + delta
	for i in 2:
		if swing[i] == null:
			continue
		var s: Dictionary = swing[i]
		s.t += delta / s.time
		var goal: Vector2 = _home(i) + velocity * float(s.time) * 0.5
		var p := smoothstep(0.0, 1.0, minf(s.t, 1.0))
		feet[i] = (s.from as Vector2).lerp(goal, p)
		if s.t >= 1.0:
			swing[i] = null
	var worst := -1
	var worst_error := 0.0
	for i in 2:
		var error: float = (_home(i) + velocity * 0.09).distance_to(feet[i]) / ART
		if swing[i] == null and error > worst_error:
			worst = i
			worst_error = error
	var limit := 8.5 if speed > 25 else (3.0 if settle > 0.12 else 6.0)
	if worst >= 0 and worst_error > limit:
		var other = swing[1 - worst]
		if other == null or other.t > 0.75 or worst_error > 22:
			var time := clampf(0.25 - speed * 0.00035, 0.12, 0.25)
			if worst_error > 16:
				time = minf(time, 0.13)
			swing[worst] = {"t": 0.0, "from": feet[worst], "time": time, "lift": clampf(worst_error * 0.35, 1.5, 6.5)}
	# Scarf and skirt trail behind the body on a soft spring.
	var pull := clampf(-velocity.x * facing * 0.05, -26, 26)
	cloth_speed += ((pull - cloth) * 90.0 - cloth_speed * 11.0) * minf(delta, 0.03)
	cloth += cloth_speed * minf(delta, 0.03)
	flash = maxf(0, flash - delta * 6.0)
	_old_mix = minf(1, _old_mix + delta / 0.05)
	queue_redraw()


func show_original_pose(index: int, snap: bool) -> void:
	if index != original_pose:
		_old_pose = original_pose
		original_pose = index
		_old_mix = 1.0 if snap else 0.0 # contacts cut straight over, as in the live game


## Shoulder, hand and weapon geometry for a pose. Also used to place the fighters
## so that the drawn weapon really touches.
func arm_points(p: Dictionary) -> Dictionary:
	var turn := deg_to_rad(p.lean)
	var shoulder: Vector2 = p.hip + body.far.rotated(turn)
	var reach: float = body.upper + body.fore - 0.4
	var hand: Vector2 = shoulder + (p.hand as Vector2).limit_length(reach)
	var dir := Vector2.from_angle(deg_to_rad(p.aim))
	return {"shoulder": shoulder, "hand": hand, "dir": dir, "tip": hand + dir * (body.tip - p.slide), "near": p.hip + body.near.rotated(turn)}


func _knee(from: Vector2, to: Vector2, l1: float, l2: float, bend: float) -> Vector2:
	var d := clampf(from.distance_to(to), absf(l1 - l2) + 0.1, l1 + l2 - 0.05)
	var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1))
	return from + (to - from).normalized().rotated(a * bend) * l1


func _part(part: String, layer: String, a: Vector2, b: Vector2, tint := Color.WHITE, stretch := true) -> void:
	var m: Dictionary = parts[part]
	var ta := Vector2(m.a[0], m.a[1])
	var tb := Vector2(m.b[0], m.b[1])
	var bone := (tb - ta)
	var along := ((b - a).length() / (bone.length() * TEXEL)) if stretch else 1.0
	var t := Transform2D((b - a).angle(), a) * Transform2D().scaled(Vector2(TEXEL * along, TEXEL)) \
		* Transform2D(-bone.angle(), Vector2.ZERO) * Transform2D(0, -ta)
	draw_set_transform_matrix(_base * t)
	var size := Vector2(m.size[0], m.size[1])
	draw_texture_rect_region(atlas, Rect2(Vector2.ZERO, size), Rect2(Vector2(m[layer][0], m[layer][1]), size), tint)


## Ink first, then colour, so overlapping parts of a limb share one outline.
func _group(list: Array, tint := Color.WHITE) -> void:
	for g in list:
		_part(g[0], "ink", g[1], g[2], Color.WHITE, g[3])
	for g in list:
		_part(g[0], "fill", g[1], g[2], tint, g[3])


var _base := Transform2D()


func _draw() -> void:
	var lying: float = clampf(-pose.lean / 88.0, 0, 1) if pose.drop > 0 else 0.0
	draw_set_transform(Vector2(lerpf(0, -30, lying) * ART * facing, 0), 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, lerpf(24, 44, lying) * ART, Color(0.13, 0.05, 0.02, 0.28))
	_base = Transform2D().scaled(Vector2(ART * facing, ART))
	if show_original:
		_draw_original()
	else:
		_draw_puppet()
	draw_set_transform_matrix(Transform2D())
	_draw_trail()


func _draw_original() -> void:
	for layer in [[_old_pose, 1.0 - _old_mix], [original_pose, _old_mix if _old_mix > 0.5 else 1.0]]:
		if layer[1] <= 0:
			continue
		var i: int = layer[0]
		var f: Array = data.original_frames[type][i]
		draw_set_transform_matrix(Transform2D().scaled(Vector2(ORIGINAL_ART * facing, ORIGINAL_ART)) * Transform2D(0, Vector2(-f[4], -f[3] + 2)))
		var tint := Color.WHITE.lerp(Color(1.6, 1.3, 1.2), flash)
		tint.a = layer[1]
		draw_texture_rect_region(original, Rect2(0, 0, f[2], f[3]), Rect2(f[0], f[1], f[2], f[3]), tint)


func _draw_puppet() -> void:
	var p := pose.duplicate()
	var lit := Color.WHITE.lerp(Color(1.7, 1.35, 1.25), flash)
	var far := FAR * lit
	far.a = 1
	# Feet in puppet space, with lift while stepping.
	var foot := []
	for i in 2:
		var at: Vector2 = (feet[i] - position) / ART
		at.x *= facing
		var lift := 0.0
		if swing[i] != null:
			lift = sin(PI * clampf(swing[i].t, 0, 1)) * swing[i].lift
		foot.append([at + Vector2(0, -ANKLE - lift), lift])
	# Bend the knees as much as the stride needs.
	var hip: Vector2 = p.hip
	var leg := THIGH + SHIN - 0.6
	for i in 2:
		var joint: float = hip.x + (3.8 if i == 0 else -3.8)
		var dx: float = clampf(absf(foot[i][0].x - joint), 0, leg - 4)
		hip.y = maxf(hip.y, foot[i][0].y - sqrt(leg * leg - dx * dx) - 6)
	p.hip = hip
	var turn := deg_to_rad(p.lean)
	var arm := arm_points(p)
	var spin := deg_to_rad(p.lean * (0.35 if p.drop == 0 else lerpf(0.35, 0.95, p.drop)) + cloth * 0.25)

	if type == "spear":
		_draw_scarf(p.hip + Vector2(-8, -24).rotated(turn), turn)
	# Legs: far leg leads, near leg trails.
	for i in 2:
		var joint: Vector2 = hip + Vector2(3.8 if i == 0 else -3.8, 6).rotated(turn * p.drop)
		var ankle: Vector2 = foot[i][0]
		var gap := ankle - joint
		if gap.length() > leg:
			ankle = joint + gap.normalized() * leg
		var knee := _knee(joint, ankle, THIGH, SHIN, -1.0)
		var tilt: float = -0.06 * foot[i][1] * signf(velocity.x * facing) if swing[i] != null else 0.0
		if p.drop > 0:
			tilt = -1.0 * p.drop
		var toe := ankle + Vector2.from_angle(tilt) * 10
		_group([["thigh", joint, knee, true], ["shin", knee, ankle, true], ["foot", ankle, toe, false]], far if i == 0 else lit)

	# Weapon can fall out of the hand.
	var grab: Vector2 = arm.hand
	var dir: Vector2 = arm.dir
	var weapon_at: Vector2 = grab - dir * p.slide
	if p.drop > 0:
		var rest := Vector2(8 if type == "blade" else -40, -2)
		weapon_at = weapon_at.lerp(rest, p.drop)
	var weapon := ["weapon", weapon_at, weapon_at + dir * 10, false]

	var elbow := _knee(arm.shoulder, grab, body.upper, body.fore, 1.0)
	var far_arm := [["far_upper", arm.shoulder, elbow, true], ["far_fore", elbow, grab, true]]
	if type == "blade":
		_group([weapon], lit)
	_group(far_arm, far)

	var up := Vector2.UP.rotated(turn)
	var chest_top: Vector2 = p.hip + up * 20
	_part("skirt", "ink", p.hip, p.hip + Vector2.DOWN.rotated(spin) * 20, Color.WHITE, false)
	_part("chest", "ink", p.hip, chest_top, Color.WHITE, false)
	_part("chest", "fill", p.hip, chest_top, lit, false)
	_part("skirt", "fill", p.hip, p.hip + Vector2.DOWN.rotated(spin) * 20, lit, false)
	var neck: Vector2 = p.hip + body.neck.rotated(turn)
	var head_dir := Vector2.UP.rotated(turn * 0.55 if p.drop == 0 else turn) .rotated(deg_to_rad(p.head))
	_group([["head", neck, neck + head_dir * 20, false]], lit)

	var near_hand: Vector2
	var near_reach: float = body.upper + body.fore - 0.3
	if type == "spear":
		_group([weapon], lit)
		# The rear hand slides along the shaft to wherever it can reach.
		var best := INF
		for k in 21:
			var spot: Vector2 = grab - dir * (p.grip * (1.0 - k / 20.0) + 5)
			var over: float = maxf(0, spot.distance_to(arm.near) - near_reach) * 100 + k
			if over < best:
				best = over
				near_hand = spot
		if p.drop > 0:
			near_hand = near_hand.lerp(arm.near + Vector2(-18, 8), p.drop)
	else:
		near_hand = arm.near + p.off
	near_hand = arm.near + (near_hand - arm.near).limit_length(near_reach)
	var near_elbow := _knee(arm.near, near_hand, body.upper, body.fore, 1.0)
	_group([["near_upper", arm.near, near_elbow, true], ["near_fore", near_elbow, near_hand, true]], lit)


func _draw_scarf(root: Vector2, turn: float) -> void:
	var m: Dictionary = parts.tails
	var size := Vector2(m.size[0], m.size[1])
	var a := Vector2(m.a[0], m.a[1])
	const COLUMNS := 10
	for layer in ["ink", "fill"]:
		var origin := Vector2(m[layer][0], m[layer][1])
		var before: Array = []
		for c in COLUMNS + 1:
			var x := size.x * c / COLUMNS
			var out := clampf((a.x - x) / a.x, 0, 1) # 0 at the neck, 1 at the tips
			var wave := sin(clock * 5.0 - out * 4.2) * 3.2 * out + sin(clock * 3.1 - out * 2.4) * 1.8 * out
			var swingy := turn * 0.4 - deg_to_rad(cloth) * out * 1.3
			var column := []
			for y in [0.0, size.y]:
				var local := (Vector2(x, y) - a) * TEXEL
				column.append([root + local.rotated(swingy) + Vector2(0, wave), (origin + Vector2(x, y)) / Vector2(atlas.get_size())])
			if before.size():
				draw_set_transform_matrix(_base)
				draw_polygon(PackedVector2Array([before[0][0], column[0][0], column[1][0], before[1][0]]), PackedColorArray([Color.WHITE]),
					PackedVector2Array([before[0][1], column[0][1], column[1][1], before[1][1]]), atlas)
			before = column


func _draw_trail() -> void:
	if trail_alpha <= 0 or trail.size() < 2 or show_original:
		return
	for i in trail.size() - 1:
		var q := PackedVector2Array([trail[i][0] - position, trail[i + 1][0] - position, trail[i + 1][1] - position, trail[i][1] - position])
		if absf((q[1] - q[0]).cross(q[3] - q[0])) < 2.0 or Geometry2D.triangulate_polygon(q).is_empty():
			continue
		var c0 := Color(1, 0.96, 0.86, trail_alpha * float(i) / trail.size())
		var c1 := Color(1, 0.96, 0.86, trail_alpha * float(i + 1) / trail.size())
		draw_polygon(q, PackedColorArray([c0, c1, Color(c1, 0), Color(c0, 0)]))
