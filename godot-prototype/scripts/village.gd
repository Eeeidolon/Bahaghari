class_name Village
extends CanvasLayer
## Three small villages, one for each faction and each on a single screen, built from the
## live game's pictures (tools/export_village.cjs, tools/make_faction_villages.py). You walk as the Datu of whoever
## fights on the left, among mandirigmas of that faction. The Healing House and the
## Gathering Place can be entered; their rooms are the live game's (tools/export_rooms.cjs).

signal to_arena(id: String) ## a mandirigma to send, or "" for whoever is fighting
signal to_faction(which: int) ## lead another faction from now on
signal to_hall(id: String, page: String)
signal to_play(campaign: bool)
signal to_bout ## a campaign fight that Season has written down

const WORLD := Vector2(1000, 562.5)
const ZOOM := 1.28
const SPEED := 158.0
const TILE := 16
const STROLLERS := 7
const NEAR := 50.0 ## close enough to a doorway or a person for a word
const REACH := {"shield": 40, "skirmisher": 37, "spear": 56, "blade": 47, "heavy": 46, "brawler": 34, "staff": 54} ## from the middle of a practice target
const ORDER := ["healer", "requests", "train", "farm", "arena"]
const LINES := {
	"shield": ["Stand behind me and count the blows. I do.", "A good shield is patched, never replaced."],
	"skirmisher": ["Two knives, light feet. The big ones hate me.", "Blink, and I am on your other side."],
	"spear": ["Keep them at the end of the point. That is the whole lesson.", "I walk the fence every morning. Good for the arms."],
	"blade": ["Both hands on the grip, eyes on their shoulders.", "I oiled the blade twice today. It is ready."],
	"heavy": ["I only need to land one.", "They say I am slow. They say it from the ground."],
	"brawler": ["Weapons break. Knuckles heal.", "Come closer. No, closer than that."],
	"staff": ["A staff can stop a fight before it starts.", "Bend with the blow, then give it back."],
	"archer": ["The wind is from the river. Good shooting weather.", "If they reach me, I have already made a mistake."],
	"javelin": ["Five javelins. I like to go home with none.", "Throw with the hips, not the arm."]}
const GARDENER := ["The rows are coming up well this season.", "Mind your feet, Datu. Those are seedlings."]

const HEALER := ["Everyone who fights ends up here sooner or later. Sit, if you like.", "Bitter leaves for the pain, sweet ones for the courage.", "Rest is part of training. Tell them that for me."]
const TELLER := ["Sit down, Datu. Every fight makes a new story.", "The old ones say this floor has heard a thousand boasts.", "Food is on the table. Take some before the big ones do."]
const LIGHTLY := ["Only bruises. I will be back in the arena soon.", "I saw the blow coming. My feet did not listen."]
const BADLY := ["Do not make me laugh. My ribs are listening.", "The healer says rest. My blade says otherwise."]
const PILLOWS := [Vector2(238, 306), Vector2(761, 306), Vector2(356, 306), Vector2(645, 306)] ## in the order beds are added
const WAITING := [[Vector2(446, 350), Vector2(560, 350)], [Vector2(566, 376), Vector2(450, 376)]]
const WINNER := ["Did you hear that crowd? They were shouting for me!", "It was closer than it looked. Do not tell the others."]
const VISITOR := ["I walked two days to see if the stories were true.", "Your people eat well and laugh. That tells me enough."]
const NEIGHBOURS := { ## in the campaign ordinary people live here too
	"weaver": ["Weaver", "Every village has its own knots. Yours are hard ones.", "I am weaving a cloth for the feast. No, you may not see it."],
	"elder": ["Elder", "I have seen sixty plantings. The quiet ones are the good ones.", "Win if you can, Datu. Help them up either way."],
	"fisher": ["Fisher", "The river gives more to those who wait.", "I left the big one for tomorrow. It knows my face now."],
	"potter": ["Potter", "Clay remembers every thumb. People too.", "I made six bowls for the feast. Try not to break these."],
	"child-a": ["Child", "I can beat everyone! Except the ones who are awake.", "Is it true that you fought a crocodile, Datu?"],
	"child-b": ["Child", "When I grow up I will carry two shields.", "I counted all the seedlings. There are a hundred and many."]}
const WET := { ## the same people in Tag-ulan; the elder and the fisher know more, see _wet_words
	"weaver": ["Nothing dries. I have started weaving with my eyes closed.", "A wet knot holds better. So do wet friends."],
	"potter": ["Rain is good for clay and bad for potters.", "Every bowl I own is under a hole in the roof."],
	"child-a": ["I jumped in every puddle. I am the champion.", "Thunder is only the sky losing a fight."],
	"child-b": ["I made a boat out of a leaf. It has already won twice.", "If I stand still long enough, will I grow?"]}
const WET_GARDENER := ["Some rain feeds the rows. This much drinks them.", "I dig the water out, the sky puts it back. We are both stubborn."]
const FIRM := ["Mud? Good. Let them come to me.", "Heavy feet are a gift on a day like this."]
const SLIPS := ["My feet do not trust this ground, Datu.", "On dry earth I would dance. Today I would swim."]
const HUNGRY := ["I am not complaining, Datu. My belly is.", "I dreamed of rice. It was winning."]
const REAPING := { ## and in Tag-ani; the elder says who would meet on the last evening
	"weaver": ["The feast cloth is done. All three villages are on it.", "Straw in my hair, straw in my loom. It is a good week."],
	"potter": ["Big pots now, for all that rice.", "People pay in silver at harvest. In planting they pay with stories."],
	"child-a": ["I carried a sheaf as big as me!", "I hid in the rice and nobody found me until supper."],
	"child-b": ["When I am grown I will stand beside the Datu too.", "The birds eat what we leave. I told them to wait."],
	"fisher": ["Nobody buys fish this week. They all smell of new rice.", "Rice you give away comes back. Fish only comes back angry."]}
const REAPER := ["Every basket we leave out there belongs to the birds.", "Look at it, Datu. All that rain turned to gold."]
const GREET := { ## what the last year left behind
	"loved": ["There you are! My cousin asks me about you every market day.", "They named a goat after you in the next village. It is an honor. I think."],
	"feared": ["Good day, Datu. We did nothing. I mean, good day.", "People are quiet when your name comes up. Maybe this year they will smile too."],
	"respected": ["You stood up straight when it was over. I told my children to remember that.", "They still talk about how you lost. In a good way."],
	"humbled": ["A new year is a new field, Datu.", "Last year is compost. Good things grow in it."]}
const FIELDS := [ ## where rice stands at the harvest: soil, then rows as left, right, foot
	[[Rect2(150, 333, 288, 46), Rect2(122, 395, 334, 38)], [[166, 422, 376], [140, 438, 430]]],
	[[Rect2(47, 370, 335, 92)], [[66, 364, 414], [66, 364, 456]]],
	[[Rect2(600, 322, 330, 134)], [[628, 904, 372], [626, 908, 410], [624, 912, 449]]]]
const STACKS := [[Vector2(712, 320), Vector2(740, 322), Vector2(126, 271), Vector2(150, 273), Vector2(726, 328)], [Vector2(306, 285), Vector2(334, 287), Vector2(592, 285), Vector2(620, 287), Vector2(320, 294)], [Vector2(356, 273), Vector2(384, 275), Vector2(62, 273), Vector2(90, 275), Vector2(370, 282)]] ## by the houses
const YEAR := [Vector2(545, 176), Vector2(398, 248), Vector2(520, 226)] ## the cloth of the last year
const STRINGS := [[Vector2(330, 118), Vector2(556, 96)], [Vector2(384, 136), Vector2(580, 136)], [Vector2(440, 150), Vector2(566, 130)]] ## little flags on the last evening
const GOLDEN := Color(1.05, 0.95, 0.82)
const DUSK := Color(0.84, 0.66, 0.68)
const FLAMES := [[Vector2(235, 157), Vector2(758, 206), Vector2(906, 206)], [Vector2(109, 157), Vector2(294, 157), Vector2(677, 172), Vector2(775, 172)], [Vector2(156, 171), Vector2(337, 171), Vector2(187, 398)]] ## the lanterns outside
const INDOORS := 1.7
const LAMPS := {"healer": [Vector2(214, 156), Vector2(785, 156)], "requests": [Vector2(342, 174), Vector2(657, 174)]}

var main: Node2D
var lodge: Lodge
var faction := 0
var layout := {}
var villages := {}
var world := Node2D.new()
var ground := Sprite2D.new()
var puddles := Rain.new()
var rain := Rain.new()
var marks := Node2D.new()
var actors := Node2D.new()
var air := Node2D.new()
var walk: Image
var grid := AStarGrid2D.new()
var datu: Villager
var folk: Array[Villager] = []
var trainees: Array = []
var crowns: Array = [] ## roofs and tree tops that thin out while the Datu is behind them
var clock := 0.0
var rooms := {}
var inside := "" ## the house the Datu is in
var outside := {} ## the village as it was left
var backdrop := Sprite2D.new()
var out_button: Button
var veil := ColorRect.new()
var climb: Array = [] ## the rest of the way up or down the steps
var climb_to := "" ## the house at the top, or nothing on the way down
var going := "" ## where to when the screen has gone dark: a house, "out" or nothing
var guests := {} ## who the last fight sent to the story mat
var infirmary := Infirmary.new()
var choice := FactionBoard.new()
var season := SeasonBoard.new()
var arena_button: Button
var menu_panel: Panel
var change_button: Button
var chosen := 0
var purse: Label
var note := ""
var goal := "" ## the place being walked to
var goal_person: Villager
var goal_mark := Vector2.ZERO
var goal_age := 9.0
var near_place := ""
var near_person: Villager
var talking: Villager
var spoken := {}
var news := ""
var pressing := false
var ui := Control.new()
var pad := Control.new()
var heading: Label
var signs := {}
var prompt: Panel
var prompt_name: Label
var prompt_words: Label
var prompt_face: TextureRect
var prompt_cloth: TextureRect
var prompt_buttons: Array = []
var bubbles := Control.new()
var beds := Node2D.new() ## the soil of the harvest


func _ready() -> void:
	layer = 5
	add_child(world)
	ground.centered = false
	var river := ShaderMaterial.new()
	river.shader = load("res://scripts/water.gdshader")
	ground.material = river
	world.add_child(ground)
	backdrop.centered = false # a room, with its dark edge drawn out over the whole screen
	backdrop.region_enabled = true
	backdrop.region_rect = Rect2(-150, 0, 1452, 768)
	backdrop.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	backdrop.scale = Vector2.ONE * WORLD.y / 768
	backdrop.position = Vector2((WORLD.x - 1452 * backdrop.scale.x) / 2, 0)
	backdrop.hide()
	world.add_child(backdrop)
	world.add_child(beds)
	beds.draw.connect(_draw_beds)
	world.add_child(puddles)
	rain.area = Rect2(Vector2.ZERO, WORLD)
	world.add_child(marks)
	marks.draw.connect(_draw_marks)
	actors.y_sort_enabled = true
	world.add_child(actors)
	world.add_child(air)
	air.draw.connect(_draw_air)
	world.add_child(rain)
	world.scale = Vector2.ONE * ZOOM
	_build_ui()
	hide()


# --- Coming and going -------------------------------------------------------

func enter(which: int) -> void:
	if inside:
		_step_out()
	faction = which
	_lay_out()
	going = ""
	veil.color.a = 0.0
	for c in actors.get_children():
		actors.remove_child(c)
		c.queue_free()
	folk = []
	trainees = []
	crowns = []
	_forget()
	spoken = {}
	_furnish()
	_reap()
	_people()
	_pour()
	heading.text = "%s village" % main.FACTIONS[which]
	infirmary.hide()
	choice.hide()
	season.hide()
	change_button.show()
	change_button.text = "Menu" if Season.on else "Change"
	arena_button.text = "Today" if Season.on else "Arena"
	signs.arena.text = "Challenges" if Season.on else layout.places.arena.name
	_tell_day()
	show()
	step(0.0)


func _forget() -> void:
	near_person = null
	talking = null
	goal_person = null
	goal = ""
	near_place = ""
	climb = []
	climb_to = ""


## The screen goes dark for a moment on the way through a door.
func pass_door(to: String) -> void:
	if going == "":
		_stop_talking()
		going = to


## Up the steps and through the door.
func go_in(room: String) -> void:
	if climb or going or inside:
		return
	_stop_talking()
	goal = ""
	goal_person = null
	datu.path = []
	climb = steps(room)
	climb_to = room


func _climb(delta: float) -> void:
	var to: Vector2 = climb[0] - datu.position
	var pace := minf(120.0, to.length() / maxf(delta, 0.001))
	datu.velocity = to.normalized() * pace
	datu.position += datu.velocity * delta
	datu.z_index = 1 # on the steps, in front of the house
	datu.animate(delta, datu.velocity * delta)
	if climb.size() == 1 and climb_to and to.length() < 26:
		pass_door(climb_to) # it darkens over the last steps
	if datu.position.distance_to(climb[0]) < 1.0 and (climb.size() > 1 or climb_to == ""):
		climb.remove_at(0)
		if climb.is_empty():
			datu.z_index = 0


## Walking up to the steps, or under the gate, is all it takes.
func _at_a_door(want: Vector2) -> void:
	if inside or want.y > -1 or absf(want.x) > -want.y * 1.8:
		return
	for room in layout.steps:
		var foot := _vec(layout.steps[room][0])
		if absf(datu.position.x - foot.x) < layout.wide[room] and datu.position.y > foot.y - 24 and datu.position.y < foot.y + 9:
			go_in(room)
			return
	if _box(layout.gate).has_point(datu.position):
		datu.position = _vec(layout.places.arena.at)
		datu.velocity = Vector2.ZERO
		_to_arena()


## In Quick Fight straight there, in the campaign first to whoever waits for an answer.
func _to_arena(id := "") -> void:
	if not Season.on:
		to_arena.emit(id)
	elif not going and not climb:
		datu.path = []
		season.errand("fight")


func _today() -> void:
	if not Season.on:
		to_arena.emit("")
	elif not going and not climb:
		season.now()


func _tell_day() -> void:
	menu_panel.position.y = 6.0 if Season.on else 14.0 # above the signs, some of which reach higher
	menu_panel.size = Vector2(645 if Season.rains() else 530, 48) if Season.on else Vector2(230, 54)
	purse.position.y = 11.0 if Season.on else 14.0
	purse.size.x = menu_panel.size.x - 20
	if not Season.on:
		purse.text = "Day %d      %d gold" % [Care.day, Care.gold]
		return
	var s := Season.s
	purse.text = "%s     Honor %d     %s %d     %d gold" % [Season.title() + " is over" if s.over else "The feast" if s.day > Season.DAYS else "%s, day %d of %d" % [Season.title(), s.day, Season.DAYS] if not Season.rains() else "Day %d of %d     %s, %s tomorrow" % [s.day, Season.DAYS, Season.SKIES[Season.sky()], "the same" if Season.sky() == Season.sky(s.day + 1) else Season.SKIES[Season.sky(s.day + 1)].to_lower()], s.honor[s.faction], "Rice" if Season.harvest() else "Food", s.food, Care.gold]


## The night passes behind a dark screen, and the new day begins.
func morning() -> void:
	infirmary.hide()
	_stop_talking()
	going = "morning"


## Everyone who lives and fights here.
func _clan() -> Array:
	return Season.s.team.duplicate() if Season.on else Fighter.data.order.slice(faction * 19, faction * 19 + 18)


## The room once more after something changed: dark for a moment, and the board again.
func refresh(words: String) -> void:
	note = words
	if inside:
		going = "again"


## The screen goes dark, and it is the other faction's village.
func change_faction(which: int) -> void:
	choice.hide()
	if going or inside or which == faction:
		return
	_stop_talking()
	chosen = which
	going = "faction"


func _through_the_door(delta: float) -> void:
	veil.color.a = move_toward(veil.color.a, 1.0 if going else 0.0, delta * 5.0)
	if going and veil.color.a >= 1.0:
		if going == "out":
			_step_out()
		elif going == "morning":
			for one in ["elder", "fisher"]: # what they know comes first, every day
				spoken.erase(one)
			guests.clear()
			enter(faction)
			season.now()
			veil.color.a = 1.0
		elif going == "faction":
			to_faction.emit(chosen)
			veil.color.a = 1.0
		elif going == "again":
			var room := inside
			var at := datu.position
			_step_out()
			datu.z_index = 0
			_step_in(room)
			if open_at(at):
				datu.position = at
			_tell_day()
			infirmary.open(note)
		else:
			_step_in(going)
		going = ""


func _step_in(room: String) -> void:
	if rooms.is_empty():
		rooms = JSON.parse_string(FileAccess.get_file_as_string("res://art/rooms/rooms.json"))
	var plan: Dictionary = rooms[room]
	var beds: int = Care.beds[faction] if room == "healer" else 0
	var floor_of := "healer_walk%d" % beds if beds else "requests_walk"
	outside = {"layout": layout, "walk": walk, "grid": grid, "actors": actors, "folk": folk, "trainees": trainees, "crowns": crowns, "datu": datu}
	actors.hide()
	ground.hide()
	inside = room
	if not plan.has(floor_of): # each floor is surveyed once
		walk = (load("res://art/rooms/%s.png" % floor_of) as Texture2D).get_image()
		_survey(2)
		plan[floor_of] = [walk, grid]
	walk = plan[floor_of][0]
	grid = plan[floor_of][1]
	layout = {"pieces": [], "spawn": [500, 470], "places": {"door": {"name": "Outside", "at": plan.door, "sign": plan.door}}}
	actors = Node2D.new()
	actors.y_sort_enabled = true
	world.add_child(actors)
	world.move_child(actors, marks.get_index() + 1)
	backdrop.texture = load("res://art/rooms/%s%d.png" % [room, faction])
	backdrop.show()
	folk = []
	trainees = []
	crowns = []
	_forget()
	for n in plan.pieces.size(): # the room again, cut to what people can stand behind
		var p: Dictionary = plan.pieces[n]
		var bed: bool = room == "healer" and n < 8 # four beds, each with its stool
		if bed and n / 2 >= beds:
			continue
		var piece := Polygon2D.new()
		var shape: PackedVector2Array = []
		var cut: PackedVector2Array = []
		for q in p.shape:
			shape.append(_vec(q) - Vector2(0, p.depth))
			cut.append((_vec(q) - backdrop.position) / backdrop.scale - Vector2(150, 0))
		piece.polygon = shape
		piece.uv = cut
		piece.texture = load("res://art/rooms/beds%d.png" % faction) if bed else backdrop.texture
		piece.position.y = p.depth
		actors.add_child(piece)
	datu = _someone(outside.datu.id, _vec(layout.spawn))
	datu.view = 1
	var host := _someone(room, _vec(plan.host), true)
	host.title = "Healer" if room == "healer" else "Storyteller"
	host.lines = HEALER if room == "healer" else TELLER
	host.post = host.position + Vector2(0, 90)
	host.position.x += 26 if room == "healer" else 40
	# The last fight's loser or winner, and others with nothing better to do.
	var busy: Array = outside.folk.map(func(v): return v.id) + outside.trainees.map(func(t): return t.f.id)
	if Season.on and Season.s.guest:
		guests.requests = Season.s.guest.id
	var free: Array = _clan().filter(func(id): return not id in busy and not id in guests.values())
	if room == "healer":
		_patients(free)
	var spots: Array = [] if room == "healer" else [[Vector2(586, 452), Vector2(490, 452)], [Vector2(338, 330), Vector2(420, 332)], [Vector2(420, 332), Vector2(338, 330)]]
	for k in spots.size():
		var known: bool = k == 0 and guests.has(room)
		if not known and k >= free.size():
			break
		var v := _someone(guests[room] if known else free[k], spots[k][0])
		v.post = spots[k][1]
		if known:
			v.lines = VISITOR if Season.on and Season.s.guest else WINNER
	for v in folk:
		v.look(v.post)
	heading.text = layout_name(room)
	out_button.show()
	change_button.hide()


## The hurt: as many as there are beds lie down, and two more wait their turn.
func _patients(free: Array) -> void:
	var ids := Care.patients(faction)
	for k in mini(ids.size(), Care.beds[faction] + WAITING.size()):
		var rests: bool = k < Care.beds[faction]
		var spot: Array = [_vec(rooms.healer.care[k]), _vec(rooms.healer.care[k])] if rests else WAITING[k - Care.beds[faction]]
		var v := _someone(ids[k], spot[0])
		v.post = spot[1]
		v.lying = rests
		v.pillow = PILLOWS[k] - spot[0] if rests else Vector2.ZERO
		v.lines = BADLY if Care.unfit(ids[k]) else LIGHTLY
	if ids.is_empty() and free:
		var v := _someone(free[0], WAITING[0][0])
		v.post = WAITING[0][1]
		v.lines = ["Nothing broken. I only came for the tea.", "It is quiet here. I like it."]


func layout_name(place: String) -> String:
	return (outside if inside else {"layout": layout}).layout.places[place].name


func _step_out() -> void:
	if inside == "":
		return
	var room := inside
	actors.queue_free()
	for key in ["walk", "grid", "actors", "folk", "trainees", "crowns", "datu", "layout"]:
		set(key, outside[key])
	inside = ""
	_forget()
	actors.show()
	ground.show()
	backdrop.hide()
	out_button.hide()
	change_button.show()
	heading.text = "%s village" % main.FACTIONS[faction]
	datu.velocity = Vector2.ZERO
	datu.path = []
	datu.view = 0
	climb = steps(room) # and down the steps again
	climb.reverse()
	datu.position = climb.pop_front()
	datu.z_index = 1
	climb.append(_vec(layout.places[room].at) + Vector2(0, 6))


## From the ground up to a door.
func steps(room: String) -> Array:
	return (outside if inside else {"layout": layout}).layout.steps[room].map(_vec)


## This faction's village; each is read and surveyed once.
func _lay_out() -> void:
	if not villages.has(faction):
		layout = JSON.parse_string(FileAccess.get_file_as_string("res://art/village_map/village%d.json" % faction))
		walk = (load("res://art/village_map/walk%d.png" % faction) as Texture2D).get_image()
		_survey()
		villages[faction] = [layout, walk, grid]
	layout = villages[faction][0]
	walk = villages[faction][1]
	grid = villages[faction][2]
	ground.texture = load("res://art/village_map/ground%d.png" % faction)
	if signs:
		return
	for place in ORDER + ["door"]:
		var wide := 128.0 if place in ["farm", "arena", "door"] else 164.0
		signs[place] = lodge._press(ui, Rect2(0, 0, wide, 44), layout.places[place].name if place != "door" else "Outside", go_to.bind(place))
		signs[place].add_theme_font_size_override("font_size", 18)
		ui.move_child(signs[place], 0) # the panel goes over the signs


## Where a path may lead, in tiles.
## Indoors only the middle of each square has to be free: the way past the beds is narrow.
func _survey(rim := 0) -> void:
	grid = AStarGrid2D.new()
	grid.region = Rect2i(0, 0, int(WORLD.x) / TILE, int(WORLD.y) / TILE)
	grid.cell_size = Vector2(TILE, TILE)
	grid.offset = Vector2(TILE, TILE) / 2
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			var open := true
			for k in 64:
				var px := k % 8
				var py := k / 8
				if mini(mini(px, py), mini(7 - px, 7 - py)) >= rim and walk.get_pixel(x * 8 + px, y * 8 + py).r < 0.5:
					open = false
					break
			grid.set_point_solid(Vector2i(x, y), not open)


func _furnish() -> void:
	var sheet: Texture2D = load("res://art/village_map/pieces%d.png" % faction)
	for p in layout.pieces:
		if faction == 1 and p.tree and Season.autumn() >= 0: # its rice, which now stands as cut
			continue
		var at := Vector2(p.at[0], p.at[1])
		var from := Rect2(p.from[0], p.from[1], p.from[2], p.from[3])
		var cut: float = clampf(p.fade - at.y, 0, from.size.y) if p.fade else 0.0
		for part in 2: # what thins out, and what stays
			var box := Rect2(from.position, Vector2(from.size.x, cut)) if part == 0 else Rect2(from.position + Vector2(0, cut), from.size - Vector2(0, cut))
			if box.size.y < 1:
				continue
			var s := Sprite2D.new()
			s.texture = sheet
			s.region_enabled = true
			s.region_rect = box
			s.centered = false
			s.position = Vector2(at.x, p.depth)
			s.offset = Vector2(0, at.y - p.depth + (cut if part == 1 else 0.0))
			actors.add_child(s)
			if part == 0:
				crowns.append([s, Rect2(at, box.size), p.depth])
				if p.tree:
					var m := ShaderMaterial.new()
					m.shader = load("res://scripts/sway.gdshader")
					m.set_shader_parameter("low", s.offset.y + box.size.y)
					m.set_shader_parameter("tall", box.size.y)
					m.set_shader_parameter("beat", at.x * 0.02)
					s.material = m


## The harvest: rice still standing, stubble where it was cut, sheaves by the houses. And the cloth of last year.
func _reap() -> void:
	beds.queue_redraw()
	var art: Texture2D = load("res://art/village_map/harvest.png")
	var place := func(box: Rect2, foot: Vector2) -> Sprite2D:
		var one := Sprite2D.new()
		one.texture = art
		one.region_enabled = true
		one.region_rect = box
		one.centered = false
		one.position = foot
		one.offset = Vector2(-box.size.x / 2, -box.size.y)
		actors.add_child(one)
		return one
	if Season.on and Season.s.mark:
		place.call(Rect2(300 + ["loved", "feared", "respected", "humbled"].find(Season.s.mark) * 44, 100, 44, 96), YEAR[faction])
	if Season.autumn() < 0:
		return
	var spots := []
	for row in FIELDS[faction][1]:
		for k in 9:
			var spot := Vector2(lerpf(row[0], row[1], k / 8.0), row[2]).round()
			if spot.y < layout.farmer.work[1] or absf(spot.x - layout.farmer.work[0]) > 30: # the garden tender has cut a way in
				spots.append(spot)
	var standing := ceili(float(spots.size()) * Season.s.field / Season.FIELD)
	for k in spots.size():
		if k >= standing: # the front rows are cut first
			place.call(Rect2(k % 6 * 48, 84, 48, 16), spots[k])
			continue
		var rice: Sprite2D = place.call(Rect2(k * 5 % 6 * 48, 0, 48, 80), spots[k])
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/sway.gdshader")
		m.set_shader_parameter("low", 0.0)
		m.set_shader_parameter("tall", 80.0)
		m.set_shader_parameter("beat", spots[k].x * 0.02)
		rice.material = m
	for k in mini(STACKS[faction].size(), ceili(Season.s.food / 3.0)):
		place.call(Rect2(360, 0, 44, 40) if k == 4 else Rect2(300, 0, 44, 54), STACKS[faction][k])


func _draw_beds() -> void:
	if Season.autumn() < 0:
		return
	var art: Texture2D = load("res://art/village_map/harvest.png")
	for bed: Rect2 in FIELDS[faction][0]:
		for y in range(0, int(bed.size.y), 2):
			var from_edge := minf(y, bed.size.y - 2 - y)
			var inset: float = maxf(0, 7 - from_edge) + float((y * 7 / 2) % 5)
			var strip := Rect2(bed.position + Vector2(inset, y), Vector2(bed.size.x - inset * 2, 2))
			beds.draw_rect(strip.grow_individual(2, 0, 2, 0), Color("3a2015"))
			beds.draw_texture_rect_region(art, strip, Rect2(inset, 200 + y % 54, strip.size.x, 2), Color(1, 1, 1) if y > 1 and y < bed.size.y - 4 else Color(0.5, 0.45, 0.45))


func _people() -> void:
	var ids := _clan()
	datu = _someone("datu-%d" % faction, Vector2(layout.spawn[0], layout.spawn[1]))
	for key in guests.keys(): # rivals go home to their own village
		if not guests[key] in ids:
			guests.erase(key)
	ids.shuffle()
	var indoors: Array = guests.values() + Care.patients(faction).slice(0, Care.beds[faction] + WAITING.size())
	ids = ids.filter(func(id): return not id in indoors and not Care.unfit(id))
	var posts: Array = layout.pieces.filter(func(p): return p.target)
	for post in posts.slice(0, 1) if Season.on else posts: # they practise with the arena's own moves
		var who: String = ""
		for id in ids:
			if REACH.has(Tribe.kind(id)) and not trainees.any(func(t): return t.type == Tribe.kind(id)):
				who = id
				break
		if who == "" or Season.on and ids.size() < 2:
			break
		ids.erase(who)
		var f := Fighter.new()
		f.setup(who, 1.0)
		f.scale = Vector2.ONE * 0.365
		f.position = Vector2(post.at[0] + post.from[2] * 0.5 - REACH[f.type], post.depth + 2) # beside the target, at arm's length
		f.plant()
		actors.add_child(f)
		trainees.append({"f": f, "type": f.type, "moves": _drills(f.type), "move": "", "ms": 0.0, "rest": randf_range(0.4, 2.0), "from": {}, "blend": 1.0, "hit": false})
	for id in ids.slice(0, STROLLERS):
		_someone(id, _free_spot())
	var sky := Season.painted()
	var out: Array = Season.neighbours() if Season.on else []
	if sky >= Season.HEAVY: # most stay under a roof, and the rest hurry
		out = out.filter(func(id): return id == "fisher" or not id.begins_with("child")).slice(0, 3 if sky == Season.HEAVY else 1)
	for id in out:
		var one := _someone(id, _free_spot())
		one.title = NEIGHBOURS[id][0]
		one.lines = NEIGHBOURS[id].slice(1)
		if id.begins_with("child"):
			one.pace = randf_range(84, 100)
	if sky >= Season.HEAVY:
		for one in folk:
			one.pace *= 1.4
	if sky == Season.STORM: # nobody works the rows now
		return
	var v := _someone("garden-tender", _vec(layout.farmer.work), true)
	v.state = "work"
	v.working = true
	v.wait = randf_range(9, 16)


func _someone(id: String, at: Vector2, worker := false) -> Villager:
	var v := Villager.new()
	v.setup(id, worker)
	v.size = big()
	v.position = at
	v.pace = randf_range(58, 78)
	actors.add_child(v)
	if id.begins_with("datu"):
		v.pace = SPEED
	else:
		folk.append(v)
	return v


## People are drawn larger indoors, to fit the beds and benches.
func big() -> float:
	return INDOORS if inside else 1.0


func _box(p: Array) -> Rect2:
	return Rect2(p[0], p[1], p[2], p[3])


func _vec(p: Array) -> Vector2:
	return Vector2(p[0], p[1])


## Every way this class has of showing its attacks, high flourishes included.
func _drills(type: String) -> Array:
	var all := []
	for base in Lodge.MOVES[type]:
		for move in [base] + Poses.VARIANTS.get(base, []):
			if Poses.has(type, move) and not move in all:
				all.append(move)
	return all


# --- Getting about ----------------------------------------------------------

func open_at(p: Vector2) -> bool:
	if p.x < 2 or p.y < 2 or p.x >= WORLD.x - 2 or p.y >= WORLD.y - 2:
		return false
	return walk.get_pixelv(Vector2i(p / 2)).r > 0.5


func _tile(p: Vector2) -> Vector2i:
	return Vector2i(p / TILE).clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE)


## The nearest tile somebody can stand on.
func _near_tile(p: Vector2) -> Vector2i:
	var middle := _tile(p)
	var best := middle
	var gap := INF
	for reach in range(0, 14):
		for y in range(-reach, reach + 1):
			for x in range(-reach, reach + 1):
				if maxi(absi(x), absi(y)) != reach:
					continue
				var t := middle + Vector2i(x, y)
				if grid.is_in_boundsv(t) and not grid.is_point_solid(t):
					var d := grid.get_point_position(t).distance_to(p)
					if d < gap:
						gap = d
						best = t
		if gap < INF:
			break
	return best


func _clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 4.0)
	var across := (b - a).normalized().orthogonal() * 5
	for k in n + 1:
		var p := a.lerp(b, float(k) / maxi(n, 1))
		if not (open_at(p) and open_at(p + across) and open_at(p - across)):
			return false
	return true


## A path without the grid's corners.
func route(a: Vector2, b: Vector2) -> PackedVector2Array:
	var last := _near_tile(b)
	var points := grid.get_point_path(_near_tile(a), last, true)
	if points.is_empty():
		return points
	if open_at(b) and _tile(b) == last:
		points.append(b)
	var out: PackedVector2Array = []
	var at := a
	var k := 0
	while k < points.size():
		var far := k
		for j in range(points.size() - 1, k, -1):
			if _clear(at, points[j]):
				far = j
				break
		out.append(points[far])
		at = points[far]
		k = far + 1
	return out


## Out in the open, away from doorways and from where others stand or are going.
func _free_spot(beside: Vector2 = Vector2.INF) -> Vector2:
	var best := Vector2(layout.spawn[0], layout.spawn[1])
	var most := -INF
	for n in 24:
		var p := Vector2(randf_range(100, WORLD.x - 30), randf_range(110, 496))
		if beside != Vector2.INF:
			p = beside + Vector2.from_angle(randf() * TAU) * randf_range(90, 380)
		if not open_at(p) or inside == "" and _box(layout.garden).has_point(p) or grid.is_point_solid(_tile(p)) or _hidden(p):
			continue
		var room := 200.0
		for v in folk:
			room = minf(room, (v.path[-1] if v.path else v.position).distance_to(p))
		for t in trainees:
			room = minf(room, t.f.position.distance_to(p) - 30)
		for k in layout.places:
			room = minf(room, _vec(layout.places[k].at).distance_to(p) - 30)
		if grid.get_id_path(_near_tile(datu.position), _tile(p)).is_empty():
			continue
		if room > most:
			most = room
			best = p
	return best


## Behind a house or a tree, where nobody could see them.
func _hidden(p: Vector2) -> bool:
	for part in layout.pieces:
		var box := Rect2(part.at[0], part.at[1], part.from[2], part.from[3])
		if box.size.y > 70 and box.size.x < 900 and part.depth > p.y and box.intersects(Rect2(p + Vector2(-22, -62), Vector2(44, 60))):
			return true
	return false


## Moves by its velocity, sliding along whatever is in the way. Returns the ground covered.
func _move(v: Villager, delta: float) -> Vector2:
	var way := v.velocity * delta
	var from := v.position
	for turn in [0.0, 0.7, -0.7, 1.2, -1.2]:
		var to: Vector2 = from + way.rotated(turn) * cos(turn)
		if way != Vector2.ZERO and open_at(to):
			v.position = to
			break
	return v.position - from


func _follow(v: Villager, delta: float, pace: float) -> Vector2:
	while v.path and v.position.distance_to(v.path[0]) < (7.0 if v.path.size() > 1 else 3.0):
		v.path.remove_at(0)
	if v.path.is_empty():
		return Vector2.ZERO
	var to := v.path[0] - v.position
	var left := to.length() if v.path.size() == 1 else INF
	return to.normalized() * minf(pace, maxf(24, left * 6))


# --- Every frame ------------------------------------------------------------

func _process(delta: float) -> void:
	if visible and not lodge.visible:
		step(minf(delta, 0.05))


func step(delta: float) -> void:
	clock += delta
	goal_age += delta
	_through_the_door(delta)
	_walk_datu(delta)
	if inside and datu.position.y > 506: # down the steps
		pass_door("out")
	for v in folk:
		_live(v, delta)
	for t in trainees:
		_practise(t, delta)
	_thin_out(delta)
	_look_around()
	_weather(delta)
	marks.queue_redraw()
	air.queue_redraw()
	bubbles.queue_redraw()
	for place in signs:
		var post: Button = signs[place]
		if place == "door" or not layout.places.has(place): # the way out has its button at the top
			post.hide()
			continue
		post.position = (world.position + _vec(layout.places[place].sign) * ZOOM - post.size / 2).round()
		post.visible = not (prompt.visible and prompt.get_rect().intersects(post.get_rect()))


func _walk_datu(delta: float) -> void:
	if climb:
		if not (going and climb_to == ""):
			_climb(delta)
		return
	var keys := Vector2.ZERO
	if delta > 0 and is_inside_tree() and visible and not going and not infirmary.visible and not choice.visible and not season.visible:
		for k in [[KEY_LEFT, KEY_A, Vector2.LEFT], [KEY_RIGHT, KEY_D, Vector2.RIGHT], [KEY_UP, KEY_W, Vector2.UP], [KEY_DOWN, KEY_S, Vector2.DOWN]]:
			if Input.is_key_pressed(k[0]) or Input.is_physical_key_pressed(k[1]):
				keys += k[2]
	var speed := SPEED * (1.35 if inside else 1.0)
	var want := Vector2.ZERO
	if keys != Vector2.ZERO:
		datu.path = []
		goal = ""
		goal_person = null
		goal_age = 9.0
		want = keys.normalized() * speed
		_at_a_door(want)
		if climb or not visible:
			return
	else:
		if goal_person and goal_person.position.distance_to(datu.position) < (114.0 if inside else 62.0):
			datu.path = []
			_talk(goal_person)
			goal_person = null
		elif goal_person and datu.path.is_empty():
			datu.path = route(datu.position, goal_person.position)
		want = _follow(datu, delta, speed)
	datu.velocity = datu.velocity.move_toward(want, delta * (900 if want != Vector2.ZERO else 1100))
	var moved := _move(datu, delta)
	if datu.path and moved.length() < 0.2 * speed * delta:
		datu.stuck += delta
		if datu.stuck > 0.6:
			datu.path = [] as PackedVector2Array
			datu.stuck = 0.0
			goal_person = null
	else:
		datu.stuck = 0.0
	datu.animate(delta, moved)
	if datu.velocity.length() < 5 and goal and near_place == goal and datu.path.is_empty():
		if goal in ["healer", "requests"]: # whoever taps the sign wants to go in
			go_in(goal)
			return
		goal = ""


## Strolling, stopping for a chat, and work for the garden tender.
func _live(v: Villager, delta: float) -> void:
	v.wait -= delta
	var want := Vector2.ZERO
	if v.post != Vector2.INF:
		v.velocity = Vector2.ZERO
		if not v.lying:
			v.look(datu.position if v == talking else v.post)
		v.working = v.worker and v != talking and fmod(clock + 3.0, 11.0) < 5.0
		if v.working:
			v.view = 1 # busy at the table behind
		v.animate(delta, Vector2.ZERO)
		return
	if v == talking:
		v.look(datu.position)
		v.working = false
	elif v.state == "walk":
		want = _follow(v, delta, v.pace)
		if v.path.is_empty():
			if v.worker:
				var home := v.friend == null and v.wait < -900
				v.state = "stand" if home else "work"
				v.working = not home
			else:
				v.state = "stand"
				if v.friend and v.friend.state == "stand" and v.friend.position.distance_to(v.position) < 90:
					v.state = "chat"
					v.friend.state = "chat"
					v.friend.friend = v
					v.friend.wait = 99
				else:
					v.friend = null
				v.view = 0
			v.wait = randf_range(6, 13)
	elif v.state == "chat":
		if v.friend == null or v.friend.state != "chat" or v.friend.friend != v:
			v.state = "stand"
			v.friend = null
			v.wait = randf_range(1, 4)
		else:
			v.look(v.friend.position)
			if v.wait <= 0:
				for one: Villager in [v.friend, v]:
					one.state = "stand"
					one.friend = null
					one.wait = randf_range(1.0, 5.0)
	elif v.wait <= 0:
		_set_off(v)
	# People leave each other room: they walk around whoever is ahead, wait for
	# whoever goes the same way, and never stop on top of someone.
	if v != talking:
		for other: Villager in folk + [datu]:
			var gap := other.position - v.position
			if other == v or gap.length() > 46 or other == v.friend and v.state == "chat":
				continue
			if gap.length() < 27 and want != Vector2.ZERO and other.velocity.dot(want) > 0 and other != v.friend:
				if v.get_index() < other.get_index(): # shoulder to shoulder: one of them lets the other go first
					want *= 0.2
			elif want != Vector2.ZERO and want.dot(gap) > 0:
				if other.velocity.dot(want) > 0 and other != v.friend:
					want *= 0.3
				elif gap.length() < 40 and other != v.friend:
					want = want.rotated(-0.9 if want.cross(gap) >= 0 else 0.9)
			elif want == Vector2.ZERO and gap.length() < 34 and other != datu and v.state == "stand" and other.state != "walk" and (other.worker or other.state == "chat" or v.get_index() > other.get_index()):
				v.wait = 0
	v.velocity = v.velocity.move_toward(want, delta * 420)
	var moved := _move(v, delta)
	if v.state == "walk" and want != Vector2.ZERO and moved.length() < 0.15 * v.pace * delta:
		v.stuck += delta
		if v.stuck > 0.8:
			v.stuck = 0
			v.path = []
	else:
		v.stuck = 0
	v.animate(delta, moved)


func _set_off(v: Villager) -> void:
	v.friend = null
	var to := Vector2.ZERO
	if v.worker: # between the work and a short rest
		var post: Dictionary = layout.farmer
		to = _vec(post.home) if v.working else _vec(post.work)
		v.wait = -999.0 if v.working else 0.0
		v.working = false
	else:
		to = _free_spot(v.position)
		if randf() < 0.45:
			for other in folk:
				if other != v and not other.worker and other.state == "stand" and other != talking and other.position.distance_to(v.position) < 480:
					var side := signf(v.position.x - other.position.x)
					var spot := other.position + Vector2(46 * (side if side else 1.0), 2)
					if open_at(spot) and not grid.is_point_solid(_tile(spot)) and not _hidden(spot) and folk.all(func(f): return f == v or f == other or (f.path[-1] if f.path else f.position).distance_to(spot) > 44):
						to = spot
						v.friend = other
						other.wait = maxf(other.wait, 12)
						break
	v.path = route(v.position, to)
	v.state = "walk"


## A practice blow, a breath, another blow: the arena's own poses against the dummy.
func _practise(t: Dictionary, delta: float) -> void:
	var f: Fighter = t.f
	var target: Dictionary
	if t.move:
		t.ms += delta * 1000
		if t.ms >= 0 and not t.hit:
			t.hit = true
		if t.ms > Poses.end_of(f.way, t.move):
			t.move = ""
			t.from = f.pose.duplicate()
			t.blend = 0.0
			t.rest = randf_range(0.5, 1.8)
	else:
		t.rest -= delta
		if t.rest <= 0:
			t.move = t.moves.pick_random()
			t.ms = Poses.start_of(f.way, t.move)
			t.hit = false
			t.from = f.pose.duplicate()
			t.blend = 0.0
	if t.move:
		target = Poses.sample(f.way, t.move, t.ms)
	else:
		target = Poses.guard(f.way)
		target.hip.y += sin(f.clock * 3.1) * 0.8
		target.lean += sin(f.clock * 3.1 + 0.6) * 1.1
		target.hand += Vector2(sin(f.clock * 2.3) * 1.1, sin(f.clock * 3.1 + 0.9) * 1.2)
	t.blend = minf(1, t.blend + delta / 0.12)
	f.pose = Poses.blend(t.from, target, smoothstep(0, 1, t.blend)) if t.blend < 1 and t.from else target
	f.face = "grit" if t.move and absf(t.ms) < 90 else ("blink" if fmod(f.clock, 3.4) < 0.12 else "calm")
	f.animate(delta, f.position)


## Where the water collects: open ground, always the same places in each village.
func _pour() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 40 + faction
	puddles.pools = []
	puddles.water = Color(0.5, 0.5, 0.5, 0.7)
	puddles.hits = Rect2(20, 60, WORLD.x - 40, WORLD.y - 80)
	for n in 400:
		var p := Vector2(dice.randf_range(40, WORLD.x - 40), dice.randf_range(130, 500))
		var wide := dice.randf_range(15, 27)
		var spread := [Vector2.ZERO, Vector2(wide + 6, 0), Vector2(-wide - 6, 0), Vector2(0, 12), Vector2(0, -12)]
		if spread.all(func(d): return open_at(p + d)) and not _box(layout.garden).grow(8).has_point(p) and puddles.pools.all(func(q): return q[0].distance_to(p) > 105):
			puddles.pools.append([p, wide, wide * 0.42])
		if puddles.pools.size() >= 9:
			break


func _weather(delta: float) -> void:
	var sky := Season.painted()
	puddles.sky = sky if inside == "" else -1
	rain.sky = puddles.sky
	puddles.advance(delta)
	rain.advance(delta)
	world.modulate = [GOLDEN, DUSK][Season.autumn()] if Season.autumn() >= 0 and inside == "" else Rain.tint(rain.sky)


func _thin_out(delta: float) -> void:
	var body := Rect2(datu.position + Vector2(-20, -62), Vector2(40, 60))
	for c in crowns:
		var behind: bool = datu.z_index == 0 and datu.position.y < c[2] and c[1].intersects(body)
		c[0].modulate.a = move_toward(c[0].modulate.a, 0.5 if behind else 1.0, delta * 3.0)


# --- Talking and doorways ---------------------------------------------------

func _look_around() -> void:
	var place := ""
	var gap := NEAR
	for k in layout.places:
		var d := _vec(layout.places[k].at).distance_to(datu.position)
		if d < gap:
			gap = d
			place = k
	var person: Villager
	var close := 82.0 if inside else 50.0
	for v in folk:
		var d := v.position.distance_to(datu.position)
		if d < close:
			close = d
			person = v
	if talking and talking.position.distance_to(datu.position) > (156.0 if inside else 98.0):
		_stop_talking()
	if place != near_place or person != near_person:
		near_place = place
		near_person = person
	_show_prompt()


func _talk(v: Villager) -> void:
	_stop_talking()
	talking = v
	v.path = []
	v.velocity = Vector2.ZERO
	datu.look(v.position)
	var lines: Array = _wet_words(v) if Season.painted() >= 0 else _year_words(v) if Season.on else []
	if not lines:
		lines = v.lines if v.lines else GARDENER if v.worker else LINES[Tribe.kind(v.id)]
	var turn: int = spoken.get(v.id, 0)
	spoken[v.id] = turn + 1
	v.said = news if news and turn % 3 == 1 else lines[(turn - (1 if news and turn % 3 == 2 else 0)) % lines.size()]
	v.said_for = 999.0


## What people say in the rain. The elder and the fisher are worth asking.
func _wet_words(v: Villager) -> Array:
	var s := Season.s
	if v.worker:
		return WET_GARDENER
	if v.title == "Elder":
		var next: int = Season.sky(s.day + 1)
		return [["Tomorrow it will only drizzle. A good day for nets and for fighting.", "My knees say heavy rain tomorrow. Send someone with steady feet: shield, heavy or staff.", "A storm is coming tomorrow, Datu. Nobody will fish or fight, so put food away today."][next] if not s.over else "The worst of the rain is behind us.",
			"At the shared table nobody counts what you had. They count what you kept."]
	if v.title == "Fisher":
		return [["The fish are awake. Two or three today, if you come with me.", "Brown water. One or two today, and wet to the bones.", "The river is angry. Nobody fishes today."][Season.painted()], "The village eats %d every night. I count, even if nobody asks." % maxi(1, Season.eats())]
	if v.title:
		return WET.get(v.id, [])
	if v.id in s.team and s.hungry:
		return HUNGRY
	if v.id in s.team and Season.mud() and Season.footing(v.id):
		return FIRM if Season.footing(v.id) > 0 else SLIPS
	return []


## Harvest talk, and in a new year how the last one is remembered.
func _year_words(v: Villager) -> Array:
	var s := Season.s
	if Season.harvest():
		if v.worker:
			return ["Nothing left standing. That is how a field should look."] if s.field == 0 else REAPER
		if v.title == "Elder":
			if s.over:
				return ["That was a year. Sit down, Datu. Someone else can carry something."]
			var two := Season.leading()
			return ["If it ended today, %s would meet %s." % [main.FACTIONS[two[0]], main.FACTIONS[two[1]]], "People will remember you kindly, I think." if Season.liked() else "They respect your arm, Datu. Give them a reason to like the rest."]
		return REAPING.get(v.id, []) if v.title else []
	if s.mark and v.title and v.title != "Elder":
		return [GREET[s.mark][v.id.hash() % 2]] + v.lines
	return []


func _stop_talking() -> void:
	if talking:
		talking.said_for = 0.0
		talking.state = "stand"
		talking.friend = null
		talking.wait = randf_range(1, 3)
		if talking.worker and talking.post == Vector2.INF:
			talking.working = true
			talking.wait = 6
			talking.path = route(talking.position, _vec(layout.farmer.work))
			talking.state = "walk"
			talking.friend = talking # going back to work, not home
	talking = null


## What can be done here: at most one person or one doorway at a time.
func _show_prompt() -> void:
	var kind := ""
	if talking:
		kind = "talk"
	elif near_person and (near_place == "" or goal_person == near_person):
		kind = "person"
	elif near_place:
		kind = "place"
	elif near_person:
		kind = "person"
	prompt.visible = kind != "" and datu.velocity.length() < SPEED * 0.8
	if not prompt.visible:
		return
	# Below the Datu, or above when the Datu is low on the screen.
	var low := world.position.y + datu.position.y * ZOOM
	prompt.position.y = 94.0 if low > (570 if prompt.position.y < 300 else 590) else 602.0
	var who := talking if talking else near_person
	if kind == "place":
		if near_place == "door":
			prompt.hide()
			return
		var p: Dictionary = layout.places[near_place]
		var does: Array = {"healer": [["Go inside", go_in.bind("healer")]], "requests": [["Go inside", go_in.bind("requests")]], "arena": [["Fight in the arena", _to_arena]], "train": [["Mandirigmas", func(): to_hall.emit(trainees[0].f.id if trainees else datu.id, "tree")]]}.get(near_place, [])
		if Season.on and Season.free_day():
			does = does + {"requests": [["Messengers", season.errand.bind("fight")]], "train": [["Train", season.errand.bind("train")]], "farm": [["Bring in rice" if Season.harvest() else "Work the farm", season.errand.bind("farm")]] if Season.can_focus("farm") else []}.get(near_place, [])
		if Season.on and near_place == "arena":
			does = [["Challenges", _to_arena]]
		_fill(p.name, {"healer": _hurt_words(), "requests": _waiting() if Season.on else news if news else "Elders and neighbours trade stories here.",
			"train": "Look over everyone's strengths and talents, or choose who gets the most training today." if Season.on else "Two are practising. Look over everyone's strengths and talents.", "farm": (("Every basket is in." if Season.harvest() else "Only the covered rows give something today.") if Season.crop() == 0 or Season.storm() else "%d baskets still stand here. Most effort brings in %d today." % [Season.s.field, Season.crop()] if Season.harvest() else "Most effort here brings %d food today." % Season.crop()) if Season.on else "The garden that feeds the village.", "arena": "The crowd is already waiting."}[near_place],
			null, does)
	elif who.worker or who.title:
		_fill(who.title if who.title else "Garden Tender", who.said if talking else "Busy with the day's work." if who.worker else {"Elder": "Always knows tomorrow's weather.", "Fisher": "Knows what the river gives today."}.get(who.title, "Lives in the village.") if Season.painted() >= 0 else "Lives in the village.", who,
			[["Say more" if talking else "Talk", func(): _talk(who)]] + ([["Patients", _see_patients]] if who.id == "healer" else [["Messengers", season.errand.bind("fight")]] if who.id == "requests" and Season.on else [["Go fishing", season.errand.bind("fish")]] if who.id == "fisher" and Season.rains() and Season.free_day() and not Season.storm() else []))
	else:
		var third := ["Challenges", _to_arena] if Season.on else ["Send to fight", _to_arena.bind(who.id)]
		if Season.on and Season.s.guest.get("id", "") == who.id:
			third = ["Join us?", season.visitor]
		if Care.is_hurt(who.id) and inside == "healer":
			third = ["Patients", _see_patients]
		_fill(main.NAMES[who.id], who.said if talking else Care.words(who.id) if Care.is_hurt(who.id) else "%s, level %d" % [main.TITLES[Tribe.kind(who.id)], Tribe.of(who.id).level], who,
			[["Say more" if talking else "Talk", func(): _talk(who)], third] if third[0] == "Join us?" else [["Say more" if talking else "Talk", func(): _talk(who)], ["Talents", func(): to_hall.emit(who.id, "tree")], third])


func _waiting() -> String:
	var many: int = Season.s.offers.size()
	if Season.storm():
		return "Everyone sits close together and listens to the storm."
	return "%s with a challenge." % ("One messenger waits" if many == 1 else "%d messengers wait" % many) if many else "Elders and neighbours trade stories here."


func _see_patients() -> void:
	infirmary.first = 0
	infirmary.open()


func _hurt_words() -> String:
	var ids := Care.patients(faction)
	if ids.is_empty():
		return "Nobody is hurt. The smell of drying herbs comes through the door."
	return "%s hurt, %d of %d beds in use." % ["One is" if ids.size() == 1 else "%d are" % ids.size(), mini(ids.size(), Care.beds[faction]), Care.beds[faction]]


func _fill(title: String, words: String, who: Villager, choices: Array) -> void:
	var face := who != null and not who.worker and who.title == ""
	prompt_face.visible = face
	prompt_cloth.visible = face
	if face:
		prompt_face.texture = Lodge.portrait(who.id)
		prompt_cloth.texture = Lodge.cloth(faction)
	var left := 114.0 if face else 32.0
	var room := 150.0 * choices.size() if choices.size() > 1 else (210.0 if choices else 0.0)
	prompt_name.position.x = left
	prompt_words.position.x = left
	prompt_words.size = Vector2(prompt.size.x - left - room - 40, 50)
	prompt_name.size.x = prompt_words.size.x
	prompt_name.text = title
	prompt_words.text = words
	for k in prompt_buttons.size():
		var b: Button = prompt_buttons[k]
		b.visible = k < choices.size()
		if b.visible:
			var wide := 142.0 if choices.size() > 1 else 200.0
			b.text = choices[k][0]
			b.size = Vector2(wide, 48)
			b.position = Vector2(prompt.size.x - 28 - (choices.size() - k) * (wide + 8) + 8, 32)
			b.set_meta("does", choices[k][1])


func act(k := 0) -> void:
	if prompt.visible and prompt_buttons[k].visible:
		(prompt_buttons[k].get_meta("does") as Callable).call()


func go_to(place: String) -> void:
	if climb or going:
		return
	_stop_talking()
	goal_person = null
	goal = place
	datu.path = route(datu.position, _vec(layout.places[place].at))
	goal_mark = _vec(layout.places[place].at)
	goal_age = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if visible and not lodge.visible and not infirmary.visible and not choice.visible and not season.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
		act()


func _on_pad(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressing = event.pressed
		if pressing:
			_tap(event.position, true)
	elif event is InputEventMouseMotion and pressing:
		_tap(event.position, false)


func _tap(at: Vector2, first: bool) -> void:
	var p := (at - world.position) / ZOOM
	if first:
		_stop_talking()
		goal = ""
		goal_person = null
		for v in folk:
			if Rect2(v.position + Vector2(-26, -72) * big(), Vector2(52, 84) * big()).has_point(p):
				goal_person = v
				p = v.position
				break
	if goal_person and not first or climb or going:
		return
	if not inside and not goal_person:
		for room in layout.house:
			if _box(layout.house[room]).has_point(p):
				if goal != room:
					go_to(room)
				return
		goal = ""
	datu.path = route(datu.position, p)
	goal_mark = datu.path[-1] if datu.path else p
	goal_age = 0.0


# --- Drawing ----------------------------------------------------------------

## A ring on the ground where the Datu is heading.
func _draw_marks() -> void:
	if goal_age < 0.9 and not goal_person:
		var fade := 1.0 - goal_age / 0.9
		marks.draw_set_transform(goal_mark, 0, Vector2(1, 0.45))
		marks.draw_arc(Vector2.ZERO, 9 + goal_age * 10, 0, TAU, 28, Color(1, 0.9, 0.62, fade * 0.9), 3)


## Butterflies over the grass, leaves on the wind, now and then birds overhead.
func _draw_air() -> void:
	if inside: # lamplight breathing on the walls, dust in the light
		for lamp: Vector2 in LAMPS[inside]:
			var glow := 1.0 + sin(clock * 7.0 + lamp.x) * 0.04 + sin(clock * 2.3 + lamp.x) * 0.05
			for ring in 24:
				air.draw_circle(lamp, (8 + ring * 3.4) * glow, Color(1.0, 0.72, 0.3, 0.011))
		for k in 14:
			var drift := fposmod(clock * 0.05 + k * 0.618, 1.0)
			var at := Vector2(250 + fposmod(k * 173.0, 500) + sin(clock * 0.5 + k) * 14, 440 - drift * 260).round()
			air.draw_rect(Rect2(at, Vector2(2, 2)), Color(1, 0.88, 0.6, 0.5 * sin(drift * PI)))
		for v in folk: # the sound of sleep, dot by dot
			if v.lying and v != talking:
				for k in 2:
					var up := fposmod(v.clock * 0.28 + k * 0.5, 1.0)
					var at := (v.position + v.pillow + Vector2(20 + up * 14 + sin(up * 9) * 3, -34 - up * 34)).round()
					var dot := 2.0 if up < 0.5 else 3.0
					for d in [Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(3, 0), Vector2(2, 1), Vector2(1, 2), Vector2(0, 3), Vector2(1, 3), Vector2(2, 3), Vector2(3, 3)]:
						air.draw_rect(Rect2(at + d * dot, Vector2.ONE * dot), Color(1, 0.95, 0.82, sin(up * PI) * 0.95))
		return
	var evening := Season.autumn() == 1
	if evening: # flags in every village's colors, and fireflies
		var a: Vector2 = STRINGS[faction][0]
		var b: Vector2 = STRINGS[faction][1]
		var many := int(a.distance_to(b) / 15)
		for k in many + 1:
			var x := float(k) / many
			var at := (a.lerp(b, x) + Vector2(0, sin(x * PI) * 26 + sin(clock * 1.6 + k * 0.7) * 1.2)).round()
			if k < many:
				var y := float(k + 1) / many
				air.draw_line(at, (a.lerp(b, y) + Vector2(0, sin(y * PI) * 26 + sin(clock * 1.6 + k * 0.7 + 0.7) * 1.2)).round(), Color("3a2015"), 2)
			var cloth: Color = [Color("8c9a45"), Color("5b6a9c"), Color("b04a30")][k % 3]
			for n in 6:
				air.draw_rect(Rect2(at + Vector2(-5 + n, 1 + n * 2), Vector2(10 - n * 2 + 2, 2)), Color("3a2015"))
			for n in 5:
				air.draw_rect(Rect2(at + Vector2(-4 + n, 1 + n * 2), Vector2(10 - n * 2, 2)), cloth if n < 3 else cloth.darkened(0.2))
		for k in 16:
			var t := clock * 0.3 + k * 1.7
			var at := Vector2(80 + fposmod(k * 211.0, 840) + sin(t) * 30, 200 + fposmod(k * 137.0, 280) + cos(t * 1.4) * 18).round()
			air.draw_rect(Rect2(at, Vector2(3, 3)), Color(1.0, 0.95, 0.5, maxf(0, sin(t * 4.0))))
	if evening or Season.painted() >= Season.HEAVY: # the lanterns are lit
		for lamp: Vector2 in FLAMES[faction]:
			var glow := 1.0 + sin(clock * 7.0 + lamp.x) * 0.04 + sin(clock * 2.3 + lamp.x) * 0.05
			for ring in 18:
				air.draw_circle(lamp, (4 + ring * 3.8) * glow, Color(1.0, 0.68, 0.28, 0.026 if Season.painted() == Season.HEAVY else 0.055 if evening else 0.042))
	for k in 5 if Season.painted() < 0 and not evening else 0: # butterflies like it dry
		var home := [Vector2(150, 300), Vector2(430, 130), Vector2(520, 380), Vector2(950, 380), Vector2(300, 500)][k] as Vector2
		var t := clock * 0.42 + k * 2.1
		var at := home + Vector2(sin(t) * 46 + sin(t * 2.7) * 14, cos(t * 1.3) * 26 + sin(t * 3.9) * 7)
		var color: Color = [Color("fff1c4"), Color("ffc75a"), Color("e98b5b")][k % 3]
		at = at.round()
		# Wings wide, half shut and shut, drawn dot by dot.
		var wings: Array = [["XX...XX", "XXX.XXX", ".XX.XX.", ".X...X."], [".X...X.", ".XX.XX.", "..X.X..", "..X.X.."], ["..X.X..", "..X.X..", "..X.X..", "......."]][int((1.0 - absf(sin(clock * 6 + k))) * 2.99)]
		for y in 4:
			for x in 7:
				if wings[y][x] == "X":
					air.draw_rect(Rect2(at + Vector2(x - 3.5, y - 2) * 2, Vector2.ONE * 2.05), color if y < 2 else color.darkened(0.22))
		air.draw_rect(Rect2(at + Vector2(-1, -3), Vector2(2, 7)), Color("3a2015"))
	for k in 7:
		var life := fposmod(clock * 0.07 + k * 0.618, 1.0)
		var start := Vector2(fposmod(k * 521.0 + floorf(clock * 0.07 + k * 0.618) * 313, 1100) - 100, fposmod(k * 277.0, 300))
		var at := (start + Vector2(life * 210 + sin(life * 19 + k) * 16, life * 330)).round()
		var leaf := [Color("8c9440"), Color("c7963f"), Color("a4662f")][k % 3] as Color
		leaf.a = minf(1, minf(life, 1 - life) * 8)
		var turned := sin(life * 30 + k) > 0
		air.draw_rect(Rect2(at, Vector2(6, 2) if turned else Vector2(4, 4)), leaf)
	var flight := fposmod(clock, 26.0) / 9.0
	if flight < 1 and Season.painted() < Season.HEAVY:
		for k in 5:
			var at := (Vector2(-100, 400) + Vector2(1300, -360) * flight + Vector2(-absf(k - 2) * 34, (k - 2) * 26)).round()
			var up := sin(clock * 9 + k) * 6
			air.draw_line(at, at + Vector2(-13, -up), Color("3b2a22"), 4)
			air.draw_line(at, at + Vector2(11, -up - 2), Color("3b2a22"), 4)
			air.draw_rect(Rect2(at + Vector2(-2, -2), Vector2(7, 4)), Color("3b2a22"))
			air.draw_circle(at + Vector2(0, 170), 5, Color(0.16, 0.05, 0.08, 0.16))


## Three small dots over people deep in conversation.
func _draw_bubbles() -> void:
	for v in folk:
		if v.state != "chat" or v == talking or fmod(clock + v.pace, 5.0) > 2.4:
			continue
		var at := (world.position + (v.position + Vector2(v.side * 8 if v.view == 2 else 0.0, -80)) * ZOOM).round()
		bubbles.draw_rect(Rect2(at + Vector2(-22, -20), Vector2(44, 24)), Color("24130d"))
		bubbles.draw_rect(Rect2(at + Vector2(-19, -17), Vector2(38, 18)), Color("fbeed0"))
		bubbles.draw_rect(Rect2(at + Vector2(-4, 4), Vector2(8, 5)), Color("24130d"))
		for k in 1 + int(fmod(clock * 3.0 + v.pace, 3.0)):
			bubbles.draw_rect(Rect2(at + Vector2(-13 + k * 10, -10), Vector2(6, 6)), Color("7d4a2a"))


# --- Signs and buttons ------------------------------------------------------

func _build_ui() -> void:
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pad.size = Vector2(1280, 720)
	pad.gui_input.connect(_on_pad)
	add_child(pad)
	bubbles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubbles.draw.connect(_draw_bubbles)
	add_child(bubbles)
	add_child(ui)
	var sign := lodge._board(ui, Rect2(12, 10, 330, 66), "frame")
	heading = lodge._text(sign, Rect2(14, 11, 204, 44), "", 20, Lodge.GOLD, Lodge.BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	change_button = lodge._press(sign, Rect2(220, 12, 96, 42), "Change", func():
		if not going and not climb and not inside:
			if Season.on:
				season.start()
			else:
				choice.open())
	var day := lodge._board(ui, Rect2(352, 14, 230, 54), "frame")
	menu_panel = day
	purse = lodge._text(day, Rect2(10, 14, 210, 30), "", 19, Lodge.GOLD, Lodge.BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	lodge._press(ui, Rect2(1010, 14, 150, 48), "Mandirigmas", func(): to_hall.emit(datu.id, "tree"))
	arena_button = lodge._press(ui, Rect2(1166, 14, 100, 48), "Arena", _today)
	out_button = lodge._press(ui, Rect2(890, 14, 114, 48), "Outside", pass_door.bind("out"))
	out_button.hide()
	prompt = lodge._board(ui, Rect2(190, 602, 900, 112))
	prompt_cloth = TextureRect.new()
	prompt_face = TextureRect.new()
	for t in [prompt_cloth, prompt_face]:
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.texture_filter = Lodge.SOFT
		t.position = Vector2(26, 21)
		t.size = Vector2(70, 70)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prompt.add_child(t)
	prompt_name = lodge._text(prompt, Rect2(26, 20, 400, 28), "", 22, Lodge.GOLD, Lodge.BOLD)
	prompt_words = lodge._text(prompt, Rect2(26, 46, 400, 46), "", 17)
	for k in 3:
		prompt_buttons.append(lodge._press(prompt, Rect2(0, 0, 142, 48), "", act.bind(k)))
	prompt.hide()
	for board: VillageBoard in [infirmary, choice, season]:
		board.village = self
		add_child(board)
	lodge.closed.connect(func():
		if season.visible and season.again.is_valid():
			season.again.call())
	veil.color = Color(0.09, 0.05, 0.03, 0)
	veil.size = Vector2(1280, 720)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
