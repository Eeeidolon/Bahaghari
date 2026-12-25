extends SceneTree
## Heavy Fighters stand well above everyone and nobody else is a giant or a dwarf, measured as
## they stand in the arena, from the ground to the top of the head without knots and hats.
## godot --headless --path . --script tests/heights.gd

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Fighter.open()
	var who: Array = Fighter.data.order.duplicate()
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	for k in 540:
		who.append(People.someone(k % 3, People.CLASSES[k / 3 % 9], dice.randf))
	var all := {true: [], false: []}
	for id in who:
		var f := Fighter.new()
		root.add_child(f)
		f.setup(id, 1.0)
		var p := Poses.guard(f.way)
		var turn := deg_to_rad(p.lean)
		var look := Vector2.UP.rotated(turn * 0.45 + deg_to_rad(p.head))
		var head: String = People.look(id).head if People.is_new(id) else id
		var grow: float = People.look(id).grow if People.is_new(id) else 1.0
		var top: float = -(p.hip + (f.body.neck as Vector2).rotated(turn) + look * Wardrobe.CROWN[head] * grow).y * f.tall
		all[f.type == "heavy"].append([snappedf(top, 0.1), id])
		f.free()
	for k in all:
		all[k].sort()
	var others: Array = all[false]
	var middle: float = others[others.size() / 2][0]
	print("others %s to %s, middle %s; heavies %s to %s" % [others[0], others[-1], middle, all[true][0], all[true][-1]])
	var good: bool = others[0][0] > middle * 0.92 and others[-1][0] < middle * 1.08 and all[true][0][0] > others[-1][0] * 1.05
	print("heights checked, failures ", 0 if good else 1)
	quit()
