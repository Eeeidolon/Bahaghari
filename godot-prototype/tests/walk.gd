extends SceneTree
## Pictures of everyone's walk, for looking over by eye, and a check that planted feet
## stay put. Needs a display: godot --path . -s tests/walk.gd -- <folder> [ids]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = Array(args.slice(1))
	if ids.is_empty():
		ids = JSON.parse_string(FileAccess.get_file_as_string("res://art/village/figures.json")).keys()
	var page := 0
	while page * 8 < ids.size():
		var view := SubViewport.new()
		view.size = Vector2i(1920, 1160)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var back := ColorRect.new()
		back.color = Color("be7846")
		back.size = view.size
		view.add_child(back)
		for r in 8:
			if page * 8 + r >= ids.size():
				break
			for c in 16:
				var v := Villager.new()
				v.setup(ids[page * 8 + r])
				view.add_child(v)
				v.position = Vector2(62 + c * 119, 138 + r * 144)
				v.size = 1.75
				v.clock = 0
				v.view = 2 if c < 10 else (0 if c < 13 else 1)
				v.side = 1
				v.going = 0.0 if c in [0, 10, 13] else 1.0
				v.reach = 0.23
				v.phase = (c - 1) / 8.0 if c < 9 else ([0.25, 0.0, 0.25, 0.75, 0.0, 0.25, 0.75][c - 9] as float)
				if c == 9:
					v.going = 0
					v.busy = 1
				v.queue_redraw()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/walk%d.png" % [args[0], page])
		view.free()
		page += 1
	# Planted feet: from one moment to the next a foot on the ground moves back exactly as
	# far as the body goes forward.
	var worst := 0.0
	var v := Villager.new()
	v.setup(ids[0])
	for speed in [40.0, 70.0, 158.0]:
		v.view = 2
		for k in 40:
			v.animate(1.0 / 60, Vector2(speed / 60, 0))
		for k in 300:
			var a := v.phase
			v.animate(1.0 / 60, Vector2(speed / 60, 0))
			if a < v.phase and v.phase < Villager.STANCE:
				worst = maxf(worst, absf(2 * v.reach / Villager.STANCE * (v.phase - a) * Villager.TALL - speed / 60))
	v.free()
	print("walks drawn: %d, most a planted foot slides in a frame: %.4f" % [ids.size(), worst])
	quit()
