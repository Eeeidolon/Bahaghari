extends SceneTree
## A campaign saved with random people goes on with known ones, and loses nothing else.
## Writes to this machine's own saves, so run it only where nobody plays.
## godot --headless --path . --script tests/settle.gd

var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(good: bool, what: String) -> void:
	if not good:
		failed += 1
		print("FAILED ", what)


func _run() -> void:
	Fighter.open()
	Season.names = People.names
	Season.factions = ["Olive Rattan", "Indigo Clay", "Rust Sand"]
	for round_ in 30:
		seed(round_)
		var f := round_ % 3
		People.random = true
		Tribe.saving = true
		Care.on = true
		Season.begin(f, Season.six(f).slice(0, 3))
		var s := Season.s
		var id: String = s.team[1]
		Tribe.of(id).level = 4
		Tribe.of(id).learned["0.0.s"] = true
		Care.hurt[id] = {"type": "serious", "days": 3, "turn": 0}
		s.fallen = [{"id": People.someone(f, "blade", randf), "level": 2, "fights": 3, "wins": 1, "year": 1, "season": 0, "by": s.rivals[(f + 1) % 3][0], "ours": true}]
		s.boasted = [s.rivals[(f + 1) % 3][1]]
		Tribe.save()
		Care.save()
		Season.save()
		var kinds: Array = s.team.map(Tribe.kind)
		var honor: Array = s.honor.duplicate()
		People.random = false
		People.settle()
		Season.restore()
		Season.play(true)
		s = Season.s
		_check(not s.is_empty(), "the campaign is still there, %d" % round_)
		if s.is_empty():
			continue
		_check(not JSON.stringify(s).contains("new-") and s.honor == honor, "nobody random is left")
		_check(s.team.map(Tribe.kind) == kinds and s.team.all(func(one): return Lodge.faction_of(one) == f), "the same classes, from home")
		_check(Tribe.of(s.team[1]).level == 4 and Tribe.of(s.team[1]).learned.has("0.0.s") and Care.hurt.has(s.team[1]), "level, talents and wounds stay")
		_check(Care.lead == s.team[0], "the same leader")
	Season.forget()
	print("settling checked, failures ", failed)
	quit()
