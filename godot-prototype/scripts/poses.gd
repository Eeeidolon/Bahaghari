class_name Poses
extends RefCounted
## Every pose and move. Distances are source-art pixels, x forward, y down,
## angles in degrees (0 = pointing at the opponent, negative = up).
##   hip     waist position above the ground point
##   lean    torso tilt, + is forward          head   extra head tilt
##   hand    weapon hand from its shoulder     aim    weapon angle
##   off     free hand from its shoulder (Blade only)
##   slide   how far along the shaft the front hand sits (Spear only)
##   grip    gap between the two hands on the shaft (Spear only)
##   feet    front and back foot positions
##   drop    0..1, weapon leaves the hand and lies at x = rest
##   pin     0..1, feet go to foot_far/foot_near instead of stepping
##   flat    0..1, the whole body is lying down      toe  foot angle when pinned
## Move keys are [ms from impact, changes from guard, easing into this key].

const GUARD := {
	"blade": {"hip": Vector2(0, -41), "lean": 5.0, "head": 0.0, "hand": Vector2(17, 13), "aim": -38.0, "off": Vector2(5, 22), "slide": 0.0, "grip": 0.0, "feet": Vector2(15, -13), "drop": 0.0, "rest": 14.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "foot_far": Vector2(15, -7), "foot_near": Vector2(-13, -7)},
	"spear": {"hip": Vector2(-1, -41), "lean": 4.0, "head": 0.0, "hand": Vector2(13, 13), "aim": -16.0, "off": Vector2(0, 0), "slide": 52.0, "grip": 24.0, "feet": Vector2(14, -14), "drop": 0.0, "rest": -34.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "foot_far": Vector2(14, -7), "foot_near": Vector2(-14, -7)},
}

const MOVES := {
	"blade": {
		# Overhead diagonal cut.
		"bladeCut": [[-350, {}, "io"],
			[-130, {"hip": Vector2(-5, -40), "lean": -9.0, "head": 6.0, "hand": Vector2(2, -25), "aim": -138.0, "off": Vector2(12, 14)}, "io"],
			[0, {"hip": Vector2(9, -37), "lean": 17.0, "head": -8.0, "hand": Vector2(26, 2), "aim": 4.0, "off": Vector2(-10, 20), "feet": Vector2(23, -15)}, "in"],
			[95, {"hip": Vector2(10, -36), "lean": 23.0, "head": -10.0, "hand": Vector2(17, 21), "aim": 62.0, "off": Vector2(-14, 17), "feet": Vector2(23, -15)}, "out"],
			[230, {"hip": Vector2(8, -37), "lean": 20.0, "head": -9.0, "hand": Vector2(12, 22), "aim": 74.0, "off": Vector2(-11, 18), "feet": Vector2(22, -15)}, "io"],
			[520, {}, "io"]],
		# Rising cut from the hip.
		"bladeSweep": [[-350, {}, "io"],
			[-130, {"hip": Vector2(-3, -35), "lean": 14.0, "head": -8.0, "hand": Vector2(-8, 22), "aim": 148.0, "off": Vector2(16, 14)}, "io"],
			[0, {"hip": Vector2(9, -35), "lean": 13.0, "head": -6.0, "hand": Vector2(25, 11), "aim": 14.0, "off": Vector2(-8, 21), "feet": Vector2(22, -16)}, "in"],
			[110, {"hip": Vector2(8, -40), "lean": -2.0, "head": 0.0, "hand": Vector2(17, -21), "aim": -84.0, "off": Vector2(-14, 18), "feet": Vector2(22, -15)}, "out"],
			[240, {"hip": Vector2(6, -41), "lean": -4.0, "head": 2.0, "hand": Vector2(12, -23), "aim": -102.0, "off": Vector2(-12, 18), "feet": Vector2(21, -14)}, "io"],
			[520, {}, "io"]],
		# Straight stepping thrust.
		"bladeThrust": [[-350, {}, "io"],
			[-120, {"hip": Vector2(-7, -38), "lean": -6.0, "hand": Vector2(-7, 13), "aim": -4.0, "off": Vector2(20, 8)}, "io"],
			[0, {"hip": Vector2(12, -36), "lean": 15.0, "head": -8.0, "hand": Vector2(28, 1), "aim": -2.0, "off": Vector2(-15, 16), "feet": Vector2(26, -16)}, "in"],
			[130, {"hip": Vector2(12, -36), "lean": 14.0, "head": -8.0, "hand": Vector2(27, 3), "aim": 1.0, "off": Vector2(-15, 16), "feet": Vector2(26, -16)}, "out"],
			[480, {}, "io"]],
		# Long committed lunge.
		"bladeLunge": [[-350, {}, "io"],
			[-140, {"hip": Vector2(-10, -35), "lean": -9.0, "head": 4.0, "hand": Vector2(-10, 10), "aim": -9.0, "off": Vector2(22, 4)}, "io"],
			[0, {"hip": Vector2(18, -30), "lean": 23.0, "head": -14.0, "hand": Vector2(28, 0), "aim": 1.0, "off": Vector2(-19, 11), "feet": Vector2(35, -20)}, "in"],
			[190, {"hip": Vector2(18, -29), "lean": 24.0, "head": -14.0, "hand": Vector2(27, 3), "aim": 5.0, "off": Vector2(-19, 12), "feet": Vector2(35, -20)}, "out"],
			[640, {}, "io"]],
		# Guard Break: the heavy overhead skill.
		"skill": [[-470, {}, "io"],
			[-170, {"hip": Vector2(-7, -44), "lean": -16.0, "head": 10.0, "hand": Vector2(4, -28), "aim": -164.0, "off": Vector2(12, -14)}, "io"],
			[-90, {"hip": Vector2(-4, -45), "lean": -17.0, "head": 10.0, "hand": Vector2(5, -28), "aim": -168.0, "off": Vector2(12, -15)}, "io"],
			[0, {"hip": Vector2(14, -33), "lean": 27.0, "head": -14.0, "hand": Vector2(25, 9), "aim": 14.0, "off": Vector2(-10, 20), "feet": Vector2(31, -18)}, "in"],
			[90, {"hip": Vector2(15, -29), "lean": 36.0, "head": -18.0, "hand": Vector2(17, 21), "aim": 60.0, "off": Vector2(-14, 18), "feet": Vector2(31, -18)}, "out"],
			[380, {"hip": Vector2(14, -30), "lean": 34.0, "head": -16.0, "hand": Vector2(14, 22), "aim": 66.0, "off": Vector2(-13, 18), "feet": Vector2(31, -18)}, "io"],
			[760, {}, "io"]],
		"block": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-3, -38), "lean": -3.0, "head": 4.0, "hand": Vector2(19, -4), "aim": -82.0, "off": Vector2(20, 2)}, "out"],
			[60, {"hip": Vector2(-8, -36), "lean": -10.0, "head": 8.0, "hand": Vector2(13, -5), "aim": -98.0, "off": Vector2(15, 2), "feet": Vector2(13, -18)}, "out"],
			[230, {"hip": Vector2(-5, -38), "lean": -5.0, "head": 4.0, "hand": Vector2(17, -1), "aim": -76.0, "off": Vector2(14, 8)}, "io"],
			[430, {}, "io"]],
	},
	"spear": {
		"spearThrust": [[-500, {}, "io"],
			[-150, {"hip": Vector2(-10, -37), "lean": -8.0, "head": 5.0, "hand": Vector2(3, 12), "aim": -5.0, "slide": 56.0, "grip": 27.0}, "io"],
			[0, {"hip": Vector2(13, -35), "lean": 17.0, "head": -9.0, "hand": Vector2(27, 3), "aim": -1.0, "slide": 46.0, "grip": 24.0, "feet": Vector2(28, -18)}, "in"],
			[130, {"hip": Vector2(13, -35), "lean": 16.0, "head": -9.0, "hand": Vector2(26, 5), "aim": 1.0, "slide": 47.0, "grip": 24.0, "feet": Vector2(28, -18)}, "out"],
			[330, {"hip": Vector2(2, -39), "lean": 6.0, "hand": Vector2(10, 14), "aim": -8.0, "slide": 54.0}, "io"],
			[620, {}, "io"]],
		"spearSweep": [[-500, {}, "io"],
			[-150, {"hip": Vector2(-6, -38), "lean": -8.0, "head": 4.0, "hand": Vector2(8, -13), "aim": -84.0, "slide": 50.0, "grip": 22.0}, "io"],
			[0, {"hip": Vector2(9, -33), "lean": 18.0, "head": -9.0, "hand": Vector2(24, 11), "aim": 9.0, "slide": 50.0, "grip": 24.0, "feet": Vector2(25, -18)}, "in"],
			[110, {"hip": Vector2(9, -32), "lean": 22.0, "head": -10.0, "hand": Vector2(19, 18), "aim": 27.0, "slide": 51.0, "grip": 24.0, "feet": Vector2(25, -18)}, "out"],
			[270, {"hip": Vector2(6, -34), "lean": 16.0, "head": -8.0, "hand": Vector2(17, 18), "aim": 21.0, "slide": 52.0, "feet": Vector2(24, -17)}, "io"],
			[600, {}, "io"]],
		"spearJab": [[-400, {}, "io"],
			[-110, {"hip": Vector2(-5, -39), "lean": -2.0, "hand": Vector2(5, 11), "aim": -9.0, "slide": 60.0}, "io"],
			[0, {"hip": Vector2(8, -38), "lean": 12.0, "head": -6.0, "hand": Vector2(27, 0), "aim": -4.0, "slide": 54.0, "feet": Vector2(22, -15)}, "in"],
			[90, {"hip": Vector2(7, -38), "lean": 11.0, "head": -6.0, "hand": Vector2(25, 3), "aim": -3.0, "slide": 55.0, "feet": Vector2(22, -15)}, "out"],
			[380, {}, "io"]],
		# Choked up on the shaft for a cramped jab.
		"spearCloseJab": [[-450, {}, "io"],
			[-130, {"hip": Vector2(-8, -37), "lean": -8.0, "head": 4.0, "hand": Vector2(2, 6), "aim": 5.0, "slide": 76.0, "grip": 26.0}, "io"],
			[0, {"hip": Vector2(5, -37), "lean": 10.0, "head": -5.0, "hand": Vector2(25, 5), "aim": 2.0, "slide": 72.0, "grip": 26.0, "feet": Vector2(20, -15)}, "in"],
			[100, {"hip": Vector2(5, -37), "lean": 10.0, "head": -5.0, "hand": Vector2(23, 7), "aim": 4.0, "slide": 72.0, "grip": 26.0, "feet": Vector2(20, -15)}, "out"],
			[430, {}, "io"]],
		"skill": [[-500, {}, "io"],
			[-170, {"hip": Vector2(-13, -34), "lean": -12.0, "head": 8.0, "hand": Vector2(0, 11), "aim": -3.0, "slide": 58.0, "grip": 28.0}, "io"],
			[0, {"hip": Vector2(18, -31), "lean": 24.0, "head": -13.0, "hand": Vector2(28, 1), "aim": 0.0, "slide": 41.0, "grip": 22.0, "feet": Vector2(35, -21)}, "in"],
			[210, {"hip": Vector2(18, -31), "lean": 23.0, "head": -13.0, "hand": Vector2(27, 3), "aim": 1.0, "slide": 42.0, "grip": 22.0, "feet": Vector2(35, -21)}, "out"],
			[700, {}, "io"]],
		"block": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-3, -38), "lean": -3.0, "head": 4.0, "hand": Vector2(18, -3), "aim": -66.0, "slide": 50.0, "grip": 26.0}, "out"],
			[60, {"hip": Vector2(-8, -36), "lean": -10.0, "head": 8.0, "hand": Vector2(13, -2), "aim": -78.0, "slide": 50.0, "grip": 26.0, "feet": Vector2(12, -19)}, "out"],
			[230, {"hip": Vector2(-5, -38), "lean": -5.0, "head": 4.0, "hand": Vector2(16, 2), "aim": -60.0, "slide": 51.0, "grip": 26.0}, "io"],
			[430, {}, "io"]],
	},
}

# Shared body reactions; the guard supplies whatever a reaction leaves out.
const REACTIONS := {
	"dodge": [[-190, {}, "io"],
		[0, {"hip": Vector2(-11, -35), "lean": -27.0, "head": 12.0, "feet": Vector2(12, -20)}, "out"],
		[120, {"hip": Vector2(-11, -34), "lean": -25.0, "head": 12.0, "feet": Vector2(12, -20)}, "io"],
		[400, {}, "io"]],
	"duck": [[-190, {}, "io"],
		[0, {"hip": Vector2(-9, -24), "lean": 20.0, "head": -10.0, "feet": Vector2(18, -21)}, "out"],
		[110, {"hip": Vector2(-9, -24), "lean": 19.0, "head": -9.0, "feet": Vector2(18, -21)}, "io"],
		[400, {}, "io"]],
	"hurt": [[0, {}, "io"],
		[55, {"hip": Vector2(-8, -38), "lean": -20.0, "head": -16.0, "feet": Vector2(11, -20)}, "out"],
		[150, {"hip": Vector2(-7, -36), "lean": -7.0, "head": 10.0, "feet": Vector2(11, -20)}, "io"],
		[420, {}, "io"]],
	# Beaten but alive: knees give way, then the fighter kneels, spent.
	"yield": [[0, {}, "io"],
		[90, {"hip": Vector2(-8, -38), "lean": -22.0, "head": -16.0, "off": Vector2(16, 8)}, "out"],
		[300, {"hip": Vector2(-4, -31), "lean": 6.0, "head": 14.0, "hand": Vector2(15, 17), "aim": 24.0, "off": Vector2(6, 21), "slide": 40.0}, "io"],
		[520, {"hip": Vector2(-3, -20), "lean": 20.0, "head": 12.0, "hand": Vector2(17, 20), "aim": 6.0, "off": Vector2(12, 19), "drop": 0.8, "pin": 1.0, "toe": 118.0, "foot_far": Vector2(-7, -5), "foot_near": Vector2(-14, -4)}, "in"],
		[620, {"hip": Vector2(-3, -17), "lean": 30.0, "head": 16.0, "hand": Vector2(12, 24), "aim": 3.0, "off": Vector2(12, 19), "drop": 1.0, "pin": 1.0, "toe": 118.0, "foot_far": Vector2(-7, -5), "foot_near": Vector2(-14, -4)}, "out"],
		[900, {"hip": Vector2(-3, -19), "lean": 21.0, "head": 14.0, "hand": Vector2(11, 22), "aim": 3.0, "off": Vector2(12, 18), "drop": 1.0, "pin": 1.0, "toe": 118.0, "foot_far": Vector2(-7, -5), "foot_near": Vector2(-14, -4)}, "io"]],
	# Killed: thrown back off the feet, one bounce, then stretched out.
	"fall": [[0, {}, "io"],
		[100, {"hip": Vector2(-10, -37), "lean": -28.0, "head": -18.0, "hand": Vector2(20, -10), "aim": -70.0, "off": Vector2(14, -12)}, "out"],
		[360, {"hip": Vector2(-16, -25), "lean": -56.0, "head": -8.0, "hand": Vector2(16, -20), "aim": -30.0, "off": Vector2(2, -20), "drop": 0.5, "pin": 0.8, "flat": 0.4, "toe": -50.0, "foot_far": Vector2(18, -13), "foot_near": Vector2(16, -7)}, "io"],
		[540, {"hip": Vector2(4, -7), "lean": -90.0, "head": -4.0, "hand": Vector2(-15, -20), "aim": 8.0, "off": Vector2(20, 1), "drop": 1.0, "pin": 1.0, "flat": 1.0, "toe": -70.0, "foot_far": Vector2(26, -13), "foot_near": Vector2(36, -3)}, "in"],
		[650, {"hip": Vector2(4, -12), "lean": -84.0, "head": 9.0, "hand": Vector2(-12, -21), "aim": 4.0, "off": Vector2(21, 3), "drop": 1.0, "pin": 1.0, "flat": 1.0, "toe": -62.0, "foot_far": Vector2(26, -16), "foot_near": Vector2(36, -8)}, "out"],
		[780, {"hip": Vector2(4, -7), "lean": -90.0, "head": -9.0, "hand": Vector2(-20, -13), "aim": 4.0, "off": Vector2(22, 7), "drop": 1.0, "pin": 1.0, "flat": 1.0, "toe": -72.0, "foot_far": Vector2(25, -12), "foot_near": Vector2(37, -2)}, "in"]],
}
const VICTORY := {
	"blade": {"hip": Vector2(0, -42), "lean": -4.0, "head": -6.0, "hand": Vector2(9, -27), "aim": -78.0, "off": Vector2(-7, 21), "feet": Vector2(11, -10)},
	"spear": {"hip": Vector2(0, -42), "lean": -3.0, "head": -5.0, "hand": Vector2(12, -18), "aim": -80.0, "slide": 50.0, "grip": 26.0, "feet": Vector2(11, -10)},
}


static func guard(type: String) -> Dictionary:
	return GUARD[type].duplicate()


static func victory(type: String) -> Dictionary:
	return GUARD[type].merged(VICTORY[type], true)


static func keys(type: String, move: String) -> Array:
	return MOVES[type].get(move, REACTIONS.get(move, []))


static func blend(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = lerp(a[k], b[k], w)
	return out


static func ease_by(x: float, kind: String) -> float:
	match kind:
		"in": return x * x * x * (0.35 + 0.65 * x)
		"out": return 1.0 - pow(1.0 - x, 3)
	return x * x * (3.0 - 2.0 * x)


## The exact pose at any moment, so motion is as smooth as the display allows.
static func sample(type: String, move: String, ms: float) -> Dictionary:
	var list := keys(type, move)
	var stance: Dictionary = GUARD[type]
	var previous: Dictionary = stance.duplicate()
	for i in list.size():
		var pose: Dictionary = stance.merged(list[i][1], true)
		if ms <= list[i][0]:
			if i == 0:
				return pose
			var from: float = list[i - 1][0]
			return blend(previous, pose, ease_by((ms - from) / (list[i][0] - from), list[i][2]))
		previous = pose
	return previous


static func start_of(type: String, move: String) -> float:
	return keys(type, move)[0][0]


static func end_of(type: String, move: String) -> float:
	return keys(type, move)[-1][0]
