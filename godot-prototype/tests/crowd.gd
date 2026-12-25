extends SceneTree
## Pictures of the crowd at rest, clapping, cheering and calm again.
## godot --path . --script tests/crowd.gd -- outdir

func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var arena := Arena.new()
	root.add_child(arena)
	await process_frame
	for shot in [["rest", 0.0], ["clap", 0.34], ["cheer", 1.0], ["after", 0.0]]:
		if shot[1] > 0:
			arena.cheer(Vector2(768, 560), shot[1], 1.5)
		for i in 75 if shot[0] != "after" else 260:
			arena.advance(1.0 / 60, 768)
		arena._wait = 0
		arena.advance(0.0, 768)
		await process_frame
		await RenderingServer.frame_post_draw
		arena._view.get_texture().get_image().save_png("%s/crowd_%s.png" % [out, shot[0]])
	quit()
