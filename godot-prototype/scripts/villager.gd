class_name Villager
extends Node2D
## Someone walking through the village. The node sits on the ground between the feet.

const SIZE := 0.68 ## the sheets are drawn a little larger than the houses
const CELL := Vector2(104, 116)
const FEET := Vector2(52, 111)
const STRIDE := 74.0 ## ground covered in one whole walk of two steps, so feet do not slide

var id := ""
var steps := 16 ## pictures in one whole walk
var worker := false
var pace := 70.0
var velocity := Vector2.ZERO
var view := 0 ## front, back, side
var side := 1.0
var phase := 0.0
var clock := randf() * 9.0
var path: PackedVector2Array = []
var state := "stand"
var wait := randf_range(0.5, 5.0)
var friend: Villager
var working := false
var said := ""
var said_for := 0.0
var stuck := 0.0
var picture := Sprite2D.new()


func setup(who: String, sheet: Texture2D, is_worker := false) -> void:
	id = who
	worker = is_worker
	steps = 6 if worker else 16
	picture.texture = sheet
	picture.region_enabled = true
	picture.centered = false
	picture.offset = -FEET
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(picture)
	_show()


func look(at: Vector2) -> void:
	var to := at - position
	if absf(to.x) > absf(to.y) * 0.8:
		view = 2
		side = signf(to.x)
	else:
		view = 0 if to.y >= 0 else 1


func animate(delta: float, moved: Vector2) -> void:
	clock += delta
	said_for = maxf(0, said_for - delta)
	var speed := moved.length() / maxf(delta, 0.0001)
	if speed > 12:
		# Keep the present view on a near-diagonal, so nobody flickers between two.
		var bias := 1.25 if view == 2 else 0.8
		if absf(moved.x) * bias > absf(moved.y):
			view = 2
			side = signf(moved.x)
		else:
			view = 0 if moved.y > 0 else 1
		phase = fposmod(phase + moved.length() / STRIDE * steps, steps)
	else:
		phase = 0.0
	_show(speed > 12)


func _show(walking := false) -> void:
	var column := int(phase)
	var row := view
	if working:
		row = 3
		column = int(clock * 4.0) % 4
	elif not walking:
		column = 6 + int(clock * 1.2) % 2 if worker else 16
	picture.region_rect = Rect2(Vector2(column, row) * CELL, CELL)
	var breath := 1.0 if walking or worker else 1.0 + sin(clock * 2.6) * 0.008
	picture.scale = Vector2((side if row == 2 else 1.0) * SIZE, SIZE * breath)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.34))
	draw_circle(Vector2.ZERO, 17, Color(0.16, 0.05, 0.08, 0.32))
