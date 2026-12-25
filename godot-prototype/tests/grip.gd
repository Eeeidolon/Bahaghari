extends SceneTree
## Measures the rear hand's distance from the shaft in every move of every
## fighter with a long weapon.
## godot --headless --path . --script tests/grip.gd

func _init() -> void:
	Fighter.data = JSON.parse_string(FileAccess.get_file_as_string("res://art/parts.json"))
	Fighter.add_new_people()
	var data := Fighter.data
	var failed := 0
	for id in data.bodies:
		var body: Dictionary = data.bodies[id].duplicate()
		if not body.style in Puppet.SHAFTS + ["javelin"]:
			continue
		for k in ["near", "far", "neck"]:
			body[k] = Vector2(body[k][0], body[k][1])
		var worst := 0.0
		var where := ""
		var moves: Array = Poses.MOVES[body.style].keys() + Poses.DODGES + Poses.HURT
		moves += Poses.MOVES[Poses.LIKE.get(body.style, body.style)].keys() + ["guard", "victory"]
		for move in moves:
			var still: bool = move in ["guard", "victory"]
			var start := 0.0 if still else Poses.start_of(body.style, move)
			var end := 0.0 if still else Poses.end_of(body.style, move)
			for step in int((end - start) / 16) + 1:
				var ms := start + step * 16
				var p: Dictionary = Poses.guard(body.style) if move == "guard" else (Poses.victory(body.style) if move == "victory" else Poses.sample(body.style, move, ms))
				if p.drop > 0 or (body.style == "javelin" and (p.two < 1 or p.over > 0)):
					continue
				var turn := deg_to_rad(p.lean)
				var near := Puppet.near_shoulder(p, body, turn)
				var hand := Puppet.weapon_hand(p, body, turn)
				var spot := Puppet.grasp(p, near, hand, Puppet.arms(body))
				var gap := maxf(0, spot.distance_to(near) - Puppet.arms(body))
				gap = maxf(gap, hand.distance_to(Puppet.far_shoulder(p, body, turn)) - Puppet.arms(body))
				if gap > worst:
					worst = gap
					where = "%s %d" % [move, ms]
		print("%-24s largest gap %.1f px  %s" % [id, worst, where])
		if worst > 1.0:
			failed += 1
	print("fighters whose hand leaves the shaft: ", failed)
	quit(1 if failed else 0)
