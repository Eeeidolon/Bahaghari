"""The 54 mandirigmas and the 3 Datus everyone knows, in the new pieces.
One line each: build / face hair color [beard] [extras] / top skirt / cuff anklet armband / more."""
LOOKS = """
olive-rattan-blade-a|medium|sharp swept brown point|wrap two|trim trim -|
olive-rattan-blade-b|medium|broad curls brown|vest one|trim cloth -|
olive-rattan-spear-a|slim|young wild umber band=trim|vest two|trim trim -|
olive-rattan-spear-b|slim|soft braid chestnut ring|vest two|trim cloth trim|necklace=beads
olive-rattan-shield-a|slim|keen tail brown|wrap two|trim cloth -|
olive-rattan-shield-b|big|heavy bald grey full old|woven two|trim cloth -|
olive-rattan-skirmisher-a|slim|young wild chestnut ring|wrap leaf|trim trim gold|
olive-rattan-skirmisher-b|slim|calm wavy umber|wrap side|cream cloth -|mantle
olive-rattan-heavy-a|big|stern topknot umber short|vest one|cloth trim -|mantle,cape
olive-rattan-heavy-b|big|strong double umber hat=circlet ring|woven leaf|trim trim -|necklace=beads
olive-rattan-brawler-a|medium|wise cloud grey ring old|band side|cream cream -|
olive-rattan-brawler-b|big|stern crest brown|strap leaf|cream cream trim|necklace=beads
olive-rattan-staff-a|slim|lean topknot white long old|vest gown|trim trim -|mantle,cape
olive-rattan-staff-b|slim|calm bun chestnut hat=leaves|vest gown|trim trim -|necklace=beads
olive-rattan-archer-a|slim|bright bun chestnut ring|vest two|trim cloth -|
olive-rattan-archer-b|medium|stern topknot grey short old|vest side|trim cloth -|
olive-rattan-javelin-a|slim|soft braid brown|vest leaf|trim cloth -|mantle
olive-rattan-javelin-b|slim|young wild umber hat=salakot|wrap side|trim trim -|
datu-0|big|broad tail grey full old band=trim|woven two|trim trim gold|mantle,necklace=leaves
indigo-clay-blade-a|slim|keen bob umber|panel panel|earth earth -|
indigo-clay-blade-b|medium|strong tail brown ring|wrap robe|earth earth trim|mantle
indigo-clay-spear-a|slim|sharp swept brown point|vest short|earth earth -|
indigo-clay-spear-b|medium|broad wrap umber full|vest plain|earth earth earth|
indigo-clay-shield-a|big|heavy bald black short|sling plain|earth earth -|
indigo-clay-shield-b|slim|bright loop brown ring|vest panel|earth earth -|necklace=beads
indigo-clay-skirmisher-a|slim|young wild black|wrap plain|earth earth -|
indigo-clay-skirmisher-b|slim|soft bun brown ring|wrap plain|earth earth -|
indigo-clay-heavy-a|big|strong loop black ring|sling robe|earth earth -|
indigo-clay-heavy-b|big|stern cloud grey old|panel panel|earth earth -|
indigo-clay-brawler-a|big|heavy crop black|vest short|earth earth earth|
indigo-clay-brawler-b|medium|broad bald black mustache|strap short|earth earth -|
indigo-clay-staff-a|slim|calm fringe umber|panel gown|earth earth -|necklace=beads
indigo-clay-staff-b|medium|lean swept white long old|panel gown|earth earth -|mantle
indigo-clay-archer-a|medium|sharp crop umber hat=salakot|wrap plain|earth earth -|cape,mantle
indigo-clay-archer-b|slim|wise tail grey ring old|wrap panel|earth earth -|
indigo-clay-javelin-a|slim|young crop brown|vest short|earth earth -|
indigo-clay-javelin-b|medium|broad wrap black short|wrap plain|earth earth -|
datu-1|medium|lean long grey long old hat=circlet|panel gown|earth trim gold|mantle,cape
rust-sand-blade-a|medium|broad locs black|vest long|earth earth -|
rust-sand-blade-b|medium|strong wavy umber ring|band long|earth earth trim|
rust-sand-spear-a|slim|bright swept red|band points|earth earth -|mantle
rust-sand-spear-b|medium|stern cap umber full|vest short|earth earth earth|
rust-sand-shield-a|medium|calm bun chestnut ring|vest sun|earth earth -|mantle
rust-sand-shield-b|medium|keen braid white|vest long|earth earth -|necklace=beads
rust-sand-skirmisher-a|slim|sharp wild black|vest long|earth earth -|mantle,cape
rust-sand-skirmisher-b|medium|lean bald grey long old ring|cross short|earth earth -|
rust-sand-heavy-a|big|heavy bun umber full|strap sun|earth earth earth|
rust-sand-heavy-b|big|broad wrap black wrap=trim|cross long|earth earth -|mantle
rust-sand-brawler-a|medium|strong tail red ring|band short|cream earth -|
rust-sand-brawler-b|medium|keen loop brown ring|band short|cream earth -|
rust-sand-staff-a|medium|stern bald black|sling gown|earth earth -|mantle,cape,necklace=beads
rust-sand-staff-b|slim|soft braid umber|vest points|earth earth trim|
rust-sand-archer-a|slim|wise bun grey ring old|vest long|earth earth -|mantle
rust-sand-archer-b|slim|young half black band=trim|cross long|earth earth -|
rust-sand-javelin-a|slim|calm hood brown wrap=trim|vest long|earth earth -|cape
rust-sand-javelin-b|slim|young crop white|vest short|earth earth -|
datu-2|big|heavy wild grey full old band=trim|cross sun|earth earth gold|mantle,cape
"""
VILLAGES = ("olive-rattan", "indigo-clay", "rust-sand")
BEARDS = ("stubble", "short", "full", "long", "point", "mustache", "braid")
HEADS, PEOPLE = {}, {}
for line in LOOKS.strip().splitlines():
    who, build, face, clothes, wraps, more = line.split("|"); datu = who.startswith("datu")
    village = VILLAGES[int(who[-1])] if datu else who.rsplit("-", 2)[0]; style = ("shield", "spear", "blade")[int(who[-1])] if datu else who.split("-")[-2]
    f, hair, colour, *rest = face.split(); q = dict(f=f, hair=hair, colour=colour, old=None if hair == "crest" else False)
    for v in rest:
        if v in BEARDS: q["whiskers"] = v
        elif v in ("old", "ring"): q[v] = True
        else: q.__setitem__(*v.split("="))
    size = "heavy" if style == "heavy" else "big" if build == "big" else "even"
    HEADS.setdefault((village, size), []).append((who, q))
    top, skirt = clothes.split(); cuff, anklet, armband = wraps.split(); extra = dict(v.split("=") if "=" in v else (v, "1") for v in more.split(",") if v)
    PEOPLE[who] = {"faction": VILLAGES.index(village), "style": style, "build": build, "head": "known/" + who, "top": top, "skirt": skirt, "cuff": cuff, "anklet": anklet, "armband": armband if armband != "-" else "",
        "necklace": extra.get("necklace", ""), "mantle": "mantle" in extra, "cape": "cape" in extra}
