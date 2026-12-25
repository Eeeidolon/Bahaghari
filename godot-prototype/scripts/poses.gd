class_name Poses
extends RefCounted
## Every pose and move. Distances are source-art pixels, x forward, y down,
## angles in degrees (0 = pointing at the opponent, negative = up).
##   hip     waist position above the ground point
##   lean    torso tilt, + is forward          head   extra head tilt
##   hand    weapon hand from its shoulder     aim    weapon angle
##   off     free hand from its shoulder (Blade only)
##   two     1 while the free hand is on the grip too (Blade only)
##   aim2    angle of the second knife (Skirmisher only)
##   tilt    turn of the shield (Shield Fighter only)
##   twist   how far the rear shoulder comes round
##   lead    1 when the rear hand (shield or second knife) lands the blow
##   slide   how far along the shaft the front hand sits (Spear only)
##   grip    gap between the two hands on the shaft (Spear only)
##   feet    front and back foot positions
##   drop    0..1, weapon leaves the hand and lies at x = rest
##   pin     0..1, feet go to foot_far/foot_near instead of stepping
##   flat    0..1, the whole body is lying down      toe  foot angle when pinned
##   air     how far the feet are off the ground (a jump)
##   spin    0..1, one full turn on the spot     flip   0..1, one backward somersault
##   butt    1 when the blow lands with the other end of the shaft
##   draw    0..1, bow string pulled to the rear hand     arrow  1 while that hand holds an arrow
##   kick    0..1, the front foot leaves the ground for foot_far
##   short   1 when a Javelin Fighter strikes with the short blade
##   lead 2  the rear elbow lands the blow
## Move keys are [ms from impact, changes from guard, easing into this key].

## Different ways to show each attack the rules know. They change nothing but the look.
const VARIANTS := {
	"bladeCut": ["bladeCut", "backCut", "leapCut"],
	"bladeSweep": ["bladeSweep", "legCut", "spinCut"],
	"bladeThrust": ["bladeThrust", "feintThrust"],
	"bladeLunge": ["bladeLunge", "leapStab"],
	"spearThrust": ["spearThrust", "risingThrust", "twirlThrust"],
	"spearSweep": ["spearSweep", "legSweep", "slam"],
	"spearJab": ["spearJab", "highJab", "doubleJab"],
	"spearCloseJab": ["spearCloseJab", "buttStrike"],
	"shieldBash": ["shieldBash", "shieldRam", "shieldRise"],
	"shieldCut": ["shieldCut", "shieldStab", "shinCut", "turnCut"],
	"knifeJab": ["knifeJab", "crossJab", "oneTwo"],
	"knifeCut": ["knifeCut", "twinCut", "ankleCut"],
	"knifeLunge": ["knifeLunge", "pounce"],
	"chop": ["chop", "turnChop", "hew"],
	"haft": ["buttStrike", "haftPush"],
	"overhead": ["overhead", "leapOverhead"],
	"punch": ["punch", "cross", "jabCross"],
	"body": ["body", "liverHook"],
	"elbow": ["elbow", "spinElbow"],
	"kick": ["kick", "roundKick"],
	"staffJab": ["spearJab", "highJab", "doubleJab"],
	"staffSwing": ["spearSweep", "slam", "whirl"],
	"staffSweep": ["legSweep", "spinSweep"],
	"butt": ["buttStrike", "liftButt"],
	"aim": ["aim", "kneelShot"],
	"quickShot": ["quickShot", "leanShot"],
	"shove": ["shove", "bowSwing"],
	"cast": ["cast", "hopCast"],
	"shortThrust": ["shortThrust", "overStab"],
	"sidearm": ["sideCut", "sideStab"],
}
## Styles that borrow whatever they do not define themselves.
const LIKE := {"heavy": "spear", "staff": "spear", "javelin": "spear", "archer": "shield"}
const LOW := ["legCut", "legSweep", "shinCut", "ankleCut", "spinSweep"]
const HIGH := ["bladeCut", "backCut", "leapCut", "spinCut", "spearSweep", "slam", "highJab", "shieldCut", "shieldRise", "turnCut", "knifeCut", "twinCut", "pounce", "chop", "turnChop", "hew", "overhead", "leapOverhead", "whirl", "elbow", "spinElbow", "roundKick", "cross", "bowSwing", "overStab", "sideCut"]
const HURT := ["hurt", "gut", "buckle", "stagger"]
const BLOCKS := ["hold", "block", "lowBlock", "parry"]
const DODGES := ["dodge", "slip", "duck", "hop", "backflip"]

const GUARD := {
	"blade": {"two": 1.0, "hip": Vector2(0, -45), "lean": 5.0, "head": 0.0, "hand": Vector2(13, 13), "aim": -46.0, "off": Vector2(5, 22), "slide": 0.0, "grip": 0.0, "feet": Vector2(15, -13), "drop": 0.0, "rest": 14.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "air": 0.0, "spin": 0.0, "flip": 0.0, "twist": 0.0, "lead": 0.0, "aim2": -25.0, "tilt": 0.0, "butt": 0.0, "draw": 0.0, "arrow": 0.0, "kick": 0.0, "short": 0.0, "over": 0.0, "foot_far": Vector2(15, -7), "foot_near": Vector2(-13, -7)},
	"spear": {"two": 0.0, "hip": Vector2(-1, -45), "lean": 4.0, "head": 0.0, "hand": Vector2(13, 13), "aim": -16.0, "off": Vector2(0, 0), "slide": 52.0, "grip": 24.0, "feet": Vector2(14, -14), "drop": 0.0, "rest": -34.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "air": 0.0, "spin": 0.0, "flip": 0.0, "twist": 0.0, "lead": 0.0, "aim2": -25.0, "tilt": 0.0, "butt": 0.0, "draw": 0.0, "arrow": 0.0, "kick": 0.0, "short": 0.0, "over": 0.0, "foot_far": Vector2(14, -7), "foot_near": Vector2(-14, -7)},
	"shield": {"two": 0.0, "hip": Vector2(0, -45), "lean": 6.0, "head": 0.0, "hand": Vector2(21, 14), "aim": -28.0, "off": Vector2(16, 14), "slide": 0.0, "grip": 0.0, "feet": Vector2(15, -13), "drop": 0.0, "rest": 14.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "air": 0.0, "spin": 0.0, "flip": 0.0, "twist": 0.0, "lead": 0.0, "aim2": -25.0, "tilt": 0.0, "butt": 0.0, "draw": 0.0, "arrow": 0.0, "kick": 0.0, "short": 0.0, "over": 0.0, "foot_far": Vector2(15, -7), "foot_near": Vector2(-13, -7)},
	"skirmisher": {"two": 0.0, "hip": Vector2(0, -42), "lean": 11.0, "head": -5.0, "hand": Vector2(18, 7), "aim": -30.0, "off": Vector2(8, 20), "slide": 0.0, "grip": 0.0, "feet": Vector2(15, -13), "drop": 0.0, "rest": 14.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "air": 0.0, "spin": 0.0, "flip": 0.0, "twist": 0.0, "lead": 0.0, "aim2": -4.0, "tilt": 0.0, "butt": 0.0, "draw": 0.0, "arrow": 0.0, "kick": 0.0, "short": 0.0, "over": 0.0, "foot_far": Vector2(15, -7), "foot_near": Vector2(-13, -7)},
	"heavy": {"two": 0.0, "hip": Vector2(-1, -44), "lean": 6.0, "head": 0.0, "hand": Vector2(12, 11), "aim": -54.0, "off": Vector2(8, 20), "slide": 46.0, "grip": 24.0, "feet": Vector2(15, -15), "drop": 0.0, "rest": -34.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "air": 0.0, "spin": 0.0, "flip": 0.0, "twist": 0.0, "lead": 0.0, "aim2": -4.0, "tilt": 0.0, "butt": 0.0, "draw": 0.0, "arrow": 0.0, "kick": 0.0, "short": 0.0, "over": 0.0, "foot_far": Vector2(15, -7), "foot_near": Vector2(-13, -7)},
	"brawler": {"two": 0.0, "hip": Vector2(0, -42), "lean": 11.0, "head": -5.0, "hand": Vector2(21, 2), "aim": 0.0, "off": Vector2(17, 7), "slide": 0.0, "grip": 0.0, "feet": Vector2(14, -14), "drop": 0.0, "rest": 14.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "air": 0.0, "spin": 0.0, "flip": 0.0, "twist": 3.0, "lead": 0.0, "aim2": 0.0, "tilt": 0.0, "butt": 0.0, "draw": 0.0, "arrow": 0.0, "kick": 0.0, "short": 0.0, "over": 0.0, "foot_far": Vector2(15, -7), "foot_near": Vector2(-13, -7)},
	"staff": {"two": 0.0, "hip": Vector2(-1, -45), "lean": 4.0, "head": 0.0, "hand": Vector2(14, 8), "aim": -42.0, "off": Vector2(8, 20), "slide": 58.0, "grip": 27.0, "feet": Vector2(14, -14), "drop": 0.0, "rest": -34.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "air": 0.0, "spin": 0.0, "flip": 0.0, "twist": 0.0, "lead": 0.0, "aim2": -4.0, "tilt": 0.0, "butt": 0.0, "draw": 0.0, "arrow": 0.0, "kick": 0.0, "short": 0.0, "over": 0.0, "foot_far": Vector2(15, -7), "foot_near": Vector2(-13, -7)},
	"archer": {"two": 0.0, "hip": Vector2(0, -45), "lean": 3.0, "head": 0.0, "hand": Vector2(28, 7), "aim": -4.0, "off": Vector2(4, 23), "slide": 0.0, "grip": 0.0, "feet": Vector2(14, -13), "drop": 0.0, "rest": 14.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "air": 0.0, "spin": 0.0, "flip": 0.0, "twist": 0.0, "lead": 0.0, "aim2": -20.0, "tilt": 0.0, "butt": 0.0, "draw": 0.0, "arrow": 0.0, "kick": 0.0, "short": 0.0, "over": 0.0, "foot_far": Vector2(15, -7), "foot_near": Vector2(-13, -7)},
	"javelin": {"two": 1.0, "hip": Vector2(0, -45), "lean": 5.0, "head": -1.0, "hand": Vector2(14, 10), "aim": -20.0, "off": Vector2(12, 14), "slide": 52.0, "grip": 22.0, "feet": Vector2(15, -14), "drop": 0.0, "rest": -34.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "air": 0.0, "spin": 0.0, "flip": 0.0, "twist": 0.0, "lead": 0.0, "aim2": -4.0, "tilt": 0.0, "butt": 0.0, "draw": 0.0, "arrow": 0.0, "kick": 0.0, "short": 0.0, "over": 0.0, "foot_far": Vector2(15, -7), "foot_near": Vector2(-13, -7)},
}

const MOVES := {
	"blade": {
		# Overhead diagonal cut.
		"bladeCut": [[-350, {}, "io"],
			[-130, {"hip": Vector2(-5, -44), "lean": -9.0, "head": 6.0, "hand": Vector2(2, -25), "aim": -138.0, "off": Vector2(12, 14)}, "io"],
			[0, {"hip": Vector2(9, -41), "lean": 17.0, "head": -8.0, "hand": Vector2(26, 2), "aim": 4.0, "off": Vector2(-10, 20), "feet": Vector2(23, -15)}, "in"],
			[95, {"hip": Vector2(10, -40), "lean": 23.0, "head": -10.0, "hand": Vector2(17, 21), "aim": 62.0, "off": Vector2(-14, 17), "feet": Vector2(23, -15)}, "out"],
			[230, {"hip": Vector2(8, -41), "lean": 20.0, "head": -9.0, "hand": Vector2(12, 22), "aim": 74.0, "off": Vector2(-11, 18), "feet": Vector2(22, -15)}, "io"],
			[520, {}, "io"]],
		# Rising cut from the hip.
		"bladeSweep": [[-350, {}, "io"],
			[-130, {"hip": Vector2(-3, -39), "lean": 14.0, "head": -8.0, "hand": Vector2(-8, 22), "aim": 148.0, "off": Vector2(16, 14)}, "io"],
			[0, {"hip": Vector2(9, -39), "lean": 13.0, "head": -6.0, "hand": Vector2(25, 11), "aim": 14.0, "off": Vector2(-8, 21), "feet": Vector2(22, -16)}, "in"],
			[110, {"hip": Vector2(8, -44), "lean": -2.0, "head": 0.0, "hand": Vector2(17, -21), "aim": -84.0, "off": Vector2(-14, 18), "feet": Vector2(22, -15)}, "out"],
			[240, {"hip": Vector2(6, -45), "lean": -4.0, "head": 2.0, "hand": Vector2(12, -23), "aim": -102.0, "off": Vector2(-12, 18), "feet": Vector2(21, -14)}, "io"],
			[520, {}, "io"]],
		# Straight stepping thrust.
		"bladeThrust": [[-350, {}, "io"],
			[-120, {"hip": Vector2(-7, -42), "lean": -6.0, "hand": Vector2(-7, 13), "aim": -4.0, "off": Vector2(20, 8)}, "io"],
			[0, {"two": 0.0, "hip": Vector2(12, -40), "lean": 15.0, "head": -8.0, "hand": Vector2(28, 1), "aim": -2.0, "off": Vector2(-15, 16), "feet": Vector2(26, -16)}, "in"],
			[130, {"two": 0.0, "hip": Vector2(12, -40), "lean": 14.0, "head": -8.0, "hand": Vector2(27, 3), "aim": 1.0, "off": Vector2(-15, 16), "feet": Vector2(26, -16)}, "out"],
			[480, {}, "io"]],
		# Long committed lunge.
		"bladeLunge": [[-350, {}, "io"],
			[-140, {"hip": Vector2(-10, -39), "lean": -9.0, "head": 4.0, "hand": Vector2(-10, 10), "aim": -9.0, "off": Vector2(22, 4)}, "io"],
			[0, {"two": 0.0, "hip": Vector2(18, -34), "lean": 23.0, "head": -14.0, "hand": Vector2(28, 0), "aim": 1.0, "off": Vector2(-19, 11), "feet": Vector2(35, -20)}, "in"],
			[190, {"two": 0.0, "hip": Vector2(18, -33), "lean": 24.0, "head": -14.0, "hand": Vector2(27, 3), "aim": 5.0, "off": Vector2(-19, 12), "feet": Vector2(35, -20)}, "out"],
			[640, {}, "io"]],
		# Guard Break: the heavy overhead skill.
		"skill": [[-470, {}, "io"],
			[-170, {"hip": Vector2(-7, -48), "lean": -16.0, "head": 10.0, "hand": Vector2(4, -28), "aim": -164.0, "off": Vector2(12, -14)}, "io"],
			[-90, {"hip": Vector2(-4, -49), "lean": -17.0, "head": 10.0, "hand": Vector2(5, -28), "aim": -168.0, "off": Vector2(12, -15)}, "io"],
			[0, {"hip": Vector2(14, -37), "lean": 27.0, "head": -14.0, "hand": Vector2(25, 9), "aim": 14.0, "off": Vector2(-10, 20), "feet": Vector2(31, -18)}, "in"],
			[90, {"hip": Vector2(15, -33), "lean": 36.0, "head": -18.0, "hand": Vector2(17, 21), "aim": 60.0, "off": Vector2(-14, 18), "feet": Vector2(31, -18)}, "out"],
			[380, {"hip": Vector2(14, -34), "lean": 34.0, "head": -16.0, "hand": Vector2(14, 22), "aim": 66.0, "off": Vector2(-13, 18), "feet": Vector2(31, -18)}, "io"],
			[760, {}, "io"]],
		# Backhand cut, rising across the body.
		"backCut": [[-360, {}, "io"],
			[-130, {"hip": Vector2(-5, -43), "lean": 13.0, "head": -8.0, "hand": Vector2(-6, 6), "aim": -158.0, "off": Vector2(14, 17)}, "io"],
			[0, {"hip": Vector2(9, -42), "lean": 9.0, "head": -5.0, "hand": Vector2(29, -3), "aim": -10.0, "off": Vector2(-10, 18), "feet": Vector2(23, -15)}, "in"],
			[105, {"hip": Vector2(9, -44), "lean": -4.0, "head": 2.0, "hand": Vector2(20, -19), "aim": -78.0, "off": Vector2(-15, 14), "feet": Vector2(23, -15)}, "out"],
			[240, {"hip": Vector2(7, -44), "lean": -4.0, "head": 2.0, "hand": Vector2(16, -20), "aim": -92.0, "off": Vector2(-13, 16), "feet": Vector2(22, -14)}, "io"],
			[530, {}, "io"]],
		# Jump and come down with the blade.
		"leapCut": [[-430, {}, "io"],
			[-280, {"hip": Vector2(-4, -35), "lean": 17.0, "head": -8.0, "hand": Vector2(4, 4), "aim": -120.0, "off": Vector2(-8, 18)}, "out"],
			[-120, {"hip": Vector2(2, -63), "lean": -13.0, "head": 8.0, "hand": Vector2(3, -28), "aim": -152.0, "off": Vector2(15, -8), "air": 17.0, "feet": Vector2(12, -9)}, "out"],
			[0, {"hip": Vector2(12, -41), "lean": 22.0, "head": -12.0, "hand": Vector2(27, 4), "aim": 11.0, "off": Vector2(-12, 16), "feet": Vector2(28, -16)}, "in"],
			[100, {"hip": Vector2(13, -32), "lean": 34.0, "head": -18.0, "hand": Vector2(17, 21), "aim": 62.0, "off": Vector2(-15, 12), "feet": Vector2(28, -16)}, "out"],
			[300, {"hip": Vector2(12, -34), "lean": 30.0, "head": -15.0, "hand": Vector2(14, 22), "aim": 66.0, "off": Vector2(-13, 16), "feet": Vector2(28, -16)}, "io"],
			[620, {}, "io"]],
		# Low cut at the legs.
		"legCut": [[-390, {}, "io"],
			[-140, {"hip": Vector2(-5, -35), "lean": 22.0, "head": -14.0, "hand": Vector2(-8, 15), "aim": 158.0, "off": Vector2(18, 8), "feet": Vector2(17, -17)}, "io"],
			[0, {"hip": Vector2(10, -28), "lean": 30.0, "head": -20.0, "hand": Vector2(26, 15), "aim": 13.0, "off": Vector2(-14, 10), "feet": Vector2(27, -21)}, "in"],
			[110, {"hip": Vector2(11, -28), "lean": 24.0, "head": -15.0, "hand": Vector2(29, 3), "aim": -24.0, "off": Vector2(-17, 6), "feet": Vector2(27, -21)}, "out"],
			[250, {"hip": Vector2(9, -31), "lean": 20.0, "head": -13.0, "hand": Vector2(25, 3), "aim": -30.0, "off": Vector2(-14, 10), "feet": Vector2(26, -20)}, "io"],
			[560, {}, "io"]],
		# Full turn into a level cut.
		"spinCut": [[-440, {}, "io"],
			[-250, {"hip": Vector2(-3, -39), "lean": 12.0, "head": -6.0, "hand": Vector2(8, 17), "aim": 22.0, "off": Vector2(8, 16)}, "out"],
			[-60, {"hip": Vector2(5, -43), "lean": 2.0, "hand": Vector2(21, 6), "aim": -14.0, "off": Vector2(-12, 8), "spin": 1.0}, "lin"],
			[0, {"hip": Vector2(11, -40), "lean": 14.0, "head": -7.0, "hand": Vector2(29, 3), "aim": 2.0, "off": Vector2(-16, 10), "spin": 1.0, "feet": Vector2(25, -16)}, "lin"],
			[120, {"hip": Vector2(12, -37), "lean": 22.0, "head": -10.0, "hand": Vector2(16, 21), "aim": 52.0, "off": Vector2(-15, 14), "spin": 1.0, "feet": Vector2(25, -16)}, "out"],
			[280, {"hip": Vector2(9, -38), "lean": 18.0, "head": -9.0, "hand": Vector2(14, 20), "aim": 48.0, "off": Vector2(-10, 17), "spin": 1.0, "feet": Vector2(24, -15)}, "io"],
			[570, {"spin": 1.0}, "io"]],
		# Show a high cut, then thrust.
		"feintThrust": [[-460, {}, "io"],
			[-290, {"hip": Vector2(-1, -46), "lean": -7.0, "head": 4.0, "hand": Vector2(7, -24), "aim": -112.0, "off": Vector2(12, 12)}, "out"],
			[-110, {"hip": Vector2(-8, -40), "lean": -4.0, "hand": Vector2(-7, 12), "aim": -4.0, "off": Vector2(21, 6)}, "io"],
			[0, {"two": 0.0, "hip": Vector2(14, -39), "lean": 17.0, "head": -9.0, "hand": Vector2(28, 1), "aim": -2.0, "off": Vector2(-17, 13), "feet": Vector2(28, -17)}, "in"],
			[140, {"two": 0.0, "hip": Vector2(14, -39), "lean": 16.0, "head": -9.0, "hand": Vector2(27, 3), "aim": 1.0, "off": Vector2(-17, 13), "feet": Vector2(28, -17)}, "out"],
			[500, {}, "io"]],
		# Spring forward behind the point.
		"leapStab": [[-450, {}, "io"],
			[-290, {"hip": Vector2(-9, -33), "lean": 14.0, "head": -6.0, "hand": Vector2(-8, 8), "aim": -8.0, "off": Vector2(18, 8)}, "out"],
			[-110, {"hip": Vector2(3, -57), "lean": 4.0, "head": 0.0, "hand": Vector2(-6, -14), "aim": 12.0, "off": Vector2(20, -4), "air": 14.0, "feet": Vector2(16, -10)}, "out"],
			[0, {"two": 0.0, "hip": Vector2(19, -37), "lean": 26.0, "head": -15.0, "hand": Vector2(28, 6), "aim": 13.0, "off": Vector2(-20, 6), "feet": Vector2(35, -19)}, "in"],
			[180, {"two": 0.0, "hip": Vector2(19, -33), "lean": 28.0, "head": -16.0, "hand": Vector2(27, 8), "aim": 16.0, "off": Vector2(-20, 8), "feet": Vector2(35, -19)}, "out"],
			[640, {}, "io"]],
		# Drop the blade across the legs.
		"lowBlock": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-3, -36), "lean": 14.0, "head": -8.0, "hand": Vector2(23, 14), "aim": 58.0, "off": Vector2(6, 18), "feet": Vector2(16, -18)}, "out"],
			[70, {"hip": Vector2(-8, -35), "lean": 8.0, "head": -4.0, "hand": Vector2(18, 15), "aim": 72.0, "off": Vector2(4, 18), "feet": Vector2(14, -20)}, "out"],
			[230, {"hip": Vector2(-5, -39), "lean": 6.0, "hand": Vector2(17, 14), "aim": 40.0}, "io"],
			[430, {}, "io"]],
		# Beat the weapon aside.
		"parry": [[-180, {}, "io"],
			[-50, {"hip": Vector2(-4, -44), "lean": -4.0, "hand": Vector2(12, 10), "aim": -30.0, "off": Vector2(10, 14)}, "out"],
			[15, {"hip": Vector2(1, -44), "lean": 5.0, "head": -2.0, "hand": Vector2(25, -8), "aim": -72.0, "off": Vector2(-8, 14)}, "in"],
			[110, {"hip": Vector2(0, -44), "lean": 2.0, "hand": Vector2(20, -20), "aim": -118.0, "off": Vector2(-12, 12)}, "out"],
			[230, {"hip": Vector2(0, -44), "lean": 2.0, "hand": Vector2(18, -16), "aim": -104.0, "off": Vector2(-8, 16)}, "io"],
			[450, {}, "io"]],
		# The Datu calls the order.
		"rally": [[-420, {}, "io"],
			[-60, {"hip": Vector2(0, -47), "lean": -8.0, "head": -6.0, "hand": Vector2(12, -28), "aim": -92.0, "off": Vector2(20, -14), "two": 0.0}, "out"],
			[260, {"hip": Vector2(1, -46), "lean": -4.0, "head": -6.0, "hand": Vector2(14, -27), "aim": -84.0, "off": Vector2(24, -8), "two": 0.0}, "io"],
			[480, {"hip": Vector2(0, -46), "lean": -6.0, "head": -6.0, "hand": Vector2(12, -28), "aim": -92.0, "off": Vector2(20, -12), "two": 0.0}, "io"],
			[820, {}, "io"]],
		# A nod to the opponent before the bout.
		"salute": [[-500, {}, "io"],
			[0, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(20, -6), "aim": -82.0, "off": Vector2(4, 22), "two": 0.0}, "out"],
			[260, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(20, -6), "aim": -82.0, "off": Vector2(4, 22), "two": 0.0}, "io"],
			[620, {}, "io"]],
		"block": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-3, -42), "lean": -3.0, "head": 4.0, "hand": Vector2(19, -4), "aim": -82.0, "off": Vector2(20, 2)}, "out"],
			[60, {"hip": Vector2(-8, -40), "lean": -10.0, "head": 8.0, "hand": Vector2(13, -5), "aim": -98.0, "off": Vector2(15, 2), "feet": Vector2(13, -18)}, "out"],
			[230, {"hip": Vector2(-5, -42), "lean": -5.0, "head": 4.0, "hand": Vector2(17, -1), "aim": -76.0, "off": Vector2(14, 8)}, "io"],
			[430, {}, "io"]],
	},
	"spear": {
		"spearThrust": [[-500, {}, "io"],
			[-150, {"hip": Vector2(-10, -41), "lean": -8.0, "head": 5.0, "hand": Vector2(3, 12), "aim": -5.0, "slide": 56.0, "grip": 27.0}, "io"],
			[0, {"hip": Vector2(13, -39), "lean": 17.0, "head": -9.0, "hand": Vector2(27, 3), "aim": -1.0, "slide": 46.0, "grip": 24.0, "feet": Vector2(28, -18)}, "in"],
			[130, {"hip": Vector2(13, -39), "lean": 16.0, "head": -9.0, "hand": Vector2(26, 5), "aim": 1.0, "slide": 47.0, "grip": 24.0, "feet": Vector2(28, -18)}, "out"],
			[330, {"hip": Vector2(2, -43), "lean": 6.0, "hand": Vector2(10, 14), "aim": -8.0, "slide": 54.0}, "io"],
			[620, {}, "io"]],
		"spearSweep": [[-500, {}, "io"],
			[-150, {"hip": Vector2(-6, -42), "lean": -8.0, "head": 4.0, "hand": Vector2(8, -13), "aim": -84.0, "slide": 50.0, "grip": 22.0}, "io"],
			[0, {"hip": Vector2(9, -37), "lean": 18.0, "head": -9.0, "hand": Vector2(24, 11), "aim": 9.0, "slide": 50.0, "grip": 24.0, "feet": Vector2(25, -18)}, "in"],
			[110, {"hip": Vector2(9, -36), "lean": 22.0, "head": -10.0, "hand": Vector2(19, 18), "aim": 27.0, "slide": 51.0, "grip": 24.0, "feet": Vector2(25, -18)}, "out"],
			[270, {"hip": Vector2(6, -38), "lean": 16.0, "head": -8.0, "hand": Vector2(17, 18), "aim": 21.0, "slide": 52.0, "feet": Vector2(24, -17)}, "io"],
			[600, {}, "io"]],
		"spearJab": [[-400, {}, "io"],
			[-110, {"hip": Vector2(-5, -43), "lean": -2.0, "hand": Vector2(5, 11), "aim": -9.0, "slide": 60.0}, "io"],
			[0, {"hip": Vector2(8, -42), "lean": 12.0, "head": -6.0, "hand": Vector2(27, 0), "aim": -4.0, "slide": 54.0, "feet": Vector2(22, -15)}, "in"],
			[90, {"hip": Vector2(7, -42), "lean": 11.0, "head": -6.0, "hand": Vector2(25, 3), "aim": -3.0, "slide": 55.0, "feet": Vector2(22, -15)}, "out"],
			[380, {}, "io"]],
		# Choked up on the shaft for a cramped jab.
		"spearCloseJab": [[-450, {}, "io"],
			[-130, {"hip": Vector2(-8, -41), "lean": -8.0, "head": 4.0, "hand": Vector2(2, 6), "aim": 5.0, "slide": 76.0, "grip": 26.0}, "io"],
			[0, {"hip": Vector2(5, -41), "lean": 10.0, "head": -5.0, "hand": Vector2(25, 5), "aim": 2.0, "slide": 72.0, "grip": 26.0, "feet": Vector2(20, -15)}, "in"],
			[100, {"hip": Vector2(5, -41), "lean": 10.0, "head": -5.0, "hand": Vector2(23, 7), "aim": 4.0, "slide": 72.0, "grip": 26.0, "feet": Vector2(20, -15)}, "out"],
			[430, {}, "io"]],
		"skill": [[-500, {}, "io"],
			[-170, {"hip": Vector2(-13, -38), "lean": -12.0, "head": 8.0, "hand": Vector2(0, 11), "aim": -3.0, "slide": 58.0, "grip": 28.0}, "io"],
			[0, {"hip": Vector2(18, -35), "lean": 24.0, "head": -13.0, "hand": Vector2(28, 1), "aim": 0.0, "slide": 41.0, "grip": 22.0, "feet": Vector2(35, -21)}, "in"],
			[210, {"hip": Vector2(18, -35), "lean": 23.0, "head": -13.0, "hand": Vector2(27, 3), "aim": 1.0, "slide": 42.0, "grip": 22.0, "feet": Vector2(35, -21)}, "out"],
			[700, {}, "io"]],
		# Drop low and drive the point up.
		"risingThrust": [[-490, {}, "io"],
			[-160, {"hip": Vector2(-9, -33), "lean": 16.0, "head": -10.0, "hand": Vector2(3, 16), "aim": 9.0, "slide": 58.0, "grip": 27.0, "feet": Vector2(16, -18)}, "io"],
			[0, {"hip": Vector2(12, -38), "lean": 8.0, "head": -6.0, "hand": Vector2(28, -7), "aim": -17.0, "slide": 46.0, "feet": Vector2(28, -18)}, "in"],
			[130, {"hip": Vector2(12, -41), "lean": 5.0, "head": -3.0, "hand": Vector2(27, -9), "aim": -20.0, "slide": 47.0, "feet": Vector2(28, -18)}, "out"],
			[320, {"hip": Vector2(3, -43), "lean": 5.0, "hand": Vector2(12, 8), "aim": -18.0, "slide": 53.0}, "io"],
			[600, {}, "io"]],
		# Whirl the shaft once, then thrust.
		"twirlThrust": [[-580, {}, "io"],
			[-370, {"hip": Vector2(-2, -45), "lean": -3.0, "hand": Vector2(17, -3), "aim": -150.0, "slide": 52.0, "grip": 6.0}, "in"],
			[-160, {"hip": Vector2(-10, -41), "lean": -8.0, "head": 5.0, "hand": Vector2(3, 12), "aim": -365.0, "slide": 56.0, "grip": 27.0}, "out"],
			[0, {"hip": Vector2(14, -39), "lean": 18.0, "head": -10.0, "hand": Vector2(27, 3), "aim": -361.0, "slide": 45.0, "feet": Vector2(29, -18)}, "in"],
			[140, {"hip": Vector2(14, -39), "lean": 17.0, "head": -9.0, "hand": Vector2(26, 5), "aim": -359.0, "slide": 46.0, "feet": Vector2(29, -18)}, "out"],
			[340, {"hip": Vector2(2, -43), "lean": 6.0, "hand": Vector2(10, 14), "aim": -368.0, "slide": 54.0}, "io"],
			[640, {"aim": -376.0}, "io"]],
		# Low sweep at the ankles.
		"legSweep": [[-500, {}, "io"],
			[-170, {"hip": Vector2(-6, -37), "lean": 16.0, "head": -10.0, "hand": Vector2(2, 10), "aim": 34.0, "slide": 54.0, "feet": Vector2(17, -18)}, "io"],
			[0, {"hip": Vector2(8, -29), "lean": 26.0, "head": -17.0, "hand": Vector2(26, 12), "aim": 14.0, "slide": 50.0, "feet": Vector2(27, -21)}, "in"],
			[120, {"hip": Vector2(9, -29), "lean": 20.0, "head": -13.0, "hand": Vector2(29, 5), "aim": -3.0, "slide": 50.0, "feet": Vector2(27, -21)}, "out"],
			[290, {"hip": Vector2(6, -33), "lean": 16.0, "head": -10.0, "hand": Vector2(24, 8), "aim": -8.0, "slide": 51.0, "feet": Vector2(25, -19)}, "io"],
			[600, {}, "io"]],
		# Overhead slam with the full shaft.
		"slam": [[-540, {}, "io"],
			[-210, {"hip": Vector2(-6, -50), "lean": -15.0, "head": 9.0, "hand": Vector2(10, -28), "aim": -148.0, "slide": 50.0, "grip": 10.0, "twist": 6.0}, "out"],
			[-100, {"hip": Vector2(-3, -51), "lean": -16.0, "head": 9.0, "hand": Vector2(11, -28), "aim": -152.0, "slide": 50.0, "grip": 10.0, "twist": 6.0}, "io"],
			[0, {"hip": Vector2(12, -38), "lean": 23.0, "head": -12.0, "hand": Vector2(26, 5), "aim": 5.0, "slide": 50.0, "feet": Vector2(28, -19)}, "in"],
			[100, {"hip": Vector2(13, -34), "lean": 30.0, "head": -15.0, "hand": Vector2(20, 15), "aim": 19.0, "slide": 51.0, "feet": Vector2(28, -19)}, "out"],
			[290, {"hip": Vector2(11, -35), "lean": 26.0, "head": -13.0, "hand": Vector2(18, 16), "aim": 17.0, "slide": 52.0, "feet": Vector2(27, -18)}, "io"],
			[640, {}, "io"]],
		# Quick jab at the face.
		"highJab": [[-400, {}, "io"],
			[-110, {"hip": Vector2(-5, -46), "lean": -3.0, "hand": Vector2(4, 4), "aim": -8.0, "slide": 60.0}, "io"],
			[0, {"hip": Vector2(9, -46), "lean": 9.0, "head": -5.0, "hand": Vector2(28, -5), "aim": -11.0, "slide": 54.0, "feet": Vector2(23, -15)}, "in"],
			[90, {"hip": Vector2(8, -46), "lean": 8.0, "head": -5.0, "hand": Vector2(26, -3), "aim": -10.0, "slide": 55.0, "feet": Vector2(23, -15)}, "out"],
			[390, {}, "io"]],
		# Short feint, then the real jab.
		"doubleJab": [[-430, {}, "io"],
			[-280, {"hip": Vector2(5, -44), "lean": 8.0, "head": -4.0, "hand": Vector2(20, 4), "aim": -6.0, "slide": 56.0, "feet": Vector2(18, -14)}, "out"],
			[-110, {"hip": Vector2(-6, -42), "lean": -3.0, "hand": Vector2(4, 11), "aim": -7.0, "slide": 60.0}, "io"],
			[0, {"hip": Vector2(10, -41), "lean": 14.0, "head": -7.0, "hand": Vector2(28, 1), "aim": -3.0, "slide": 52.0, "feet": Vector2(24, -16)}, "in"],
			[100, {"hip": Vector2(9, -41), "lean": 13.0, "head": -7.0, "hand": Vector2(26, 4), "aim": -2.0, "slide": 53.0, "feet": Vector2(24, -16)}, "out"],
			[400, {}, "io"]],
		# Too close for the point: swing the butt end round.
		"buttStrike": [[-460, {}, "io"],
			[-150, {"hip": Vector2(-5, -43), "lean": -7.0, "head": 4.0, "hand": Vector2(8, -6), "aim": -105.0, "slide": 46.0, "grip": -14.0}, "io"],
			[0, {"hip": Vector2(9, -41), "lean": 15.0, "head": -7.0, "hand": Vector2(23, 1), "aim": -187.0, "slide": 40.0, "grip": -22.0, "butt": 1.0, "feet": Vector2(23, -16)}, "in"],
			[110, {"hip": Vector2(9, -40), "lean": 17.0, "head": -8.0, "hand": Vector2(20, 6), "aim": -196.0, "slide": 40.0, "grip": -22.0, "butt": 1.0, "feet": Vector2(23, -16)}, "out"],
			[480, {}, "io"]],
		# Plant the shaft low.
		"lowBlock": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-3, -38), "lean": 8.0, "head": -4.0, "hand": Vector2(22, 15), "aim": 33.0, "slide": 42.0, "grip": 18.0, "feet": Vector2(16, -18)}, "out"],
			[70, {"hip": Vector2(-8, -37), "lean": 2.0, "hand": Vector2(19, 16), "aim": 36.0, "slide": 42.0, "grip": 18.0, "feet": Vector2(14, -20)}, "out"],
			[230, {"hip": Vector2(-5, -41), "lean": 3.0, "hand": Vector2(16, 12), "aim": 20.0, "slide": 46.0, "grip": 18.0}, "io"],
			[430, {}, "io"]],
		# Beat the weapon aside with the shaft.
		"parry": [[-180, {}, "io"],
			[-50, {"hip": Vector2(-4, -44), "lean": -3.0, "hand": Vector2(12, 10), "aim": 2.0, "slide": 52.0}, "out"],
			[15, {"hip": Vector2(1, -44), "lean": 5.0, "hand": Vector2(23, -4), "aim": -44.0, "slide": 50.0}, "in"],
			[110, {"hip": Vector2(0, -44), "lean": 0.0, "hand": Vector2(16, -10), "aim": -82.0, "slide": 50.0}, "out"],
			[230, {"hip": Vector2(0, -44), "lean": 1.0, "hand": Vector2(15, -6), "aim": -70.0, "slide": 50.0}, "io"],
			[450, {}, "io"]],
		# The Datu calls the order.
		"rally": [[-420, {}, "io"],
			[-60, {"hip": Vector2(0, -47), "lean": -6.0, "head": -6.0, "hand": Vector2(12, -20), "aim": -86.0, "slide": 50.0, "grip": 26.0}, "out"],
			[260, {"hip": Vector2(1, -46), "lean": -3.0, "head": -6.0, "hand": Vector2(13, -17), "aim": -82.0, "slide": 50.0, "grip": 26.0}, "io"],
			[820, {}, "io"]],
		# A nod to the opponent before the bout.
		"salute": [[-500, {}, "io"],
			[0, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(14, 4), "aim": -86.0, "slide": 50.0, "grip": 22.0}, "out"],
			[260, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(14, 4), "aim": -86.0, "slide": 50.0, "grip": 22.0}, "io"],
			[620, {}, "io"]],
		"block": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-3, -42), "lean": -3.0, "head": 4.0, "hand": Vector2(18, -3), "aim": -66.0, "slide": 50.0, "grip": 26.0}, "out"],
			[60, {"hip": Vector2(-8, -40), "lean": -10.0, "head": 8.0, "hand": Vector2(13, -2), "aim": -78.0, "slide": 50.0, "grip": 26.0, "feet": Vector2(12, -19)}, "out"],
			[230, {"hip": Vector2(-5, -42), "lean": -5.0, "head": 4.0, "hand": Vector2(16, 2), "aim": -60.0, "slide": 51.0, "grip": 26.0}, "io"],
			[430, {}, "io"]],
	},
	"shield": {
		# Straight punch with the shield face.
		"shieldBash": [[-420, {}, "io"],
			[-150, {"hip": Vector2(-7, -41), "lean": -5.0, "off": Vector2(0, 15), "hand": Vector2(24, 7), "aim": -14.0, "twist": -3.0}, "io"],
			[0, {"hip": Vector2(13, -40), "lean": 13.0, "head": -7.0, "off": Vector2(31, 4), "lead": 1.0, "twist": 10.0, "hand": Vector2(-26, 9), "aim": 150.0, "feet": Vector2(28, -17)}, "in"],
			[110, {"hip": Vector2(13, -40), "lean": 12.0, "head": -7.0, "off": Vector2(30, 5), "lead": 1.0, "twist": 10.0, "hand": Vector2(-27, 8), "aim": 154.0, "feet": Vector2(28, -17)}, "out"],
			[470, {}, "io"]],
		# Drop behind the shield and charge.
		"shieldRam": [[-460, {}, "io"],
			[-220, {"hip": Vector2(-9, -33), "lean": 16.0, "head": -8.0, "off": Vector2(12, 10), "hand": Vector2(25, 6), "aim": -10.0}, "out"],
			[0, {"hip": Vector2(17, -36), "lean": 25.0, "head": -14.0, "off": Vector2(27, 2), "lead": 1.0, "twist": 12.0, "hand": Vector2(-28, 4), "aim": 160.0, "feet": Vector2(34, -20)}, "in"],
			[130, {"hip": Vector2(18, -36), "lean": 22.0, "head": -12.0, "off": Vector2(28, 2), "lead": 1.0, "twist": 12.0, "hand": Vector2(-28, 5), "aim": 158.0, "feet": Vector2(34, -20)}, "out"],
			[560, {}, "io"]],
		# Drive the rim up under the guard.
		"shieldRise": [[-430, {}, "io"],
			[-150, {"hip": Vector2(-1, -33), "lean": 20.0, "head": -12.0, "off": Vector2(10, 24), "hand": Vector2(24, 8), "aim": -10.0, "tilt": 10.0, "feet": Vector2(17, -17)}, "io"],
			[0, {"hip": Vector2(11, -42), "lean": 5.0, "head": -2.0, "off": Vector2(30, -3), "lead": 1.0, "twist": 11.0, "tilt": -20.0, "hand": Vector2(-25, 12), "aim": 140.0, "feet": Vector2(25, -15)}, "in"],
			[120, {"hip": Vector2(10, -46), "lean": -4.0, "head": 3.0, "off": Vector2(28, -6), "lead": 1.0, "twist": 9.0, "tilt": -28.0, "hand": Vector2(-25, 13), "aim": 136.0, "feet": Vector2(25, -13)}, "out"],
			[500, {}, "io"]],
		# Short cut over the rim.
		"shieldCut": [[-410, {}, "io"],
			[-140, {"hip": Vector2(-5, -43), "lean": -8.0, "head": 5.0, "hand": Vector2(12, -25), "aim": -118.0, "off": Vector2(15, 12)}, "io"],
			[0, {"hip": Vector2(9, -41), "lean": 16.0, "head": -8.0, "hand": Vector2(28, 1), "aim": 3.0, "off": Vector2(2, 15), "feet": Vector2(24, -15)}, "in"],
			[100, {"hip": Vector2(10, -39), "lean": 22.0, "head": -10.0, "hand": Vector2(19, 20), "aim": 58.0, "off": Vector2(3, 15), "feet": Vector2(24, -15)}, "out"],
			[500, {}, "io"]],
		# Stab past the edge of the shield.
		"shieldStab": [[-400, {}, "io"],
			[-140, {"hip": Vector2(-7, -41), "lean": 2.0, "hand": Vector2(14, -16), "aim": -14.0, "off": Vector2(16, 12)}, "io"],
			[0, {"hip": Vector2(12, -39), "lean": 17.0, "head": -9.0, "hand": Vector2(29, 1), "aim": -2.0, "off": Vector2(8, 13), "feet": Vector2(27, -17)}, "in"],
			[110, {"hip": Vector2(12, -39), "lean": 16.0, "head": -9.0, "hand": Vector2(28, 3), "aim": 0.0, "off": Vector2(8, 13), "feet": Vector2(27, -17)}, "out"],
			[480, {}, "io"]],
		# Crouch behind the shield and cut the shins.
		"shinCut": [[-430, {}, "io"],
			[-150, {"hip": Vector2(-4, -33), "lean": 20.0, "head": -12.0, "hand": Vector2(-27, 8), "aim": 152.0, "off": Vector2(15, 11), "feet": Vector2(17, -18)}, "io"],
			[0, {"hip": Vector2(9, -28), "lean": 29.0, "head": -19.0, "hand": Vector2(27, 15), "aim": 13.0, "off": Vector2(14, 13), "feet": Vector2(27, -21)}, "in"],
			[110, {"hip": Vector2(10, -29), "lean": 24.0, "head": -15.0, "hand": Vector2(29, 4), "aim": -22.0, "off": Vector2(12, 14), "feet": Vector2(27, -21)}, "out"],
			[520, {}, "io"]],
		# Turn behind the shield into a backhand.
		"turnCut": [[-470, {}, "io"],
			[-270, {"hip": Vector2(-3, -39), "lean": 12.0, "head": -6.0, "hand": Vector2(6, 17), "aim": 20.0, "off": Vector2(16, 8)}, "out"],
			[-60, {"hip": Vector2(5, -42), "lean": 3.0, "hand": Vector2(21, 4), "aim": -12.0, "off": Vector2(6, 14), "spin": 1.0}, "lin"],
			[0, {"hip": Vector2(11, -40), "lean": 13.0, "head": -7.0, "hand": Vector2(29, 2), "aim": 1.0, "off": Vector2(2, 16), "spin": 1.0, "feet": Vector2(25, -16)}, "lin"],
			[120, {"hip": Vector2(11, -38), "lean": 20.0, "head": -10.0, "hand": Vector2(17, 20), "aim": 50.0, "off": Vector2(4, 16), "spin": 1.0, "feet": Vector2(25, -16)}, "out"],
			[540, {"spin": 1.0}, "io"]],
		# Hold the Line: plant behind the shield and let it break on you.
		"hold": [[-240, {}, "io"],
			[-40, {"hip": Vector2(-2, -34), "lean": 20.0, "head": -10.0, "off": Vector2(28, 2), "twist": 8.0, "hand": Vector2(-27, 7), "aim": 152.0, "feet": Vector2(20, -22)}, "out"],
			[60, {"hip": Vector2(-5, -33), "lean": 16.0, "head": -8.0, "off": Vector2(25, 3), "twist": 8.0, "hand": Vector2(-27, 7), "aim": 152.0, "feet": Vector2(20, -23)}, "out"],
			[300, {"hip": Vector2(1, -34), "lean": 22.0, "head": -11.0, "off": Vector2(28, 1), "twist": 8.0, "hand": Vector2(-27, 7), "aim": 152.0, "feet": Vector2(20, -22)}, "io"],
			[560, {}, "io"]],
		# Catch it on the shield face.
		"block": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-2, -41), "lean": 5.0, "head": -3.0, "off": Vector2(28, 3), "twist": 8.0, "hand": Vector2(-27, 8), "aim": 148.0}, "out"],
			[60, {"hip": Vector2(-8, -39), "lean": -4.0, "off": Vector2(25, 4), "twist": 8.0, "hand": Vector2(-27, 8), "aim": 148.0, "feet": Vector2(13, -19)}, "out"],
			[230, {"hip": Vector2(-4, -41), "lean": 3.0, "off": Vector2(27, 5), "twist": 8.0, "hand": Vector2(-27, 8), "aim": 148.0}, "io"],
			[430, {}, "io"]],
		# Drop the shield to guard the legs.
		"lowBlock": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-2, -32), "lean": 18.0, "head": -11.0, "off": Vector2(26, 14), "twist": 8.0, "hand": Vector2(-27, 8), "aim": 148.0, "feet": Vector2(17, -19)}, "out"],
			[70, {"hip": Vector2(-7, -31), "lean": 12.0, "head": -7.0, "off": Vector2(24, 16), "twist": 8.0, "hand": Vector2(-27, 8), "aim": 148.0, "feet": Vector2(15, -21)}, "out"],
			[240, {"hip": Vector2(-3, -36), "lean": 9.0, "off": Vector2(24, 15), "twist": 6.0, "hand": Vector2(-27, 8), "aim": 148.0}, "io"],
			[440, {}, "io"]],
		# Swat the weapon up with the rim.
		"parry": [[-180, {}, "io"],
			[-50, {"hip": Vector2(-4, -42), "lean": 2.0, "off": Vector2(18, 12), "tilt": 8.0}, "out"],
			[15, {"hip": Vector2(1, -43), "lean": 5.0, "off": Vector2(29, -4), "twist": 8.0, "tilt": -18.0, "hand": Vector2(-25, 10), "aim": 145.0}, "in"],
			[110, {"hip": Vector2(1, -44), "lean": -3.0, "off": Vector2(28, -4), "twist": 6.0, "tilt": -26.0, "hand": Vector2(-25, 11), "aim": 142.0}, "out"],
			[450, {}, "io"]],
		# The Datu calls the order.
		"rally": [[-420, {}, "io"],
			[-60, {"hip": Vector2(0, -47), "lean": -8.0, "head": -6.0, "hand": Vector2(12, -28), "aim": -92.0, "off": Vector2(18, 10), "two": 0.0}, "out"],
			[260, {"hip": Vector2(1, -46), "lean": -4.0, "head": -6.0, "hand": Vector2(14, -27), "aim": -84.0, "off": Vector2(20, 9), "two": 0.0}, "io"],
			[480, {"hip": Vector2(0, -46), "lean": -6.0, "head": -6.0, "hand": Vector2(12, -28), "aim": -92.0, "off": Vector2(18, 10), "two": 0.0}, "io"],
			[820, {}, "io"]],
		# A nod to the opponent before the bout.
		"salute": [[-500, {}, "io"],
			[0, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(20, -6), "aim": -82.0, "off": Vector2(12, 20)}, "out"],
			[260, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(20, -6), "aim": -82.0, "off": Vector2(12, 20)}, "io"],
			[620, {}, "io"]],
	},
	"skirmisher": {
		# Straight stab with the front knife.
		"knifeJab": [[-300, {}, "io"],
			[-100, {"hip": Vector2(-4, -42), "lean": 4.0, "hand": Vector2(4, 8), "aim": -8.0, "off": Vector2(16, 8), "aim2": -30.0}, "io"],
			[0, {"hip": Vector2(11, -40), "lean": 16.0, "head": -9.0, "hand": Vector2(29, -1), "aim": -3.0, "off": Vector2(2, 16), "aim2": -10.0, "feet": Vector2(26, -16)}, "in"],
			[80, {"hip": Vector2(11, -40), "lean": 15.0, "head": -8.0, "hand": Vector2(27, 1), "aim": -2.0, "off": Vector2(2, 16), "aim2": -10.0, "feet": Vector2(26, -16)}, "out"],
			[360, {}, "io"]],
		# Turn the hips and stab with the rear knife.
		"crossJab": [[-330, {}, "io"],
			[-110, {"hip": Vector2(-4, -41), "lean": 2.0, "hand": Vector2(18, 2), "aim": -28.0, "off": Vector2(-2, 12), "aim2": -6.0, "twist": -4.0}, "io"],
			[0, {"hip": Vector2(14, -39), "lean": 18.0, "head": -10.0, "hand": Vector2(19, -5), "aim": -52.0, "off": Vector2(31, -1), "aim2": -3.0, "twist": 14.0, "lead": 1.0, "feet": Vector2(29, -17)}, "in"],
			[90, {"hip": Vector2(14, -39), "lean": 17.0, "head": -9.0, "hand": Vector2(18, -4), "aim": -50.0, "off": Vector2(30, 1), "aim2": -1.0, "twist": 14.0, "lead": 1.0, "feet": Vector2(29, -17)}, "out"],
			[390, {}, "io"]],
		# Rear knife feints, front knife lands.
		"oneTwo": [[-370, {}, "io"],
			[-190, {"hip": Vector2(5, -41), "lean": 12.0, "head": -6.0, "hand": Vector2(2, 10), "aim": -12.0, "off": Vector2(28, 2), "aim2": -6.0, "twist": 10.0, "feet": Vector2(20, -15)}, "out"],
			[0, {"hip": Vector2(12, -39), "lean": 17.0, "head": -9.0, "hand": Vector2(29, 0), "aim": -3.0, "off": Vector2(0, 14), "aim2": -14.0, "feet": Vector2(27, -17)}, "in"],
			[90, {"hip": Vector2(12, -39), "lean": 16.0, "head": -8.0, "hand": Vector2(27, 2), "aim": -1.0, "off": Vector2(0, 15), "aim2": -14.0, "feet": Vector2(27, -17)}, "out"],
			[390, {}, "io"]],
		# Quick slanting slash.
		"knifeCut": [[-310, {}, "io"],
			[-110, {"hip": Vector2(-3, -43), "lean": -6.0, "head": 4.0, "hand": Vector2(1, -20), "aim": -130.0, "off": Vector2(16, 12), "aim2": -20.0}, "io"],
			[0, {"hip": Vector2(9, -40), "lean": 17.0, "head": -9.0, "hand": Vector2(28, 2), "aim": 5.0, "off": Vector2(-2, 16), "aim2": 0.0, "feet": Vector2(24, -16)}, "in"],
			[80, {"hip": Vector2(10, -38), "lean": 23.0, "head": -11.0, "hand": Vector2(18, 20), "aim": 60.0, "off": Vector2(-6, 14), "aim2": 10.0, "feet": Vector2(24, -16)}, "out"],
			[400, {}, "io"]],
		# Both knives scissor inwards.
		"twinCut": [[-370, {}, "io"],
			[-140, {"hip": Vector2(-4, -45), "lean": -9.0, "head": 6.0, "hand": Vector2(10, -24), "aim": -110.0, "off": Vector2(4, -24), "aim2": -125.0}, "out"],
			[0, {"hip": Vector2(11, -39), "lean": 18.0, "head": -10.0, "hand": Vector2(28, 3), "aim": 6.0, "off": Vector2(29, 4), "aim2": 2.0, "twist": 9.0, "feet": Vector2(26, -17)}, "in"],
			[90, {"hip": Vector2(12, -36), "lean": 25.0, "head": -12.0, "hand": Vector2(14, 21), "aim": 64.0, "off": Vector2(22, 20), "aim2": 50.0, "twist": 7.0, "feet": Vector2(26, -17)}, "out"],
			[470, {}, "io"]],
		# Drop and slice at the ankles.
		"ankleCut": [[-350, {}, "io"],
			[-130, {"hip": Vector2(-3, -30), "lean": 24.0, "head": -15.0, "hand": Vector2(-4, 16), "aim": 150.0, "off": Vector2(18, 8), "aim2": -10.0, "feet": Vector2(18, -19)}, "out"],
			[0, {"hip": Vector2(10, -26), "lean": 32.0, "head": -22.0, "hand": Vector2(28, 14), "aim": 12.0, "off": Vector2(0, 15), "aim2": -12.0, "feet": Vector2(29, -22)}, "in"],
			[90, {"hip": Vector2(11, -27), "lean": 27.0, "head": -18.0, "hand": Vector2(29, 2), "aim": -22.0, "off": Vector2(-1, 15), "aim2": -12.0, "feet": Vector2(29, -22)}, "out"],
			[450, {}, "io"]],
		# Dart in low behind the point.
		"knifeLunge": [[-370, {}, "io"],
			[-150, {"hip": Vector2(-11, -34), "lean": 16.0, "head": -9.0, "hand": Vector2(-4, 10), "aim": -6.0, "off": Vector2(14, 12), "aim2": -14.0, "feet": Vector2(13, -20)}, "io"],
			[0, {"hip": Vector2(20, -33), "lean": 26.0, "head": -16.0, "hand": Vector2(29, -1), "aim": 0.0, "off": Vector2(-2, 15), "aim2": -12.0, "feet": Vector2(37, -21)}, "in"],
			[140, {"hip": Vector2(20, -32), "lean": 26.0, "head": -16.0, "hand": Vector2(28, 1), "aim": 3.0, "off": Vector2(-2, 15), "aim2": -10.0, "feet": Vector2(37, -21)}, "out"],
			[530, {}, "io"]],
		# Spring up and drive both knives down.
		"pounce": [[-430, {}, "io"],
			[-280, {"hip": Vector2(-6, -31), "lean": 20.0, "head": -10.0, "hand": Vector2(6, 12), "off": Vector2(8, 14)}, "out"],
			[-110, {"hip": Vector2(4, -64), "lean": -4.0, "head": 4.0, "hand": Vector2(12, -26), "aim": -70.0, "off": Vector2(16, -26), "aim2": -80.0, "air": 19.0, "feet": Vector2(13, -9)}, "out"],
			[0, {"hip": Vector2(16, -38), "lean": 25.0, "head": -14.0, "hand": Vector2(28, 5), "aim": 20.0, "off": Vector2(28, 8), "aim2": 22.0, "twist": 8.0, "feet": Vector2(32, -18)}, "in"],
			[130, {"hip": Vector2(17, -31), "lean": 32.0, "head": -18.0, "hand": Vector2(22, 17), "aim": 40.0, "off": Vector2(24, 18), "aim2": 44.0, "twist": 8.0, "feet": Vector2(32, -18)}, "out"],
			[590, {}, "io"]],
		# Slip and Strike: whirl past the miss and cut twice.
		"skill": [[-420, {}, "io"],
			[-250, {"hip": Vector2(-2, -35), "lean": 18.0, "head": -10.0, "hand": Vector2(8, 16), "aim": 30.0, "off": Vector2(14, 14)}, "out"],
			[-50, {"hip": Vector2(7, -41), "lean": 6.0, "hand": Vector2(24, 2), "aim": -14.0, "off": Vector2(-8, 10), "aim2": 170.0, "spin": 1.0}, "lin"],
			[0, {"hip": Vector2(13, -39), "lean": 17.0, "head": -9.0, "hand": Vector2(29, 0), "aim": 0.0, "off": Vector2(-4, 14), "spin": 1.0, "feet": Vector2(28, -17)}, "lin"],
			[110, {"hip": Vector2(15, -37), "lean": 22.0, "head": -11.0, "hand": Vector2(12, 18), "aim": 60.0, "off": Vector2(31, 0), "aim2": 2.0, "twist": 13.0, "spin": 1.0, "feet": Vector2(28, -17)}, "out"],
			[270, {"hip": Vector2(14, -36), "lean": 24.0, "head": -12.0, "hand": Vector2(10, 18), "aim": 64.0, "off": Vector2(24, 16), "aim2": 40.0, "twist": 10.0, "spin": 1.0, "feet": Vector2(28, -17)}, "io"],
			[560, {"spin": 1.0}, "io"]],
		# Cross both knives.
		"block": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-3, -41), "lean": 0.0, "head": 2.0, "hand": Vector2(24, -1), "aim": -42.0, "off": Vector2(30, 1), "aim2": -80.0, "twist": 9.0}, "out"],
			[60, {"hip": Vector2(-9, -39), "lean": -8.0, "head": 6.0, "hand": Vector2(21, -1), "aim": -48.0, "off": Vector2(28, 1), "aim2": -86.0, "twist": 9.0, "feet": Vector2(12, -19)}, "out"],
			[230, {"hip": Vector2(-4, -41), "lean": 0.0, "hand": Vector2(17, 2), "aim": -40.0, "off": Vector2(20, 4), "aim2": -70.0, "twist": 4.0}, "io"],
			[420, {}, "io"]],
		# Cross the knives low.
		"lowBlock": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-3, -34), "lean": 18.0, "head": -10.0, "hand": Vector2(20, 14), "aim": 40.0, "off": Vector2(26, 16), "aim2": 75.0, "twist": 8.0, "feet": Vector2(16, -18)}, "out"],
			[70, {"hip": Vector2(-8, -33), "lean": 12.0, "head": -6.0, "hand": Vector2(16, 15), "aim": 50.0, "off": Vector2(22, 17), "aim2": 82.0, "twist": 7.0, "feet": Vector2(14, -20)}, "out"],
			[420, {}, "io"]],
		# Flick the weapon aside.
		"parry": [[-180, {}, "io"],
			[-50, {"hip": Vector2(-4, -42), "lean": 2.0, "hand": Vector2(10, 10), "aim": -20.0}, "out"],
			[15, {"hip": Vector2(1, -43), "lean": 6.0, "hand": Vector2(26, -7), "aim": -68.0, "off": Vector2(4, 14)}, "in"],
			[110, {"hip": Vector2(0, -43), "lean": 2.0, "hand": Vector2(20, -19), "aim": -115.0, "off": Vector2(8, 12)}, "out"],
			[430, {}, "io"]],
		# A nod to the opponent before the bout.
		"salute": [[-500, {}, "io"],
			[0, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(15, 8), "aim": -64.0, "off": Vector2(21, 11), "aim2": -28.0, "twist": 5.0}, "out"],
			[260, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(15, 8), "aim": -64.0, "off": Vector2(21, 11), "aim2": -28.0, "twist": 5.0}, "io"],
			[620, {}, "io"]],
	},
	"heavy": {
		# Diagonal chop from over the shoulder.
		"chop": [[-540, {}, "io"],
			[-200, {"hip": Vector2(-6, -47), "lean": -14.0, "head": 8.0, "hand": Vector2(4, -22), "aim": -124.0, "slide": 44.0}, "out"],
			[-120, {"hip": Vector2(-5, -47), "lean": -15.0, "head": 8.0, "hand": Vector2(3, -22), "aim": -130.0, "slide": 44.0}, "io"],
			[0, {"hip": Vector2(11, -39), "lean": 20.0, "head": -10.0, "hand": Vector2(25, 1), "aim": -12.0, "slide": 42.0, "feet": Vector2(27, -17)}, "in"],
			[110, {"hip": Vector2(12, -35), "lean": 28.0, "head": -13.0, "hand": Vector2(18, 16), "aim": 30.0, "slide": 43.0, "feet": Vector2(27, -17)}, "out"],
			[330, {"hip": Vector2(10, -36), "lean": 25.0, "head": -12.0, "hand": Vector2(16, 17), "aim": 34.0, "slide": 44.0, "feet": Vector2(26, -17)}, "io"],
			[760, {}, "io"]],
		# Turn right round with the weight of the axe.
		"turnChop": [[-620, {}, "io"],
			[-400, {"hip": Vector2(-3, -39), "lean": 14.0, "head": -6.0, "hand": Vector2(8, 14), "aim": 20.0, "slide": 46.0, "feet": Vector2(17, -17)}, "out"],
			[-60, {"hip": Vector2(6, -42), "lean": 2.0, "hand": Vector2(20, -6), "aim": -52.0, "slide": 43.0, "spin": 1.0}, "lin"],
			[0, {"hip": Vector2(11, -39), "lean": 17.0, "head": -8.0, "hand": Vector2(26, 1), "aim": -10.0, "slide": 42.0, "spin": 1.0, "feet": Vector2(27, -17)}, "lin"],
			[120, {"hip": Vector2(12, -36), "lean": 27.0, "head": -12.0, "hand": Vector2(17, 16), "aim": 32.0, "slide": 43.0, "spin": 1.0, "feet": Vector2(27, -17)}, "out"],
			[320, {"hip": Vector2(9, -37), "lean": 22.0, "head": -10.0, "hand": Vector2(15, 17), "aim": 34.0, "slide": 44.0, "spin": 1.0, "feet": Vector2(26, -17)}, "io"],
			[760, {"spin": 1.0}, "io"]],
		# Wide level swing from behind the hip.
		"hew": [[-560, {}, "io"],
			[-180, {"hip": Vector2(-8, -42), "lean": -7.0, "head": 6.0, "hand": Vector2(-10, 3), "aim": -168.0, "slide": 44.0}, "out"],
			[0, {"hip": Vector2(11, -40), "lean": 13.0, "head": -6.0, "hand": Vector2(27, 0), "aim": -16.0, "slide": 42.0, "feet": Vector2(27, -17)}, "in"],
			[120, {"hip": Vector2(12, -39), "lean": 20.0, "head": -9.0, "hand": Vector2(20, 12), "aim": 18.0, "slide": 43.0, "feet": Vector2(27, -17)}, "out"],
			[330, {"hip": Vector2(9, -40), "lean": 17.0, "head": -8.0, "hand": Vector2(16, 14), "aim": 14.0, "slide": 44.0, "feet": Vector2(26, -17)}, "io"],
			[740, {}, "io"]],
		# Shove with the upright handle.
		"haftPush": [[-420, {}, "io"],
			[-140, {"hip": Vector2(-7, -41), "lean": -5.0, "head": 3.0, "hand": Vector2(6, 2), "aim": -84.0, "slide": 54.0, "grip": 28.0}, "io"],
			[0, {"hip": Vector2(13, -40), "lean": 15.0, "head": -8.0, "hand": Vector2(27, 0), "aim": -82.0, "slide": 54.0, "grip": 28.0, "butt": 0.56, "feet": Vector2(28, -17)}, "in"],
			[120, {"hip": Vector2(13, -40), "lean": 14.0, "head": -8.0, "hand": Vector2(25, 2), "aim": -78.0, "slide": 54.0, "grip": 28.0, "butt": 0.56, "feet": Vector2(28, -17)}, "out"],
			[480, {}, "io"]],
		# Straight down with everything behind it.
		"overhead": [[-640, {}, "io"],
			[-260, {"hip": Vector2(-5, -49), "lean": -18.0, "head": 11.0, "hand": Vector2(5, -28), "aim": -140.0, "slide": 48.0, "grip": 20.0}, "out"],
			[-130, {"hip": Vector2(-3, -50), "lean": -20.0, "head": 12.0, "hand": Vector2(4, -29), "aim": -150.0, "slide": 48.0, "grip": 20.0}, "io"],
			[0, {"hip": Vector2(13, -38), "lean": 24.0, "head": -12.0, "hand": Vector2(25, 3), "aim": -6.0, "slide": 44.0, "feet": Vector2(30, -18)}, "in"],
			[100, {"hip": Vector2(14, -31), "lean": 35.0, "head": -17.0, "hand": Vector2(18, 18), "aim": 36.0, "slide": 45.0, "feet": Vector2(30, -18)}, "out"],
			[430, {"hip": Vector2(13, -31), "lean": 33.0, "head": -16.0, "hand": Vector2(17, 18), "aim": 38.0, "slide": 46.0, "feet": Vector2(30, -18)}, "io"],
			[900, {}, "io"]],
		# Jump into the overhead.
		"leapOverhead": [[-660, {}, "io"],
			[-430, {"hip": Vector2(-5, -32), "lean": 20.0, "head": -9.0, "hand": Vector2(8, 12), "aim": -60.0}, "out"],
			[-170, {"hip": Vector2(2, -64), "lean": -14.0, "head": 8.0, "hand": Vector2(6, -28), "aim": -142.0, "slide": 48.0, "grip": 20.0, "air": 17.0, "feet": Vector2(12, -10)}, "out"],
			[0, {"hip": Vector2(14, -37), "lean": 24.0, "head": -12.0, "hand": Vector2(25, 4), "aim": -4.0, "slide": 44.0, "feet": Vector2(30, -18)}, "in"],
			[110, {"hip": Vector2(15, -29), "lean": 36.0, "head": -18.0, "hand": Vector2(18, 18), "aim": 36.0, "slide": 45.0, "feet": Vector2(30, -18)}, "out"],
			[430, {"hip": Vector2(13, -31), "lean": 32.0, "head": -16.0, "hand": Vector2(17, 18), "aim": 38.0, "slide": 46.0, "feet": Vector2(30, -18)}, "io"],
			[900, {}, "io"]],
		# Crushing Blow: heave the axe back, then bring it all the way down.
		"skill": [[-780, {}, "io"],
			[-560, {"hip": Vector2(-6, -38), "lean": 16.0, "head": -6.0, "hand": Vector2(2, 17), "aim": 42.0, "slide": 46.0, "feet": Vector2(15, -19)}, "io"],
			[-250, {"hip": Vector2(-8, -50), "lean": -24.0, "head": 15.0, "hand": Vector2(3, -30), "aim": -158.0, "slide": 48.0, "grip": 20.0, "feet": Vector2(17, -19)}, "out"],
			[-120, {"hip": Vector2(-7, -51), "lean": -26.0, "head": 16.0, "hand": Vector2(2, -30), "aim": -166.0, "slide": 48.0, "grip": 20.0, "feet": Vector2(17, -19)}, "io"],
			[0, {"hip": Vector2(16, -37), "lean": 27.0, "head": -13.0, "hand": Vector2(26, 3), "aim": -4.0, "slide": 43.0, "feet": Vector2(34, -20)}, "in"],
			[90, {"hip": Vector2(17, -28), "lean": 40.0, "head": -20.0, "hand": Vector2(18, 18), "aim": 38.0, "slide": 44.0, "feet": Vector2(34, -20)}, "out"],
			[560, {"hip": Vector2(16, -29), "lean": 37.0, "head": -18.0, "hand": Vector2(17, 18), "aim": 40.0, "slide": 45.0, "feet": Vector2(34, -20)}, "io"],
			[1050, {}, "io"]],
	},
	"brawler": {
		# Straight lead punch.
		"punch": [[-280, {}, "io"],
			[-90, {"hip": Vector2(-4, -42), "lean": 5.0, "hand": Vector2(8, 3), "off": Vector2(18, 0)}, "io"],
			[0, {"hip": Vector2(11, -40), "lean": 16.0, "head": -8.0, "hand": Vector2(31, -4), "off": Vector2(12, 0), "twist": 0.0, "feet": Vector2(25, -16)}, "in"],
			[70, {"hip": Vector2(11, -40), "lean": 15.0, "head": -8.0, "hand": Vector2(29, -3), "off": Vector2(12, 0), "twist": 0.0, "feet": Vector2(25, -16)}, "out"],
			[330, {}, "io"]],
		# Rear fist over the top, hips turned in.
		"cross": [[-320, {}, "io"],
			[-110, {"hip": Vector2(-5, -41), "lean": 2.0, "head": 2.0, "hand": Vector2(20, -4), "off": Vector2(4, 4), "twist": -3.0}, "io"],
			[0, {"hip": Vector2(14, -39), "lean": 18.0, "head": -9.0, "hand": Vector2(8, 0), "off": Vector2(32, -6), "twist": 15.0, "lead": 1.0, "feet": Vector2(28, -17)}, "in"],
			[80, {"hip": Vector2(14, -39), "lean": 17.0, "head": -9.0, "hand": Vector2(8, 0), "off": Vector2(30, -4), "twist": 15.0, "lead": 1.0, "feet": Vector2(28, -17)}, "out"],
			[380, {}, "io"]],
		# One, two.
		"jabCross": [[-380, {}, "io"],
			[-190, {"hip": Vector2(6, -41), "lean": 13.0, "head": -6.0, "hand": Vector2(30, -5), "off": Vector2(8, 2), "twist": -1.0, "feet": Vector2(20, -15)}, "out"],
			[-90, {"hip": Vector2(6, -41), "lean": 9.0, "head": -4.0, "hand": Vector2(18, -2), "off": Vector2(6, 3), "twist": 0.0, "feet": Vector2(20, -15)}, "io"],
			[0, {"hip": Vector2(14, -39), "lean": 18.0, "head": -9.0, "hand": Vector2(8, 0), "off": Vector2(32, -5), "twist": 15.0, "lead": 1.0, "feet": Vector2(28, -17)}, "in"],
			[80, {"hip": Vector2(14, -39), "lean": 17.0, "head": -9.0, "hand": Vector2(8, 0), "off": Vector2(30, -3), "twist": 15.0, "lead": 1.0, "feet": Vector2(28, -17)}, "out"],
			[400, {}, "io"]],
		# Sink and dig into the ribs.
		"body": [[-310, {}, "io"],
			[-110, {"hip": Vector2(0, -35), "lean": 16.0, "head": -8.0, "hand": Vector2(18, -6), "off": Vector2(2, 14), "twist": -3.0, "feet": Vector2(18, -16)}, "out"],
			[0, {"hip": Vector2(14, -33), "lean": 22.0, "head": -13.0, "hand": Vector2(10, -4), "off": Vector2(29, 9), "twist": 14.0, "lead": 1.0, "feet": Vector2(28, -18)}, "in"],
			[80, {"hip": Vector2(14, -34), "lean": 19.0, "head": -11.0, "hand": Vector2(10, -4), "off": Vector2(28, 6), "twist": 14.0, "lead": 1.0, "feet": Vector2(28, -18)}, "out"],
			[380, {}, "io"]],
		# Short hook with the lead hand.
		"liverHook": [[-320, {}, "io"],
			[-120, {"hip": Vector2(-2, -38), "lean": 8.0, "head": -3.0, "hand": Vector2(6, 16), "off": Vector2(18, -4), "feet": Vector2(17, -16)}, "out"],
			[0, {"hip": Vector2(13, -35), "lean": 17.0, "head": -10.0, "hand": Vector2(28, 8), "off": Vector2(18, -6), "twist": 2.0, "feet": Vector2(27, -17)}, "in"],
			[90, {"hip": Vector2(13, -36), "lean": 13.0, "head": -8.0, "hand": Vector2(26, -2), "off": Vector2(18, -5), "twist": 2.0, "feet": Vector2(27, -17)}, "out"],
			[380, {}, "io"]],
		# Step through with the rear elbow.
		"elbow": [[-300, {}, "io"],
			[-110, {"hip": Vector2(-1, -40), "lean": 6.0, "hand": Vector2(20, 0), "off": Vector2(8, 0), "twist": -2.0}, "io"],
			[0, {"hip": Vector2(18, -40), "lean": 18.0, "head": -8.0, "hand": Vector2(12, 4), "off": Vector2(1, -9), "twist": 19.0, "lead": 2.0, "feet": Vector2(33, -18)}, "in"],
			[90, {"hip": Vector2(18, -39), "lean": 22.0, "head": -10.0, "hand": Vector2(10, 6), "off": Vector2(4, -6), "twist": 18.0, "lead": 2.0, "feet": Vector2(33, -18)}, "out"],
			[420, {}, "io"]],
		# Spin and let the elbow follow.
		"spinElbow": [[-400, {}, "io"],
			[-240, {"hip": Vector2(2, -38), "lean": 14.0, "head": -6.0, "hand": Vector2(12, 4), "off": Vector2(12, 4)}, "out"],
			[-40, {"hip": Vector2(15, -41), "lean": 6.0, "hand": Vector2(12, 3), "off": Vector2(2, -7), "twist": 12.0, "lead": 2.0, "spin": 1.0}, "lin"],
			[0, {"hip": Vector2(18, -40), "lean": 16.0, "head": -7.0, "hand": Vector2(12, 4), "off": Vector2(1, -9), "twist": 19.0, "lead": 2.0, "spin": 1.0, "feet": Vector2(33, -18)}, "lin"],
			[100, {"hip": Vector2(18, -39), "lean": 20.0, "head": -9.0, "hand": Vector2(10, 6), "off": Vector2(4, -6), "twist": 17.0, "lead": 2.0, "spin": 1.0, "feet": Vector2(33, -18)}, "out"],
			[460, {"spin": 1.0}, "io"]],
		# Knee up, then drive the sole forward.
		"kick": [[-380, {}, "io"],
			[-130, {"hip": Vector2(-1, -47), "lean": -3.0, "head": 2.0, "hand": Vector2(15, 0), "off": Vector2(15, 4), "kick": 1.0, "foot_far": Vector2(20, -34), "toe": -30.0, "feet": Vector2(14, -3)}, "out"],
			[0, {"hip": Vector2(5, -46), "lean": -19.0, "head": 13.0, "hand": Vector2(12, 6), "off": Vector2(6, 12), "kick": 1.0, "foot_far": Vector2(44, -47), "toe": -72.0, "feet": Vector2(14, -3)}, "in"],
			[90, {"hip": Vector2(5, -46), "lean": -18.0, "head": 13.0, "hand": Vector2(12, 6), "off": Vector2(6, 12), "kick": 1.0, "foot_far": Vector2(42, -45), "toe": -68.0, "feet": Vector2(14, -3)}, "out"],
			[230, {"hip": Vector2(3, -46), "lean": 0.0, "head": 2.0, "kick": 1.0, "foot_far": Vector2(24, -24), "toe": -20.0, "feet": Vector2(18, -6)}, "io"],
			[330, {"kick": 0.0, "foot_far": Vector2(18, -8), "feet": Vector2(18, -10)}, "io"],
			[480, {}, "io"]],
		# Swing the shin up at the head.
		"roundKick": [[-420, {}, "io"],
			[-160, {"hip": Vector2(-3, -45), "lean": 6.0, "head": -3.0, "hand": Vector2(16, -2), "off": Vector2(16, 2), "kick": 1.0, "foot_far": Vector2(12, -20), "toe": 20.0, "feet": Vector2(14, -3)}, "out"],
			[0, {"hip": Vector2(5, -46), "lean": -25.0, "head": 18.0, "hand": Vector2(4, 14), "off": Vector2(-6, 10), "kick": 1.0, "foot_far": Vector2(38, -66), "toe": -28.0, "feet": Vector2(14, -3)}, "in"],
			[80, {"hip": Vector2(6, -46), "lean": -23.0, "head": 17.0, "hand": Vector2(4, 14), "off": Vector2(-6, 10), "kick": 1.0, "foot_far": Vector2(40, -60), "toe": -20.0, "feet": Vector2(14, -3)}, "out"],
			[260, {"hip": Vector2(4, -45), "lean": 2.0, "kick": 1.0, "foot_far": Vector2(22, -22), "toe": 0.0, "feet": Vector2(18, -6)}, "io"],
			[360, {"kick": 0.0, "foot_far": Vector2(18, -8), "feet": Vector2(18, -10)}, "io"],
			[520, {}, "io"]],
		# Inside Break: slip under and come up through the guard.
		"skill": [[-360, {}, "io"],
			[-120, {"hip": Vector2(6, -28), "lean": 26.0, "head": -16.0, "hand": Vector2(18, -4), "off": Vector2(4, 16), "twist": -2.0, "feet": Vector2(23, -18)}, "out"],
			[0, {"hip": Vector2(17, -43), "lean": 6.0, "head": 2.0, "hand": Vector2(10, 0), "off": Vector2(26, -16), "twist": 16.0, "lead": 1.0, "feet": Vector2(31, -17)}, "in"],
			[90, {"hip": Vector2(17, -46), "lean": -2.0, "head": 6.0, "hand": Vector2(10, 0), "off": Vector2(20, -26), "twist": 15.0, "lead": 1.0, "feet": Vector2(31, -17)}, "out"],
			[240, {"hip": Vector2(14, -43), "lean": 6.0, "hand": Vector2(16, -2), "off": Vector2(16, -8), "twist": 8.0, "feet": Vector2(30, -16)}, "io"],
			[450, {}, "io"]],
		# Both forearms up, chin down.
		"block": [[-160, {}, "io"],
			[-20, {"hip": Vector2(-3, -41), "lean": 6.0, "head": 8.0, "hand": Vector2(14, -14), "off": Vector2(20, -12), "twist": 6.0}, "out"],
			[60, {"hip": Vector2(-9, -39), "lean": -4.0, "head": 12.0, "hand": Vector2(11, -15), "off": Vector2(17, -13), "twist": 6.0, "feet": Vector2(12, -19)}, "out"],
			[230, {"hip": Vector2(-4, -41), "lean": 5.0, "head": 2.0, "hand": Vector2(16, -8), "off": Vector2(19, -6), "twist": 5.0}, "io"],
			[410, {}, "io"]],
		# Drop both hands to smother it.
		"lowBlock": [[-160, {}, "io"],
			[-20, {"hip": Vector2(-2, -34), "lean": 20.0, "head": -10.0, "hand": Vector2(20, 12), "off": Vector2(24, 14), "twist": 5.0, "feet": Vector2(16, -18)}, "out"],
			[70, {"hip": Vector2(-7, -34), "lean": 14.0, "head": -6.0, "hand": Vector2(18, 13), "off": Vector2(22, 15), "twist": 5.0, "feet": Vector2(14, -20)}, "out"],
			[410, {}, "io"]],
		# Slap it off line and step off.
		"parry": [[-170, {}, "io"],
			[-50, {"hip": Vector2(-4, -42), "lean": 4.0, "hand": Vector2(12, -8), "off": Vector2(16, 2)}, "out"],
			[15, {"hip": Vector2(0, -42), "lean": 9.0, "hand": Vector2(25, -10), "off": Vector2(15, 2)}, "in"],
			[110, {"hip": Vector2(-3, -41), "lean": 2.0, "head": 3.0, "hand": Vector2(20, 10), "off": Vector2(15, 0)}, "out"],
			[410, {}, "io"]],
		# Fist to palm.
		"salute": [[-500, {}, "io"],
			[0, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(15, -3), "off": Vector2(25, 7), "twist": 7.0}, "out"],
			[260, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(15, -3), "off": Vector2(25, 7), "twist": 7.0}, "io"],
			[620, {}, "io"]],
	},
	"staff": {
		# Wind the staff overhead and let it come round.
		"whirl": [[-560, {}, "io"],
			[-340, {"hip": Vector2(-3, -47), "lean": -5.0, "hand": Vector2(14, -20), "aim": -190.0, "slide": 54.0, "grip": 6.0}, "in"],
			[-150, {"hip": Vector2(-3, -48), "lean": -8.0, "head": 4.0, "hand": Vector2(10, -22), "aim": -470.0, "slide": 54.0, "grip": 8.0}, "lin"],
			[0, {"hip": Vector2(10, -41), "lean": 16.0, "head": -8.0, "hand": Vector2(26, -3), "aim": -722.0, "slide": 50.0, "grip": 22.0, "feet": Vector2(26, -17)}, "out"],
			[110, {"hip": Vector2(11, -38), "lean": 22.0, "head": -10.0, "hand": Vector2(19, 14), "aim": -696.0, "slide": 51.0, "grip": 22.0, "feet": Vector2(26, -17)}, "out"],
			[290, {"hip": Vector2(8, -39), "lean": 18.0, "head": -9.0, "hand": Vector2(16, 14), "aim": -700.0, "slide": 53.0, "feet": Vector2(25, -17)}, "io"],
			[600, {"aim": -762.0}, "io"]],
		# Whole turn, staff at ankle height.
		"spinSweep": [[-580, {}, "io"],
			[-370, {"hip": Vector2(-3, -34), "lean": 20.0, "head": -10.0, "hand": Vector2(6, 14), "aim": 24.0, "slide": 54.0, "feet": Vector2(17, -18)}, "out"],
			[-50, {"hip": Vector2(5, -30), "lean": 22.0, "head": -13.0, "hand": Vector2(20, 13), "aim": 14.0, "slide": 51.0, "spin": 1.0, "feet": Vector2(23, -20)}, "lin"],
			[0, {"hip": Vector2(9, -29), "lean": 26.0, "head": -17.0, "hand": Vector2(26, 12), "aim": 14.0, "slide": 50.0, "spin": 1.0, "feet": Vector2(28, -21)}, "lin"],
			[130, {"hip": Vector2(9, -30), "lean": 21.0, "head": -14.0, "hand": Vector2(28, 5), "aim": -2.0, "slide": 50.0, "spin": 1.0, "feet": Vector2(28, -21)}, "out"],
			[300, {"hip": Vector2(6, -34), "lean": 16.0, "head": -10.0, "hand": Vector2(22, 8), "aim": -14.0, "slide": 52.0, "spin": 1.0, "feet": Vector2(25, -19)}, "io"],
			[620, {"spin": 1.0}, "io"]],
		# Low end comes up under the chin.
		"liftButt": [[-420, {}, "io"],
			[-140, {"hip": Vector2(-3, -37), "lean": 14.0, "head": -7.0, "hand": Vector2(14, -6), "aim": -112.0, "slide": 48.0, "grip": -10.0, "feet": Vector2(16, -17)}, "out"],
			[0, {"hip": Vector2(11, -42), "lean": 8.0, "head": -3.0, "hand": Vector2(18, -6), "aim": -214.0, "slide": 44.0, "grip": -22.0, "butt": 1.0, "feet": Vector2(26, -16)}, "in"],
			[100, {"hip": Vector2(11, -45), "lean": -2.0, "head": 3.0, "hand": Vector2(14, -12), "aim": -228.0, "slide": 44.0, "grip": -22.0, "butt": 1.0, "feet": Vector2(26, -16)}, "out"],
			[260, {"hip": Vector2(5, -44), "lean": 3.0, "hand": Vector2(14, 0), "aim": -140.0, "slide": 50.0, "grip": 6.0, "feet": Vector2(20, -15)}, "io"],
			[480, {}, "io"]],
		# Turning Guard, second half: the parry turns into a sweep.
		"skill": [[-440, {}, "io"],
			[-230, {"hip": Vector2(-2, -38), "lean": 12.0, "head": -5.0, "hand": Vector2(12, 6), "aim": -20.0, "slide": 54.0}, "out"],
			[-40, {"hip": Vector2(10, -33), "lean": 20.0, "head": -11.0, "hand": Vector2(24, 8), "aim": 6.0, "slide": 50.0, "spin": 1.0, "feet": Vector2(26, -19)}, "lin"],
			[0, {"hip": Vector2(13, -32), "lean": 25.0, "head": -15.0, "hand": Vector2(28, 8), "aim": 10.0, "slide": 48.0, "spin": 1.0, "feet": Vector2(31, -21)}, "lin"],
			[120, {"hip": Vector2(14, -34), "lean": 18.0, "head": -11.0, "hand": Vector2(30, -2), "aim": -14.0, "slide": 48.0, "spin": 1.0, "feet": Vector2(31, -21)}, "out"],
			[320, {"hip": Vector2(11, -37), "lean": 13.0, "head": -8.0, "hand": Vector2(26, -2), "aim": -22.0, "slide": 50.0, "spin": 1.0, "feet": Vector2(28, -19)}, "io"],
			[640, {"spin": 1.0}, "io"]],
		# Turning Guard: the staff spins the blow away.
		"hold": [[-230, {}, "io"],
			[-110, {"hip": Vector2(-3, -43), "lean": 0.0, "hand": Vector2(20, -2), "aim": -60.0, "slide": 54.0, "grip": 8.0}, "out"],
			[10, {"hip": Vector2(-1, -43), "lean": 4.0, "hand": Vector2(23, -5), "aim": -250.0, "slide": 54.0, "grip": 6.0}, "lin"],
			[210, {"hip": Vector2(-4, -42), "lean": -2.0, "head": 3.0, "hand": Vector2(20, -6), "aim": -560.0, "slide": 54.0, "grip": 6.0, "feet": Vector2(13, -18)}, "lin"],
			[330, {"hip": Vector2(-4, -41), "lean": 3.0, "hand": Vector2(14, 4), "aim": -745.0, "slide": 56.0, "grip": 24.0, "feet": Vector2(14, -18)}, "out"],
			[480, {"aim": -762.0}, "io"]],
	},
	"archer": {
		# Draw to the cheek, settle, loose.
		"aim": [[-480, {}, "io"],
			[-355, {"hip": Vector2(-1, -45), "lean": 2.0, "hand": Vector2(26, 6), "aim": -2.0, "off": Vector2(-12, -15), "aim2": -70.0}, "out"],
			[-343, {"hip": Vector2(-1, -45), "lean": 2.0, "hand": Vector2(26, 6), "aim": -2.0, "off": Vector2(-12, -15), "aim2": -70.0, "arrow": 1.0}, "lin"],
			[-240, {"hip": Vector2(-0.5, -45), "lean": -1.0, "hand": Vector2(24, 0), "aim": -1.0, "off": Vector2(30, 1), "aim2": -4.0, "arrow": 1.0, "draw": 0.12}, "io"],
			[-90, {"hip": Vector2(-1, -45), "lean": -2.0, "head": 2.0, "hand": Vector2(31, -2), "aim": -1.0, "off": Vector2(14, -6), "aim2": -1.0, "arrow": 1.0, "draw": 1.0, "twist": -3.0}, "out"],
			[0, {"hip": Vector2(-1, -45), "lean": -2.0, "head": 2.0, "hand": Vector2(31, -2), "aim": -1.0, "off": Vector2(13, -6), "aim2": -1.0, "arrow": 1.0, "draw": 1.0, "twist": -3.0}, "lin"],
			[14, {"hip": Vector2(-1, -45), "lean": -2.0, "head": 2.0, "hand": Vector2(31, -2), "aim": -1.0, "off": Vector2(-1, -6), "aim2": -1.0, "twist": -3.0}, "lin"],
			[90, {"hip": Vector2(-2, -45), "lean": -4.0, "head": 2.0, "hand": Vector2(30, -1), "aim": 5.0, "off": Vector2(-9, -5), "twist": -4.0}, "out"],
			[230, {"hip": Vector2(-2, -45), "lean": -3.0, "head": 2.0, "hand": Vector2(29, 1), "aim": 7.0, "off": Vector2(-8, 0), "twist": -3.0}, "io"],
			[440, {}, "io"]],
		# Sink low behind the bow.
		"kneelShot": [[-480, {}, "io"],
			[-355, {"hip": Vector2(-1, -45), "lean": 2.0, "hand": Vector2(26, 6), "aim": -2.0, "off": Vector2(-12, -15), "aim2": -70.0}, "out"],
			[-343, {"hip": Vector2(-1, -45), "lean": 2.0, "hand": Vector2(26, 6), "aim": -2.0, "off": Vector2(-12, -15), "aim2": -70.0, "arrow": 1.0}, "lin"],
			[-240, {"hip": Vector2(-1.0, -45), "lean": 1.5, "hand": Vector2(24, 0), "aim": -1.0, "off": Vector2(30, 1), "aim2": -4.0, "arrow": 1.0, "draw": 0.12, "feet": Vector2(19, -19)}, "io"],
			[-90, {"hip": Vector2(-2, -31), "lean": 3.0, "head": 2.0, "hand": Vector2(31, -3), "aim": -3.0, "off": Vector2(14, -7), "aim2": -3.0, "arrow": 1.0, "draw": 1.0, "twist": -3.0, "feet": Vector2(19, -19)}, "out"],
			[0, {"hip": Vector2(-2, -31), "lean": 3.0, "head": 2.0, "hand": Vector2(31, -3), "aim": -3.0, "off": Vector2(13, -7), "aim2": -3.0, "arrow": 1.0, "draw": 1.0, "twist": -3.0, "feet": Vector2(19, -19)}, "lin"],
			[14, {"hip": Vector2(-2, -31), "lean": 3.0, "head": 2.0, "hand": Vector2(31, -3), "aim": -3.0, "off": Vector2(-1, -7), "aim2": -3.0, "twist": -3.0, "feet": Vector2(19, -19)}, "lin"],
			[90, {"hip": Vector2(-3, -31), "lean": 1.0, "head": 2.0, "hand": Vector2(30, -2), "aim": 3.0, "off": Vector2(-9, -5), "twist": -4.0, "feet": Vector2(19, -19)}, "out"],
			[230, {"hip": Vector2(-3, -31), "lean": 2.0, "head": 2.0, "hand": Vector2(29, 0), "aim": 5.0, "off": Vector2(-8, 0), "twist": -3.0, "feet": Vector2(19, -19)}, "io"],
			[480, {}, "io"]],
		# Straight from the quiver to the string.
		"quickShot": [[-450, {}, "io"],
			[-340, {"hip": Vector2(-1, -45), "lean": 2.0, "hand": Vector2(26, 6), "aim": -2.0, "off": Vector2(-12, -15), "aim2": -70.0}, "out"],
			[-328, {"hip": Vector2(-1, -45), "lean": 2.0, "hand": Vector2(26, 6), "aim": -2.0, "off": Vector2(-12, -15), "aim2": -70.0, "arrow": 1.0}, "lin"],
			[-230, {"hip": Vector2(1.0, -45), "lean": 3.0, "hand": Vector2(24, 0), "aim": -1.0, "off": Vector2(30, 1), "aim2": -4.0, "arrow": 1.0, "draw": 0.12, "feet": Vector2(19, -13)}, "io"],
			[-110, {"hip": Vector2(2, -44), "lean": 6.0, "head": 2.0, "hand": Vector2(31, -1), "aim": 0.0, "off": Vector2(17, -4), "aim2": 0.0, "arrow": 1.0, "draw": 1.0, "twist": -3.0, "feet": Vector2(19, -13)}, "out"],
			[0, {"hip": Vector2(2, -44), "lean": 6.0, "head": 2.0, "hand": Vector2(31, -1), "aim": 0.0, "off": Vector2(16, -4), "aim2": 0.0, "arrow": 1.0, "draw": 1.0, "twist": -3.0, "feet": Vector2(19, -13)}, "lin"],
			[14, {"hip": Vector2(2, -44), "lean": 6.0, "head": 2.0, "hand": Vector2(31, -1), "aim": 0.0, "off": Vector2(2, -4), "aim2": 0.0, "twist": -3.0, "feet": Vector2(19, -13)}, "lin"],
			[90, {"hip": Vector2(1, -44), "lean": 4.0, "head": 2.0, "hand": Vector2(30, 0), "aim": 6.0, "off": Vector2(-9, -5), "twist": -4.0, "feet": Vector2(19, -13)}, "out"],
			[230, {"hip": Vector2(1, -44), "lean": 5.0, "head": 2.0, "hand": Vector2(29, 2), "aim": 8.0, "off": Vector2(-8, 0), "twist": -3.0, "feet": Vector2(19, -13)}, "io"],
			[400, {}, "io"]],
		# Loose while leaning away.
		"leanShot": [[-460, {}, "io"],
			[-345, {"hip": Vector2(-1, -45), "lean": 2.0, "hand": Vector2(26, 6), "aim": -2.0, "off": Vector2(-12, -15), "aim2": -70.0}, "out"],
			[-333, {"hip": Vector2(-1, -45), "lean": 2.0, "hand": Vector2(26, 6), "aim": -2.0, "off": Vector2(-12, -15), "aim2": -70.0, "arrow": 1.0}, "lin"],
			[-235, {"hip": Vector2(-3.5, -45), "lean": -5.5, "hand": Vector2(24, 0), "aim": -1.0, "off": Vector2(30, 1), "aim2": -4.0, "arrow": 1.0, "draw": 0.12, "feet": Vector2(12, -20)}, "io"],
			[-100, {"hip": Vector2(-7, -41), "lean": -11.0, "head": 8.0, "hand": Vector2(31, 2), "aim": 4.0, "off": Vector2(14, -4), "aim2": 4.0, "arrow": 1.0, "draw": 1.0, "twist": -3.0, "feet": Vector2(12, -20)}, "out"],
			[0, {"hip": Vector2(-7, -41), "lean": -11.0, "head": 8.0, "hand": Vector2(31, 2), "aim": 4.0, "off": Vector2(13, -4), "aim2": 4.0, "arrow": 1.0, "draw": 1.0, "twist": -3.0, "feet": Vector2(12, -20)}, "lin"],
			[14, {"hip": Vector2(-7, -41), "lean": -11.0, "head": 8.0, "hand": Vector2(31, 2), "aim": 4.0, "off": Vector2(-1, -4), "aim2": 4.0, "twist": -3.0, "feet": Vector2(12, -20)}, "lin"],
			[90, {"hip": Vector2(-8, -41), "lean": -13.0, "head": 8.0, "hand": Vector2(30, 3), "aim": 10.0, "off": Vector2(-9, -5), "twist": -4.0, "feet": Vector2(12, -20)}, "out"],
			[230, {"hip": Vector2(-8, -41), "lean": -12.0, "head": 8.0, "hand": Vector2(29, 5), "aim": 12.0, "off": Vector2(-8, 0), "twist": -3.0, "feet": Vector2(12, -20)}, "io"],
			[430, {}, "io"]],
		# Piercing Aim: a long, full draw.
		"skill": [[-690, {}, "io"],
			[-540, {"hip": Vector2(-1, -45), "lean": 2.0, "hand": Vector2(26, 6), "aim": -2.0, "off": Vector2(-12, -15), "aim2": -70.0}, "out"],
			[-528, {"hip": Vector2(-1, -45), "lean": 2.0, "hand": Vector2(26, 6), "aim": -2.0, "off": Vector2(-12, -15), "aim2": -70.0, "arrow": 1.0}, "lin"],
			[-400, {"hip": Vector2(-1.5, -45), "lean": -2.5, "hand": Vector2(24, 0), "aim": -1.0, "off": Vector2(30, 1), "aim2": -4.0, "arrow": 1.0, "draw": 0.12, "feet": Vector2(20, -18)}, "io"],
			[-190, {"hip": Vector2(-3, -42), "lean": -5.0, "head": 4.0, "hand": Vector2(32, -3), "aim": -1.0, "off": Vector2(10, -6), "aim2": -1.0, "arrow": 1.0, "draw": 1.0, "twist": -3.0, "feet": Vector2(20, -18)}, "out"],
			[0, {"hip": Vector2(-3, -42), "lean": -5.0, "head": 4.0, "hand": Vector2(32, -3), "aim": -1.0, "off": Vector2(9, -6), "aim2": -1.0, "arrow": 1.0, "draw": 1.0, "twist": -3.0, "feet": Vector2(20, -18)}, "lin"],
			[14, {"hip": Vector2(-3, -42), "lean": -5.0, "head": 4.0, "hand": Vector2(32, -3), "aim": -1.0, "off": Vector2(-5, -6), "aim2": -1.0, "twist": -3.0, "feet": Vector2(20, -18)}, "lin"],
			[90, {"hip": Vector2(-4, -42), "lean": -7.0, "head": 4.0, "hand": Vector2(31, -2), "aim": 5.0, "off": Vector2(-9, -5), "twist": -4.0, "feet": Vector2(20, -18)}, "out"],
			[230, {"hip": Vector2(-4, -42), "lean": -6.0, "head": 4.0, "hand": Vector2(30, 0), "aim": 7.0, "off": Vector2(-8, 0), "twist": -3.0, "feet": Vector2(20, -18)}, "io"],
			[620, {}, "io"]],
		# Push off with the bow hand.
		"shove": [[-340, {}, "io"],
			[-120, {"hip": Vector2(-6, -42), "lean": -4.0, "head": 3.0, "hand": Vector2(18, 6), "aim": -3.0, "off": Vector2(8, 10)}, "io"],
			[0, {"hip": Vector2(12, -41), "lean": 14.0, "head": -7.0, "hand": Vector2(31, 0), "aim": 2.0, "off": Vector2(-6, 16), "feet": Vector2(27, -16)}, "in"],
			[90, {"hip": Vector2(12, -41), "lean": 13.0, "head": -7.0, "hand": Vector2(29, 2), "aim": 4.0, "off": Vector2(-6, 16), "feet": Vector2(27, -16)}, "out"],
			[410, {}, "io"]],
		# Swing the bow across.
		"bowSwing": [[-380, {}, "io"],
			[-140, {"hip": Vector2(-4, -45), "lean": -9.0, "head": 6.0, "hand": Vector2(4, -22), "aim": -70.0, "off": Vector2(12, 12)}, "out"],
			[0, {"hip": Vector2(11, -40), "lean": 16.0, "head": -8.0, "hand": Vector2(30, 1), "aim": 6.0, "off": Vector2(-8, 16), "feet": Vector2(26, -16)}, "in"],
			[100, {"hip": Vector2(11, -39), "lean": 20.0, "head": -9.0, "hand": Vector2(22, 15), "aim": 40.0, "off": Vector2(-9, 16), "feet": Vector2(26, -16)}, "out"],
			[450, {}, "io"]],
		# Turn the blow with the bow stave.
		"block": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-4, -42), "lean": -3.0, "head": 5.0, "hand": Vector2(29, -3), "aim": -8.0, "off": Vector2(10, 10)}, "out"],
			[60, {"hip": Vector2(-10, -40), "lean": -10.0, "head": 9.0, "hand": Vector2(28, -4), "aim": -11.0, "off": Vector2(8, 10), "feet": Vector2(11, -20)}, "out"],
			[420, {}, "io"]],
		# Bow down in front of the legs.
		"lowBlock": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-3, -36), "lean": 12.0, "head": -6.0, "hand": Vector2(27, 9), "aim": 6.0, "off": Vector2(6, 18), "feet": Vector2(16, -18)}, "out"],
			[70, {"hip": Vector2(-8, -35), "lean": 7.0, "head": -2.0, "hand": Vector2(26, 10), "aim": 8.0, "off": Vector2(6, 18), "feet": Vector2(14, -20)}, "out"],
			[420, {}, "io"]],
		# Knock it aside.
		"parry": [[-180, {}, "io"],
			[-50, {"hip": Vector2(-4, -43), "lean": -2.0, "hand": Vector2(21, 7), "aim": 4.0}, "out"],
			[15, {"hip": Vector2(0, -43), "lean": 4.0, "hand": Vector2(30, -4), "aim": -10.0, "off": Vector2(4, 18)}, "in"],
			[110, {"hip": Vector2(-3, -43), "lean": -2.0, "head": 3.0, "hand": Vector2(27, -9), "aim": -16.0, "off": Vector2(4, 18)}, "out"],
			[420, {}, "io"]],
		# Kneel and gather an arrow.
		"pickup": [[-430, {}, "io"],
			[-90, {"hip": Vector2(4, -23), "lean": 38.0, "head": -20.0, "hand": Vector2(27, -13), "aim": 4.0, "off": Vector2(27, 20), "twist": 8.0, "feet": Vector2(22, -15)}, "out"],
			[0, {"hip": Vector2(4, -22), "lean": 40.0, "head": -21.0, "hand": Vector2(27, -13), "aim": 4.0, "off": Vector2(28, 21), "twist": 8.0, "feet": Vector2(22, -15)}, "io"],
			[12, {"hip": Vector2(4, -22), "lean": 40.0, "head": -21.0, "hand": Vector2(27, -13), "aim": 4.0, "off": Vector2(28, 21), "twist": 8.0, "arrow": 1.0, "aim2": -6.0, "feet": Vector2(22, -15)}, "lin"],
			[190, {"hip": Vector2(1, -38), "lean": 10.0, "head": -4.0, "hand": Vector2(24, 6), "aim": -2.0, "off": Vector2(-9, -14), "arrow": 1.0, "aim2": -70.0, "feet": Vector2(17, -14)}, "io"],
			[204, {"hip": Vector2(1, -38), "lean": 10.0, "head": -4.0, "hand": Vector2(24, 6), "aim": -2.0, "off": Vector2(-9, -14), "feet": Vector2(17, -14)}, "lin"],
			[340, {}, "io"]],
		# Bow upright, a nod.
		"salute": [[-500, {}, "io"],
			[0, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(28, 3), "aim": -3.0, "off": Vector2(10, 8)}, "out"],
			[260, {"hip": Vector2(0, -46), "lean": 9.0, "head": 12.0, "hand": Vector2(28, 3), "aim": -3.0, "off": Vector2(10, 8)}, "io"],
			[620, {}, "io"]],
	},
	"javelin": {
		# Arm back, step, throw; then reach for the next one.
		"cast": [[-480, {}, "io"],
			[-190, {"two": 0.0, "over": 1.0, "hip": Vector2(-9, -42), "lean": -15.0, "head": 8.0, "hand": Vector2(28, -8), "aim": -4.0, "slide": 32.0, "off": Vector2(-25, 5), "feet": Vector2(15, -20)}, "io"],
			[-100, {"two": 0.0, "over": 1.0, "hip": Vector2(-10, -42), "lean": -17.0, "head": 9.0, "hand": Vector2(29, -7), "aim": -4.0, "slide": 32.0, "off": Vector2(-26, 5), "feet": Vector2(15, -20)}, "io"],
			[0, {"two": 0.0, "over": 1.0, "hip": Vector2(13, -41), "lean": 19.0, "head": -9.0, "hand": Vector2(-6, 16), "aim": -3.0, "slide": 34.0, "off": Vector2(28, -8), "feet": Vector2(30, -18)}, "in"],
			[110, {"two": 0.0, "over": 1.0, "hip": Vector2(14, -37), "lean": 28.0, "head": -13.0, "hand": Vector2(-10, 14), "aim": 24.0, "slide": 50.0, "off": Vector2(24, 13), "feet": Vector2(30, -18)}, "out"],
			[330, {"two": 0.0, "over": 1.0, "hip": Vector2(4, -42), "lean": 5.0, "head": -1.0, "hand": Vector2(12, 12), "aim": -105.0, "slide": 50.0, "off": Vector2(-14, -12), "feet": Vector2(20, -16)}, "io"],
			[540, {"two": 0.0, "over": 1.0, "hip": Vector2(1, -44), "lean": 2.0, "hand": Vector2(14, 12), "aim": -60.0, "slide": 50.0, "off": Vector2(-9, -6), "feet": Vector2(17, -15)}, "io"],
			[800, {}, "io"]],
		# A skip forward into the throw.
		"hopCast": [[-490, {}, "io"],
			[-330, {"two": 0.0, "over": 1.0, "hip": Vector2(-6, -37), "lean": 8.0, "head": -3.0, "hand": Vector2(20, 4), "aim": -8.0, "slide": 38.0, "off": Vector2(-17, 0), "feet": Vector2(12, -17)}, "out"],
			[-150, {"two": 0.0, "over": 1.0, "hip": Vector2(0, -55), "lean": -15.0, "head": 8.0, "hand": Vector2(28, -9), "aim": -4.0, "slide": 32.0, "off": Vector2(-25, 4), "air": 10.0, "feet": Vector2(14, -13)}, "out"],
			[0, {"two": 0.0, "over": 1.0, "hip": Vector2(14, -40), "lean": 21.0, "head": -10.0, "hand": Vector2(-8, 15), "aim": -2.0, "slide": 34.0, "off": Vector2(28, -8), "feet": Vector2(31, -18)}, "in"],
			[110, {"two": 0.0, "over": 1.0, "hip": Vector2(14, -37), "lean": 28.0, "head": -13.0, "hand": Vector2(-10, 14), "aim": 24.0, "slide": 50.0, "off": Vector2(24, 13), "feet": Vector2(30, -18)}, "out"],
			[330, {"two": 0.0, "over": 1.0, "hip": Vector2(4, -42), "lean": 5.0, "head": -1.0, "hand": Vector2(12, 12), "aim": -105.0, "slide": 50.0, "off": Vector2(-14, -12), "feet": Vector2(20, -16)}, "io"],
			[540, {"two": 0.0, "over": 1.0, "hip": Vector2(1, -44), "lean": 2.0, "hand": Vector2(14, 12), "aim": -60.0, "slide": 50.0, "off": Vector2(-9, -6), "feet": Vector2(17, -15)}, "io"],
			[800, {}, "io"]],
		# Driving Cast: wound right up and thrown with the whole body.
		"skill": [[-690, {}, "io"],
			[-430, {"two": 0.0, "over": 1.0, "hip": Vector2(-7, -34), "lean": 10.0, "head": -2.0, "hand": Vector2(20, 6), "aim": -24.0, "slide": 38.0, "off": Vector2(-17, 6), "feet": Vector2(15, -20)}, "io"],
			[-210, {"two": 0.0, "over": 1.0, "hip": Vector2(-13, -43), "lean": -24.0, "head": 15.0, "hand": Vector2(29, -12), "aim": -4.0, "slide": 32.0, "off": Vector2(-26, 3), "feet": Vector2(13, -23)}, "out"],
			[-100, {"two": 0.0, "over": 1.0, "hip": Vector2(-14, -43), "lean": -26.0, "head": 16.0, "hand": Vector2(29, -11), "aim": -4.0, "slide": 32.0, "off": Vector2(-27, 3), "feet": Vector2(13, -23)}, "io"],
			[0, {"two": 0.0, "over": 1.0, "hip": Vector2(18, -38), "lean": 26.0, "head": -13.0, "hand": Vector2(-12, 13), "aim": 0.0, "slide": 34.0, "off": Vector2(28, -7), "feet": Vector2(37, -21)}, "in"],
			[110, {"two": 0.0, "over": 1.0, "hip": Vector2(14, -37), "lean": 28.0, "head": -13.0, "hand": Vector2(-10, 14), "aim": 24.0, "slide": 50.0, "off": Vector2(24, 13), "feet": Vector2(30, -18)}, "out"],
			[420, {"two": 0.0, "over": 1.0, "hip": Vector2(4, -42), "lean": 5.0, "head": -1.0, "hand": Vector2(12, 12), "aim": -105.0, "slide": 50.0, "off": Vector2(-14, -12), "feet": Vector2(20, -16)}, "io"],
			[640, {"two": 0.0, "over": 1.0, "hip": Vector2(1, -44), "lean": 2.0, "hand": Vector2(14, 12), "aim": -60.0, "slide": 50.0, "off": Vector2(-9, -6), "feet": Vector2(17, -15)}, "io"],
			[900, {}, "io"]],
		# Both hands on the shaft for a held thrust.
		"shortThrust": [[-380, {}, "io"],
			[-130, {"two": 1.0, "hip": Vector2(-6, -42), "lean": -4.0, "hand": Vector2(3, 11), "aim": -6.0, "slide": 58.0, "grip": 26.0}, "io"],
			[0, {"two": 1.0, "hip": Vector2(12, -40), "lean": 16.0, "head": -8.0, "hand": Vector2(28, 2), "aim": -2.0, "slide": 50.0, "feet": Vector2(27, -17)}, "in"],
			[110, {"two": 1.0, "hip": Vector2(12, -40), "lean": 15.0, "head": -8.0, "hand": Vector2(26, 4), "aim": 0.0, "slide": 51.0, "feet": Vector2(27, -17)}, "out"],
			[430, {}, "io"]],
		# Stab down from over the shoulder.
		"overStab": [[-400, {}, "io"],
			[-140, {"two": 0.0, "over": 1.0, "hip": Vector2(-4, -47), "lean": -10.0, "head": 6.0, "hand": Vector2(24, 0), "aim": -4.0, "slide": 32.0, "off": Vector2(-23, 1)}, "out"],
			[0, {"two": 0.0, "over": 1.0, "hip": Vector2(11, -41), "lean": 18.0, "head": -9.0, "hand": Vector2(-4, 16), "aim": 9.0, "slide": 34.0, "off": Vector2(28, -5), "feet": Vector2(27, -17)}, "in"],
			[110, {"two": 0.0, "over": 1.0, "hip": Vector2(12, -40), "lean": 20.0, "head": -10.0, "hand": Vector2(-5, 16), "aim": 13.0, "slide": 34.0, "off": Vector2(26, -1), "feet": Vector2(27, -17)}, "out"],
			[450, {}, "io"]],
		# Out of javelins: cut with the short blade.
		"sideCut": [[-330, {}, "io"],
			[-120, {"two": 0.0, "hip": Vector2(-3, -43), "lean": -6.0, "head": 4.0, "hand": Vector2(1, -20), "aim": -130.0, "off": Vector2(16, 12), "short": 1.0}, "io"],
			[0, {"two": 0.0, "hip": Vector2(11, -40), "lean": 17.0, "head": -9.0, "hand": Vector2(29, 2), "aim": 5.0, "off": Vector2(-2, 16), "short": 1.0, "feet": Vector2(26, -16)}, "in"],
			[90, {"two": 0.0, "hip": Vector2(12, -38), "lean": 23.0, "head": -11.0, "hand": Vector2(19, 19), "aim": 58.0, "off": Vector2(-6, 14), "short": 1.0, "feet": Vector2(26, -16)}, "out"],
			[410, {}, "io"]],
		# Straight stab with the short blade.
		"sideStab": [[-310, {}, "io"],
			[-110, {"two": 0.0, "hip": Vector2(-5, -42), "lean": 2.0, "hand": Vector2(3, 8), "aim": -8.0, "off": Vector2(18, 8), "short": 1.0}, "io"],
			[0, {"two": 0.0, "hip": Vector2(13, -40), "lean": 17.0, "head": -9.0, "hand": Vector2(30, 0), "aim": -2.0, "off": Vector2(-4, 16), "short": 1.0, "feet": Vector2(28, -17)}, "in"],
			[90, {"two": 0.0, "hip": Vector2(13, -40), "lean": 16.0, "head": -9.0, "hand": Vector2(28, 2), "aim": 0.0, "off": Vector2(-4, 16), "short": 1.0, "feet": Vector2(28, -17)}, "out"],
			[400, {}, "io"]],
		# Kneel and take the javelin back.
		"pickup": [[-430, {}, "io"],
			[-90, {"two": 0.0, "over": 1.0, "hip": Vector2(4, -23), "lean": 38.0, "head": -20.0, "hand": Vector2(4, 8), "aim": -4.0, "slide": 45.0, "off": Vector2(27, 20), "twist": 8.0, "feet": Vector2(22, -15)}, "out"],
			[0, {"two": 0.0, "over": 1.0, "hip": Vector2(4, -22), "lean": 40.0, "head": -21.0, "hand": Vector2(4, 8), "aim": -4.0, "slide": 45.0, "off": Vector2(28, 21), "twist": 8.0, "feet": Vector2(22, -15)}, "io"],
			[200, {"two": 0.0, "over": 1.0, "hip": Vector2(1, -38), "lean": 10.0, "head": -4.0, "hand": Vector2(12, 8), "aim": -60.0, "off": Vector2(-3, 0), "feet": Vector2(17, -14)}, "io"],
			[340, {}, "io"]],
	},
}

# Shared body reactions; the guard supplies whatever a reaction leaves out.
const REACTIONS := {
	# Spring back out of reach and land soft.
	"dodge": [[-220, {}, "io"],
		[-120, {"hip": Vector2(3, -38), "lean": 10.0, "head": -4.0}, "out"],
		[0, {"hip": Vector2(-11, -53), "lean": -25.0, "head": 15.0, "hand": Vector2(8, 6), "aim": -56.0, "off": Vector2(17, -4), "air": 9.0, "feet": Vector2(9, -13)}, "out"],
		[110, {"hip": Vector2(-8, -38), "lean": -10.0, "head": 8.0, "hand": Vector2(12, 12), "aim": -44.0, "off": Vector2(14, 8), "feet": Vector2(13, -19)}, "in"],
		[240, {"hip": Vector2(-4, -40), "lean": 8.0, "head": -3.0, "feet": Vector2(14, -17)}, "out"],
		[440, {}, "io"]],
	# Slip aside at the last moment and let the point go past.
	"slip": [[-200, {}, "io"],
		[-10, {"hip": Vector2(-9, -39), "lean": -19.0, "head": 20.0, "hand": Vector2(5, 14), "aim": -62.0, "off": Vector2(10, 12), "feet": Vector2(9, -21)}, "out"],
		[130, {"hip": Vector2(-8, -37), "lean": -8.0, "head": 14.0, "hand": Vector2(8, 15), "aim": -54.0, "off": Vector2(12, 12), "feet": Vector2(9, -21)}, "io"],
		[260, {"hip": Vector2(-2, -41), "lean": 9.0, "head": -2.0}, "io"],
		[440, {}, "io"]],
	# Drop under a high cut and come up on the inside.
	"duck": [[-200, {}, "io"],
		[-20, {"hip": Vector2(-8, -24), "lean": 30.0, "head": -22.0, "hand": Vector2(13, 12), "aim": -20.0, "off": Vector2(-4, 18), "feet": Vector2(20, -22)}, "out"],
		[110, {"hip": Vector2(-1, -23), "lean": 35.0, "head": -26.0, "hand": Vector2(14, 12), "aim": -14.0, "off": Vector2(-6, 17), "feet": Vector2(20, -22)}, "io"],
		[250, {"hip": Vector2(3, -36), "lean": 17.0, "head": -9.0, "feet": Vector2(18, -18)}, "io"],
		[450, {}, "io"]],
	# Jump over a low sweep with the knees tucked.
	"hop": [[-230, {}, "io"],
		[-130, {"hip": Vector2(0, -33), "lean": 16.0, "head": -8.0, "hand": Vector2(12, 16)}, "out"],
		[0, {"hip": Vector2(-3, -63), "lean": 12.0, "head": -8.0, "hand": Vector2(18, -2), "aim": -50.0, "off": Vector2(-9, -2), "air": 31.0, "feet": Vector2(9, -7)}, "out"],
		[80, {"hip": Vector2(-3, -62), "lean": 9.0, "head": -6.0, "hand": Vector2(18, 0), "aim": -46.0, "off": Vector2(-9, 0), "air": 29.0, "feet": Vector2(9, -7)}, "io"],
		[210, {"hip": Vector2(0, -34), "lean": 17.0, "head": -8.0, "feet": Vector2(15, -15)}, "in"],
		[430, {}, "io"]],
	# Backflip away from a big swing.
	"backflip": [[-260, {}, "io"],
		[-150, {"hip": Vector2(1, -32), "lean": 16.0, "head": -8.0, "hand": Vector2(8, 20), "aim": 20.0, "off": Vector2(-10, 16)}, "out"],
		[-30, {"two": 0.0, "hip": Vector2(-5, -60), "lean": -14.0, "head": -8.0, "hand": Vector2(18, -14), "aim": -60.0, "off": Vector2(10, -20), "air": 18.0, "flip": 0.18, "feet": Vector2(8, -8)}, "lin"],
		[170, {"two": 0.0, "hip": Vector2(-5, -62), "lean": 14.0, "head": -4.0, "hand": Vector2(14, 10), "aim": -40.0, "off": Vector2(12, 10), "air": 24.0, "flip": 0.8, "feet": Vector2(6, -6)}, "lin"],
		[270, {"two": 0.0, "hip": Vector2(0, -34), "lean": 18.0, "head": -10.0, "flip": 1.0, "feet": Vector2(16, -16)}, "lin"],
		[480, {"two": 0.0, "flip": 1.0}, "io"]],
	"hurt": [[0, {}, "io"],
		[55, {"hip": Vector2(-8, -42), "lean": -21.0, "head": -20.0, "off": Vector2(12, 12), "feet": Vector2(11, -20)}, "out"],
		[160, {"hip": Vector2(-7, -40), "lean": -5.0, "head": 12.0, "feet": Vector2(11, -20)}, "io"],
		[290, {"hip": Vector2(-3, -42), "lean": 10.0, "head": -4.0}, "io"],
		[450, {}, "io"]],
	# A body blow folds the fighter over it.
	"gut": [[0, {}, "io"],
		[60, {"hip": Vector2(-11, -41), "lean": 24.0, "head": 14.0, "hand": Vector2(15, 19), "aim": 12.0, "off": Vector2(15, 12), "feet": Vector2(9, -21)}, "out"],
		[190, {"hip": Vector2(-9, -38), "lean": 21.0, "head": 10.0, "hand": Vector2(13, 20), "aim": 16.0, "off": Vector2(16, 12), "feet": Vector2(9, -21)}, "io"],
		[330, {"hip": Vector2(-4, -42), "lean": 2.0, "head": 6.0}, "io"],
		[480, {}, "io"]],
	# Swept legs: one knee buckles.
	"buckle": [[0, {}, "io"],
		[70, {"hip": Vector2(-4, -29), "lean": 22.0, "head": 6.0, "hand": Vector2(18, 8), "aim": -10.0, "off": Vector2(12, 16), "feet": Vector2(18, -19)}, "out"],
		[200, {"hip": Vector2(-6, -28), "lean": 15.0, "head": 8.0, "hand": Vector2(16, 12), "aim": -20.0, "off": Vector2(10, 18), "feet": Vector2(16, -20)}, "io"],
		[350, {"hip": Vector2(-3, -40), "lean": 8.0}, "io"],
		[500, {}, "io"]],
	# A heavy blow: reel, stumble, recover.
	"stagger": [[0, {}, "io"],
		[60, {"two": 0.0, "hip": Vector2(-11, -43), "lean": -31.0, "head": -24.0, "hand": Vector2(22, -8), "aim": -74.0, "off": Vector2(18, -10), "feet": Vector2(7, -24)}, "out"],
		[200, {"two": 0.0, "hip": Vector2(-15, -38), "lean": -17.0, "head": 2.0, "hand": Vector2(18, 4), "aim": -52.0, "off": Vector2(16, 4), "feet": Vector2(4, -27)}, "io"],
		[350, {"two": 0.0, "hip": Vector2(-7, -37), "lean": 17.0, "head": 12.0, "hand": Vector2(15, 16), "aim": -24.0, "off": Vector2(8, 20), "feet": Vector2(13, -20)}, "io"],
		[580, {}, "io"]],
	# Beaten but alive: knees give way, then the fighter kneels, spent.
	"yield": [[0, {}, "io"],
		[90, {"two": 0.0, "hip": Vector2(-8, -42), "lean": -22.0, "head": -16.0, "off": Vector2(16, 8)}, "out"],
		[300, {"two": 0.0, "hip": Vector2(-4, -35), "lean": 6.0, "head": 14.0, "hand": Vector2(15, 17), "aim": 24.0, "off": Vector2(6, 21), "slide": 40.0}, "io"],
		[520, {"two": 0.0, "hip": Vector2(-3, -20), "lean": 20.0, "head": 12.0, "hand": Vector2(17, 20), "aim": 6.0, "off": Vector2(12, 19), "drop": 0.8, "pin": 1.0, "toe": 118.0, "foot_far": Vector2(-7, -5), "foot_near": Vector2(-14, -4)}, "in"],
		[620, {"two": 0.0, "hip": Vector2(-3, -17), "lean": 30.0, "head": 16.0, "hand": Vector2(12, 24), "aim": 3.0, "off": Vector2(12, 19), "drop": 1.0, "pin": 1.0, "toe": 118.0, "foot_far": Vector2(-7, -5), "foot_near": Vector2(-14, -4)}, "out"],
		[900, {"two": 0.0, "hip": Vector2(-3, -19), "lean": 21.0, "head": 14.0, "hand": Vector2(11, 22), "aim": 3.0, "off": Vector2(12, 18), "drop": 1.0, "pin": 1.0, "toe": 118.0, "foot_far": Vector2(-7, -5), "foot_near": Vector2(-14, -4)}, "io"]],
	# Killed: the knees give, the fighter sits down hard, rolls onto the back and lies still.
	"fall": [[0, {}, "io"],
		[110, {"two": 0.0, "hip": Vector2(-8, -41), "lean": -24.0, "head": -16.0, "hand": Vector2(20, -4), "aim": -60.0, "off": Vector2(15, -4)}, "out"],
		[330, {"two": 0.0, "hip": Vector2(-9, -30), "lean": -6.0, "head": 16.0, "hand": Vector2(12, 20), "aim": 20.0, "off": Vector2(8, 22), "drop": 0.4, "feet": Vector2(15, -13)}, "io"],
		[540, {"two": 0.0, "hip": Vector2(-9, -10), "lean": -30.0, "head": 12.0, "hand": Vector2(20, 20), "aim": 8.0, "off": Vector2(-6, 22), "drop": 1.0, "pin": 1.0, "flat": 0.3, "toe": -30.0, "foot_far": Vector2(24, -6), "foot_near": Vector2(27, -3)}, "in"],
		[790, {"hip": Vector2(-2, -7), "lean": -90.0, "head": -7.0, "hand": Vector2(24, -6), "aim": 4.0, "off": Vector2(24, -2), "toe": -62.0, "foot_far": Vector2(38, -8), "foot_near": Vector2(41, -4), "two": 0.0, "drop": 1.0, "pin": 1.0, "flat": 1.0}, "in"],
		[880, {"hip": Vector2(-2, -9), "lean": -87.0, "head": 5.0, "hand": Vector2(26, -1), "aim": 4.0, "off": Vector2(26, 0), "toe": -58.0, "foot_far": Vector2(38, -8), "foot_near": Vector2(41, -4), "two": 0.0, "drop": 1.0, "pin": 1.0, "flat": 1.0}, "out"],
		[1060, {"hip": Vector2(-2, -7), "lean": -90.0, "head": -3.0, "hand": Vector2(28, 7), "aim": 4.0, "off": Vector2(29, 5), "toe": -54.0, "foot_far": Vector2(43, -6), "foot_near": Vector2(43, -1), "two": 0.0, "drop": 1.0, "pin": 1.0, "flat": 1.0}, "in"]],
}
const VICTORY := {
	"blade": {"two": 0.0, "hip": Vector2(0, -46), "lean": -4.0, "head": -6.0, "hand": Vector2(9, -27), "aim": -78.0, "off": Vector2(-7, 21), "feet": Vector2(11, -10)},
	"spear": {"hip": Vector2(0, -46), "lean": -3.0, "head": -5.0, "hand": Vector2(12, -18), "aim": -80.0, "slide": 50.0, "grip": 26.0, "feet": Vector2(11, -10)},
	"shield": {"hip": Vector2(0, -46), "lean": -5.0, "head": -6.0, "hand": Vector2(16, -24), "aim": -72.0, "off": Vector2(8, 24), "feet": Vector2(11, -10)},
	"skirmisher": {"hip": Vector2(0, -46), "lean": -5.0, "head": -6.0, "hand": Vector2(17, -23), "aim": -66.0, "off": Vector2(-14, -23), "aim2": -110.0, "feet": Vector2(12, -11)},
	"heavy": {"hip": Vector2(0, -46), "lean": -4.0, "head": -5.0, "hand": Vector2(12, -19), "aim": -78.0, "slide": 44.0, "grip": 24.0, "feet": Vector2(11, -11)},
	"brawler": {"hip": Vector2(0, -46), "lean": -5.0, "head": -6.0, "hand": Vector2(17, -23), "off": Vector2(-14, -24), "twist": 0.0, "feet": Vector2(12, -11)},
	"staff": {"hip": Vector2(0, -46), "lean": -3.0, "head": -5.0, "hand": Vector2(13, -16), "aim": -76.0, "slide": 56.0, "grip": 27.0, "feet": Vector2(11, -10)},
	"archer": {"hip": Vector2(0, -46), "lean": -4.0, "head": -6.0, "hand": Vector2(24, -18), "aim": -8.0, "off": Vector2(-6, 20), "feet": Vector2(11, -10)},
	"javelin": {"two": 0.0, "hip": Vector2(0, -46), "lean": -4.0, "head": -6.0, "hand": Vector2(12, -22), "aim": -76.0, "off": Vector2(-7, 21), "slide": 50.0, "feet": Vector2(11, -10)},
}


static var many := false ## River and Hawk are set aside: everyone moves as at first
const WAYS := ["", ".river", ".hawk"]
const WAY_NAMES := {"": "Mountain", "river": "River", "hawk": "Hawk"}
static var _guards := {}


## The way a fighter moves, written "blade", "blade.river" or "blade.hawk".
## A person keeps the same way for life. The known people share the three out evenly.
static func way_of(id: String, type: String) -> String:
	if not many:
		return type
	var n := 0
	if People.KNOWN.has(id):
		for other in People.KNOWN:
			if other == id:
				break
			n += int(Fighter.data.bodies[other].style == type)
	else:
		n = absi(hash([id, "way", hash(id) >> 7]))
	return type + WAYS[n % 3]


static func way_name(way: String) -> String:
	return WAY_NAMES[way.get_slice(".", 1) if way.contains(".") else ""]


static func guard(way: String) -> Dictionary:
	if not _guards.has(way):
		_guards[way] = GUARD[way.get_slice(".", 0)].merged(Ways.GUARD.get(way, {}), true)
	return _guards[way].duplicate()


static func victory(way: String) -> Dictionary:
	return guard(way).merged(Ways.VICTORY.get(way, VICTORY[way.get_slice(".", 0)]), true)


## A fighter's own version of a move first, then the plain one, then what the class borrows.
static func keys(way: String, move: String) -> Array:
	var type := way.get_slice(".", 0)
	var like: String = LIKE.get(type, type)
	if way != type:
		var kind := way.get_slice(".", 1)
		var own: Dictionary = Ways.MOVES[way]
		if own.has(move):
			return own[move]
		if not MOVES[type].has(move) and Ways.MOVES[like + "." + kind].has(move):
			return Ways.MOVES[like + "." + kind][move]
		if Ways.REACTIONS[kind].has(move):
			return Ways.REACTIONS[kind][move]
	return MOVES[type].get(move, MOVES[like].get(move, REACTIONS.get(move, [])))


static func has(type: String, move: String) -> bool:
	return not keys(type, move).is_empty()


static func blend(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = lerp(a[k], b[k], w)
	return out


static func ease_by(x: float, kind: String) -> float:
	match kind:
		"in": return x * x * x * (0.35 + 0.65 * x)
		"out": return 1.0 - pow(1.0 - x, 3)
		"lin": return x
	return x * x * (3.0 - 2.0 * x)


## The exact pose at any moment, so motion is as smooth as the display allows.
static func sample(type: String, move: String, ms: float) -> Dictionary:
	var pose := _sample(type, move, ms)
	var plain := type.get_slice(".", 0)
	if plain == "archer" and REACTIONS.has(move): # a tall bow is kept upright and clear of the body
		var stance := guard(type)
		var bow: float = 1 - pose.drop
		pose.aim = lerpf(pose.aim, stance.aim + (pose.aim - stance.aim) * 0.15, bow)
		pose.hand = (pose.hand as Vector2).lerp((pose.hand as Vector2).lerp(stance.hand, 0.8), bow)
	if plain == "skirmisher": # one fist never hides the other
		var apart := Vector2(pose.hand.x + 14 - pose.off.x - pose.twist * 1.6, pose.hand.y - pose.off.y)
		pose.hand += Vector2(9, -8) * clampf(1.35 - apart.length() / 13.0, 0, 1) * (1 - pose.drop)
	if plain == "shield" and REACTIONS.has(move): # the shield stays below the eyes
		var kept: float = 1 - pose.drop
		pose.off.y = lerpf(pose.off.y, maxf(pose.off.y, 13 - maxf(0, pose.hip.y + 38)), kept)
		# It is the shield that guards: it goes out in front, with the sword held low.
		pose.off.x = lerpf(pose.off.x, maxf(pose.off.x, 19), kept)
		pose.hand = (pose.hand as Vector2).lerp(Vector2(maxf(pose.hand.x, 20), maxf(pose.hand.y, 15)), kept)
		pose.aim = lerpf(pose.aim, clampf(pose.aim, -34, 10), kept)
	return pose


static func _sample(type: String, move: String, ms: float) -> Dictionary:
	var list := keys(type, move)
	var stance := guard(type)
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
