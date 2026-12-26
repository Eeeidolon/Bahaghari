extends SceneTree
## Plays one fight with its sound written to a file, and lists what the crowd did.
## godot --path . --write-movie out.avi --fixed-fps 30 --script tests/hear.gd -- seed seconds

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.new_fight(int(a[0]))
	main.unseen = false
	for i in int(float(a[1]) * 30):
		await process_frame
	print("crowd ", main.crowd.calls.map(func(c): return "%.1f %s" % c))
	print("strikes ", main.strikes.map(func(s): return "%.1f %s" % [s.t / 1000.0, s.effect]), " end ", main.ending)
	quit()
