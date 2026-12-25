extends SceneTree
## The rules of days, gold, injuries and beds, and what fighting hurt costs.
## godot --headless --path . --script tests/care.gd

var failed := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		print("FAILED ", what)


func _init() -> void:
	Tribe.saving = false
	Fighter.data = JSON.parse_string(FileAccess.get_file_as_string("res://art/parts.json"))
	var a := "olive-rattan-blade-a"
	var b := "olive-rattan-spear-b"
	var c := "indigo-clay-heavy-a"
	Care.after_fight([a, c], 0, "spared", func(): return 0.0)
	_check(Care.day == 1 and Care.hurt.is_empty(), "nothing lasts while it is off")
	Care.on = true
	Care.restore()
	# Lost and spared, with bad luck: serious, and both are hurt.
	_check(Care.after_fight([a, c], 1, "spared", func(): return 0.0) == [a, c], "both are hurt")
	_check(Care.gold == 46 and Care.day == 2, "a loss pays 6 and the day passes")
	_check(Care.unfit(a) and Care.hurt[a].days == 3 and Care.is_hurt(c) and not Care.unfit(c), "kinds of injury")
	# One bed: the serious one has it. 3 days at 2 a night, 2 days at 1 a night.
	Care.hurt[b] = {"type": "minor", "days": 2, "turn": 0}
	_check(Care.in_bed(a) and not Care.in_bed(b) and Care.days(a) == 2 and Care.days(b) == 2, "the serious first")
	Care.give_bed(b)
	_check(Care.in_bed(b) and not Care.in_bed(a) and Care.days(b) == 1 and Care.days(a) == 3, "the bed changes hands")
	_check(c in Care.patients(1) and Care.in_bed(c), "each village has its own beds")
	_check(Care.end_day().size() == 2 and Care.hurt.keys() == [a] and Care.hurt[a].days == 2, "a night in bed")
	_check(Care.end_day() == [a], "and another")
	# Beds cost 20, 40, 60 and there are four.
	Care.gold = 125
	_check(Care.add_bed(0) and Care.add_bed(0) and Care.add_bed(0) and not Care.add_bed(0), "four beds")
	_check(Care.gold == 5 and not Care.add_bed(1) and Care.beds == [4, 1, 1], "what they cost")
	# Good luck, a win: nobody but the beaten one, lightly. Deaths become serious injuries. Datus stay well.
	_check(Care.after_fight([a, c], 0, "decision", func(): return 0.9) == [c] and Care.hurt[c].type == "minor" and Care.gold == 21, "a win pays 16")
	_check(Care.after_fight([a, c], 0, "killed", func(): return 0.9) == [c] and Care.unfit(c), "nobody dies")
	_check(Care.after_fight(["datu-0", "datu-1"], 0, "fatal", func(): return 0.0).is_empty(), "the Datus")
	_check(Care.after_fight([b, b], 0, "spared", func(): return 0.0) == [b], "against one's own shadow")
	# Saved and brought back, and a damaged file does no harm.
	var was := [Tribe.place(Care.KEY), FileAccess.get_file_as_string(Tribe.place(Care.KEY)) if FileAccess.file_exists(Tribe.place(Care.KEY)) else ""]
	Tribe.saving = true
	Care.lead = "rust-sand-staff-a"
	Care.save()
	Care.lead = ""
	var before := str(["rust-sand-staff-a", Care.day, Care.gold, Care.beds, Care.hurt.keys(), Care.days(b)])
	Care.restore()
	_check(str([Care.lead, Care.day, Care.gold, Care.beds, Care.hurt.keys(), Care.days(b)]) == before, "comes back after saving")
	for broken in ["nonsense", "[]", '{"day":"x","gold":-5,"beds":[9,"a"],"hurt":{"nobody":1,"datu-0":{"type":"minor","days":2}}}', '{"beds":[9,-1,null],"hurt":[1],"lead":"nobody"}']:
		var out := FileAccess.open(Tribe.place(Care.KEY), FileAccess.WRITE)
		out.store_string(broken)
		out.close()
		Care.restore()
		_check(Care.hurt.is_empty() and Care.gold >= 0 and Care.beds.all(func(n): return n >= 1 and n <= 4) and Care.lead == "", "damaged: " + broken)
	if was[1]:
		FileAccess.open(Tribe.place(Care.KEY), FileAccess.WRITE).store_string(was[1])
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Tribe.place(Care.KEY)))
	Tribe.saving = false
	# How often a hurt fighter still wins against a well one of the same class.
	for type in ["blade", "archer", "heavy"]:
		var won := 0
		for k in 600:
			var pair := []
			for i in 2:
				pair.append({"name": str(i), "type": type, "personality": 1, "stance": "balanced", "hurt": i == k % 2})
			var r := BoutSim.new(pair, k * 7 + 1).simulate()
			won += int(int(r.winner) == k % 2)
		print("a hurt %s wins %d%% of even fights" % [type, roundi(won / 6.0)])
	print("care checked, failures ", failed)
	quit()
