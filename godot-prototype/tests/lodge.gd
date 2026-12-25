extends SceneTree
## Opens the village hall, presses its real buttons and takes pictures.
## godot --path . --script tests/lodge.gd -- output-folder

var main

func _shot(what: String) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png("%s/lodge_%s.png" % [OS.get_cmdline_user_args()[0], what])

func _press(words: String) -> void:
	for b in main.lodge.find_children("*", "Button", true, false):
		if b.text == words and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit()
			return
	print("FAILED no button ", words)

func _init() -> void:
	Tribe.saving = false
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	Tribe.folk = {}
	main.new_fight(5)
	for i in 200:
		main.step(1.0 / 60)
	await _shot("fight")
	main._open_lodge()
	await _shot("new")
	Tribe.of("rust-sand-brawler-a").level = 6
	main.lodge.open("rust-sand-brawler-a")
	for node in ["1.0.s", "1.0.0.0", "1.0.0.1", "2.0.s", "2.0.0.0", "1.1.s", "1.1.1.0", "1.1.1.1", "2.0.0.1", "2.0.1.0", "2.0.1.1", "1.2.s"]:
		main.lodge.find_child(node.replace(".", "_"), true, false).pressed.emit()
		_press("Learn for 1 point")
		if not Tribe.of("rust-sand-brawler-a").learned.has(node):
			print("FAILED ", node)
	await _shot("tree")
	for node in Tribe.nodes(): # on the plain part of the cloth, and clear of one another
		var one: Button = main.lodge.find_child(node.replace(".", "_"), true, false)
		var cloth: Control = one.get_parent()
		var round_: float = 31.0 if node.ends_with("s") else 19.0
		if not Rect2(28, 28, cloth.size.x - 56, cloth.size.y - 24 - 56).encloses(Rect2(Lodge.spot(node), Vector2.ZERO).grow(round_)):
			print("FAILED off its cloth ", node)
		for other in Tribe.nodes():
			if other != node and other[0] == node[0] and Lodge.spot(node).distance_to(Lodge.spot(other)) < round_ + (31.0 if other.ends_with("s") else 19.0):
				print("FAILED touching ", node, " ", other)
	_press("Fighter")
	await _shot("fighter")
	main.lodge.open("datu-1", "fighter")
	await _shot("datu")
	main.lodge.open("indigo-clay-staff-b")
	_press("Learn for 1 point")
	_press("Take points back")
	_press("Tap again to take back all")
	if Tribe.spent("indigo-clay-staff-b"):
		print("FAILED points not returned")
	main.lodge.open("rust-sand-brawler-a")
	_press("Left side")
	if main.picked[0] != "rust-sand-brawler-a" or main.lodge.visible:
		print("FAILED not sent")
	var steps := 0
	while not main.ended and steps < 9000:
		main.step(1.0 / 60)
		steps += 1
	var xp: int = Tribe.of("rust-sand-brawler-a").xp
	if xp == 0:
		print("FAILED no honor earned")
	var told: String = main.message.text
	main.new_fight(main.seed_value, true)
	while not main.ended and steps < 18000:
		main.step(1.0 / 60)
		steps += 1
	if Tribe.of("rust-sand-brawler-a").xp != xp or not told.begins_with(main.message.text):
		print("FAILED replay differs or pays again")
	# Nothing may run out of its box, for anyone.
	for id in Fighter.data.order:
		for page in ["tree", "fighter"]:
			main.lodge.open(id, page)
			for node in Tribe.nodes() if page == "tree" and (id.ends_with("-a") and id.begins_with("olive") or id == "datu-0") else ["0.0.s"]:
				main.lodge.chosen = node
				main.lodge._draw_page()
				for l in main.lodge.body.find_children("*", "Label", true, false):
					var room: float = 130.0 if l.size.y >= 130 and l.position.y == 312 else l.size.y
					if l.get_line_count() * l.get_line_height() > maxf(room, l.custom_minimum_size.y) + 4 or l.size.y > 131 or l.get_line_count() > 1 and room < 36:
						print("TIGHT ", id, " ", page, " '", l.text, "' ", l.get_line_count(), " lines in ", l.size)
	print("hall checked")
	quit()
