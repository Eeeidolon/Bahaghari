class_name VillageBoard
extends Control
## A wooden board over the darkened village; whatever is on it goes into `body`.

var village: Village
var body := Control.new()


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var shade := ColorRect.new()
	shade.color = Color(0.09, 0.05, 0.03, 0.62)
	shade.size = size
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)
	body.mouse_filter = MOUSE_FILTER_IGNORE
	body.size = size
	add_child(body)
	hide()


func wipe() -> void:
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
