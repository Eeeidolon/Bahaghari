extends Node2D
## Development aid: draws key poses of both fighters to one picture.
## xvfb-run godot --path . res://tests/pose_sheet.tscn -- out.png blade|spear

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("c98a58"))
	var view := SubViewport.new()
	view.size = Vector2i(2040, 1900)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var list := {"blade": [], "spear": []}
	for type in list:
		for move in Poses.MOVES[type].keys() + Poses.DODGES + Poses.HURT:
			for k in Poses.keys(type, move).slice(1, 4):
				list[type].append([move, k[0]])
	var only: String = OS.get_cmdline_user_args()[1]
	list = {only: list[only]}
	var row := 0
	for type in list:
		for i in list[type].size():
			var move: Array = list[type][i]
			var f := Fighter.new()
			view.add_child(f)
			f.setup(type, 1.0)
			f.scale = Vector2.ONE * 0.8
			f.face = "calm"
			f.pose = Poses.sample(type, move[0], move[1])
			var tag := Label.new()
			tag.text = "%s %d" % move
			view.add_child(tag)
			tag.position = Vector2(20 + (i % 12) * 168, 168 + (row + i / 12) * 186)
			tag.add_theme_font_size_override("font_size", 13)
			f.position = Vector2(75 + (i % 12) * 168, 155 + (row + i / 12) * 186)
			f.plant()
			f.refresh()
		row += 3
	await get_tree().create_timer(0.3).timeout
	view.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
