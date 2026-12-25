extends SceneTree
## Counts how often each cape or shawl changes its angle while its owner only
## stands and breathes or walks: a crawling edge shows as a change every frame.
## godot --headless --path . --script tests/capes.gd

class Watched extends Puppet:
	var drawn := []
	func _part(part: String, layer: String, a: Vector2, b: Vector2, _tint: Color, _stretch: bool) -> void:
		if part == "mantle" and layer == "fill":
			drawn.append([a, snappedf((b - a).angle(), 0.0001)])
	func _fist(_part_name: String, _elbow: Vector2, _hand: Vector2, _tint: Color) -> void: pass
	func _skirt(_layer: String, _hip: Vector2, _turn: float, _knees: Array, _tint: Color) -> void: pass
	func _ribbon(_part_name: String, _root: Vector2, _turn: float, _amount: float) -> void: pass
	func _bow(_grip: Vector2, _angle: float, _flex: float, _tint: Color) -> void: pass
	func _string(_grip: Vector2, _along: Vector2, _pulled: Vector2, _flex := 0.0) -> void: pass

func _init() -> void:
	Fighter.open()
	var worst := 0
	var ids: Array = Fighter.data.bodies.keys()
	for n in 90:
		ids.append("new-%d-%s-%d" % [n % 3, Poses.GUARD.keys()[n / 3 % 9], n])
	for id in ids:
		var made := Wardrobe.dress(People.look(id), People.gear(id))
		if not made.parts.has("mantle"):
			continue
		var puppet := Watched.new()
		puppet.body = made.body.duplicate()
		for point in ["near", "far", "neck"]:
			puppet.body[point] = Vector2(puppet.body[point][0], puppet.body[point][1])
		puppet.type = puppet.body.style
		puppet.parts = made.parts
		for frame in 240: # four seconds of breathing and a light breeze
			var p := Poses.guard(Poses.way_of(id, puppet.type))
			p.lean += sin(frame / 60.0 * 2.6) * 1.2
			puppet.pose = p
			puppet.cloth = sin(frame / 60.0 * 3.7) * 6
			puppet.ankles = [Vector2(p.feet[0], -8.6), Vector2(p.feet[1], -5.4)]
			puppet._draw()
		var changes := 0
		for i in range(1, puppet.drawn.size()):
			changes += int(puppet.drawn[i] != puppet.drawn[i - 1])
		worst = maxi(worst, changes)
		print("%-26s changes in 240 frames: %d" % [id, changes])
		puppet.free()
	print("most changes: ", worst)
	quit(1 if worst > 40 else 0)
