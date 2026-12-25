extends SceneTree
## Development aid: people in the new pieces, standing or in a move.
## godot --path . --script tests/new_people.gd -- out.png ids|known:0|random:seed:count [tier] [move] [ms] [across]

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Fighter.open()
	var who := []
	if a[1].begins_with("known"):
		who = Fighter.data.order.slice(int(a[1].split(":")[1]) * 19, int(a[1].split(":")[1]) * 19 + 19)
	elif a[1].begins_with("random"):
		var dice := RandomNumberGenerator.new()
		dice.seed = int(a[1].split(":")[1])
		for k in int(a[1].split(":")[2]):
			who.append(People.someone(k % 3, People.CLASSES[k / 3 % 9], dice.randf, who))
	else:
		who = a[1].split(",")
	var across := int(a[5]) if a.size() > 5 else 9
	const WIDE := 210
	const HIGH := 280
	var view := SubViewport.new()
	view.size = Vector2i(WIDE * across + 40, HIGH * ceili(who.size() / float(across)))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var ground := ColorRect.new()
	ground.color = Color("c98a58")
	ground.size = view.size
	view.add_child(ground)
	var began := Time.get_ticks_msec()
	for i in who.size():
		var f := Fighter.new()
		view.add_child(f)
		var tier := int(a[2]) if a.size() > 2 else -1
		f.setup(who[i], 1.0, {} if tier < 0 else {"weapon": tier % 4, "shield": tier % 4, "armor": tier % 4} if tier < 4 else {"weapon": i % 4, "shield": i % 4, "armor": i % 4})
		f.position = Vector2(WIDE * (i % across) + 82, HIGH * (i / across) + 250)
		if a.size() > 3 and a[3] != "-":
			f.pose = Poses.sample(f.way, a[3], float(a[4]))
		f.plant()
		f.refresh()
	print(who.size(), " dressed in ", Time.get_ticks_msec() - began, " ms")
	for i in 8:
		await process_frame
	view.get_texture().get_image().save_png(a[0])
	quit()
