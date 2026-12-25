extends SceneTree
## Lives in the village with one faction: walks the Datu to every place by its button, talks to people,
## and watches that nobody gets stuck, stands on another or walks through a wall.
## godot --path . --script tests/village.gd -- 0|1|2 [folder for pictures] [another seed]

func _init() -> void:
	Tribe.saving = false
	var a := OS.get_cmdline_user_args()
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.picked[0] = "datu-%s" % a[0]
	main._open_village()
	var v: Village = main.village
	v.set_process(false)
	seed(int(a[2]) if a.size() > 2 else 7)
	var bad := {}
	var shot := func(name_: String) -> void:
		if a.size() > 1 and a[1] != "-":
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/village%s_%s.png" % [a[1], a[0], name_])
	for i in 40:
		v.step(1.0 / 60)
	await shot.call("start")
	var tidy := func() -> void: # nothing on the screen covers anything else
		var parts: Array = v.ui.get_children().filter(func(c): return c.visible)
		for i in parts.size():
			for j in range(i + 1, parts.size()):
				if parts[i].get_global_rect().intersects(parts[j].get_global_rect()):
					bad["on the screen %s overlaps %s" % [parts[i].get_global_rect(), parts[j].get_global_rect()]] = true
	tidy.call()
	for place in Village.ORDER:
		v.go_to(place)
		var t := 0
		while v.datu.path and t < 1800:
			v.step(1.0 / 60)
			t += 1
			if not v.open_at(v.datu.position):
				bad["the Datu is inside something"] = true
		for i in 150:
			v.step(1.0 / 60)
		tidy.call()
		if place in ["healer", "requests"] and v.inside != place:
			bad["the sign of %s did not lead in" % place] = true
		if v.inside == place:
			v._step_out()
			for i in 120:
				v.step(1.0 / 60)
		if v.near_place != place:
			bad["never reached %s, stopped at %s" % [place, v.datu.position]] = true
		print(place, " in ", snappedf(t / 60.0, 0.1), " s")
		await shot.call(place)
	# Straight up to a door on the keys, and in; a tap on the house does the same.
	for way in ["keys", "tap"]:
		for room in ["healer", "requests"]:
			var foot: Vector2 = v.steps(room)[0]
			v.datu.position = Vector2(foot.x + 12, minf(foot.y + 24, 500))
			v.datu.velocity = Vector2.ZERO
			v.step(1.0 / 60)
			var key := InputEventKey.new()
			key.keycode = KEY_UP
			key.pressed = way == "keys"
			Input.parse_input_event(key)
			Input.flush_buffered_events()
			if way == "tap":
				v._tap(v.world.position + v._box(v.layout.house[room]).get_center() * Village.ZOOM, true)
			var t := 0
			while v.inside != room and t < 300:
				v.step(1.0 / 60)
				t += 1
				if way == "keys" and t in [26, 42]:
					await shot.call("%s_steps%d" % [room, t])
			key = InputEventKey.new()
			key.keycode = KEY_UP
			Input.parse_input_event(key)
			Input.flush_buffered_events()
			if v.inside != room:
				bad["%s did not lead into %s" % [way, room]] = true
			v.pass_door("out")
			for i in 160:
				v.step(1.0 / 60)
			if v.inside or v.climb or v.datu.z_index or not v.open_at(v.datu.position):
				bad["did not come down the steps of %s" % room] = true
	# Into both houses by their signs, a word with everyone there, and out by the steps.
	v.guests = {"requests": Fighter.data.order[v.faction * 19 + 15]}
	Care.on = true
	Care.beds[v.faction] = v.faction + 2
	for k in 6: # more hurt than beds
		Care.hurt[Fighter.data.order[v.faction * 19 + k * 3 + 1]] = {"type": "serious" if k % 2 else "minor", "days": 3 if k % 2 else 2, "turn": 0}
	for room in ["healer", "requests"]:
		var people := v.folk.size()
		v.go_to(room)
		var t := 0
		while v.inside != room and t < 1800:
			v.step(1.0 / 60)
			t += 1
		for i in 40:
			v.step(1.0 / 60)
		if v.inside != room:
			bad["could not enter %s" % room] = true
			continue
		tidy.call()
		await shot.call(room + "_room")
		for one in v.folk:
			v._stop_talking()
			v.goal_person = one
			t = 0
			while v.talking != one and t < 900:
				if v.goal_person == null:
					v.goal_person = one
				v.step(1.0 / 60)
				t += 1
				if not v.open_at(v.datu.position):
					bad["the Datu is inside something in %s" % room] = true
			if v.talking != one:
				bad["could not reach %s in %s" % [one.id, room]] = true
			for i in 20:
				v.step(1.0 / 60)
			if v.prompt_words.get_line_count() > 2 or not v.prompt.visible:
				bad["%s says it badly" % one.id] = true
			tidy.call()
		await shot.call(room + "_talk")
		v.go_to("door")
		t = 0
		while v.inside and t < 900:
			v.step(1.0 / 60)
			t += 1
		for i in 120:
			v.step(1.0 / 60)
		if v.inside or v.folk.size() != people or not v.open_at(v.datu.position):
			bad["did not come out of %s well" % room] = true
	# The healer's board: a bed for someone who waits, another bed, and a night.
	v.datu.position = v.steps("healer")[0]
	v.go_in("healer")
	for i in 150:
		v.step(1.0 / 60)
	v.infirmary.open()
	await shot.call("board")
	var last: String = Care.patients(v.faction)[-1]
	Care.give_bed(last)
	v.refresh("x")
	for i in 60:
		v.step(1.0 / 60)
	if not v.infirmary.visible or not v.folk.any(func(one): return one.id == last and one.lying):
		bad["%s did not get the bed" % last] = true
	var had: int = Care.beds[v.faction]
	Care.gold = 500
	Care.add_bed(v.faction)
	v.refresh("The new bed is ready.")
	for i in 60:
		v.step(1.0 / 60)
	if v.folk.filter(func(one): return one.lying).size() != mini(had + 1, 4):
		bad["the new bed is empty"] = true
	for night in 4:
		v.infirmary._rest()
		for i in 60:
			v.step(1.0 / 60)
	if Care.patients(v.faction).size() > 0 or v.folk.any(func(one): return one.lying):
		bad["still hurt after four nights"] = true
	await shot.call("board_well")
	v.infirmary.hide()
	v.pass_door("out")
	for i in 160:
		v.step(1.0 / 60)
	# Everyone has a word to say.
	for one in v.folk:
		v.goal_person = one
		var t := 0
		while v.talking != one and t < 1800:
			if v.goal_person == null:
				v.goal_person = one
			v.step(1.0 / 60)
			t += 1
		if v.talking != one:
			bad["could not reach %s at %s from %s" % [one.id, one.position, v.datu.position]] = true
		elif not v.prompt.visible:
			for i in 30:
				v.step(1.0 / 60)
			if not v.prompt.visible:
				bad["no words from %s" % one.id] = true
		if v.prompt_words.get_line_count() > 2:
			bad["too many words from %s: %s" % [one.id, v.prompt_words.text]] = true
		for i in 3:
			if v.prompt_buttons[i].visible and v.prompt_buttons[i].position.x < v.prompt_words.position.x + v.prompt_words.size.x:
				bad["a button over the words"] = true
		tidy.call()
		if one == v.folk[2]:
			await shot.call("talk")
	v._stop_talking()
	# Four minutes of village life.
	v.datu.position = Vector2(v.layout.spawn[0], v.layout.spawn[1])
	var close := {}
	var still := {}
	var chats := 0
	var walked := {}
	for i in 4 * 60 * 60:
		v.step(1.0 / 60)
		if i % 30 == 0:
			for k in v.folk.size():
				var one: Villager = v.folk[k]
				chats += int(one.state == "chat")
				walked[one.id] = walked.get(one.id, 0) + int(one.velocity.length() > 20)
				if not v.open_at(one.position):
					bad["%s is inside something" % one.id] = true
				if one.state == "walk" and one.velocity.length() < 8:
					still[one.id] = still.get(one.id, 0) + 1
					if still[one.id] > 6:
						bad["%s is stuck at %s" % [one.id, one.position]] = true
				else:
					still[one.id] = 0
				for j in range(k + 1, v.folk.size()):
					var pair := one.id + v.folk[j].id
					close[pair] = close.get(pair, 0) + 1 if one.position.distance_to(v.folk[j].position) < 24 else 0
					if close[pair] > 6:
						bad["%s stands on %s at %s" % [one.id, v.folk[j].id, one.position]] = true
		if i in [3600, 9000]:
			await shot.call("life%d" % i)
	for one in v.folk:
		if walked[one.id] == 0:
			bad["%s never went anywhere" % one.id] = true
	# Round the three factions and back, by the board.
	v._stop_talking()
	var home: int = v.faction
	v.choice.open()
	await shot.call("choice")
	for k in 3:
		var next: int = (home + k + 1) % 3
		v.change_faction(next)
		for i in 60:
			v.step(1.0 / 60)
		tidy.call()
		if v.faction != next or v.choice.visible or v.going or v.veil.color.a > 0 or Lodge.faction_of(v.main.picked[0]) != next or Lodge.faction_of(v.main.picked[1]) == next \
				or v.folk.any(func(one): return not one.worker and Lodge.faction_of(one.id) != next) or not v.open_at(v.datu.position):
			bad["faction %d does not work" % next] = true
	for i in 10: # a random pair keeps your side
		v.main.random_pair()
		if Lodge.faction_of(v.main.picked[0]) != home or Lodge.faction_of(v.main.picked[1]) == home:
			bad["a random pair left the faction"] = true
	# Last, through the gate to the arena on foot.
	v._stop_talking()
	v.datu.position = v._vec(v.layout.places.arena.at) + Vector2(0, 8)
	v.step(1.0 / 60)
	var up := InputEventKey.new()
	up.keycode = KEY_UP
	up.pressed = true
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	for i in 90:
		if v.visible:
			v.step(1.0 / 60)
	if v.visible:
		bad["the gate did not lead to the arena"] = true
	print("village ", a[0], ": people ", v.folk.size() + v.trainees.size() + 1, ", chatting moments ", chats, ", problems ", bad.size(), "\n", "\n".join(bad.keys().slice(0, 14)))
	quit()
