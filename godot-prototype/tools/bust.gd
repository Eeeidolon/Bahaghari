extends SceneTree
## Pictures of every fighter standing unarmed, for tools/make_ui.py.
## godot --path . --script tools/bust.gd -- output-folder

func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/parts.json"))
	var view := SubViewport.new()
	view.size = Vector2i(128, 128)
	view.transparent_bg = true
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	for id in data.order:
		var p := Puppet.new()
		p.body = data.bodies[id].duplicate()
		for point in ["near", "far", "neck"]:
			p.body[point] = Vector2(p.body[point][0], p.body[point][1])
		p.type = "brawler"
		p.held = ""
		p.parts = data.parts[id].duplicate()
		p.atlas = load("res://art/%s_parts.png" % id)
		p.pose = Poses.guard("brawler").duplicate()
		p.pose.merge({"hand": Vector2(5, 30), "off": Vector2(-5, 30), "lean": 0.0, "head": 0.0, "twist": 0.0, "hip": Vector2(0, -41)}, true)
		p.ankles = [Vector2(4, 0), Vector2(-4, 0)]
		p.position = Vector2(64, 104) - p.body.neck - Vector2(0, -13)
		view.add_child(p)
		for i in 3:
			await process_frame
		view.get_texture().get_image().save_png("%s/%s.png" % [out, id])
		p.free()
	quit()
