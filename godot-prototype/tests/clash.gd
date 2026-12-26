extends SceneTree
## Many against many as it is shown: nobody jumps, every blow is seen, it ends, and the
## labels stay in their places. godot --headless --path . --script tests/clash.gd -- first last [folder]


func _init() -> void:
	Tribe.saving = false
	var a := OS.get_cmdline_user_args()
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.watching = true
	Care.on = false
	var bad := {}
	var far := 0.0
	var secs := []
	for n in range(int(a[0]), int(a[1]) + 1):
		seed(n)
		main.quick.many = 2 + n % 4
		main.quick.level = 1 + n % 12
		main.quick.mix()
		main.quick_start()
		if main.fighters.size() != main.quick.many * 2:
			bad["%d fighters" % main.fighters.size()] = true
		var steps := 0
		var was: Array = main.fighters.map(func(f): return f.position)
		while not main.ended and steps < 12000:
			var before: float = main.time
			main.step(1.0 / 60)
			steps += 1
			for i in main.fighters.size():
				var f: Fighter = main.fighters[i]
				var moved: float = f.position.distance_to(was[i])
				far = maxf(far, moved)
				if moved > 30:
					bad["battle %d: %s jumps %d px at %d" % [n, f.id, moved, main.time]] = true
				if not Rect2(150, 480, 1236, 340).has_point(f.position):
					bad["battle %d: %s off the sand at %s" % [n, f.id, f.position]] = true
				was[i] = f.position
			for s in main.strikes:
				if s.effect == "hit" and not s.has("projectile") and s.t > before and s.t <= main.time:
					var gap: float = absf(main.fighters[s.actor].position.x - main.fighters[s.target].position.x)
					if gap - s.gap > 26 or gap - s.gap < -45: # a long weapon may meet someone a little too near
						bad["battle %d: %s misses by %d px with %s at %d" % [n, main.fighters[s.actor].id, gap - s.gap, s.move, s.t]] = true
					if absf(main.fighters[s.actor].position.y - main.fighters[s.target].position.y) > 62:
						bad["battle %d: %s strikes %d px too high or low at %d" % [n, main.fighters[s.actor].id, main.fighters[s.actor].position.y - main.fighters[s.target].position.y, s.t]] = true
			if a.size() > 2 and steps % 240 == 0 and steps < 2000:
				for k in 3:
					await process_frame
				root.get_texture().get_image().save_png("%s/clash_%d_%d.png" % [a[2], n, steps / 240])
		if not main.ended:
			bad["battle %d never ends" % n] = true
		if a.size() > 2:
			for i in 100:
				main.step(1.0 / 60)
			for k in 3:
				await process_frame
			root.get_texture().get_image().save_png("%s/clash_%d_end.png" % [a[2], n])
		secs.append(int(main.time / 1000))
		var log_: Array = main.strikes.map(func(s): return [s.t, s.actor, s.move])
		main.buttons.replay.pressed.emit()
		if main.strikes.map(func(s): return [s.t, s.actor, s.move]) != log_:
			bad["battle %d: the replay is another battle" % n] = true
	print("clashes checked, seconds ", secs, ", fastest ", int(far), " px a frame, problems ", bad.size(), "\n", "\n".join(bad.keys().slice(0, 14)))
	quit()
