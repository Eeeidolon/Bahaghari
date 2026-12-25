extends SceneTree
## Quick Fight's chooser: the known mandirigmas, or with "random" a random one and keeping it.
## godot --path . --script tests/picker.gd -- folder [random]

var main
var failed := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAILED ", what)


func _shot(what: String) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png("%s/pick_%s.png" % [OS.get_cmdline_user_args()[0], what])


func _init() -> void:
	Tribe.saving = false
	seed(4)
	People.random = "random" in OS.get_cmdline_user_args()
	main = load("res://game.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.village.hide()
	main.show()
	main.hud.show()
	main._open_picker(0)
	await _shot("new")
	if not People.random:
		_check(not main.buttons.has("stranger") and main.pages.size() == 3, "only the known ones")
		main._show_page(2)
		await _shot("rust")
		main._choose("rust-sand-heavy-a")
		_check(main.fighters[0].id == "rust-sand-heavy-a" and main.fighters[0].tall == 1.0, "as they were")
		main.lodge.open("rust-sand-heavy-a", "fighter")
		await _shot("page")
		print("picker checked, failures ", failed)
		quit()
		return
	main.buttons.stranger.pressed.emit()
	var who: String = main.picked[0]
	_check(People.is_new(who) and Lodge.faction_of(who) == 0 and main.fighters[0].id == who and not main.picker.visible, "somebody new")
	await _shot("fight")
	main._open_picker(0)
	main.buttons.keep.pressed.emit()
	_check(People.favorites == [who], "kept")
	await _shot("kept")
	for k in 12:
		People.keep(People.someone(k % 3, People.CLASSES[k % 9], randf), true)
	_check(People.favorites.size() == 10, "ten at most")
	main._open_picker(1)
	main._show_page(3)
	await _shot("ten")
	main.picker.hide()
	main.lodge.open(who, "fighter")
	await _shot("page")
	print("picker checked, failures ", failed)
	quit()
