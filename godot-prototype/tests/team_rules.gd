extends SceneTree
## Many against many, rules only: fair to both sides and to every class, always ends, and
## everybody takes part. godot --headless --path . --script tests/team_rules.gd -- [battles] [size] [first]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var battles := int(a[0]) if a.size() > 0 else 200
	var only := int(a[1]) if a.size() > 1 else 0
	var first := int(a[2]) if a.size() > 2 else 0
	var kinds: Array = BoutSim.CLASSES.keys()
	var failed := 0
	for size in [only] if only else [2, 3, 5]:
		var won := {}
		var stood := {}
		var hits := {}
		var left := 0
		var longest := 0.0
		var total := 0.0
		var late := 0
		var idle := 0
		var began := Time.get_ticks_msec()
		for n in range(first, first + battles):
			seed(n * 7919 + size)
			var side := []
			var all := []
			for k in size * 2:
				var kind: String = kinds[randi() % kinds.size()]
				all.append({"type": kind, "personality": 1, "stance": "balanced", "skills": [], "name": "%s %d" % [kind, k], "attributes": BoutSim.PROFILES[kind]})
			var sim := TeamSim.new(all, size, n)
			var r := sim.simulate()
			left += int(r.winner == 0)
			longest = maxf(longest, r.duration)
			if r.outcome == "decision":
				print("undecided: seed ", n, " ", sim.standing(0).map(func(i): return [all[i].name, sim.hp[i], sim.places[i], sim.ammo[i], sim.aims[i], sim.errands[i] != null]), sim.standing(1).map(func(i): return [all[i].name, sim.hp[i], sim.places[i], sim.ammo[i], sim.aims[i], sim.errands[i] != null]))
			total += r.duration
			late += int(r.outcome == "decision")
			for k in all.size():
				var kind: String = all[k].type
				won[kind] = won.get(kind, 0) + int(sim.side(k) == r.winner)
				stood[kind] = stood.get(kind, 0) + 1
				var struck: int = r.events.filter(func(e): return e.actor == k and e.effect in ["hit", "block", "dodge"]).size()
				hits[kind] = hits.get(kind, 0) + struck
				idle += int(struck == 0 and not sim.falls.has(k))
			for i in sim.many: # nobody is struck twice at once, nor while striking
				var last := -INF
				for s in sim.strikes:
					if s.target == i and s.actor != i and s.effect != "rally":
						if s.t - last < 200:
							failed += 1
						last = s.t
		var words := ""
		for kind in kinds:
			words += "%s %.0f%% (%.1f), " % [kind, 100.0 * won[kind] / stood[kind], float(hits[kind]) / stood[kind]]
		print("%d against %d: left wins %.0f%%, %.0f s, longest %.0f s, undecided %d, without a blow %d, %.0f ms to work out\n  %s" % [size, size, 100.0 * left / battles, total / battles / 1000, longest / 1000, late, idle, float(Time.get_ticks_msec() - began) / battles, words])
	print("team rules checked, blows too close ", failed)
	quit()
