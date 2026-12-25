extends SceneTree
## Measures how far the hands are from the shaft or the grip in every move, in all
## three ways of moving, for a small and a big fighter of each class.
## godot --headless --path . --script tests/grip.gd [-- way]

func _init() -> void:
	Fighter.open()
	var only: String = "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	var failed := 0
	for style in Poses.GUARD:
		var people := []
		for n in 40:
			people.append("new-0-%s-%d" % [style, n])
		var bodies := people.map(func(id): return Wardrobe.dress(People.look(id), People.gear(id)).body)
		bodies.sort_custom(func(a, b): return a.upper + a.fore < b.upper + b.fore)
		for end in Poses.WAYS:
			var way: String = style + end
			if only and not way.contains(only):
				continue
			var moves := {"guard": 1, "victory": 1}
			for list in [Poses.MOVES[style], Poses.MOVES[Poses.LIKE.get(style, style)], Poses.REACTIONS]:
				moves.merge(list)
			for which in [0, -1]:
				var body: Dictionary = bodies[which].duplicate()
				for k in ["near", "far", "neck"]:
					if not body[k] is Vector2:
						body[k] = Vector2(body[k][0], body[k][1])
				var reach := Puppet.arms(body)
				var bad := []
				for move in moves:
					var worst := 0.0
					var at := 0.0
					var still: bool = move in ["guard", "victory"]
					var ms := 0.0 if still else Poses.start_of(way, move)
					var end_ms := 0.0 if still else Poses.end_of(way, move)
					while ms <= end_ms:
						var p: Dictionary = Poses.guard(way) if move == "guard" else (Poses.victory(way) if move == "victory" else Poses.sample(way, move, ms))
						var gap := _gap(p, body, style, reach)
						if gap > worst:
							worst = gap
							at = ms
						ms += 16
					if worst > 1.0:
						bad.append("%s %d: %.1f" % [move, at, worst])
				failed += bad.size()
				print("%-18s %s  %s" % [way, "small" if which == 0 else "big  ", ", ".join(bad) if bad else "ok"])
	print("moves whose hand leaves the weapon: ", failed)
	quit(1 if failed else 0)


func _gap(p: Dictionary, body: Dictionary, style: String, reach: float) -> float:
	var turn := deg_to_rad(p.lean)
	var hand := Puppet.weapon_hand(p, body, turn)
	if p.drop > 0:
		return 0.0
	if style in Puppet.SHAFTS or (style == "javelin" and p.two >= 1 and p.over <= 0):
		var near := Puppet.near_shoulder(p, body, turn)
		var spot := Puppet.grasp(p, near, hand, reach)
		return maxf(spot.distance_to(near) - reach, hand.distance_to(Puppet.far_shoulder(p, body, turn)) - reach)
	return 0.0
