extends SceneTree
## Both fighters side by side: the numbers shown are those of the fight, looking at a rival
## changes nothing, and the fight waits until it is told to begin.
## godot --path . --script tests/matchup.gd -- [folder]

var failed := 0
var main


func _check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAILED ", what)


func _shot(what: String) -> void:
	if not OS.get_cmdline_user_args():
		return
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png("%s/match_%s.png" % [OS.get_cmdline_user_args()[0], what])


func _init() -> void:
	Tribe.saving = false
	seed(4)
	main = load("res://game.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.village.hide()
	main.show()
	main.hud.show()
	# Quick Fight: every pair is shown first, also after changing somebody.
	for id in ["olive-rattan-heavy-a", "olive-rattan-archer-a", "olive-rattan-skirmisher-a", "datu-0"]:
		main.choosing = 0
		main._choose(id)
		main._process(0.02)
		_check(main.matchup.visible and main.time == 0, "shown before the fight")
		main._process(0.02)
		_check(main.time == 0, "the fight waits")
		await _shot("quick_" + id)
		(main.matchup.body.get_node("begin") as Button).pressed.emit()
		main._process(0.02)
		_check(not main.matchup.visible and main.time > 0, "and begins")
	main.new_fight(main.seed_value, true)
	main._process(0.02)
	_check(not main.matchup.visible, "a replay needs no introduction")
	main._face_off()
	(main.matchup.body.get_node("theirs") as Button).pressed.emit()
	_check(main.picker.visible, "someone else for them")
	main.buttons.close.pressed.emit()
	main._process(0.02)
	_check(main.matchup.visible, "back without a change")
	# A campaign: a rival as they will really stand there.
	Season.names = main.NAMES
	Season.factions = main.FACTIONS
	Season.play(true)
	Season.begin(0, ["olive-rattan-shield-a", "olive-rattan-archer-a", "olive-rattan-blade-a"])
	for id in ["indigo-clay-spear-a", "rust-sand-shield-b", "indigo-clay-javelin-a"]:
		for grade in 3:
			var o := {"from": 1, "foe": id, "grade": grade}
			var was := JSON.stringify(Tribe.of(id))
			var seen := Matchup.rival(id, o)
			_check(JSON.stringify(Tribe.of(id)) == was, "looking changes nothing")
			Season.ready_foe(id, Season.level_for(o))
			_check(JSON.stringify(Matchup.sheet(id, 1, o)) == JSON.stringify(seen.sheet), "what was shown is what fights")
	main.matchup.open(["olive-rattan-shield-a", "rust-sand-shield-b"], {"from": 2, "foe": "rust-sand-shield-b", "grade": 2}, "Face to face", [["Even fight", Color.WHITE]], [["a", "Choose someone else", func(): pass, "button"], ["b", "Send Bantay", func(): pass, "button_on"]])
	await _shot("campaign")
	# The damage shown against what lands in fights.
	for type in BoutSim.CLASSES:
		var f := {"name": "A", "type": type, "personality": 1, "stance": "balanced", "attributes": BoutSim.PROFILES[type], "skills": []}
		var g: Dictionary = f.merged({"name": "B"}, true)
		var all := [0.0, 0]
		for n in 150:
			for e in BoutSim.new([f, g], n * 977 + 3).simulate().events:
				if e.effect == "hit" and e.get("step", 1) == 1 and not e.get("skill") and not e.has("shove") and (not BoutSim.RANGED.has(type) or e.has("projectile")):
					all = [all[0] + e.damage, all[1] + 1]
		var said: float = Matchup.hits(f, BoutSim.stats(f))[0]
		_check(absf(all[0] / all[1] / said - 1) < 0.35, "%s: %.1f shown, %.1f lands" % [type, said, all[0] / all[1]])
		# How often they attack and how often it lands, against a plain Blade Fighter.
		var foe := {"name": "B", "type": "blade", "personality": 1, "stance": "balanced", "attributes": BoutSim.PROFILES.blade, "skills": []}
		var shown := Matchup.facts([f, foe])
		var tries := 0
		var hit := 0
		var waits := [0.0, 0]
		for n in 150:
			var last := -1.0
			for e in BoutSim.new([f, foe], n * 977 + 3).simulate().events:
				if e.actor == 0 and e.effect in ["hit", "block", "dodge"] and not e.has("shove"):
					if not e.get("skill"):
						tries += 1
						hit += int(e.effect == "hit")
					if last >= 0:
						waits = [waits[0] + e.at - last, waits[1] + 1]
					last = e.at
		_check(absf(100.0 * hit / tries - shown[3][2][0]) < 6 and absf(waits[0] / waits[1] / 100 / shown[2][2][0] - 1) < 0.2, type + ": what is shown is what happens")
		print("%-11s lands %d%% shown %d%%, every %.1f s shown %.1f s" % [type, 100 * hit / tries, shown[3][2][0], waits[0] / waits[1] / 1000, shown[2][2][0] / 10.0])
	print("matchup checked, failures ", failed)
	quit()
