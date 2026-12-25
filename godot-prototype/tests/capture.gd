extends SceneTree
## Renders a fight frame by frame at a fixed rate, for reviewing motion.
## godot --path . --script tests/capture.gd -- outdir seed fps from_ms to_ms [left_id right_id] [old]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	if a.size() > 6:
		main.picked = [a[5], a[6]]
	main.new_fight(int(a[1]))
	if a[-1] == "old":
		main.toggle_art()
	var dt := 1.0 / float(a[2])
	var n := 0
	while main.time < float(a[4]):
		main.step(dt)
		if main.time >= float(a[3]):
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[0], n], 0.9)
			n += 1
	print("frames ", n, " strikes ", main.strikes.map(func(s): return [int(s.t), s.actor, s.effect, s.move]), " end ", main.ending)
	quit()
