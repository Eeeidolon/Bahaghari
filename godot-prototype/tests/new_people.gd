extends SceneTree
## Development aid: pictures of people made by tools/make_layers.py.
## godot --path . --script tests/new_people.gd -- out.png id,id,... [frames folder]

const WIDE := 340
const TALL := 470

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var who := a[1].split(",")
	Fighter.data = JSON.parse_string(FileAccess.get_file_as_string("res://art/parts.json"))
	Fighter.add_new_people()
	var view := SubViewport.new()
	view.size = Vector2i(WIDE * 6, TALL * ceili(who.size() / 6.0))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var ground := ColorRect.new()
	ground.color = Color("c98a58")
	ground.size = view.size
	view.add_child(ground)
	var line: Array[Fighter] = []
	for i in who.size():
		var f := Fighter.new()
		view.add_child(f)
		f.setup(who[i], 1.0)
		f.position = Vector2(WIDE * (i % 6) + 140, TALL * (i / 6) + 420)
		f.scale = Vector2.ONE * 1.5625 # 1.6 * 1.5625 = 2.5 screen pixels to a pixel
		f.plant()
		f.refresh()
		line.append(f)
	if a.size() < 3:
		for i in 8:
			await process_frame
		view.get_texture().get_image().save_png(a[0])
		quit()
		return
	var shot := 0
	var plans := []
	for f in line: # stance, attack, block, attack, dodge, victory
		var moves: Array = Poses.MOVES[f.type].keys().filter(func(m): return not m in ["pickup", "salute", "rally", "block", "lowBlock", "parry", "hold"] and not m.begins_with("side"))
		plans.append([moves[0], "block", moves[2 % moves.size()], "dodge", "stagger"])
	for turn in 6:
		var last := 0.0
		for k in 14:
			for i in line.size():
				var f := line[i]
				if turn == 5:
					f.pose = Poses.victory(f.type) if k > 1 else Poses.guard(f.type)
					f.face = "cheer" if k > 1 else "calm"
				else:
					var move: String = plans[i][turn]
					if not Poses.has(f.type, move):
						move = "slip"
					var from := Poses.start_of(f.type, move)
					f.pose = Poses.sample(f.type, move, lerpf(from, Poses.end_of(f.type, move), k / 13.0))
					f.face = "hurt" if move == "stagger" and k > 1 and k < 9 else "calm"
				f.plant()
				f.refresh()
			for i in 3:
				await process_frame
			view.get_texture().get_image().save_png("%s/%03d.png" % [a[2], shot])
			shot += 1
	quit()
