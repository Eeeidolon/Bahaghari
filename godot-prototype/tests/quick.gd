extends SceneTree
## Quick battles: from the main menu to the board, one against one and many against many,
## nothing is kept, and back to the menu. godot --path . --script tests/quick.gd -- [folder]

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
	root.get_texture().get_image().save_png("%s/quick_%s.png" % [OS.get_cmdline_user_args()[0], what])


func _tap(id: String) -> void:
	(main.quick.body.get_node(id) as Button).pressed.emit()


## Everything on the board inside it, and no two buttons on each other.
func _tidy(what: String) -> void:
	var press: Array = main.quick.body.get_children().filter(func(c): return c is Button)
	for c in main.quick.body.get_children():
		_check(Rect2(20, 16, 1240, 688).encloses(c.get_global_rect()), "%s: %s on the board" % [what, c])
		if c is Label:
			_check(c.get_line_count() == 1, "%s: one line, %s" % [what, c.text])
	for i in press.size():
		for j in i:
			_check(not press[i].get_global_rect().intersects(press[j].get_global_rect()), "%s: %s on %s" % [what, press[i].name, press[j].name])


func _press(id: String) -> void:
	(main.matchup.body.get_node(id) as Button).pressed.emit()


func _shown() -> Array:
	return main.buttons.keys().filter(func(id): return id != "close" and not id.begins_with("tab") and main.buttons[id].visible)


func _init() -> void:
	# A saved free village on this machine, put back as it was at the end.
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
	(b.body.get_node("quick") as Button).pressed.emit()
	main._process(0.02)
	var q = main.quick
	_check(main.watching and not main.village.visible and q.visible and not main.matchup.visible, "the board")
	for n in range(1, 6):
		_tap("size%d" % n)
		var all: Array = q.sides[0] + q.sides[1]
		_check(q.sides[0].size() == n and q.sides[1].size() == n and all.all(func(id): return all.count(id) == 1), "%d on each side, nobody twice" % n)
		await process_frame
		_tidy("%d vs %d" % [n, n])
		await _shot("board%d" % n)
	_tap("more")
	_check(q.level == 6 and (q.sides[0] + q.sides[1]).all(func(id): return Tribe.of(id).level == 6), "everyone at one level")
	var was: Array = q.camps.duplicate()
	_tap("other0")
	_check(q.camps[0] != was[0] and q.camps[0] != q.camps[1] and Lodge.faction_of(q.sides[0][1]) == q.camps[0], "the other village")
	for turn in 8:
		_tap("mix")
		_check(q.camps[0] != q.camps[1] and q.sides.all(func(side): return side.size() == 5), "shuffled")
	_tap("one12")
	_check(main.picker.visible and main.cells[q.sides[0][0]][0].disabled, "someone else, but nobody who already fights")
	await _shot("picker")
	var new_: String = Fighter.data.order.filter(func(id): return not q.taken(id))[0]
	main._choose(new_)
	_check(q.visible and not main.picker.visible and q.sides[1][2] == new_ and Tribe.of(new_).level == 6, "chosen, as experienced as the others")
	for size in [3, 1]:
		_tap("size%d" % size)
		_tap("go")
		main._process(0.02)
		if size == 1:
			_check(main.matchup.visible and main.teams.is_empty() and main.fighters.size() == 2, "a duel is shown face to face")
			await _shot("pair")
			_press("back")
			_check(q.visible and not main.matchup.visible, "back to the board")
			_tap("go")
			main._process(0.02)
			_press("begin")
		_check(not main.matchup.visible and main.fighters.size() == size * 2 and main.duel.visible == (size == 1), "%d in the arena" % (size * 2))
		_check(_shown() == ["slow", "village", "sound"], "few buttons during the battle: %s" % [_shown()])
		var n := 0
		while not main.ended and n < 9000:
			main._process(1.0 / 30)
			n += 1
		_check(main.ended and Care.gold == 77 and Care.hurt.keys() == ["olive-rattan-spear-a"] and main.fighters.all(func(f): return Tribe.of(f.id).level == 6 and Tribe.of(f.id).xp == 0), "nothing gained and nobody hurt")
		_check(main.buttons.fight.visible and main.buttons.pair.visible and main.buttons.replay.visible, "again, or others")
		main.buttons.fight.pressed.emit()
		main._process(0.02)
		_check(not main.ended and not main.matchup.visible and main.time > 0, "the same ones once more, at once")
		main.buttons.pair.pressed.emit()
		_check(q.visible, "and the board again")
	_check(keys.map(Tribe.take) == kept, "nothing was written down")
	_tap("menu")
	_check(main.teams.is_empty() and not q.visible, "nothing left of it")
	_check(not main.watching and b.visible and main.village.visible and Care.on and not Season.on and Tribe.saving, "the first page again")
	_check(Tribe.of("olive-rattan-blade-a").level == 7 and Tribe.of("olive-rattan-blade-a").xp == 5 and Care.gold == 77 and Care.beds[0] == 2 and Care.unfit("olive-rattan-spear-a"), "The free village as it was left")
	_check(main.buttons.fight.text == "New fight" and main.buttons.village.text == "Village", "The free village has its own words")
	for k in 2:
		if were[k] == null:
			DirAccess.remove_absolute(Tribe.place(keys[k]))
		else:
			Tribe.put(keys[k], were[k])
	print("quick battles checked, failures ", failed)
	quit()
