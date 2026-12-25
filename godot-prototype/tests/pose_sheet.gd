extends Node2D
## Development aid: draws poses of any fighters to one picture.
## xvfb-run godot --path . res://tests/pose_sheet.tscn -- out.png id,id [guard,move,move:ms] [scale]
## WAY=river or hawk shows that way of moving instead of the fighter's own.

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("ff00ff") if OS.has_environment("MAGENTA") else Color("c98a58"))
	var view := SubViewport.new()
	view.size = Vector2i(2040, 1900)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var a := OS.get_cmdline_user_args()
	var who := a[1].split(",")
	Fighter.data = JSON.parse_string(FileAccess.get_file_as_string("res://art/parts.json"))
	Fighter.open()
	var shots := []
	var big := float(a[3]) if a.size() > 3 else 1.0
	var across := int(12 / big)
	for id in who:
		var style: String = Fighter.data.bodies[id].style
		var wanted: Array = Array(a[2].split(",")) if a.size() > 2 else Poses.MOVES[style].keys() + Poses.DODGES + Poses.HURT
		for move in wanted:
			if move == "guard":
				shots.append([id, "guard", 0.0])
			elif move.contains(":"):
				shots.append([id, move.get_slice(":", 0), float(move.get_slice(":", 1))])
			else:
				for k in Poses.keys(_way(id, style), move).slice(1, 4):
					shots.append([id, move, k[0]])
	for i in shots.size():
		var shot: Array = shots[i]
		var f := Fighter.new()
		view.add_child(f)
		f.setup(shot[0], 1.0)
		f.way = _way(shot[0], f.type)
		f.pose = Poses.guard(f.way)
		f.face = "calm"
		var at := Vector2(75 + (i % across) * 168, 155 + (i / across) * 186) * big
		f.position = at
		f.scale = Vector2.ONE * 0.8 * big
		if shot[1] == "victory":
			f.pose = Poses.victory(f.way)
		elif shot[1] != "guard":
			f.pose = Poses.sample(f.way, shot[1], shot[2])
		if f.type == "javelin":
			if shot[1].begins_with("side"):
				f.held = "sidearm"
				f.carried = 0
			elif OS.get_environment("SPARES"):
				f.carried = int(OS.get_environment("SPARES"))
			elif shot[1] in ["cast", "hopCast", "skill"] and shot[2] > 0 and shot[2] < 400:
				f.held = ""
		f.plant()
		f.refresh()
		var tag := Label.new()
		tag.text = "%s %d" % [shot[1], shot[2]] if who.size() < 3 else shot[0]
		view.add_child(tag)
		tag.position = at + Vector2(-60, 12)
		tag.add_theme_font_size_override("font_size", 12)
	await get_tree().create_timer(0.3).timeout
	view.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()


func _way(id: String, style: String) -> String:
	var asked := OS.get_environment("WAY")
	return Poses.way_of(id, style) if not asked else (style if asked == "mountain" else style + "." + asked)
