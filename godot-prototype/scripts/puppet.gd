class_name Puppet
extends Node2D
## Draws a jointed fighter on a small pixel grid, always facing right.
## One unit is one pixel. Fighter decides the pose; this only paints it.

const TEXEL := 1.0 / 6.0 ## parts are stored at 6x
const FIST := 27.0 ## from the middle of the fist to the wrist, at 6x
const NECK := 4.0 ## how far the neck reaches into the chest and the head
const FAR := Color(0.8, 0.74, 0.78)
const THIGH := 19.0
const SHIN := 17.0
const ANKLE := 7.0

## Styles that keep both hands on a long shaft.
const SHAFTS := ["spear", "heavy", "staff"]

var type := "blade" ## fighting style
var held := "weapon" ## what the front hand holds: weapon, sidearm or nothing
var pair := false ## one javelin stays in the front hand while the other picks up a second
var lifting := false ## the second one is off the ground
var carried := 9 ## arrows in the quiver or javelins on the back
var parts: Dictionary
var body: Dictionary
var sheets: Dictionary ## a picture for the colours and one for the outlines
var grain := {"fill": 1.0, "ink": 1.0} ## how many of the 6x units one of their pixels covers
var pose: Dictionary
var face := "calm"
var ankles := [Vector2.ZERO, Vector2.ZERO]
var lifts := [0.0, 0.0]
var walk := 0.0
var cloth := 0.0
var cape_turn := 100.0 ## angle a cape was last drawn at
var squash := 1.0 ## flattens a shield that lies on the ground
var clock := 0.0
var flash := 0.0
var trail: Array = []
var trail_alpha := 0.0


static func knee(from: Vector2, to: Vector2, l1: float, l2: float, bend: float) -> Vector2:
	var d := clampf(from.distance_to(to), absf(l1 - l2) + 0.1, l1 + l2 - 0.05)
	var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1))
	return from + (to - from).normalized().rotated(a * bend) * l1


const GRIP := 10.5 ## distance between the fists on a two-handed grip

## Near shoulder: the chest turns a little when both hands hold the blade.
static func near_shoulder(p: Dictionary, frame: Dictionary, turn: float) -> Vector2:
	var out: float = lerpf(frame.near.x, maxf(frame.near.x, -16), p.flat) # a wide shoulder tucks in when lying down
	if frame.style in SHAFTS: # wide shoulders roll forward to reach the shaft
		out = maxf(out, -17)
	return p.hip + Vector2(out + 6 * p.two + p.twist, frame.near.y).rotated(turn)


static func far_shoulder(p: Dictionary, frame: Dictionary, turn: float) -> Vector2:
	var at: Vector2 = frame.far
	if frame.style == "shield": # broad fighters turn further to swing the sword arm back
		at.x -= maxf(0, at.x - 5) * clampf(-p.hand.x / 20.0, 0, 1)
	return p.hip + (at - Vector2(p.twist * 0.6, 0)).rotated(turn)


## Weapon hand. With both hands on the grip it stays where the second can follow.
static func weapon_hand(p: Dictionary, frame: Dictionary, turn: float) -> Vector2:
	var hand: Vector2 = far_shoulder(p, frame, turn) + (p.hand as Vector2).limit_length(frame.upper + frame.fore - 0.4)
	if p.two > 0 and frame.style == "blade":
		var near := near_shoulder(p, frame, turn)
		var back := Vector2.from_angle(deg_to_rad(p.aim)) * GRIP
		var held := near + (hand - back - near).limit_length((frame.upper + frame.fore) * 1.12) + back
		hand = hand.lerp(held, p.two)
	if frame.style in SHAFTS or frame.style == "javelin": # bring the weapon in until the rear hand can close on it
		var near := near_shoulder(p, frame, turn)
		var far := far_shoulder(p, frame, turn)
		var wanted := hand
		for i in 4:
			var spot := grasp(p, near, hand, arms(frame))
			hand -= (spot - near).normalized() * maxf(0, spot.distance_to(near) - arms(frame))
			hand = far + (hand - far).limit_length(arms(frame))
		hand = hand.lerp(wanted, p.drop if frame.style in SHAFTS else maxf(p.drop, 1 - p.two))
	return hand


## How far a hand gets from its shoulder on a long shaft.
static func arms(frame: Dictionary) -> float:
	return (frame.upper + frame.fore) * 1.04


## Where the rear hand holds the shaft: well behind the front hand if it can.
static func grasp(p: Dictionary, near: Vector2, hand: Vector2, reach: float) -> Vector2:
	var dir := Vector2.from_angle(deg_to_rad(p.aim))
	var best := INF
	var found := hand
	for k in 21:
		var spot: Vector2 = hand - dir * (p.grip * (1.0 - k / 20.0) + 5)
		var over: float = maxf(0, spot.distance_to(near) - reach) * 100 + k
		if over < best:
			best = over
			found = spot
	return found


## Whole-pixel positions and small fixed turns keep big shapes from shimmering.
static func kicking(p: Dictionary, hip: Vector2, turn: float) -> Vector2:
	var joint := hip + Vector2(3.5, 5).rotated(turn * p.flat)
	return joint + ((p.foot_far as Vector2) - joint).limit_length(THIGH + SHIN - 0.6)


static func snap_turn(direction: Vector2) -> Vector2:
	return Vector2.from_angle(snappedf(direction.angle(), deg_to_rad(3.0)))


func _part(part: String, layer: String, a: Vector2, b: Vector2, tint: Color, stretch: bool) -> void:
	var m: Dictionary = parts[part]
	var ta := Vector2(m.a[0], m.a[1])
	var bone := Vector2(m.b[0], m.b[1]) - ta
	var along := (b - a).length() / (bone.length() * TEXEL) if stretch else 1.0
	draw_set_transform_matrix(Transform2D(0, Vector2(1, squash), 0, a) * Transform2D((b - a).angle(), Vector2.ZERO) * Transform2D().scaled(Vector2(TEXEL * along, TEXEL)) \
		* Transform2D(-bone.angle(), Vector2.ZERO) * Transform2D(0, -ta))
	var size := Vector2(m.size[0], m.size[1])
	draw_texture_rect_region(sheets[layer], Rect2(Vector2.ZERO, size), Rect2(Vector2(m[layer][0], m[layer][1]), size / grain[layer]), tint)


## The fist at the end of a forearm, drawn again so it closes over what it holds.
func _fist(part: String, elbow: Vector2, hand: Vector2, tint: Color) -> void:
	var m: Dictionary = parts[part]
	var ta := Vector2(m.a[0], m.a[1])
	var tb := Vector2(m.b[0], m.b[1])
	var bone := tb - ta
	var cut := Rect2(Vector2.ZERO, Vector2(m.size[0], m.size[1]))
	if absf(bone.x) > absf(bone.y): # drawn level or hanging down on the sheet
		cut = cut.grow_side(SIDE_LEFT, -(tb.x - FIST))
	else:
		cut = cut.grow_side(SIDE_TOP, -(tb.y - FIST))
	draw_set_transform_matrix(Transform2D((hand - elbow).angle(), hand) * Transform2D().scaled(Vector2(TEXEL, TEXEL)) \
		* Transform2D(-bone.angle(), Vector2.ZERO) * Transform2D(0, -tb))
	for layer in ["ink", "fill"]:
		draw_texture_rect_region(sheets[layer], cut, Rect2(Vector2(m[layer][0], m[layer][1]) + cut.position / grain[layer], cut.size / grain[layer]),
			tint if layer == "fill" else Color.WHITE)


## Ink first, then colour, so overlapping parts of a limb share one outline.
func _group(list: Array, tint: Color) -> void:
	for g in list:
		_part(g[0], "ink", g[1], g[2], Color.WHITE, g[3])
	for g in list:
		_part(g[0], "fill", g[1], g[2], tint, g[3])


func _draw() -> void:
	if pose.is_empty():
		return
	var p := pose
	if type == "javelin" and held != "weapon": # nothing long to hold
		p = pose.merged({"two": 0.0}, true)
		if carried == 0 and p.over > 0: # none left, so do not reach back for one
			p.off = (p.off as Vector2).lerp(Vector2(12, 14), clampf((24 - p.off.x) / 12, 0, 1))
	var lit := Color.WHITE.lerp(Color(1.5, 1.25, 1.2), flash)
	var far := FAR * lit
	far.a = 1
	var down: float = p.pin
	var hip: Vector2 = p.hip
	var leg := THIGH + SHIN - 0.6
	var foot := [ankles[0], ankles[1]]
	for i in 2:
		foot[i] = (foot[i] as Vector2).lerp(p.foot_far if i == 0 else p.foot_near, maxf(down, p.kick * (1 - i)))
		var joint: float = hip.x + (3.5 if i == 0 else -3.5)
		var dx: float = clampf(absf(foot[i].x - joint), 0, leg - 4)
		if down < 0.5:
			hip.y = maxf(hip.y, foot[i].y - sqrt(leg * leg - dx * dx) - 5)
	hip = hip.round()
	var turn := snappedf(deg_to_rad(p.lean), deg_to_rad(3.0))

	var knees := []
	var legs := []
	for i in 2:
		var joint: Vector2 = hip + Vector2(3.5 if i == 0 else -3.5, 5).rotated(turn * p.flat)
		var gap: Vector2 = foot[i] - joint
		var ankle: Vector2 = (joint + gap.limit_length(leg)).round()
		var bend := knee(joint, ankle, THIGH, SHIN, -1.0).round()
		if p.flat < 0.5:
			bend.y = minf(bend.y, -5.0) # a bent knee rests on the ground
		knees.append(bend)
		var tilt: float = lerpf(-0.07 * lifts[i] * walk, deg_to_rad(p.toe), maxf(down, p.kick * (1 - i)))
		legs.append([["thigh", joint, bend, true], ["shin", bend, ankle, true], ["foot", ankle, ankle + Vector2.from_angle(tilt) * 10, false]])

	var shoulder: Vector2 = far_shoulder(p.merged({"hip": hip}, true), body, turn).round()
	var reach: float = body.upper + body.fore - 0.4
	var hand: Vector2 = weapon_hand(p.merged({"hip": hip}, true), body, turn).round()
	var dir := Vector2.from_angle(deg_to_rad(p.aim))
	var long: bool = type in SHAFTS
	var along := dir
	if type == "archer" and p.drop > 0: # a dropped bow lies down along the ground
		along = Vector2.from_angle(lerp_angle(dir.angle(), PI / 2, p.drop))
	var weapon_at: Vector2 = hand - dir * (p.slide if held == "weapon" else 0.0)
	var over: float = p.over if held == "weapon" and not pair else 0.0
	if over > 0: # the near hand has it
		var from := near_shoulder(p.merged({"hip": hip}, true), body, turn)
		weapon_at = weapon_at.lerp((from + (p.off as Vector2).limit_length(body.upper + body.fore - 0.4)).round() - dir * p.slide, over)
	if p.drop > 0:
		var spot := Vector2(p.rest, lerpf(3, 17, p.flat)) if held == "weapon" else Vector2(14, lerpf(3, 17, p.flat))
		weapon_at = weapon_at.lerp(spot if type != "archer" else Vector2(20, lerpf(2, 14, p.flat)), p.drop)
	var weapon := [held, weapon_at, weapon_at + along * 10, false]
	var in_front: bool = long or (type == "javelin" and held == "weapon" and p.two + over > 0.5)
	var elbow := knee(shoulder, hand, body.upper, body.fore, 1.0)
	var both: bool = type == "blade" and p.two > 0.5
	if parts.has("back"):
		_cape("back", hip, turn, lit)
	for i in 2:
		_group(legs[i], far if i == 0 else lit)
	# Fighters with both hands free pull the front hand back across the chest, not behind it.
	var chest_at := (hand - hip).rotated(-turn)
	var across: bool = (type in ["skirmisher", "brawler"] or (type == "javelin" and held != "weapon")) and p.drop < 0.5 and p.flat < 0.5 and absf(chest_at.x) < 15 and chest_at.y > -32
	if held and type != "archer" and not in_front and p.drop < 0.5 and not both and not across:
		_group([weapon], lit)
	var far_arm := [["far_upper", shoulder, elbow, true], ["far_fore", elbow, hand, true]]
	_group(far_arm if p.flat < 0.5 and not across else [far_arm[0]], far)

	var chest_top: Vector2 = hip + Vector2.UP.rotated(turn) * 20
	var pack := ""
	if type == "archer":
		pack = "quiver" if carried > 0 else "quiver_empty"
	elif type == "javelin" and carried > 0:
		pack = "spare2" if carried > 1 else "spare1"
	if pack:
		var bundle := [[pack, hip, chest_top, false]]
		if type == "javelin" and carried > 2: # the third and fourth, further out on the back
			var out := Vector2(-6, 3).rotated(turn).round()
			bundle.push_front(["spare2" if carried > 3 else "spare1", hip + out, chest_top + out, false])
		_group(bundle, lit)
	_skirt("ink", hip, turn, knees, Color.WHITE)
	_part("chest", "ink", hip, chest_top, Color.WHITE, false)
	_part("chest", "fill", hip, chest_top, lit, false)
	_skirt("fill", hip, turn, knees, lit)
	if p.flat >= 0.5: # lying down, the forearm rests across the body
		_group([far_arm[1]], far)
	if across:
		if held:
			_group([weapon], lit)
		_group([far_arm[1]], far)
	var near: Vector2 = near_shoulder(p.merged({"hip": hip}, true), body, turn).round()
	var near_hand: Vector2 = near + p.off
	var pulled := (near + (near_hand - near).limit_length(reach)).round()
	var flex := 0.0
	if type == "archer" and p.drop < 0.5: # clear of the clothes, with the bow hand round the grip
		if p.draw >= 0.05:
			flex = bend(body.string, (pulled - weapon_at).rotated(-along.angle()))
		_bow(weapon_at, along.angle(), flex, lit)
		if p.flat < 0.5:
			_group([far_arm[1]], far)
	if both and p.drop < 0.5: # held in front of the body
		_group([weapon], lit)
		if p.flat < 0.5:
			_fist("far_fore", elbow, hand, far)
	var neck: Vector2 = (hip + body.neck.rotated(turn)).round()
	var look := snap_turn(Vector2.UP.rotated(turn * lerpf(0.45, 1.0, p.flat) + deg_to_rad(p.head)))
	if parts.has("tails"): # knot of the head cloth
		var on_head: bool = body.tail.on == "head"
		var tilt := look.angle() + PI / 2 if on_head else turn
		var at := Vector2(body.tail.at[0], body.tail.at[1]).rotated(tilt) + (neck if on_head else hip)
		if body.tail.hangs: # a long braid hangs down whatever the head does
			_ribbon("tails", at, lerpf(tilt * 0.3, tilt, p.flat) - PI / 2, 0.35)
		else:
			_ribbon("tails", at, tilt, 0.6)
	# One outline round head and neck, so the jaw runs into the shoulders.
	_group([["neck", neck + Vector2(0, NECK).rotated(turn), neck + look * NECK, true], ["head_" + face, neck, neck + look * 20, false]], lit)
	if type == "archer": # string and arrow come to the cheek, under the pulling hand
		if p.draw >= 0.05 and p.drop < 0.5:
			_string(weapon_at, along, pulled, flex)
		if p.arrow >= 0.5:
			var line := (hand + Vector2(0, -5) - pulled).angle()
			var point := Vector2.from_angle(lerp_angle(deg_to_rad(p.aim2), line, smoothstep(0, 0.2, p.draw)))
			_group([["arrow", pulled, pulled + point * 10, false]], lit)

	if held and in_front and p.drop < 0.5:
		_group([weapon], lit)
		if over < 0.5 and p.flat < 0.5:
			_fist("far_fore", elbow, hand, far)
	if held and p.drop >= 0.5:
		squash = 0.5 if type == "archer" else 1.0
		_group([weapon], lit)
		if type == "archer":
			_string(weapon_at, along, weapon_at)
		squash = 1.0
	if (long and p.drop < 1) or (in_front and p.drop < 0.5):
		# The rear hand slides along the shaft to wherever it can reach.
		var away: float = p.drop if long else maxf(maxf(p.over, 1 - p.two), p.drop)
		near_hand = near + (near_hand - near).limit_length(reach)
		reach = arms(body) + 1
		near_hand = grasp(p, near, hand, reach).lerp(near_hand, away)
	near_hand = near + (near_hand - near).limit_length(reach)
	if p.two > 0 and type == "blade":
		near_hand = near_hand.lerp(hand - dir * GRIP, p.two)
	near_hand = near_hand.round()
	var near_elbow := knee(near, near_hand, body.upper, body.fore, 1.0)
	if pair and lifting:
		var second_at: Vector2 = near_hand - dir * p.slide
		_group([["weapon", second_at, second_at + dir * 10, false]], lit)
	if type == "skirmisher":
		var second := Vector2.from_angle(deg_to_rad(p.aim2))
		var second_at: Vector2 = near_hand.lerp(Vector2(p.rest - 34, 4).lerp(Vector2(-78, 9), p.flat), p.drop)
		_group([["weapon", second_at, second_at + second * 10, false]], lit)
	if parts.has("mantle"): # shawls and capes lie over the shoulder
		_group([["near_upper", near, near_elbow, true]], lit)
		_cape("mantle", hip, turn, lit)
		_group([["near_fore", near_elbow, near_hand, true]], lit)
	else:
		_group([["near_upper", near, near_elbow, true], ["near_fore", near_elbow, near_hand, true]], lit)
	if type == "archer" and p.drop < 0.5 and p.draw < 0.05: # at rest the string runs in front of both arms
		_string(weapon_at, along, weapon_at)
	if type == "shield":
		var lying: float = p.drop
		var shield_at: Vector2 = (near_hand + Vector2(0, body.carry)).lerp(Vector2(p.rest - 20, 4).lerp(Vector2(-76, 5), p.flat), lying)
		squash = lerpf(1.0, 0.36, lying)
		_group([["shield", shield_at, shield_at + Vector2.UP.rotated(deg_to_rad(p.tilt) + turn * 0.5 * (1 - lying)) * 20, false]], lit)
		squash = 1.0
	_slash()


## Short shawls follow the chest. Long capes hang down from the shoulder however
## far the body leans.
func _cape(part: String, hip: Vector2, turn: float, tint: Color) -> void:
	var up: float = 1 - pose.flat
	var sway: float = turn + deg_to_rad(cloth) * 0.18 * up
	var at := hip
	if body.has("hang"):
		sway += (deg_to_rad(body.hang) - turn * 0.6) * up
	# Hold the angle until the cloth has really moved, or its pixels crawl.
	if absf(sway - cape_turn) > deg_to_rad(2.4):
		cape_turn = snappedf(sway, deg_to_rad(3.0))
	sway = cape_turn
	if body.has("hang"):
		var shoulder := Vector2(body.near[0], body.near[1])
		at = (hip + shoulder.rotated(turn) - shoulder.rotated(sway)).round()
	squash = lerpf(1.0, 0.5, pose.flat) # a long cape spreads out on the ground
	_group([[part, at, at + Vector2.UP.rotated(sway) * 20, false]], tint)
	squash = 1.0


## Bow string from end to end through the pulling hand.
func _string(grip: Vector2, along: Vector2, pulled: Vector2, flex := 0.0) -> void:
	draw_set_transform_matrix(Transform2D())
	var ends := []
	for at in body.string:
		var end := flexed(Vector2(at[0], at[1]), at[1], flex)
		ends.append(grip + end.rotated(along.angle()) * Vector2(1, squash))
	var middle: Vector2 = pulled if pulled != grip else (ends[0] + ends[1]) / 2
	for tone in [[3.0, Color("1a0f0d")], [1.0, Color("efe3c8")]]:
		draw_line(ends[0], middle, tone[1], tone[0])
		draw_line(middle, ends[1], tone[1], tone[0])


## Where a point of the bow goes when its tips come back by `flex`.
static func flexed(at: Vector2, tip: float, flex: float) -> Vector2:
	var out := clampf(at.y / tip, 0, 1.2)
	return at - Vector2(flex, signf(tip) * flex * 0.3) * out * out


## How far the tips come back for a string of fixed length to reach the hand.
static func bend(ends: Array, hand: Vector2) -> float:
	var top := Vector2(ends[0][0], ends[0][1])
	var low := Vector2(ends[1][0], ends[1][1])
	var least := 0.0
	var most := 18.0
	for i in 10:
		var flex := (least + most) / 2
		if flexed(top, top.y, flex).distance_to(hand) + flexed(low, low.y, flex).distance_to(hand) > top.distance_to(low) + 1:
			least = flex
		else:
			most = flex
	return least


func _bow(grip: Vector2, angle: float, flex: float, tint: Color) -> void:
	var m: Dictionary = parts.weapon
	var size := Vector2(m.size[0], m.size[1])
	var a := Vector2(m.a[0], m.a[1])
	draw_set_transform_matrix(Transform2D())
	const ROWS := 24
	for layer in ["ink", "fill"]:
		var origin := Vector2(m[layer][0], m[layer][1])
		var above: Array = []
		for r in ROWS + 1:
			var line := []
			for x in [0.0, size.x]:
				var at := Vector2(x, size.y * r / ROWS)
				var local := (at - a) * TEXEL
				local = flexed(local, body.string[0 if local.y < 0 else 1][1], flex)
				line.append([grip + local.rotated(angle), (origin + at / grain[layer]) / Vector2((sheets[layer] as Texture2D).get_size())])
			if above.size():
				_quad(above, line, tint if layer == "fill" else Color.WHITE, sheets[layer])
			above = line


## A cloth strip that bends more towards its loose end.
func _ribbon(part: String, root: Vector2, turn: float, amount: float) -> void:
	var m: Dictionary = parts[part]
	var size := Vector2(m.size[0], m.size[1])
	var a := Vector2(m.a[0], m.a[1])
	var resting: float = pose.flat
	const COLUMNS := 10
	draw_set_transform_matrix(Transform2D())
	for layer in ["ink", "fill"]:
		var origin := Vector2(m[layer][0], m[layer][1])
		var before: Array = []
		for c in COLUMNS + 1:
			var x := size.x * c / COLUMNS
			var out := clampf((a.x - x) / a.x, 0, 1)
			var wave := (sin(clock * 5.0 - out * 4.2) * 3.0 + sin(clock * 3.1 - out * 2.4) * 1.6) * out * amount * (1 - resting)
			var angle := turn - deg_to_rad(cloth) * out * 1.4 * (1 - resting)
			var column := []
			for y in [0.0, size.y]:
				var local := (Vector2(x, y) - a) * TEXEL
				column.append([root + local.rotated(angle) + Vector2(0, wave), (origin + Vector2(x, y) / grain[layer]) / Vector2((sheets[layer] as Texture2D).get_size())])
			if before.size():
				_quad(before, column, Color.WHITE, sheets[layer])
			before = column


## The hem is pulled along by both knees, so cloth follows the stride.
func _skirt(layer: String, hip: Vector2, turn: float, knees: Array, tint: Color) -> void:
	var m: Dictionary = parts.skirt
	var size := Vector2(m.size[0], m.size[1])
	var a := Vector2(m.a[0], m.a[1])
	var origin := Vector2(m[layer][0], m[layer][1])
	var spin := turn * lerpf(0.35, 1.0, pose.flat)
	var hem := []
	var cover := []
	var knee_at := []
	for i in 2:
		var local: Vector2 = ((knees[i] as Vector2) - hip).rotated(-spin)
		hem.append(local.x - (8.0 if i == 0 else -8.0))
		# Cloth that reaches the knee has to go round it.
		var edge: float = (size.x - a.x if i == 0 else a.x) * TEXEL - 3
		var out: float = (local.x if i == 0 else -local.x) + 8 - edge - 6 * float(i)
		cover.append(maxf(0, out) if (size.y - a.y) * TEXEL > local.y + 1 else 0.0)
		knee_at.append(maxf(6, local.y))
	draw_set_transform_matrix(Transform2D())
	const COLUMNS := 6
	const ROWS := 3
	var above: Array = []
	for r in ROWS + 1:
		var row := []
		for c in COLUMNS + 1:
			var at := Vector2(size.x * c / COLUMNS, size.y * r / ROWS)
			var local := (at - a) * TEXEL
			var fall := clampf(local.y / 20.0, 0, 1.2)
			var side := float(c) / COLUMNS
			var pull := clampf(lerpf(hem[1], hem[0], side), -9, 9)
			var bulge: float = cover[0] * smoothstep(0.4, 1.0, side) * smoothstep(0, knee_at[0], local.y) \
				- cover[1] * smoothstep(0.4, 1.0, 1 - side) * smoothstep(0, knee_at[1], local.y)
			local.x += pull * fall * 0.75 - cloth * 0.09 * fall + bulge * (1 - pose.flat)
			if local.x > 0: # lying down, the front of the cloth sinks onto the legs
				local.x *= 1.0 - 0.4 * pose.flat * minf(fall, 1)
			var spot := hip + local.rotated(spin)
			if pose.flat < 0.5: # cloth settles on the ground instead of sinking into it
				spot.y = minf(spot.y, 1.0 if layer == "ink" else 0.0)
			row.append([spot, (origin + at / grain[layer]) / Vector2((sheets[layer] as Texture2D).get_size())])
		if above.size():
			for c in COLUMNS:
				_quad([above[c], row[c]], [above[c + 1], row[c + 1]], tint, sheets[layer])
		above = row


func _quad(left: Array, right: Array, tint: Color, atlas: Texture2D) -> void:
	draw_polygon(PackedVector2Array([left[0][0], right[0][0], right[1][0], left[1][0]]), PackedColorArray([tint, tint, tint, tint]),
		PackedVector2Array([left[0][1], right[0][1], right[1][1], left[1][1]]), atlas)


var slash_canvas: Node2D

func _slash() -> void:
	if slash_canvas:
		slash_canvas.queue_redraw()


## Solid two-tone pixel arc behind a fast weapon.
func paint_slash(on: Node2D) -> void:
	if trail_alpha <= 0 or trail.size() < 2:
		return
	for i in trail.size() - 1:
		var age := float(i) / trail.size()
		if age < 1.0 - trail_alpha:
			continue
		for tone in [[1.0, Color("d9c7a8")], [0.55, Color("fffaea")]]:
			var a: Vector2 = trail[i][0]
			var b: Vector2 = trail[i + 1][0]
			var c: Vector2 = b.lerp(trail[i + 1][1], tone[0] * (age + 0.08))
			var d: Vector2 = a.lerp(trail[i][1], tone[0] * age)
			on.draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([tone[1], tone[1], tone[1]]), PackedVector2Array())
			on.draw_primitive(PackedVector2Array([a, c, d]), PackedColorArray([tone[1], tone[1], tone[1]]), PackedVector2Array())
