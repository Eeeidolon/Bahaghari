class_name Effects
extends Node2D
## Sparks, dust and damage numbers above the fighters.

var bits: Array = []
var numbers: Array = []
var petals: Array = [] ## thrown for the winner, drifting down


func clear() -> void:
	bits.clear()
	numbers.clear()
	petals.clear()
	queue_redraw()


func burst(at: Vector2, count: int, color: Color, speed: float, direction := 0.0, spread := PI, gravity := 700.0, big := 1.0) -> void:
	for i in count:
		var a := direction + randf_range(-spread, spread)
		bits.append({"p": at, "v": Vector2.from_angle(a) * speed * randf_range(0.35, 1.0), "life": 1.0, "fade": randf_range(2.2, 4.5), "c": color, "g": gravity, "s": randf_range(2.0, 5.0) * big})


func petal(at: Vector2) -> void:
	petals.append({"p": at, "life": randf_range(3.0, 5.0), "beat": randf() * TAU, "c": [Color("f4a08a"), Color("ffd1b8"), Color("e8566a"), Color("fff3d6")].pick_random()})


func number(at: Vector2, text: String, color: Color, size := 34) -> void:
	numbers.append({"p": at, "life": 1.0, "text": text, "c": color, "s": size})


func advance(delta: float) -> void:
	for b in bits:
		b.v.y += b.g * delta
		b.v *= exp(-2.5 * delta)
		b.p += b.v * delta
		b.life -= b.fade * delta
	for f in petals:
		f.beat += delta * 3.0
		f.p += Vector2(sin(f.beat) * 60, 105 + cos(f.beat * 2) * 30) * delta
		f.life -= delta
	petals = petals.filter(func(f): return f.life > 0)
	for n in numbers:
		n.p.y -= 60 * delta * n.life
		n.life -= 1.15 * delta
	bits = bits.filter(func(b): return b.life > 0)
	numbers = numbers.filter(func(n): return n.life > 0)
	queue_redraw()


func _draw() -> void:
	# Square bits on the same pixel size as the fighters.
	const PX := Fighter.ART
	for b in bits:
		var c: Color = b.c
		if b.g < 100:
			c.a *= minf(1, b.life * 1.6)
		var wide: float = maxf(1, roundf(b.s * (b.life if b.g > 100 else 1.9 - b.life) * 0.6)) * PX
		for k in (3 if b.g > 100 else 1):
			var at: Vector2 = ((b.p - b.v * 0.012 * k) / PX).round() * PX
			draw_rect(Rect2(at - Vector2.ONE * wide / 2, Vector2.ONE * wide), c)
	for f in petals:
		var c: Color = f.c
		c.a = minf(1, f.life * 2)
		var at: Vector2 = (f.p / PX).round() * PX
		var flat := sin(f.beat * 1.7) > 0
		draw_rect(Rect2(at, Vector2(5, 3) * PX if flat else Vector2(3, 4) * PX), c)
		draw_rect(Rect2(at + Vector2(PX, PX), Vector2(2, 1) * PX), c.darkened(0.25))
	var font := ThemeDB.fallback_font
	for n in numbers:
		var width := font.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n.s).x
		var c: Color = n.c
		c.a = minf(1, n.life * 2.5)
		var at: Vector2 = n.p - Vector2(width / 2, 0)
		draw_string_outline(font, at, n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n.s, 9, Color(0.12, 0.05, 0.03, c.a))
		draw_string(font, at, n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n.s, c)
