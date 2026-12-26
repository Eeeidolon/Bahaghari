extends SceneTree
## Watching a battle: straight to the arena, nothing is kept, and back to the first page.
## godot --path . --script tests/watch.gd -- [folder]

var main
var failed := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAILED ", what)


func _shot(what: String) -> void:
	if not OS.get_cmdline_user_args():
		return
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png("%s/watch_%s.png" % [OS.get_cmdline_user_args()[0], what])


func _press(id: String) -> void:
	(main.matchup.body.get_node(id) as Button).pressed.emit()


func _shown() -> Array:
	return main.buttons.keys().filter(func(id): return id != "close" and not id.begins_with("tab") and main.buttons[id].visible)


func _init() -> void:
	# A saved Quick Fight on this machine, put back as it was at the end.
	var keys := [Tribe.KEY, Care.KEY]
	var were := keys.map(Tribe.take)
	Tribe.put(Tribe.KEY, JSON.stringify({"olive-rattan-blade-a": {"level": 7, "xp": 5, "learned": ["0.0.s"]}}))
	Tribe.put(Care.KEY, JSON.stringify({"day": 9, "gold": 77, "beds": [2, 1, 1], "hurt": {"olive-rattan-spear-a": {"type": "serious", "days": 3, "turn": 0}}, "lead": "olive-rattan-blade-a"}))
	seed(6)
	main = load("res://game.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var kept := keys.map(Tribe.take)
	var b = main.village.season
	_check(b.visible, "the first page")
	await _shot("start")
	(b.body.get_node("watch") as Button).pressed.emit()
	main._process(0.02)
	_check(main.watching and not main.village.visible and main.matchup.visible, "straight to the arena")
	await _shot("pair")
	var levels := {}
	for turn in 6:
		var before: Array = main.picked
		_press("other")
		main._process(0.02)
		levels[Tribe.of(main.picked[0]).level] = true
		_check(main.picked != before and Tribe.of(main.picked[0]).level == Tribe.of(main.picked[1]).level, "another pair, as experienced as each other")
	_check(levels.size() > 2, "beginners and veterans")
	_press("mine")
	_check(main.picker.visible, "someone else")
	main._choose("rust-sand-heavy-a")
	main._process(0.02)
	_check(main.matchup.visible and main.picked[0] == "rust-sand-heavy-a" and Tribe.of("rust-sand-heavy-a").level == Tribe.of(main.picked[1]).level, "chosen, and of the same level")
	for turn in 2:
		_press("begin")
		var gold := Care.gold
		var level: int = Tribe.of(main.picked[0]).level
		_check(_shown() == ["fight", "slow", "village", "sound"], "few buttons during the battle: %s" % [_shown()])
		var n := 0
		while not main.ended and n < 9000:
			main._process(1.0 / 30)
			n += 1
			if n == 150 and turn == 0:
				await _shot("fight")
		_check(main.ended and Care.gold == gold and Care.hurt.keys() == ["olive-rattan-spear-a"] and Tribe.of(main.picked[0]).level == level and Tribe.of(main.picked[0]).xp == 0, "nothing gained and nobody hurt")
		await _shot("end%d" % turn)
		var pair: Array = main.picked.duplicate()
		main.buttons.pair.pressed.emit() # these two again
		_check(main.matchup.visible and main.picked == pair, "the same two, to change or keep")
	_press("begin")
	_check(not main.ended and main.time == 0, "a new fight of the same two")
	_check(keys.map(Tribe.take) == kept, "nothing was written down")
	main.buttons.village.pressed.emit()
	_check(not main.watching and b.visible and main.village.visible and Care.on and not Season.on and Tribe.saving, "the first page again")
	_check(Tribe.of("olive-rattan-blade-a").level == 7 and Tribe.of("olive-rattan-blade-a").xp == 5 and Care.gold == 77 and Care.beds[0] == 2 and Care.unfit("olive-rattan-spear-a"), "Quick Fight as it was left")
	_check(main.buttons.fight.text == "New fight" and main.buttons.village.text == "Village", "Quick Fight has its own words")
	for k in 2:
		if were[k] == null:
			DirAccess.remove_absolute(Tribe.place(keys[k]))
		else:
			Tribe.put(keys[k], were[k])
	print("watching checked, failures ", failed)
	quit()
