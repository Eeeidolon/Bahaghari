class_name Poses
extends RefCounted
## Every pose and move. Distances are source-art pixels, x forward, y down,
## angles in degrees (0 = pointing at the opponent, negative = up).
##   hip     waist position above the ground point
##   lean    torso tilt, + is forward          head   extra head tilt
##   hand    weapon hand from its shoulder     aim    weapon angle
##   off     free hand from its shoulder (Blade only)
##   two     1 while the free hand is on the grip too (Blade only)
##   slide   how far along the shaft the front hand sits (Spear only)
##   grip    gap between the two hands on the shaft (Spear only)
##   feet    front and back foot positions
##   drop    0..1, weapon leaves the hand and lies at x = rest
##   pin     0..1, feet go to foot_far/foot_near instead of stepping
##   flat    0..1, the whole body is lying down      toe  foot angle when pinned
##   air     how far the feet are off the ground (a jump)
##   spin    0..1, one full turn on the spot     flip   0..1, one backward somersault
##   butt    1 when the blow lands with the other end of the shaft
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
}
const LOW := ["legCut", "legSweep"]
const HIGH := ["bladeCut", "backCut", "leapCut", "spinCut", "spearSweep", "slam", "highJab"]
const HURT := ["hurt", "gut", "buckle", "stagger"]
const BLOCKS := ["block", "lowBlock", "parry"]
const DODGES := ["dodge", "slip", "duck", "hop", "backflip"]

const GUARD := {
	"blade": {"two": 1.0, "hip": Vector2(0, -45), "lean": 5.0, "head": 0.0, "hand": Vector2(13, 13), "aim": -46.0, "off": Vector2(5, 22), "slide": 0.0, "grip": 0.0, "feet": Vector2(15, -13), "drop": 0.0, "rest": 14.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "air": 0.0, "spin": 0.0, "flip": 0.0, "butt": 0.0, "foot_far": Vector2(15, -7), "foot_near": Vector2(-13, -7)},
	"spear": {"two": 0.0, "hip": Vector2(-1, -45), "lean": 4.0, "head": 0.0, "hand": Vector2(13, 13), "aim": -16.0, "off": Vector2(0, 0), "slide": 52.0, "grip": 24.0, "feet": Vector2(14, -14), "drop": 0.0, "rest": -34.0, "pin": 0.0, "flat": 0.0, "toe": 0.0, "air": 0.0, "spin": 0.0, "flip": 0.0, "butt": 0.0, "foot_far": Vector2(14, -7), "foot_near": Vector2(-14, -7)},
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
			[-210, {"hip": Vector2(-6, -50), "lean": -15.0, "head": 9.0, "hand": Vector2(6, -22), "aim": -128.0, "slide": 50.0, "grip": 22.0}, "out"],
			[-100, {"hip": Vector2(-3, -51), "lean": -16.0, "head": 9.0, "hand": Vector2(7, -22), "aim": -132.0, "slide": 50.0, "grip": 22.0}, "io"],
			[0, {"hip": Vector2(12, -38), "lean": 23.0, "head": -12.0, "hand": Vector2(26, 5), "aim": 5.0, "slide": 50.0, "feet": Vector2(28, -19)}, "in"],
			[100, {"hip": Vector2(13, -34), "lean": 30.0, "head": -15.0, "hand": Vector2(20, 15), "aim": 19.0, "slide": 51.0, "feet": Vector2(28, -19)}, "out"],
			[290, {"hip": Vector2(11, -35), "lean": 26.0, "head": -13.0, "hand": Vector2(18, 16), "aim": 17.0, "slide": 52.0, "feet": Vector2(27, -18)}, "io"],
			[640, {}, "io"]],
		# Quick jab at the face.
		"highJab": [[-400, {}, "io"],
			[-110, {"hip": Vector2(-5, -46), "lean": -3.0, "hand": Vector2(4, -4), "aim": 2.0, "slide": 60.0}, "io"],
			[0, {"hip": Vector2(9, -46), "lean": 9.0, "head": -5.0, "hand": Vector2(28, -12), "aim": -4.0, "slide": 54.0, "feet": Vector2(23, -15)}, "in"],
			[90, {"hip": Vector2(8, -46), "lean": 8.0, "head": -5.0, "hand": Vector2(26, -10), "aim": -3.0, "slide": 55.0, "feet": Vector2(23, -15)}, "out"],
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
			[-20, {"hip": Vector2(-3, -38), "lean": 8.0, "head": -4.0, "hand": Vector2(21, 12), "aim": 36.0, "slide": 56.0, "grip": 18.0, "feet": Vector2(16, -18)}, "out"],
			[70, {"hip": Vector2(-8, -37), "lean": 2.0, "hand": Vector2(17, 13), "aim": 42.0, "slide": 56.0, "grip": 18.0, "feet": Vector2(14, -20)}, "out"],
			[230, {"hip": Vector2(-5, -41), "lean": 3.0, "hand": Vector2(15, 8), "aim": 20.0, "slide": 54.0, "grip": 18.0}, "io"],
			[430, {}, "io"]],
		# Beat the weapon aside with the shaft.
		"parry": [[-180, {}, "io"],
			[-50, {"hip": Vector2(-4, -44), "lean": -3.0, "hand": Vector2(12, 10), "aim": 2.0, "slide": 52.0}, "out"],
			[15, {"hip": Vector2(1, -44), "lean": 5.0, "hand": Vector2(23, -4), "aim": -44.0, "slide": 50.0}, "in"],
			[110, {"hip": Vector2(0, -44), "lean": 0.0, "hand": Vector2(16, -10), "aim": -82.0, "slide": 50.0}, "out"],
			[230, {"hip": Vector2(0, -44), "lean": 1.0, "hand": Vector2(15, -6), "aim": -70.0, "slide": 50.0}, "io"],
			[450, {}, "io"]],
		"block": [[-170, {}, "io"],
			[-20, {"hip": Vector2(-3, -42), "lean": -3.0, "head": 4.0, "hand": Vector2(18, -3), "aim": -66.0, "slide": 50.0, "grip": 26.0}, "out"],
			[60, {"hip": Vector2(-8, -40), "lean": -10.0, "head": 8.0, "hand": Vector2(13, -2), "aim": -78.0, "slide": 50.0, "grip": 26.0, "feet": Vector2(12, -19)}, "out"],
			[230, {"hip": Vector2(-5, -42), "lean": -5.0, "head": 4.0, "hand": Vector2(16, 2), "aim": -60.0, "slide": 51.0, "grip": 26.0}, "io"],
			[430, {}, "io"]],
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
	# Killed: thrown back off the feet, one bounce, then stretched out.
	"fall": [[0, {}, "io"],
		[100, {"two": 0.0, "hip": Vector2(-10, -41), "lean": -28.0, "head": -18.0, "hand": Vector2(20, -10), "aim": -70.0, "off": Vector2(14, -12)}, "out"],
		[360, {"two": 0.0, "hip": Vector2(-16, -25), "lean": -56.0, "head": -8.0, "hand": Vector2(16, -20), "aim": -30.0, "off": Vector2(2, -20), "drop": 0.5, "pin": 0.8, "flat": 0.4, "toe": -50.0, "foot_far": Vector2(18, -13), "foot_near": Vector2(16, -7)}, "io"],
		[540, {"two": 0.0, "hip": Vector2(4, -7), "lean": -90.0, "head": -4.0, "hand": Vector2(-15, -20), "aim": 8.0, "off": Vector2(20, 1), "drop": 1.0, "pin": 1.0, "flat": 1.0, "toe": -70.0, "foot_far": Vector2(26, -13), "foot_near": Vector2(36, -3)}, "in"],
		[650, {"two": 0.0, "hip": Vector2(4, -12), "lean": -84.0, "head": 9.0, "hand": Vector2(-12, -21), "aim": 4.0, "off": Vector2(21, 3), "drop": 1.0, "pin": 1.0, "flat": 1.0, "toe": -62.0, "foot_far": Vector2(26, -16), "foot_near": Vector2(36, -8)}, "out"],
		[780, {"two": 0.0, "hip": Vector2(4, -7), "lean": -90.0, "head": -9.0, "hand": Vector2(-20, -13), "aim": 4.0, "off": Vector2(22, 7), "drop": 1.0, "pin": 1.0, "flat": 1.0, "toe": -72.0, "foot_far": Vector2(25, -12), "foot_near": Vector2(37, -2)}, "in"]],
}
const VICTORY := {
	"blade": {"two": 0.0, "hip": Vector2(0, -46), "lean": -4.0, "head": -6.0, "hand": Vector2(9, -27), "aim": -78.0, "off": Vector2(-7, 21), "feet": Vector2(11, -10)},
	"spear": {"hip": Vector2(0, -46), "lean": -3.0, "head": -5.0, "hand": Vector2(12, -18), "aim": -80.0, "slide": 50.0, "grip": 26.0, "feet": Vector2(11, -10)},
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
		"lin": return x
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
