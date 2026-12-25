extends SceneTree
## Checks the skill tree's rules and measures what each skill and path is worth.
## godot --headless --path . --script tests/tribe.gd -- [part, 0 to 3]

const FIGHTS := 270 ## from each side

func _check(ok: bool, what: String) -> void:
	if not ok:
		print("FAILED ", what)

func _init() -> void:
	Tribe.saving = false
	Fighter.data = JSON.parse_string(FileAccess.get_file_as_string("res://art/parts.json"))
	var a := OS.get_cmdline_user_args()
	var part := int(a[0]) if a else 0
	if part == 0:
		_rules()
	# Each skill alone, then each whole path, against every class from both sides.
	var kinds: Array = Talents.TREES.keys()
	var count := 0
	for kind in kinds:
		var type: String = "blade" if kind == "datu" else kind
		count += 1
		if (count - 1) % 4 != part:
			continue
		var plain := _wins(kind, type, [], [])
		for path in 3:
			var tree: Array = Talents.TREES[kind][path]
			var each := []
			for skill in tree[4]:
				each.append("%s %+d" % [skill[0], roundi(_wins(kind, type, [skill], []) - plain)])
			var steps := [tree[3][0], tree[3][0], tree[3][0], tree[3][0], tree[3][0], tree[3][1], tree[3][1]]
			print("%-10s alone %2d%%  %-12s whole path %2d%%  %s" % [kind, plain, tree[0], _wins(kind, type, tree[4], steps), ", ".join(each)])
	quit()


func _wins(kind: String, type: String, skills: Array, steps: Array) -> float:
	var classes: Array = BoutSim.CLASSES.keys()
	var won := 0
	for seed_value in FIGHTS:
		for side in 2:
			var mine := {"name": "A", "type": type, "personality": 1, "stance": "balanced", "skills": skills}
			var own: Array = BoutSim.PROFILES[kind].duplicate()
			for step in steps:
				own[step] += 1
			mine["leads" if kind == "datu" else "attributes"] = own
			if kind == "datu":
				mine.isDatu = true
				mine.faction = ["olive-rattan", "indigo-clay", "rust-sand"][seed_value % 3]
			var foe: String = classes[seed_value % 9]
			var other := {"name": "B", "type": foe, "personality": 1, "stance": "balanced", "attributes": BoutSim.PROFILES[foe]}
			won += int(BoutSim.new([mine, other] if side == 0 else [other, mine], seed_value * 977 + 5).simulate().winner == side)
	return 100.0 * won / (FIGHTS * 2)


func _rules() -> void:
	for id in Fighter.data.order:
		var leads: bool = id.begins_with("datu")
		var type: String = Fighter.data.bodies[id].style
		var all := Tribe.born(id, type, leads)
		_check(all.reduce(func(x, y): return x + y) == 30 and all.min() >= 1 and all.max() <= 10, "30 points " + id)
		_check(all == Tribe.born(id, type, leads), "same every time " + id)
	_check(Tribe.nodes().size() == 48, "48 places")
	for kind in Talents.TREES:
		var names := {}
		var icons := {}
		for path in Talents.TREES[kind]:
			for skill in path[4]:
				names[skill[0]] = true
				icons[skill[2]] = true
				_check(not Talents.describe(kind, skill[3]).is_empty(), "words for " + skill[0])
		_check(names.size() == 12 and icons.size() == 12, "%s: 12 different skills and icons %s" % [kind, icons.keys()])
	var id := "datu-0"
	_check(not Tribe.learn(id, "0.1.s"), "tier 2 closed at first")
	_check(not Tribe.learn(id, "0.0.0.0"), "step before its skill")
	for node in ["0.0.s", "0.0.0.0", "0.0.0.1"]:
		_check(Tribe.learn(id, node), node)
	_check(not Tribe.learn(id, "0.1.s"), "no points left")
	_check(Tribe.gain(id, 19) == 0 and Tribe.gain(id, 1) == 2 and Tribe.points(id) == 2, "level 2 gives 2 points")
	_check(not Tribe.learn(id, "0.1.s"), "tier 2 opens after 5 points")
	for node in ["0.0.1.0", "0.0.1.1"]:
		_check(Tribe.learn(id, node), node)
	Tribe.gain(id, 35)
	_check(Tribe.learn(id, "0.1.s") and not Tribe.learn(id, "0.1.s"), "learned once")
	_check(Tribe.skills(id).map(func(s): return s[0]) == ["Utos", "Tinig"], "skills")
	Tribe.gain(id, 100000)
	_check(Tribe.of(id).level == Tribe.TOP and Tribe.points(id) == 15, "stops at the top level")
	for round in 48:
		for node in Tribe.nodes():
			if node.begins_with("0"):
				Tribe.learn(id, node)
	_check(Tribe.points(id) == 11 and Tribe.skills(id).size() == 2, "the later tiers want a point from another path each")
	for node in ["1.0.s", "0.2.s", "0.2.0.0", "0.2.0.1", "0.2.1.0", "0.2.1.1", "1.0.0.0", "0.3.s"]:
		_check(Tribe.learn(id, node), node)
	_check(Tribe.points(id) == 3 and Tribe.skills(id).size() == 5, "a whole path fits")
	var path := Tribe.place(Tribe.KEY)
	Tribe.saving = true
	var had := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	Tribe.save()
	var before := str(Tribe.of(id).learned.keys().size())
	Tribe.restore()
	_check(str(Tribe.of(id).learned.size()) == before and Tribe.of(id).level == Tribe.TOP, "comes back after saving")
	FileAccess.open(path, FileAccess.WRITE).store_string('{"datu-0": {"level": 1, "learned": ["0.3.s", "9.9.s", "1.0.s"]}, "x": 3}')
	Tribe.restore()
	_check(Tribe.of(id).learned.keys() == ["1.0.s"], "impossible saves are refused")
	var old := {"datu-0": {"level": 5, "learned": ["0.0.s", "0.0.0.0", "0.0.0.1", "0.1.s", "0.1.0.0", "0.1.0.1", "0.2.s", "0.2.0.0", "0.2.0.1", "1.0.s", "1.0.0.0"]}}
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(old))
	Tribe.restore()
	_check(Tribe.of(id).learned.size() == 11 and not Tribe.learn(id, "0.3.s"), "skills from before the slower tiers are kept")
	DirAccess.remove_absolute(path)
	if had:
		FileAccess.open(path, FileAccess.WRITE).store_string(had)
	Tribe.saving = false
	print("rules checked")
