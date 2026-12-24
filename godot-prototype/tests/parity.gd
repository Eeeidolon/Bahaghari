extends SceneTree
## godot --headless --script tests/parity.gd -- /path/to/reference.json

func _init() -> void:
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var bad := 0
	var count := 0
	for bout in data:
		var r := BoutSim.new(bout.pair, int(bout.seed)).simulate()
		var ok: bool = r.winner == int(bout.winner) and r.outcome == bout.outcome and r.events.size() == bout.events.size()
		for i in mini(r.events.size(), bout.events.size()):
			var e: Dictionary = r.events[i]
			var x: Array = bout.events[i]
			count += 1
			var same: bool = absf(e.at - x[0]) < 0.001 and e.actor == int(x[1]) and e.effect == x[3] \
				and e.hp[0] == int(x[4][0]) and e.hp[1] == int(x[4][1]) and e.get("weapon", "") == x[5] \
				and e.get("skill", "") == x[6] and e.get("step", 1) == int(x[7]) and e.text == x[8]
			if not same:
				ok = false
				if bad < 4:
					print("seed ", bout.seed, " event ", i, "\n  godot ", [e.at, e.actor, e.effect, e.hp, e.get("weapon"), e.text], "\n  js    ", x)
				break
		if not ok:
			bad += 1
	print("%d bouts, %d events compared, %d bouts differ" % [data.size(), count, bad])
	quit(1 if bad else 0)
