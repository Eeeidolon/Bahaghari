class_name People
extends RefCounted
## Everyone who was never drawn by hand: random mandirigmas. An id such as
## "new-1-blade-48213" (village, class, number) always gives the same person, so a save
## needs nothing else. How they look is mixed from the sprites of their village (Wardrobe).

const KEY := "dangal-prototype-people"
const CLASSES := ["blade", "spear", "shield", "skirmisher", "heavy", "brawler", "staff", "archer", "javelin"]
const BUILDS := { ## chance of a slim, a medium and a big body
	"heavy": [0, 0, 1], "shield": [2, 5, 3], "brawler": [0, 6, 4], "blade": [3, 7, 0], "javelin": [3, 7, 0],
	"spear": [7, 3, 0], "staff": [7, 3, 0], "archer": [7, 3, 0], "skirmisher": [7, 3, 0]}
const HERS := ["Amaya", "Analyn", "Banaag", "Bulan", "Dalaga", "Dayang", "Diwata", "Halina", "Hinahon", "Hiyas", "Ilaw", "Isla", "Kalinaw", "Kampupot", "Kislap", "Lawin", "Likha", "Liwanag", "Lualhati", "Luningas", "Magayon", "Maganda", "Mahalia", "Malinaw", "Marilag", "Marikit", "Marahuyo", "Mithi", "Musika", "Narra", "Ningning", "Paraluman", "Perlas", "Rikit", "Rosal", "Sampaga", "Sarimanok", "Silahis", "Tadhana", "Tanglaw", "Urduja", "Yakap", "Yumi", "Agnaya", "Alindog", "Alunsina", "Bai", "Dagta", "Daluyong", "Gunita", "Hagunoy", "Himig", "Ibon", "Kundiman", "Lakambal", "Ligaw", "Lila", "Mahinhin", "Malambing", "Maria", "Ola", "Panata", "Sayaw", "Sinag", "Tinig", "Ulap", "Wagas"]
const HIS := ["Abra", "Agila", "Alimpuyo", "Alitaptap", "Anino", "Apolaki", "Apoy", "Bagani", "Bagyo", "Balagtas", "Banoy", "Bato", "Bughaw", "Dagat", "Dangal", "Dimas", "Gapan", "Gatpuno", "Gubat", "Haribon", "Hangaway", "Ilog", "Isko", "Kabay", "Kagiting", "Kalayaan", "Kawal", "Laon", "Layag", "Ligtas", "Lubos", "Maliksi", "Matikas", "Makisig", "Pagari", "Palad", "Panday", "Puno", "Sandata", "Sangkay", "Sikat", "Sulong", "Tangkad", "Tarik", "Tibayan", "Tikboy", "Yantok", "Amianan", "Aringay", "Balangaw", "Bakal", "Buwaya", "Dagundong", "Dumagat", "Gabi", "Gitling", "Hukom", "Kidlaw", "Kulog", "Lawaan", "Limbas", "Malakas", "Ragasa", "Salakay", "Timawa", "Tigas", "Uwak"]
const NICK := ["the Quiet", "the Tall Tree", "Two Rivers", "the Late", "Stone Foot", "the Early Bird", "Long Shadow", "the Singer", "Seven Roofs", "the Grin", "Left Hand", "the Net", "Dry Season", "the Drum", "Half Moon", "the Anchor"]
## name, what is good, what is bad, [attribute up, attribute down], and what else changes:
## learn (experience), lost (experience from a lost fight), heal (days in bed), risk (of dying)
const TRAITS := {
	"hot": ["Hot-headed", "+1 Fierceness", "-1 Inner will", [2, 3], {}],
	"careful": ["Careful", "+1 Inner will", "-1 Fierceness", [3, 2], {}],
	"learner": ["Quick learner", "25% more experience", "-1 Strength", [-1, 4], {"learn": 1.25}],
	"proud": ["Proud", "+1 Strength", "learns half as much from a lost fight", [4, -1], {"lost": 0.5}],
	"nimble": ["Light on their feet", "+1 Agility", "-1 Strength", [1, 4], {}],
	"stubborn": ["Stubborn", "+1 Endurance", "-1 Agility", [5, 1], {}],
	"sharp": ["Sharp-eyed", "+1 Sharpness", "-1 Endurance", [0, 5], {}],
	"tough": ["Tough", "heals a day sooner", "15% less experience", [-1, -1], {"heal": -1, "learn": 0.85}],
	"lucky": ["Lucky", "less likely to die", "-1 Sharpness", [-1, 0], {"risk": 0.75}],
	"restless": ["Restless", "+1 Agility", "heals a day later", [1, -1], {"heal": 1}],
	"reckless": ["Reckless", "+1 Strength", "more likely to die", [4, -1], {"risk": 1.2}],
	"patient": ["Patient", "+1 Inner will", "-1 Agility", [3, 1], {}],
}
const HOMES := [["the fish ponds", "the rice terraces", "the lake", "the rattan woods", "the bird hills", "the old coconut grove"],
	["the clay pits", "the dye houses", "the river cliffs", "the kiln road", "the rain hills", "the lower forges"],
	["the dunes", "the salt flats", "the red cliffs", "the caravan road", "the dry riverbed", "the stone wells"]]
const BEFORE := ["mended nets", "carried water for the whole village", "herded carabaos", "carved bowls", "cut cane", "danced at feasts", "kept the night watch", "raised three younger siblings", "cooked for travelers", "climbed for coconuts", "beat the drums at every feast", "sold salt from door to door"]
const WHY := ["to repay an old kindness", "after losing a bet", "because nobody believed they could", "to see the arena once", "to send food home", "after a dream about the sun", "to follow an older friend", "because the harvest failed", "to earn a name of their own", "to make a grandmother proud"]

## The people who were drawn first, and still live in Quick Fight.
const KNOWN := {
	"olive-rattan-blade-a": "Lakan",
	"olive-rattan-blade-b": "Bayani",
	"olive-rattan-spear-a": "Alon",
	"olive-rattan-spear-b": "Dalisay",
	"olive-rattan-shield-a": "Mayumi",
	"olive-rattan-shield-b": "Dayo",
	"olive-rattan-skirmisher-a": "Hiraya",
	"olive-rattan-skirmisher-b": "Diwa",
	"indigo-clay-blade-a": "Bituin",
	"indigo-clay-blade-b": "Ligaya",
	"indigo-clay-spear-a": "Silak",
	"indigo-clay-spear-b": "Dakila",
	"indigo-clay-shield-a": "Isagani",
	"indigo-clay-shield-b": "Tala",
	"indigo-clay-skirmisher-a": "Ulan",
	"indigo-clay-skirmisher-b": "Sinta",
	"rust-sand-blade-a": "Amihan",
	"rust-sand-blade-b": "Lakambini",
	"rust-sand-spear-a": "Liway",
	"rust-sand-spear-b": "Kidlat",
	"rust-sand-shield-a": "Luningning",
	"rust-sand-shield-b": "Magiting",
	"rust-sand-skirmisher-a": "Alab",
	"rust-sand-skirmisher-b": "Habagat",
	"olive-rattan-heavy-a": "Matapang",
	"olive-rattan-heavy-b": "Malaya",
	"olive-rattan-brawler-a": "Tibay",
	"olive-rattan-brawler-b": "Lakas",
	"olive-rattan-staff-a": "Gabay",
	"olive-rattan-staff-b": "Dilag",
	"olive-rattan-archer-a": "Mutya",
	"olive-rattan-archer-b": "Tanod",
	"olive-rattan-javelin-a": "Sibol",
	"olive-rattan-javelin-b": "Bagwis",
	"indigo-clay-heavy-a": "Tagumpay",
	"indigo-clay-heavy-b": "Hamog",
	"indigo-clay-brawler-a": "Agimat",
	"indigo-clay-brawler-b": "Kalasag",
	"indigo-clay-staff-a": "Himala",
	"indigo-clay-staff-b": "Pantas",
	"indigo-clay-archer-a": "Mayari",
	"indigo-clay-archer-b": "Hangin",
	"indigo-clay-javelin-a": "Dalit",
	"indigo-clay-javelin-b": "Sidlak",
	"rust-sand-heavy-a": "Bulkan",
	"rust-sand-heavy-b": "Araw",
	"rust-sand-brawler-a": "Alipato",
	"rust-sand-brawler-b": "Siklab",
	"rust-sand-staff-a": "Ginto",
	"rust-sand-staff-b": "Bathaluman",
	"rust-sand-archer-a": "Sibat",
	"rust-sand-archer-b": "Hagibis",
	"rust-sand-javelin-a": "Lagablab",
	"rust-sand-javelin-b": "Buhawi",
	"datu-0": "Datu Agos",
	"datu-1": "Datu Sinag",
	"datu-2": "Datu Talim",
}

## Set aside for now: only the 54 known mandirigmas and the three Datus fight. Turning this on
## brings random people back to Quick Fight and the campaign.
static var random := false

static var known := {} ## id -> everything about them
static var favorites := [] ## kept for Quick Fight
static var names := KNOWN.duplicate() ## id -> name, shared with everyone who shows names


static func is_new(id: String) -> bool:
	return id.begins_with("new-")


static func exists(id: Variant) -> bool:
	if not id is String:
		return false
	Fighter.open()
	if id in Fighter.data.order:
		return true
	return random and named(id)


static func named(id: String) -> bool:
	var p: PackedStringArray = id.split("-")
	return p.size() == 4 and p[0] == "new" and p[1] in ["0", "1", "2"] and p[2] in CLASSES and p[3].is_valid_int() and int(p[3]) >= 0 and str(int(p[3])) == p[3]


static func village(id: String) -> int:
	return int(id.split("-")[1]) if is_new(id) else Fighter.data.order.find(id) / 19


## Whose head, body, legs and weapon someone random has.
static func look(id: String) -> Dictionary:
	return of(id).look


static func trait_of(id: String) -> Array:
	return TRAITS[of(id).trait] if is_new(id) else []


## What someone's trait changes, or `usual`.
static func effect(id: String, what: String, usual: float) -> float:
	return float(TRAITS[of(id).trait][4].get(what, usual)) if is_new(id) else usual


## Someone nobody has met yet. `not_these` are names and faces already taken.
static func someone(faction: int, style: String, dice: Callable, not_these: Array = []) -> String:
	var taken := not_these.filter(func(id): return is_new(id)).map(func(id): return of(id))
	var id := ""
	for k in 60:
		id = "new-%d-%s-%d" % [faction, style, int(dice.call() * 1000000)]
		var one := of(id)
		if not taken.any(func(t): return t.first == one.first or t.look.head == one.look.head) and not one.first in names_of_known():
			return id
	return id


static func names_of_known() -> Array:
	return KNOWN.values()


static func of(id: String) -> Dictionary:
	if known.has(id):
		return known[id]
	Fighter.open()
	var p := id.split("-")
	var faction := int(p[1])
	var style := p[2]
	var r := RandomNumberGenerator.new()
	r.seed = hash("face " + id)
	var pick := func(list: Array) -> Variant: return list[r.randi() % list.size()]
	var one := {"trait": pick.call(TRAITS.keys())}
	known[id] = one # Tribe asks for the trait
	# Strong and enduring people are more often big, agile ones slim.
	var own := Tribe.born(id, style, false)
	var base: Array = BoutSim.PROFILES[style]
	var strong: int = own[4] + own[5] - base[4] - base[5]
	var quick: int = own[1] - base[1]
	var odds: Array = BUILDS[style].duplicate()
	odds[2] *= 1.0 + 0.6 * maxi(strong, 0)
	odds[0] *= 1.0 + 0.6 * maxi(quick, 0)
	var roll: float = r.randf() * (odds[0] + odds[1] + odds[2])
	var build: String = "slim" if roll < odds[0] else "medium" if roll < odds[0] + odds[1] else "big"
	var home: Array = Fighter.data.order.filter(func(who): return who.begins_with(Wardrobe.VILLAGES[faction]))
	var kind := func(who: String) -> String: return who.split("-")[2]
	var bodies: Array = home.filter(func(who): return (kind.call(who) == "heavy") == (style == "heavy"))
	var fitting := bodies.filter(func(who): return (who in Wardrobe.BIG) == (build == "big"))
	if fitting.is_empty(): # nobody big in this village but the Heavy Fighters
		fitting = bodies
	var body: String = pick.call(fitting)
	build = "big" if body in Wardrobe.BIG else "medium" if build == "big" else build
	var woman: bool = body in Wardrobe.WOMEN
	var head: String = pick.call(home.filter(func(who): return who != body and (who in Wardrobe.WOMEN) == woman and not ((style == "archer" or body == "olive-rattan-heavy-a") and who in Wardrobe.HATS)))
	var legs: String = pick.call(bodies.filter(func(who): return who != body or bodies.size() < 3))
	var arms := "%s-%s-%s" % [Wardrobe.VILLAGES[faction], style, pick.call(["a", "b"])]
	if style == "brawler" and Poses.way_of(id, style).ends_with("hawk"): # the large gloves would hide a face behind a high guard
		arms = arms.left(-1) + "b"
	# Fighting gloves only for a Brawler.
	var fore: String = arms if style == "brawler" else body if kind.call(body) != "brawler" else pick.call(bodies.filter(func(who): return kind.call(who) != "brawler"))
	var step: float = r.randf_range(-0.02, 0.03) if style == "heavy" else [-0.04, 0.0, 0.04][r.randi() % 3] + r.randf_range(-0.008, 0.008)
	one["look"] = {"faction": faction, "style": style, "build": build, "head": head, "body": body, "legs": legs, "arms": arms, "fore": fore,
		"grow": 1.1 if body in Wardrobe.BIG and not head in Wardrobe.BIG else 1.0, "tall": snappedf(Wardrobe.TALL[style] + step, 0.001)}
	one["woman"] = woman
	one["first"] = pick.call(HERS if woman else HIS)
	one["name"] = one.first + (" " + pick.call(NICK) if r.randf() < 0.18 else "")
	one["story"] = "Grew up near %s, %s, and came to fight %s." % [pick.call(HOMES[faction]), pick.call(BEFORE), pick.call(WHY)]
	names[id] = one.first # short, so that it fits everywhere; the whole name is on their own page
	return one


## Up to ten people kept for Quick Fight.
static func keep(id: String, yes: bool) -> void:
	favorites.erase(id)
	if yes:
		favorites.append(id)
		favorites = favorites.slice(-10)
	save()


static func save() -> void:
	if Tribe.saving:
		Tribe.put(KEY, JSON.stringify({"favorites": favorites}))


static func restore() -> void:
	var words = Tribe.take(KEY)
	var was = JSON.parse_string(words) if words else null
	if was is Dictionary:
		if was.get("favorites") is Array:
			favorites = was.favorites.filter(func(id): return exists(id) and is_new(id)).slice(-10)
	for id in favorites:
		of(id)


## A campaign saved with random people goes on with known ones: of the same village, and of the
## same class while there is one left. What was saved before is kept under another name.
static func settle() -> void:
	if random or not Tribe.saving:
		return
	Fighter.open()
	for key in [Tribe.KEY, Care.KEY]: # Quick Fight forgets its random people, but nothing is lost
		var kept = Tribe.take(key)
		if kept and kept.contains('"new-') and not Tribe.take(key + "-with-random"):
			Tribe.put(key + "-with-random", kept)
	var keys := [Season.KEY, Tribe.KEY + "-season", Care.KEY + "-season"]
	var words := keys.map(func(key): return Tribe.take(key))
	var was = JSON.parse_string(words[0]) if words[0] else null
	if not was is Dictionary or not words[0].contains('"new-'):
		return
	var place := {} ## id -> who stands in; those who live come first
	var used: Array = Fighter.data.order.filter(func(id): return words[0].contains('"%s"' % id))
	var find := RegEx.create_from_string('"(new-[0-2]-[a-z]+-[0-9]+)"')
	for part in [was.get("team"), was.get("rivals"), was.get("guest"), was]:
		for m in find.search_all(JSON.stringify(part)):
			var id: String = m.get_string(1)
			if place.has(id) or not named(id):
				continue
			var home: Array = Fighter.data.order.filter(func(one): return not one.begins_with("datu") and Lodge.faction_of(one) == village(id))
			var alike := home.filter(func(one): return Tribe.kind(one) == Tribe.kind(id))
			for some in [alike.filter(func(one): return not one in used), home.filter(func(one): return not one in used), alike]:
				if some:
					place[id] = some[0]
					break
			used.append(place[id])
	for k in 3:
		if words[k]:
			Tribe.put(keys[k] + "-with-random", words[k])
			var now: String = words[k]
			for id in place:
				now = now.replace('"%s"' % id, '"%s"' % place[id])
				if k == 0: # and in the news
					now = RegEx.create_from_string("\\b%s\\b" % of(id).first).sub(now, KNOWN[place[id]], true)
			Tribe.put(keys[k], now)


## Knows everyone a saved game speaks of, however deep they are in it.
static func meet(value: Variant) -> void:
	if value is String:
		if value.begins_with("new-") and exists(value):
			of(value)
	elif value is Array:
		value.map(meet)
	elif value is Dictionary:
		value.keys().map(meet)
		value.values().map(meet)
