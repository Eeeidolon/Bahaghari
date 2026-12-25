class_name Shots
extends Node2D
## Arrows and javelins that have left the hand. One of these draws the spent ones
## on the sand behind the fighters, another the ones in the air in front of them.

const FALL := 330.0 ## a caught shot tumbles this long before it settles

var main: Node
var flying := false


func _draw() -> void:
	for s in main.strikes:
		if not s.has("projectile") or main.time < s.cue:
			continue
		var ms: float = main.time - s.t
		if ms < 0:
			if flying:
				var way: Vector2 = s.contact - s.muzzle
				_shot(s, (s.muzzle as Vector2).lerp(s.contact, 1.0 + ms / s.flight), way.angle())
		elif s.effect != "hit":
			var end: Vector2 = s.lie
			var rest: float = s.rest
			if ms < s.settle:
				if flying:
					var x: float = ms / s.settle
					var hop := 60.0 * sin(PI * x) if s.effect == "block" else 0.0
					var start: float = (s.contact - s.muzzle).angle()
					var turn: float = rest + (TAU * s.side if s.effect == "block" else 0.0)
					_shot(s, (s.contact as Vector2).lerp(end, x) - Vector2(0, hop), lerpf(start, start + angle_difference(start, rest) + turn - rest, x))
			elif not flying and main.time < s.get("taken", INF):
				_shot(s, end, rest)


## `point` is where the head of the shot is.
func _shot(s: Dictionary, point: Vector2, angle: float) -> void:
	var f: Fighter = main.fighters[s.actor]
	var part: Dictionary = f.puppet.parts["arrow" if f.type == "archer" else "weapon"]
	var a := Vector2(part.a[0], part.a[1])
	var b := Vector2(part.b[0], part.b[1])
	var size := Vector2(part.size[0], part.size[1])
	var turn := angle - (b - a).angle()
	var small := Vector2.ONE * Fighter.ART / 6.0
	draw_set_transform_matrix(Transform2D(turn, small, 0, point) * Transform2D(0, -b))
	for layer in ["ink", "fill"]:
		draw_texture_rect_region(f.puppet.sheets[layer], Rect2(Vector2.ZERO, size), Rect2(Vector2(part[layer][0], part[layer][1]), size / f.puppet.grain[layer]))
