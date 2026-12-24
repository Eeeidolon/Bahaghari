extends Node2D
## Development aid: draws key poses of both fighters to one picture.
## xvfb-run godot --path . res://tests/pose_sheet.tscn -- out.png

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("c98a58"))
	var view := SubViewport.new()
	view.size = Vector2i(1300, 1480)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var list := {
		"blade": [["guard", 0], ["bladeCut", -130], ["bladeCut", 0], ["bladeCut", 95], ["bladeSweep", -130], ["bladeSweep", 110], ["bladeLunge", 0], ["skill", -90], ["block", 60], ["dodge", 0], ["duck", 0], ["hurt", 55], ["yield", 1000], ["fall", 1000], ["victory", 0]],
		"spear": [["guard", 0], ["spearThrust", -150], ["spearThrust", 0], ["spearSweep", -150], ["spearSweep", 0], ["spearJab", 0], ["spearCloseJab", 0], ["skill", 0], ["block", 60], ["dodge", 0], ["duck", 0], ["hurt", 55], ["yield", 1000], ["fall", 1000], ["victory", 0]],
	}
	var row := 0
	for type in list:
		for i in list[type].size():
			var move: Array = list[type][i]
			var f := Fighter.new()
			view.add_child(f)
			f.setup(type, 1.0)
			f.scale = Vector2.ONE * 0.78
			f.face = {"guard": "calm", "block": "grit", "hurt": "hurt", "victory": "cheer", "fall": "ko", "yield": "pant", "dodge": "talk", "duck": "blink"}.get(move[0], "shout")
			f.pose = Poses.guard(type) if move[0] == "guard" else Poses.victory(type) if move[0] == "victory" else Poses.sample(type, move[0], move[1])
			f.position = Vector2(110 + (i % 5) * 252, 235 + (row + i / 5) * 238)
			f.plant()
			f.refresh()
		row += 3
	await get_tree().create_timer(0.3).timeout
	view.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
