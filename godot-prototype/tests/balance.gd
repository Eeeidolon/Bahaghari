extends SceneTree
## How the classes stand against each other, how bows and javelins do up close, and what
## three points in each attribute are worth. Three parts, to run side by side:
## godot --headless --path . --script tests/balance.gd -- [0, 1 or 2]

const SHOTS := ["aim", "quickShot", "cast"]

func _man(type: String, up := -1, by := 3) -> Dictionary:
	var own: Array = BoutSim.BASELINES[type].duplicate()
	if up >= 0:
		own[up] += by
	return {"name": type, "type": type, "personality": 1, "stance": "balanced", "attributes": own}

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var kinds: Array = BoutSim.CLASSES.keys()
	if not a or a[0] == "0":
		_matchups(kinds)
	else: # what attributes are worth
		for k in kinds.size():
			if k % 2 != int(a[0]) - 1:
				continue
			var plain := _wins(kinds[k], -1, kinds)
			var out := []
			for i in 6:
				out.append("%s %+3d" % [Tribe.ATTRIBUTES[i][0], roundi(_wins(kinds[k], i, kinds) - plain)])
			print("%-10s %2d%%  +3 points: %s" % [kinds[k], plain, "  ".join(out)])
	quit()

func _wins(type: String, up: int, kinds: Array) -> float:
	var won := 0
	var n := 0
	for s in 900:
		var foe: String = kinds[s % 9]
		var side := (s / 9) % 2
		var pair := [_man(type, up), _man(foe)]
		if side:
			pair.reverse()
		won += int(BoutSim.new(pair, s * 977 + 5).simulate().winner == side)
		n += 1
	return 100.0 * won / n

func _matchups(kinds: Array) -> void:
	var close := {} ## type -> [strikes, hits, damage, fights]
	var far := {}
	var long := 0.0
	var fights := 0
	print("%-11s%s   all" % ["wins %", " ".join(kinds.map(func(k): return k.left(6).rpad(6)))])
	for k in kinds:
		close[k] = [0, 0, 0, 0]
		far[k] = [0, 0, 0, 0]
	for k in kinds:
		var row := []
		var total := 0.0
		for foe in kinds:
			var won := 0
			for s in 160:
				var side := s % 2
				var pair := [_man(k), _man(foe)]
				if side:
					pair.reverse()
				var r: Dictionary = BoutSim.new(pair, s * 811 + 3).simulate()
				won += int(r.winner == side)
				long += r.duration
				fights += 1
				close[k][3] += 1
				for e in r.events:
					if e.actor == side and e.effect in ["hit", "block", "dodge"]:
						var to: Array = far[k] if e.get("weapon", "") in SHOTS else close[k]
						to[0] += 1
						to[1] += int(e.effect == "hit")
						to[2] += e.get("damage", 0)
			row.append(("%d" % roundi(won / 1.6)).rpad(6))
			total += won / 1.6
		print("%-11s%s   %d" % [k, " ".join(row), roundi(total / 9)])
	print("mean length %.1f s" % (long / fights / 1000))
	for k in kinds:
		var c: Array = close[k]
		var f: Array = far[k]
		print("%-11s up close: %.1f strikes a fight, %d%% hit, %.1f a hit, %.1f damage a fight    shots: %.1f, %d%% hit, %.1f a hit, %.1f damage a fight" % [k, 1.0 * c[0] / c[3], 100 * c[1] / maxi(1, c[0]), 1.0 * c[2] / maxi(1, c[1]), 1.0 * c[2] / c[3],
			1.0 * f[0] / c[3], 100 * f[1] / maxi(1, f[0]), 1.0 * f[2] / maxi(1, f[1]), 1.0 * f[2] / c[3]])
