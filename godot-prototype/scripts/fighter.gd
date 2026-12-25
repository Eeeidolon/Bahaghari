class_name Fighter
extends Node2D
## One fighter in the arena: footwork, cloth and the pixel picture of its puppet.
## The node sits on the ground between the feet; +x is always "forward".

const ART := 1.6 ## arena pixels per art pixel: change this to resize the fighters
const SIZE := ART / 2.56 ## footwork, effects and labels were tuned at 2.56
const GRID := Vector2i(288, 264) ## pixel picture size
const GROUND := Vector2(110, 204) ## where the feet are in it

static var data: Dictionary = {}

var id := ""
var type := "blade" ## fighting style
var way: String ## how this person moves, see Poses.way_of
var tall := 1.0 ## height next to the others; drawn with more pixels, not bigger ones
var facing := 1.0
var held := "weapon" ## weapon, sidearm or nothing
var carried := 9
var pair := false
var lifting := false
var puppet := Puppet.new()
var picture := Sprite2D.new()
var face := "calm"
var body: Dictionary
var wears := "" ## the looks and gear this was set up with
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


static func open() -> void:
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string("res://art/parts.json"))


## Changes when someone would have to be drawn differently.
static func dressed(who: String) -> String:
	return str(People.gear(who)) if People.redrawn(who) else "old"


## `who` is a roster id such as "rust-sand-shield-b", or someone from People. Can be
## called again to change fighter. `gear` says the tiers of what they carry.
func setup(who: String, side: float, gear := {}) -> void:
	open()
	id = who
	facing = side
	wears = dressed(who)
	if People.redrawn(who):
		var made := Wardrobe.dress(People.look(who), gear if gear else People.gear(who))
		body = made.body.duplicate()
		puppet.parts = made.parts
		puppet.sheets = {"fill": made.fill, "ink": made.ink}
		puppet.grain = {"fill": 6.0, "ink": 6.0 / Wardrobe.FINE}
	else:
		body = data.bodies[id].duplicate()
		var atlas: Texture2D = load("res://art/%s_parts.png" % id)
		puppet.parts = data.parts[id]
		puppet.sheets = {"fill": atlas, "ink": atlas}
		puppet.grain = {"fill": 1.0, "ink": 1.0}
	for point in ["near", "far", "neck"]:
		body[point] = Vector2(body[point][0], body[point][1])
	type = body.style
	tall = body.get("tall", 1.0)
	puppet.type = type
	puppet.body = body
	if not picture.texture:
		_build_picture()
	way = Poses.way_of(id, type)
	pose = Poses.guard(way)
	held = "" if type == "brawler" else "weapon"
	carried = {"archer": 6, "javelin": 4}.get(type, 0)


func _build_picture() -> void:
	var view := SubViewport.new()
	view.size = GRID
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(view)
	var pixels := ShaderMaterial.new()
	pixels.shader = load("res://scripts/pixel_part.gdshader")
	puppet.material = pixels
	puppet.position = GROUND
	view.add_child(puppet)
	var slash := Node2D.new()
	slash.position = GROUND
	slash.draw.connect(func(): puppet.paint_slash(slash))
	view.add_child(slash)
	puppet.slash_canvas = slash
	var show := ShaderMaterial.new()
	show.shader = load("res://scripts/pixel_show.gdshader")
	show.set_shader_parameter("picture", view.get_texture())
	picture.texture = view.get_texture()
	picture.material = show
	picture.centered = false
	picture.scale = Vector2(ART * facing, ART)
	picture.position = -GROUND * picture.scale
	add_child(picture)


func plant() -> void:
	for i in 2:
		feet[i] = _home(i)
		swing[i] = null


func _home(i: int) -> Vector2:
	return position + Vector2(facing * pose.feet[i] * tall, -1.6 if i == 0 else 1.6) * ART


## Feet stay planted on the ground and only travel by stepping.
func animate(delta: float, next_position: Vector2) -> void:
	if delta <= 0:
		return
	var v := (next_position - position) / delta
	velocity = velocity.lerp(v, 1.0 - exp(-delta * 18.0))
	position = next_position
	clock += delta
	var speed := velocity.length() / SIZE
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
	if pose.air > 0.5: # off the ground: feet travel with the body and land under it
		for i in 2:
			feet[i] = _home(i)
			swing[i] = {"t": 0.99, "from": feet[i], "time": 0.01, "lift": 0.0}
	# Scarf and skirt trail behind the body on a soft spring.
	var pull := clampf(-velocity.x / SIZE * facing * 0.05, -26, 26)
	cloth_speed += ((pull - cloth) * 90.0 - cloth_speed * 11.0) * minf(delta, 0.03)
	cloth += cloth_speed * minf(delta, 0.03)
	flash = maxf(0, flash - delta * 6.0)
	refresh()


## Shoulder, hand and weapon geometry for a pose. Also used to place the fighters
## so that the drawn weapon really touches.
func arm_points(p: Dictionary) -> Dictionary:
	var points := _arm_points(p)
	for k in ["shoulder", "hand", "tip", "near"]:
		points[k] *= tall
	return points


func _arm_points(p: Dictionary) -> Dictionary:
	var turn := deg_to_rad(p.lean)
	var shoulder := Puppet.far_shoulder(p, body, turn)
	var hand: Vector2 = Puppet.weapon_hand(p, body, turn)
	var dir := Vector2.from_angle(deg_to_rad(p.aim))
	var near := Puppet.near_shoulder(p, body, turn)
	if p.over > 0.5: # held in the near hand
		hand = near + (p.off as Vector2).limit_length(body.upper + body.fore - 0.4)
	var tip := hand + dir * lerpf(body.tip - p.slide, -p.slide, p.butt)
	if not p.butt and body.has("edge"): # an axe bites below its shaft
		tip += dir.rotated(PI / 2) * body.edge
	if p.short > 0.5:
		tip = hand + dir * body.short
	if p.kick > 0.5:
		tip = Puppet.kicking(p, p.hip, turn) + Vector2(5, 0)
		return {"shoulder": shoulder, "hand": hand, "dir": Vector2.RIGHT, "tip": tip, "near": near}
	if p.lead > 1.5: # the point of the elbow
		var folded: Vector2 = near + (p.off as Vector2).limit_length(body.upper + body.fore - 0.4)
		tip = Puppet.knee(near, folded, body.upper, body.fore, 1.0) + Vector2(5, 0)
	elif p.lead > 0.5: # the shield or the second knife lands this one
		hand = near + (p.off as Vector2).limit_length(body.upper + body.fore - 0.4)
		dir = Vector2.RIGHT if type == "shield" else Vector2.from_angle(deg_to_rad(p.aim2))
		tip = hand + dir * (body.shield if type == "shield" else body.tip)
	return {"shoulder": shoulder, "hand": hand, "dir": dir, "tip": tip, "near": near}


## Hands the current pose to the puppet and repaints.
func refresh() -> void:
	puppet.pose = pose
	puppet.held = held
	puppet.carried = carried
	puppet.pair = pair
	puppet.lifting = lifting
	puppet.face = face
	puppet.cloth = cloth
	puppet.clock = clock
	puppet.flash = 1.0 if flash > 0.45 else 0.0
	puppet.walk = signf(velocity.x * facing)
	for i in 2:
		var at: Vector2 = (feet[i] - position) / ART / tall
		at.x *= facing
		var lift := 0.0
		if swing[i] != null:
			lift = sin(PI * clampf(swing[i].t, 0, 1)) * swing[i].lift
		puppet.ankles[i] = at + Vector2(0, -Puppet.ANKLE - lift - pose.air)
		puppet.lifts[i] = lift
	puppet.trail_alpha = trail_alpha
	puppet.trail = trail.map(func(t): return [(t[0] - position) / Vector2(ART * facing, ART), (t[1] - position) / Vector2(ART * facing, ART)])
	# A spin shows the back of the turn mirrored; a flip turns the picture about the waist.
	var side := cos(TAU * float(pose.spin))
	var wide := (1.0 if side >= 0 else -1.0) * maxf(absf(side), 0.75)
	picture.scale.x = ART * facing * wide
	picture.position.x = -GROUND.x * picture.scale.x
	puppet.rotation = -TAU * fmod(pose.flip, 1.0)
	puppet.scale = Vector2.ONE * tall
	puppet.position = GROUND + (pose.hip - (pose.hip as Vector2).rotated(puppet.rotation)) * tall
	puppet.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var lying: float = pose.flat
	draw_set_transform(Vector2(lerpf(0, -8, lying) * ART * facing, lying * 6), 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, lerpf(22 + pose.pin * 4, 50, lying) * ART * tall * (1.0 - minf(pose.air, 30) * 0.014), Color(0.16, 0.05, 0.08, 0.32))
