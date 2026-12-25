extends SceneTree
## How much weapons and armor count: a full Heirloom set against a Plain one, everything else even.
## godot --headless --path . --script tests/arms.gd -- [bouts for each class]

func _init() -> void:
	var many := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 400
	var all := [0, 0]
	for type in BoutSim.CLASSES:
		var words := []
		for arms in [[3, 3], [3, 0], [0, 3], [1, 1]]:
			var won := 0
			for n in many:
				var mine := {"name": "a", "type": type, "personality": 1, "stance": "balanced", "attributes": BoutSim.PROFILES[type].duplicate(), "arms": arms}
				var theirs := mine.merged({"name": "b", "arms": [0, 0]}, true)
				var r := BoutSim.new([mine, theirs] if n % 2 else [theirs, mine], n * 7 + 1).simulate()
				won += int(r.winner == (0 if n % 2 else 1))
			words.append("%d%%" % (100 * won / many))
			if arms == [3, 3]:
				all[0] += won
				all[1] += many
		print("%-11s all %s  weapon %s  guard %s  Fine %s" % ([type] + words))
	print("together ", 100.0 * all[0] / all[1])
	quit()
