extends SceneTree
## Development aid: people of the village from all sides, and their portraits.
## godot --path . --script tests/walkers.gd -- out.png random:seed:count|ids

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Fighter.open()
	var who := []
	if a[1].begins_with("random"):
		var dice := RandomNumberGenerator.new()
		dice.seed = int(a[1].split(":")[1])
		for k in int(a[1].split(":")[2]):
			who.append(People.someone(k % 3, People.CLASSES[k % 9], dice.randf, who))
	else:
		who = a[1].split(",")
	var view := SubViewport.new()
	view.size = Vector2i(1900, 260 * ceili(who.size() / 4.0))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var ground := ColorRect.new()
	ground.color = Color("c98a58")
	ground.size = view.size
	view.add_child(ground)
	var began := Time.get_ticks_msec()
	for i in who.size():
		for k in 5:
			var v := Villager.new()
			v.setup(who[i])
			v.view = [0, 1, 2, 2, 0][k]
			v.going = 1.0 if k in [3, 4] else 0.0
			v.phase = 0.1
			v.reach = 0.26
			v.size = 1.7
			v.position = Vector2(40 + i % 4 * 475 + k * 72, 130 + i / 4 * 260)
			view.add_child(v)
		var face := Sprite2D.new()
		face.texture = Wardrobe.bust(People.look(who[i]), People.gear(who[i]))
		face.position = Vector2(60 + i % 4 * 475, 200 + i / 4 * 260)
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		view.add_child(face)
		var said := Label.new()
		said.text = People.of(who[i]).name if People.is_new(who[i]) else who[i]
		said.position = Vector2(120 + i % 4 * 475, 190 + i / 4 * 260)
		view.add_child(said)
	print(who.size(), " drawn in ", Time.get_ticks_msec() - began, " ms")
	for i in 6:
		await process_frame
	view.get_texture().get_image().save_png(a[0])
	quit()
