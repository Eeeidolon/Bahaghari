extends SceneTree
## Plays fights with every fighter and checks that nothing on the fight screen
## overlaps or runs out of its place, and that each face is inside its frame.
## godot --headless --path . --script tests/hud.gd -- first last [folder for pictures]

func _init() -> void:
	Tribe.saving = false
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var a := OS.get_cmdline_user_args()
	var ids: Array = main.NAMES.keys()
	var bad := {}
	var seen := 0
	for k in range(int(a[0]), int(a[1]) + 1):
		main.picked = [ids[k % 57], ids[k % 57] if k % 2 else ids[(k * 7 + 3) % 57]] # half against a namesake, for the longest names
		for id in main.picked:
			Tribe.of(id).level = 4
			Tribe.of(id).xp = 64 # so that both reach a new level at the end
		Care.on = true
		Care.hurt = {} # and in half of the fights both come in lightly hurt
		for id in main.picked:
			if k % 4 > 1 and not id.begins_with("datu"):
				Care.hurt[id] = {"type": "minor", "days": 2, "turn": 0}
		main.new_fight(k)
		var steps := 0
		while not main.ended and steps < 12000:
			main.step(1.0 / 60)
			steps += 1
			if steps % 60 == 0 or main.ended:
				await process_frame
				var parts: Array = [main.message, main.plaque, main.banner] + main.titles + main.trades + main.crafts + main.quivers + main.faces.map(func(f): return f.get_parent()) \
					+ main.bars.map(func(b): return b[0].get_parent()) + main.buttons.values().filter(func(b): return b.is_visible_in_tree() and not main.lodge.is_ancestor_of(b))
				for i in parts.size():
					if not parts[i].is_visible_in_tree():
						continue
					var one: Rect2 = parts[i].get_global_rect()
					if not Rect2(0, 0, 1280, 720).encloses(one) or parts[i] is Label and parts[i].get_minimum_size().x > one.size.x + 0.5:
						bad["out of place: %s" % (parts[i].text if parts[i] is Label else str(one))] = true
					for j in range(i + 1, parts.size()):
						if parts[j].is_visible_in_tree() and not parts[i].is_ancestor_of(parts[j]) and one.grow(-1).intersects(parts[j].get_global_rect()):
							bad["overlap: %s and %s" % [one, parts[j].get_global_rect()]] = true
				for i in 2:
					var wood: Rect2 = main.faces[i].get_parent().get_global_rect().grow(-15)
					if not wood.encloses(main.faces[i].get_global_rect()):
						bad["face over its frame"] = true
				seen += 1
		if a.size() > 2:
			for i in 90:
				main.step(1.0 / 60)
			await process_frame
			await process_frame
			root.get_texture().get_image().save_png("%s/hud_%d.png" % [a[2], k])
	print("moments checked ", seen, ", problems ", bad.size(), "\n", "\n".join(bad.keys().slice(0, 12)))
	quit()
