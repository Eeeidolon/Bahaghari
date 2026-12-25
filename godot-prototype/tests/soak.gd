extends SceneTree
## Plays many whole fights at 60 fps and checks what the player would see.
## godot --headless --path . --script tests/soak.gd -- first_seed last_seed [same]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	Tribe.saving = false
	await process_frame
	main.set_process(false)
	var bad := 0
	var counted := 0
	var fights := 0
	var learned := 0 ## talents taken into the fights
	var strikes := 0
	var hidden := 0
	var slides := 0
	var jump := 0.0
	var seconds := 0.0
	var seen := {}
	for seed_value in range(int(a[0]), int(a[1]) + 1):
		if a.size() < 3: # every fighter in turn against changing opponents
			var ids: Array = main.NAMES.keys()
			main.picked = [ids[seed_value % 57], ids[(seed_value * 7 + seed_value / 57 + 3) % 57]]
		Tribe.folk = {}
		if seed_value % 3: # two fights in three between trained fighters
			seed(seed_value)
			for id in main.picked:
				Tribe.of(id).level = 3 + seed_value % 8
				var open: Array = Tribe.nodes().filter(func(n): return not Tribe.blocked(id, n))
				while open:
					Tribe.learn(id, open.pick_random())
					open = Tribe.nodes().filter(func(n): return not Tribe.blocked(id, n))
				learned += Tribe.skills(id).size()
		main.new_fight(seed_value)
		var steps := 0
		var next_cue := 0
		var before := [null, null]
		while not main.ended and steps < 12000:
			var from: int = main.next_strike
			main.step(1.0 / 60)
			steps += 1
			for k in range(from, main.next_strike):
				strikes += 1
				var s: Dictionary = main.strikes[k]
				for shown in [s.move, s.reaction]:
					seen[shown] = seen.get(shown, 0) + 1
			while next_cue < main.strikes.size() and main.strikes[next_cue].cue <= main.time:
				var k := next_cue
				next_cue += 1
				var s: Dictionary = main.strikes[k]
				var f: Fighter = main.fighters[s.actor]
				if f.type == "javelin" and not s.has("projectile") and s.effect != "pickup" and f.held != ("sidearm" if s.move.begins_with("side") else "weapon"):
					bad += 1
					print("seed ", seed_value, " ", s.move, " with '", f.held, "' in hand")
				if main.shown_action[s.actor] != "%d%s" % [k, s.move] and not (main.ending and main.time >= main.ending.t):
					hidden += 1
			for i in 2:
				var f: Fighter = main.fighters[i]
				if not f.position.is_finite() or not (f.pose.hip as Vector2).is_finite():
					bad += 1
				if f.type == "javelin":
					var owned: int = BoutSim.RANGED.javelin.ammo # counted here from the throws and pickups so far
					for s in main.strikes:
						if s.actor == i and s.has("projectile") and main.time >= s.cue:
							owned -= 1
						elif s.actor == i and s.effect == "pickup" and main.time >= s.t:
							owned += 1
					var visible: int = f.puppet.carried + int(f.puppet.held == "weapon") + int(f.puppet.lifting)
					counted += 1
					if visible != owned or main.ammo[i] != owned or f.puppet.carried > 4:
						bad += 1
						print("seed ", seed_value, " fighter ", i, " shows ", visible, " javelins, has ", owned, " at ", int(main.time))
				if before[i]:
					var moved: float = f.position.distance_to(before[i][0])
					if moved > 13:
						bad += 1
						print("seed ", seed_value, " ", main.picked, " fighter ", i, " jumps ", int(moved), " px at ", int(main.time))
					jump = maxf(jump, moved)
					for k in 2:
						if f.swing[k] == null and before[i][2][k] and f.feet[k].distance_to(before[i][1][k]) > 0.01:
							slides += 1
				before[i] = [f.position, f.feet.duplicate(), [f.swing[0] == null, f.swing[1] == null]]
		seconds += main.time / 1000
		fights += 1
		if not main.ended or (main.ending.loser >= 0) != (minf(main.hp[0], main.hp[1]) <= 0):
			bad += 1
			print("seed ", seed_value, " did not finish cleanly")
	print("fights %d, strikes %d, mean length %.0fs, problems %d, attacks not shown %d, planted-foot slides %d, largest body move per frame %.1f px" % [fights, strikes, seconds / fights, bad, hidden, slides, jump])
	print("talents in use ", learned)
	print("javelin counts checked ", counted)
	print("moves shown ", seen)
	quit(1 if bad else 0)
