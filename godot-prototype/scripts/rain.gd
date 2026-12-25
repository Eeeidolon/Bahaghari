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


func _ground() -> void:
	for n in pools.size():
		var middle: Vector2 = pools[n][0]
		var wide: float = pools[n][1] * [0.75, 1.0, 1.15][sky]
		var high: float = pools[n][2] * [0.75, 1.0, 1.15][sky]
		var origin := (middle / px).round() * px
		var rows := int(high / px)
		for part in 3: # the wet rim, the water, and the sky in it
			for row in range(-rows - 1, rows + 2):
				var y := row / (high / px)
				var size_: float = [1.12, 1.0, 0.5][part]
				var inner := 1 - pow((y + (0.3 if part == 2 else 0.0)) / [1.12, 1.0, 0.22][part], 2)
				if inner <= 0:
					continue
				var half := wide * size_ * pow(inner, 0.42)
				var left := roundf(half * (1 + 0.14 * sin(y * 1.7 + n * 2.3)) / px) * px
				var right := roundf(half * (1 + 0.14 * sin(y * 2.1 + n * 4.1 + 2)) / px) * px
				draw_rect(Rect2(origin + Vector2(-left, row * px), Vector2(left + right, px)), [Color(0.3, 0.17, 0.12, 0.4), Color(0.44, 0.47, 0.5, 0.75), Color(0.74, 0.82, 0.86, 0.55)][part])
		for k in 1 + sky: # rings where drops fall in
			var t := fposmod(clock * 1.5 + n * 0.37 + k * 0.41, 1.0)
			var turn := floorf(clock * 1.5 + n * 0.37 + k * 0.41)
			var spot := (middle + Vector2(sin(turn * 3.1 + n + k) * wide * 0.55, cos(turn * 4.7 + n + k) * high * 0.4)).round()
			var ring := (1 + t * 5) * px
			var color := Color(0.9, 0.96, 1.0, (1 - t) * 0.75)
			for s: Vector2 in [Vector2(-ring, 0), Vector2(ring - px, 0)]:
				draw_rect(Rect2(((spot + s) / px).round() * px, Vector2(px, px)), color)
			for s: Vector2 in [Vector2(-ring * 0.5, -ring * 0.4), Vector2(-ring * 0.5, ring * 0.4)]:
				draw_rect(Rect2(((spot + s) / px).round() * px, Vector2(ring, px)), color)
