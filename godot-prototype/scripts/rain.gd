class_name Rain
extends Node2D
## Tag-ulan's rain, dot by dot like the rest: puddles on the ground, or streaks and
## lightning in front of everything. The same node does either.

const COUNT := [70, 190, 270] ## streaks: drizzle, heavy rain, storm
const DARK := [Color(0.88, 0.93, 1.0), Color(0.72, 0.8, 0.94), Color(0.55, 0.63, 0.84)]

var sky := -1 ## as in Season; -1 is no rain
var area := Rect2()
var px := 2.0 ## one dot
var pools: Array = [] ## [middle, half width, half height] makes this the ground
var mud: Array = [] ## the same, for soaked earth in heavy rain
var hits := Rect2() ## where drops are seen to land
var prints: Array = [] ## footprints: [where, when]
var water := Color(0.44, 0.47, 0.5, 0.75)
var clock := 0.0
var flash := 0.0
var struck := false ## lightning, once: whoever plays the thunder takes it back
var _next := 4.0


## How the world looks under a sky.
static func tint(of_sky: int) -> Color:
	return DARK[of_sky] if of_sky >= 0 else Color.WHITE


func advance(delta: float) -> void:
	clock += delta
	visible = sky >= 0
	flash = maxf(0, flash - delta * 1.8)
	if sky == Season.STORM and not pools:
		_next -= delta
		if _next <= 0:
			_next = randf_range(7, 13)
			flash = 1.0
			struck = true
	if visible:
		queue_redraw()


func _draw() -> void:
	if sky < 0:
		return
	if pools:
		_ground()
		return
	var fast: float = [560.0, 860.0, 1050.0][sky] * px / 2
	var lean: float = [0.05, 0.12, 0.3][sky]
	var long: float = [5.0, 8.0, 10.0][sky] * px
	for k in COUNT[sky]:
		var depth := 0.7 + 0.3 * fposmod(k * 0.377, 1.0)
		var fall: float = clock * fast * depth + k * 977.0
		var y := fposmod(fall, area.size.y + 60) - 30
		var round_ := floorf(fall / (area.size.y + 60))
		var x := fposmod(k * 331.7 + round_ * 173.3, area.size.x * 1.3) - lean * y
		var at := ((area.position + Vector2(x, y)) / px).round() * px
		var color := Color(0.82, 0.92, 1.0, 0.2 + 0.26 * depth)
		for part in 3: # three short pieces, each a little to the side
			draw_rect(Rect2(at + Vector2(-roundf(part * long * lean / px) * px, part * long), Vector2(px * (1.0 if depth < 0.9 else 1.5), long)), color)
	if flash > 0: # soft, and only once each time
		draw_rect(area, Color(0.85, 0.9, 1.0, flash * flash * 0.22))


## A flat round shape, row by row: wide, with uneven sides.
func _blot(middle: Vector2, wide: float, high: float, n: int, color: Color) -> void:
	var rows := int(high / px)
	for row in range(-rows, rows + 1):
		var inner := 1 - pow(row / (rows + 0.6), 2)
		var y := float(row) / maxi(rows, 1)
		var half := wide * pow(inner, 0.42)
		var left := roundf(half * (1 + 0.14 * sin(y * 1.7 + n * 2.3)) / px) * px
		var right := roundf(half * (1 + 0.14 * sin(y * 2.1 + n * 4.1 + 2)) / px) * px
		draw_rect(Rect2(middle + Vector2(-left, row * px), Vector2(left + right, px)), color)


## A foot was here. In the mud it stays for a while.
func step_on(at: Vector2) -> void:
	if sky >= Season.HEAVY:
		prints.append([(at / px).round() * px, clock])
		if prints.size() > 70:
			prints.pop_front()


func _ground() -> void:
	if sky >= Season.HEAVY: # soaked earth
		for n in mud.size():
			for part in 5: # darkest in the middle
				_blot((mud[n][0] / px).round() * px, mud[n][1] * (1.1 - part * 0.17), mud[n][2] * (1.1 - part * 0.17), n + 7 + part, Color(0.27, 0.13, 0.08, 0.085))
		for one in prints:
			var left: float = 1 - (clock - one[1]) / 14
			if left > 0:
				draw_rect(Rect2(one[0] + Vector2(-3, 0) * px, Vector2(6, 2) * px), Color(0.2, 0.09, 0.06, 0.5 * minf(1, left * 2)))
				draw_rect(Rect2(one[0] + Vector2(-2, 2) * px, Vector2(5, 1) * px), Color(0.85, 0.7, 0.55, 0.28 * minf(1, left * 2)))
	for n in pools.size():
		var middle: Vector2 = (pools[n][0] / px).round() * px
		var wide: float = pools[n][1] * [0.75, 1.0, 1.15][sky]
		var high: float = pools[n][2] * [0.75, 1.0, 1.15][sky]
		_blot(middle, wide + px * 2, high + px * 1.5, n, Color(0.3, 0.17, 0.12, 0.42)) # the wet rim
		_blot(middle, wide, high, n, water)
		_blot(middle - Vector2(0, roundf(high * 0.3 / px) * px), wide * 0.5, high * 0.22, n, Color(0.74, 0.82, 0.86, 0.55)) # the sky in it
		for k in 1 + sky: # rings where drops fall in
			var beat: float = clock * 1.5 + n * 0.37 + k * 0.41
			var t := fposmod(beat, 1.0)
			var turn := floorf(beat)
			var spot := middle + Vector2(sin(turn * 3.1 + n + k) * wide * 0.55, cos(turn * 4.7 + n + k) * high * 0.4)
			var ring := (1 + t * 5) * px
			var color := Color(0.9, 0.96, 1.0, (1 - t) * 0.75)
			for d: Vector2 in [Vector2(-ring, 0), Vector2(ring - px, 0)]:
				draw_rect(Rect2(((spot + d) / px).round() * px, Vector2(px, px)), color)
			for d: Vector2 in [Vector2(-ring * 0.5, -ring * 0.4), Vector2(-ring * 0.5, ring * 0.4)]:
				draw_rect(Rect2(((spot + d) / px).round() * px, Vector2(ring, px)), color)
	for k in [26, 60, 95][sky]: # drops that break on the ground: a dot, then two that jump apart
		var beat: float = clock * 2.6 + k * 0.618
		var t := fposmod(beat, 1.0)
		if t > 0.45:
			continue
		var turn := floorf(beat)
		var at := hits.position + Vector2(fposmod(k * 0.7548 + turn * 0.3819, 1.0), fposmod(k * 0.5698 + turn * 0.6271, 1.0)) * hits.size
		at = (at / px).round() * px
		var color := Color(0.86, 0.93, 1.0, 0.6 - t)
		if t < 0.12:
			draw_rect(Rect2(at, Vector2(px, px)), color)
		else:
			var out := roundf(1 + t * 5) * px
			draw_rect(Rect2(at + Vector2(-out, -out * 0.6).snapped(Vector2(px, px)), Vector2(px, px)), color)
			draw_rect(Rect2(at + Vector2(out, -out * 0.6).snapped(Vector2(px, px)), Vector2(px, px)), color)
