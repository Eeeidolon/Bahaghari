# Change history

## 2026-12-26 — Godot prototype: main menu and team battles

- The game opens with a main menu: Campaign, Quick Battle and, smaller, the Free Village (the former Quick Fight, with its levels, gold and injuries kept).
- Quick Battle is a board of its own: one against one up to five against five, everyone's level, either village, and any mandirigma or Datu by a tap, each with health and damage. It replaces "Watch a battle", and still nothing is earned, lost or saved.
- Team battles use the same blows, skills and talents as duels. Fighters go for the nearest opponent who is not yet surrounded, those in front keep bows and javelins safe, everyone gets their turn, spent arrows are fetched, and a Datu's call reaches friends nearby. Damage is slightly adjusted per class for team battles only.
- Both teams stand along the top with faces and health; in the arena everyone has a ring in their team's color and a small health bar.
- Fixed: preparing opponents above level 8 failed while no campaign had been started.
- Validation: duel parity with the live game (8,100 bouts, none differ), class balance over thousands of team battles (47 to 56 percent in three against three), 80 team battles checked step by step, quick battle flow with saved games compared, all three seasons through their screens, fight-screen overlap checks, and the packed page in Chromium.

## 2026-12-26 — Godot prototype: watch a battle

- The first page offers "Watch a battle": straight to the arena with two random mandirigmas or Datus of the same level, from 1 to 8. Either can be changed, another pair takes one tap, and afterwards there is another battle, a rematch or a replay.
- Nothing is won, lost or written down while watching: Quick Fight and the campaign stay exactly as they were.
- Validation: a saved game compared before and after watching, the comparison and fighter picker, all seasons through their screens, fight-screen overlap checks, and the packed page in Chromium.

## 2026-12-26 — Godot prototype: different damage, face to face, and a new fight screen

- Damage differs clearly by class. A usual hit is now about 2 for a Skirmisher, 3 for Brawler and Staff, 4 for Shield, 5 for Spear, 6 for Blade and 9 for Heavy. Light weapons strike more often and heavy ones less, so every class still wins about half of its fights. A point of Lakas adds 7.5% damage (was 5.5%).
- Fractions of damage carry over to the next hit, so bonuses count for small hits too. Carabao Hide and its kin take 8% off every hit instead of 1 off every third.
- Brawlers and Skirmishers meet arrows and javelins better, and arrows strike Heavies harder, so no matchup is hopeless.
- Before every fight both mandirigmas are shown side by side: attributes, health, damage, attack speed, chance to land, equipment, talents and condition; in a campaign also the outlook and the risk of death, before anyone is sent. Rivals are shown exactly as they will fight.
- The fight screen has carved name plates with class, health in the village's colour, the class skill and whether it is used, and arrows or javelins left. Messages stand on a dark strip, damage numbers are solid and grow with the blow, and buttons not needed during a fight wait until its end. A hard blow no longer shakes the view past the arena's edge.
- Validation: parity with the live rules (8,100 bouts), every class against every other, shown numbers against simulated fights, 120 simulated campaigns, all seasons through their screens, fight-screen overlap checks for every fighter, and the packed page in Chromium.

## 2026-12-26 — Godot prototype: more experience every day

- Every mandirigma gains 5 experience a day instead of 2, and each training yard improvement adds 2 for everyone instead of 1. The chosen one still gains 16 on a day of training.
- Validation: daily plan and season rules, simulated years, the seasons played through their screens, and the packed page in Chromium.

## 2026-12-26 — Godot prototype: a day has room for everything

- Every campaign day now has everything in it: all mandirigmas gain experience, the farm gives food, the village eats, the hurt heal, and one challenge can be answered. The player says what gets the most effort, and that brings clearly more: 16 experience for one chosen mandirigma, 3 to 4 food more from the farm in dry weather, healing twice as fast, or 10 gold and 8 experience more from a fight.
- The player chooses who gains the most from training, on the day's page or at the training yard. Choosing does not end the day and is remembered.
- The training yard can be improved twice, for 60 and 120 gold: 4 more experience for the chosen one and 1 more for everyone each time.
- "Begin the day" leads to a page that sums up the plan, food and warnings, and asks whether to proceed. A challenge can be changed or called off until then.
- Food matters in every season: 2 a night, 3 with five mandirigmas. A great feast needs 12 food (was 6), and 40 baskets stand in the harvest field (was 14).
- Saved campaigns go on and get the new things.
- Validation: tests of the daily plan, the yard and older saves; simulated years by four kinds of player; the seasons played through their screens without overlaps; villages, injuries, saves and fights; the packed page in Chromium.

## 2026-12-25 — Godot prototype: larger Heavy Fighters

- The six Heavy Fighters stand clearly above everyone else, in the arena and in the village. Their sprites are not equally tall, so each has a size of its own (`Wardrobe.HEAVIES`). Everyone else is unchanged, and so are the rules.
- Validation: 93 full fights, 8,100 bouts equal to the live rules, 1,620 screen moments without overlaps, all villages and season screens, and the packed page in Chromium.

## 2026-12-25 — Godot prototype: back to the known mandirigmas

- Random mandirigmas are set aside. Quick Fight and the campaign use only the 54 known mandirigmas and the three Datus, with their looks, sizes and stances from before the big changes.
- The River and Hawk movements are set aside with them; everyone moves as at first.
- Death, tiers, the smith and heirlooms stay. In the campaign the fallen do not come back while anyone else from their village is left.
- A campaign saved with random people goes on with known ones of the same village, and of the same class while one is free. Levels, talents and wounds stay, and a copy of the old save is kept.
- Validation: all 57 are pixel for pixel as in the version before the changes, in four poses, except one Skirmisher dodge with a later fix; 30 saved campaigns carried over; 93 full fights; 8,100 bouts equal to the live rules; villages, seasons, screens, injuries and simulated campaigns; the packed page in Chromium.

## 2026-12-25 — Godot prototype: random mandirigmas in the original art

- The 54 mandirigmas and three Datus are again the ones cut from the original sprites. Everything painted by code is removed, and so is the button that switched between the two.
- A random mandirigma is mixed only from cut sprites of their own village: the head of one, the body, legs and weapon of others. The same mix is used in the arena, in the village and for the portrait. A big body gets a large head, Heavy Fighters stay clearly larger, only Brawlers wear fighting gloves, and archers wear no wide hats.
- Three ways of moving, names, traits, stories, the smith and heirlooms stay. Equipment tiers still count in a fight but are not visible for now. A random mandirigma saved earlier may have another name and face.
- Brawlers who move like the Hawk hold their guard a little lower, so that it no longer hides the face.
- Validation: 93 full fights without a problem; 8,100 bouts equal to the live rules; hands stay on every weapon; body parts of 57 known and 54 random people; life in all three villages, season and fight screens, portraits, injuries, talents and simulated campaigns; the packed page in Chromium.

## 2026-12-25 — Godot prototype: three ways of moving

- Each of the nine classes now has three full sets of movements: Mountain (the set until now, upright and steady), River (low and circling) and Hawk (tall and sudden). Each has its own guard, attacks, blocks, dodges, hits, fall and victory. A way changes only what is seen, never who wins.
- The 54 mandirigmas share the ways evenly within each class, and random mandirigmas get one of the three by chance. Their page tells which one, beside their attacks.
- A Skirmisher's fists no longer hide each other, and nobody crosses the arena faster than a sprint before a blow.
- Validation: hands stay on every weapon in all 27 sets on small and big bodies; no missing or floating part on 57 known and 108 random people; 93 full fights without a problem; 8,100 bouts equal to the live rules.

## 2026-12-25 — Godot prototype: random mandirigmas and earned equipment

- Every mandirigma in the campaign is now a new person with a Filipino name, a good and a bad trait and a line of story. Names are not repeated within a campaign, at most two of the six to choose from are big, your own people never leave without your choice, and every rival village gains one new rival a year.
- Quick Fight has a "Random mandirigma" button and keeps up to ten favorites.
- Weapons, armor and shields come in Plain, Fine, Master and Heirloom. Points only allow a tier. The smith makes Fine work for gold and Master work for more gold and good iron. Heirlooms are never sold: they are earned, at most one a year, get a name of their own and stay in the village when their owner dies.
- Full Heirloom equipment wins about 59 of 100 otherwise even fights against Plain.

## 2026-12-25 — Godot prototype: every mandirigma from new pieces

- The 54 mandirigmas and the three Datus are painted from new shared pieces that fit every body, with the old sprites only as reference for the art style. A button in the picker brings the old versions back.
- Olive Rattan, Indigo Clay and Rust Sand each have a pack of their own: colors, clothes, patterns, weapons, shields and armor in four tiers. A new village can be added as another pack.
- Heavy Fighters are clearly larger with larger heads; everyone else differs a little in height.

## 2026-12-25 — Godot prototype: life, death and slower tiers

- In the campaign whoever falls in a lost fight may die. The chance starts at 50% in a first fight, gets smaller with every fight and never goes below 5%. It is shown for everyone before they are sent. Rivals follow the same rule. A Datu never dies, and nobody dies in Quick Fight or by losing on points.
- Some challenges are to the death: 80% for a beginner and 50% for a veteran, for twice the honor and 30 gold more. Saying no to one is always free.
- The dead get a farewell and a place among those we remember. A newcomer, a little below the others, takes the place when fewer than three are left. A village minds when one of its own dies, unless the fight was agreed to be to the death.
- Who would not get up again is decided when the fight is agreed and written down, so the fall on screen, a replay and a reopened page always agree.
- The tiers of the skill tree open after 0, 5, 11 and 17 points instead of 0, 3, 7 and 11. Skills already learned are kept.
- Validation: 64 simulated campaigns of two years, about 2.5 deaths a year, no campaign got stuck; rules, damaged saves, screens of all three villages, talents, injuries, 85 full fights and parity with the live rules.

## 2026-12-25 — Godot prototype: a color card for every village

- The new Olive Rattan people stood out by their green. `tools/village_colors.py` now measures the cloth and trim colors of today's fighters and writes a card for each village; `tools/make_layers.py` paints village cloth from that card alone, in the two shades the real cloth has, and keeps brown for leather.
- A new person whose cloth is outside what the village wears now is refused and made again.
- The cards for Indigo Clay and Rust Sand are measured. Their own clothes, patterns and weapons are still to be drawn. Nothing in the game has changed.
- Validation: 720 random people, 0 outside the card, 0 loose pieces, gaps or broken build rules.

## 2026-12-25 — Godot prototype: mandirigmas from layers, look trial

- `tools/make_layers.py` puts new Olive Rattan mandirigmas together from pieces: ten faces, thirteen ways to wear hair, beards, a hat and headbands from the existing art, and newly painted clothes, blades, axes and shields in the same colors and pixel size. Three builds share the joints and movements; big bodies get bigger heads and necks. New Heavy Fighters stand about a sixth taller than the others, who differ a little from each other, also within a class.
- Rules keep the pieces sensible: who can be big, no brimmed hats or long beards in the way of a bow.
- This is a trial. No fighter in the game has changed, and nothing new appears in it yet. The plan is in `ROADMAP.md`.
- Validation: 720 random people of all nine classes, all different, no loose pieces, gaps or broken build rules; hands stay on long weapons in every move; body parts checked through every move for twelve people of all builds; the current fighters' pieces come out exactly as before (10 of 57 compared); 171 full fights with the current fighters, 0 problems.

## 2026-12-25 — Godot prototype: Tag-ani, the harvest, and a new year

- The campaign has its third season. Finished Tag-ulan saves continue into it with team, food, gold, friends and grudges.
- The harvest: 14 baskets of rice stand in the field, and what is still out on day nine is lost. Friends send hands. Rice can be sold, sent to a village to mend a grudge, or kept for the last table. Nobody goes hungry, and fights pay double gold.
- Stake your honor before a fight: a win counts twice, a loss costs as much. A traveling smith improves one thing for each mandirigma and the Datu, for good. Someone you boasted over comes back for revenge, someone you helped comes to help. Three small stories.
- The Datu starts the season at the level of your best mandirigma and can train.
- Day nine, Datu against Datu: the two most honored villages meet, and two mandirigmas beside each Datu lend a strength of their class. The third village opens the evening, then chooses whom to stand beside and shares the honor.
- Four endings, from winning or losing the last fight and from whether people like you. The page says what led there and what became of everyone.
- A new year: levels, talents, team, beds and the smith's work stay, honor starts again, the others are stronger, a team can have eight, and a cloth in the village and people's greetings remember the last year.
- Every morning tells how much rice is left, who would meet in the last fight, how people see you, and in time whether the Datu is ready.
- Golden fields that empty row by row, sheaves by the houses, golden days, lanterns, fireflies and flags on the last evening, a fuller arena, petals for the winner, and drums made by `tools/make_drum_sound.py`.
- Quick Fight, the rules of a fight and the live game are unchanged.
- Validation: `tests/season.gd` (rules, damaged and older saves, 108 campaigns of six seasons each, none stuck, and every day of them loads again), `tests/season_screens.gd` through all three seasons with all villages, as first, second and third village and with eight mandirigmas, 0 problems; village life, healing, hall, talents, fight screens, 171 full fights and 8,100 bouts equal to the live rules; an older save continued into the harvest in a browser. How the drums sound was not judged by ear.

## 2026-12-25 — Godot prototype: Tag-ulan polish

- Heavy rain now looks like mud: soaked earth and footprints that slowly fade in the arena, drops that break on the ground, rounder puddles, and lit lanterns over a dark village.
- People talk about the rain. The elder tells tomorrow's weather and what to do about it, the fisher tells what the river gives, and mandirigmas say how they feel about mud or hunger.
- More of what matters is told in time: tomorrow's weather in the village's top strip, your best fighters against each messenger, who stands firm or slips when a mud fight begins, how many nights the food lasts after giving some away, and the result of an answer first on the morning page.
- Unspent talent points are named as the reason a fight looks risky.
- Rain sounds softer and less like static, and thunder can be heard on small speakers.
- The rules, balance and saves of Tag-ulan are unchanged. The live game is unchanged.
- Validation: season rules, both seasons by their buttons with all three villages and with six fighters, village life, healing, fight screens, 171 full fights and 8,100 bouts equal to the live rules, 0 problems; an older save continued in a browser.

## 2026-12-25 — Godot prototype: Tag-ulan, the campaign's rain season

- Tagtanim now leads into Tag-ulan: eight days and a feast in the rain. Team, food, honor, friends, grudges and finished Tagtanim saves carry over.
- Weather: drizzle, heavy rain or storm, with tomorrow's told every morning. Heavy rain makes mud, where Shield, Heavy and Staff Fighters stand firm, Skirmishers and Brawlers dodge less and Archers miss more. Nobody fights, fishes or farms in a storm.
- Food: the village eats every night (more with five mandirigmas). Fishing is a new thing to do, and traders sell food for gold. Hungry people fight weaker and beds stop helping; nobody dies.
- Storms bring a problem with two answers (a rival's lost food, the Healing House roof, travelers at night, a flooding field). Two small stories change the mandirigma they are about, and a beaten rival you helped can ask to join. A team can have six.
- The feast is a shared table: choose how much food to give, fight once in the mud, and the winner says who eats first.
- The game tells what matters: a "How it works" page for each season, "Before you choose" every morning with urgent things first in orange, a reason on every choice that is closed, what each answer costs, and "Good chance", "Even fight" or "Risky" for each fighter against each challenger.
- Rain, puddles, darker skies and soft lightning over the village and arena, muddy splashes under the fighters, people hurrying home, and generated rain and thunder sounds that follow the Sound button.
- Tag-ani is not built yet. Fights outside the campaign and the live game are unchanged.
- Validation: `tests/season.gd` (rules, old and damaged saves, 720 whole seasons, none stuck; fights called good, even and risky were won about 69%, 50% and 24% of the time), `tests/season_screens.gd` with all three villages and with six fighters, 0 problems; village life, healing, hall, talents and fight screens; 171 full fights; 8,100 bouts still equal to the live rules; an older Tagtanim save continued into the rain in a browser.

## 2026-12-25 — Godot prototype: Tagtanim, the campaign's first season

- The prototype opens with a choice: the new campaign "Three Seasons, One Honor", or Quick Fight as before. The campaign keeps its own levels, gold, beds and injuries, so Quick Fight's stay as they were.
- Choose one of three villages (Olive Rattan farms better, Indigo Clay heals faster, Rust Sand earns more), then three of six mandirigmas. Everyone starts at level 1.
- Eight days with one thing to do on each: answer a challenge, train, work the farm, or rest. Messengers wait up to three days with an easy, even or hard fight. The first no is free, later ones cost honor.
- After a win, help the loser up (honor and a friendlier village) or boast (gold and a grudge). Friends send food or a healer, grudges bring harder challengers worth more honor. Once a season the Datu can fight in someone's place.
- With enough honor someone comes to join. The season ends with a feast: the two rivals' fighters meet and the winner faces yours, then the villages are ranked.
- The campaign village has ordinary people: a weaver, a fisher, a potter, an elder and two children, built from the live game's full-size villager drawings. More of them come as honor grows.
- Tag-ulan and Tag-ani are not built yet. The live game is unchanged.
- Validation: new `tests/season.gd` (rules, separate and damaged saves, 480 whole seasons, none stuck) and `tests/season_screens.gd` (seasons played by their buttons with all three villages, 0 problems); village life, healing, hall, talents and fight screens; 171 full fights; 8,100 bouts still equal to the live rules; first day played, reloaded in the middle of a fight and finished in a browser.

## 2026-12-25 — Godot prototype: choose your faction from the village

- A Change button beside the village's name opens a board with the three factions, their Datus, beds and hurt. Choosing one goes straight to its village and puts its fighter on the left side.
- The choice is saved. A random pair now keeps your faction on the left and brings a rival for the right.
- Two people walking side by side through a narrow place no longer stay on top of each other.
- The live game is unchanged.
- Validation: village life in seven runs over all three factions with every change of faction, saving and damaged saves, hall and fight screen checks, and the choice made and reloaded in a browser.

## 2026-12-25 — Godot prototype: Indigo Clay and Rust Sand villages

- Indigo Clay and Rust Sand each get their own small one-screen village, built from the live game's pictures of them, in place of Olive's houses and banners. Indigo has a stream and bridge, a rice field and a round stone yard; Rust has its sun gate, sun stones and a larger farm.
- Everything Olive's village had works in both: walking in through the doors, beds and healing, the practice yard, the garden tender, village talk and the gate to the arena.
- Doors, gate, garden and walkways are now kept with each village's map. Olive's pictures are unchanged.
- The live game is unchanged.
- Validation: village life with all three factions, 0 problems (every sign, both doors by keys and by tap, talk with everyone, beds, the gate); hall, healing and fight screen checks; both new villages visited in a browser.

## 2026-12-25 — Godot prototype: working beds and healing

- Fights now leave injuries, by the live game's rules: a serious one keeps a mandirigma out of the arena, a light one makes them fight a little weaker. Each fight pays gold (16 when the left side wins, 6 when it loses) and ends the day. Nobody dies in the prototype, and Datus do not get injured.
- Each village starts with one healing bed and can buy up to four (20, 40 and 60 gold). Only the beds a village owns stand in the Healing House, patients sleep in them, and up to two more wait beside them.
- The healer shows who is hurt and for how long, gives a bed to whoever you choose, adds beds, and lets the village rest until tomorrow.
- Seriously hurt fighters cannot be picked; a clan mate steps in for them. The village shows the day and the gold, and days, gold, beds and injuries are saved.
- A light injury costs 5% here instead of the live 14%, which won almost no even fights in the prototype.
- The live game is unchanged.
- Validation: new `tests/care.gd` (rules, saving, damaged saves), village life with all three factions and full beds, fight screen checks with hurt fighters, 171 full fights, 8,100 bouts still equal to the live rules, and the healing loop played in a browser.

## 2026-12-25 — Godot prototype: walk in through the doors

- Walking up to the steps of the Healing House or the Gathering Place is enough: the Datu climbs them and goes in through the door, and comes back down them on leaving. Tapping anywhere on the house does the same. Walking under the Arena Gate leads to the arena.
- Validation: `tests/village.gd` for all three factions, now with both doors by keyboard and by tap, the way back down and the gate, 0 problems; `tests/lodge.gd` checked; both ways into the Healing House and out again played in a browser without errors.

## 2026-12-25 — Godot prototype: open houses and redrawn villagers

- The Healing House and the Gathering Place can be entered, each with the live game's rooms for all three factions. The healer and the storyteller are in; the last fight's loser rests with one and its winner boasts at the other.
- Everyone in the village is rebuilt from their full-size live art: 57 mandirigmas and Datus, healer, storyteller and garden tender. No more flipping between walk pictures: legs swing from the hip and bend at the knee, feet roll from heel to toe and stay planted, arms, hair and capes follow, at every frame. Staffs and spears are whole in every view.
- People are drawn 1.7 times larger indoors, in proportion to beds, tables and doors, and keep more distance when talking.
- The single page went from 32.8 to 27.7 MB. `tools/export_rooms.cjs`, `tools/make_walkers.py`.
- Validation: `tests/village.gd` for all three factions (now also into both houses, a word with everyone, and out) 0 problems; `tests/walk.gd` 60 walks drawn, planted feet slide 0; `tests/hud.gd` 1,652 moments, 0 problems; `tests/lodge.gd` checked; browser build at desktop and phone size without errors. Before the redraw: rules parity 8,100 bouts, 0 differ; soak runs 0 problems.

## 2026-12-25 — Godot prototype: a small village to walk in

- The prototype now opens in one small village that fits on a single screen: Healing House, Gathering Place, Training Yard, garden and Arena Gate, rebuilt closer together from the live game's Olive Rattan pictures (tools/export_village.cjs).
- You walk as the Datu of whoever fights on the left, with the keys or by tapping the ground, a person or a building's sign. Mandirigmas of that faction stroll, stop to chat and talk to you; two practise on targets with their arena moves; the garden tender works the rows. Water, tree, butterflies and leaves move.
- From the village: fight in the arena, send a mandirigma you meet, or open the Mandirigmas hall. The arena has a Village button. The Healing House, Gathering Place and garden only have words for now.
- Everyone's walk was smoothed from the live village sheets (tools/make_walkers.py): steady heads, steps with both feet, in-between poses, and a standing pose.
- The Showing: new/old button is gone; the old pictures stay in the folder but are left out of the web page.
- The live game is unchanged.
- Validation: tests/village.gd with all three factions (every place and person reached, nobody stuck, overlapping or inside walls, nothing overlaps on screen); hud.gd, lodge.gd and tribe.gd pass; 8,100 live-rule bouts match; full fights at 60 fps with no problems; web export opened in Chromium at desktop and phone sizes.

## 2026-12-25 — Godot prototype: softer javelins, and more of them

- A thrown javelin now does about 10 damage (17 to 19 before), still more than an arrow's 7 to 8. Javelin Fighters carry five instead of three and throw faster, so they live by throwing. All the spare ones show on the back.
- Validation: tests/balance.gd, tribe.gd, lodge.gd and hud.gd; 8,100 live-rule bouts match with no difference; 171 full fights at 60 fps with no problems; web export opened in Chromium at desktop and phone sizes.

## 2026-12-25 — Godot prototype: classes with really different attributes

- Every class has its own 30 points from 1 to 10 (BoutSim.PROFILES), with clear strengths and weaknesses, in place of 18 points from 0 to 5. Each fighter still differs a little from the class.
- The points now decide health, damage, dodging, blocking, landing hits and combos, by one rule for everyone. Before, those came from separate class numbers and Talas gave every class the same chance to hit. Attack speed and reach still belong to the class.
- Each class's weapon strength (WEIGHT) was tuned so that all nine stay even. Arrows that get past a Shield Fighter's shield hit 30% harder.
- One shot may now take up to 70% of full health (60% before), so javelin skills are not wasted.
- The fighter's page names the two attributes the class leads in, and its beads fit past 10 points.
- The live game's rules are unchanged (BoutSim.live).
- Validation: tests/balance.gd puts all classes between 47% and 52% wins (44% to 57% before); 8,100 live-rule bouts match with no difference; 171 full fights at 60 fps with no problems; tests/tribe.gd, lodge.gd and hud.gd pass; web export opened in Chromium at desktop and phone sizes.

## 2026-12-25 — Godot prototype: light arrows, heavy javelins

- An arrow now takes about 10 health and a thrown javelin about 20; before they were close together (13.5 and 15). Archers draw faster to make up for it, Javelin Fighters draw a little slower and are weaker when caught.
- For Archers and Javelin Fighters, Bagsik also adds 4% to the damage of a shot for each point.
- One shot never takes more than 60% of the target's full health.
- Validation: tests/balance.gd, tests/tribe.gd, lodge.gd and hud.gd; 8,100 live-rule bouts match with no difference; 171 full fights at 60 fps with no problems; web export opened in Chromium at desktop and phone sizes.

## 2026-12-25 — Godot prototype: weak archers up close, attributes in plain numbers

- Archers and Javelin Fighters hit softly at close range and dodge and block less there, and nobody can draw or throw within reach of the opponent's sword or spear. A shove or thrust that lands opens a step back for the next shot. Their shots are stronger to make up for it: arrows now give about 80% of an Archer's damage and throws about 70% of a Javelin Fighter's (throws were under 20%).
- Spears and blades knock some shots aside, and Archers sidestep some.
- Bagsik also makes bows and javelins draw faster. Tatag gives 3.5% health a point instead of 2.5%.
- The fighter's page shows what each attribute comes to (health, damage, chances), and the talent tree shows it before and after the next point.
- These rules are the prototype's own; the live game is unchanged and BoutSim.live still plays by its rules.
- Validation: tests/balance.gd (new) puts all nine classes between 45% and 60% wins (40% to 72% before); 8,100 live-rule bouts match with no difference; 171 full fights at 60 fps with no problems; tests/tribe.gd, lodge.gd and hud.gd pass; web export opened in Chromium at desktop and phone sizes.

## 2026-12-25 — Godot prototype: portraits from the front

- Give each of the 57 mandirigmas a portrait of their own in the fighters' pixel art: seen from the front, with hair, beard, clothes, jewellery and weapon. They replace the enlarged side views from the fight sprites.
- tools/make_portraits.py makes them from the village walking art. Every head has the same size and place in its frame.
- Validation: tests/lodge.gd and tests/hud.gd pass for all 57 fighters; 171 full fights at 60 fps with no problems; web export opened in Chromium at desktop and phone sizes.

## 2026-12-25 — Godot prototype: smoother mandirigma screens

- Redraw the talent tree and the fighter's page with smooth edges and soft shading: shields, beads, icons, weavings, wood and mats. Portraits keep the fighters' own pixels.
- Attribute rows use coloured beads that stand out from the empty ones. Points from the talent tree are gold.
- The chosen place in the tree glows softly, and a skill swells for a moment when it is learned.
- Validation: tests/lodge.gd and tests/hud.gd pass for all 57 fighters; web export opened in Chromium at desktop and phone sizes. Rules and fights are unchanged.

## 2026-12-25 — Godot prototype: fight screen without overlaps

- The winner's name stands on a carved wooden sign between the health bars instead of over the crowd.
- Portraits sit fully inside their frames, on their faction's cloth, and the health bars are shorter to give them room.
- Long names and messages are written smaller so that they stay in their place.
- Validation: tests/hud.gd plays a fight with each of the 57 fighters and finds nothing overlapping or cut off; 171 full fights at 60 fps with no problems; web export opened in Chromium.

## 2026-12-25 — Godot prototype: attributes, talent trees and portraits

- Add a Mandirigmas screen with everyone's portrait, level, attributes, attacks and talent tree, in the game's own look: carved wood, banig mats and hanging weavings in each faction's colours. Portraits come from the fighters' own sprites and also stand beside the health bars.
- Six attributes of our own: Lakas, Tatag, Liksi, Talas, Bagsik and Loob. Each fighter starts with the class's 18 points shifted by one or two.
- Every class has its own talent tree, and the Datus have one: ten trees of three paths and twelve skills, with attribute steps between them. Skills change real fights and the best are called out over the fighters.
- Fights earn honor (25 for a win, 18 for a loss; replays earn none). Each level up to 10 gives 2 skill points, everyone starts with 3, and points can be taken back freely.
- Progress is saved in the browser where the page allows it.
- Fonts: Alegreya Sans, under the SIL Open Font License (included).
- Fights without talents still follow the live game's rules exactly.
- Validation: 8,100 bouts identical to the live rules; every skill and path measured over 540 fights each and retuned; a finished path wins 82 to 99% against an untrained fighter; 171 full fights at 60 fps, two in three with talents, no problems; screens pressed and checked for all 57 fighters; web export, saving and a page without storage tried in Chromium.

## 2026-12-25 — Godot prototype: crowd sounds

- The villagers can be heard: a murmur through the fight that grows with the action, clapping at good hits, cheers at strong hits and skills, an "ooh" at dodges and a long roar for the winner.
- Sounds follow the same moments as the crowd's movements, a beat after the blow, and do not pile up on one another. The Sound button turns them off with the rest.
- All voices and claps are synthesised by tools/make_crowd_sound.py. No recordings are used. Add tests/hear.gd, which records a fight's sound to a file.
- Rules, damage and results are unchanged.
- Validation: sound measured, not listened to: no clipping in two recorded fights, loudness compared with the hits, and output and the Sound button checked in the web export in Chromium; 171 full fights at 60 fps with no problems.

## 2026-12-25 — Godot prototype: villagers' bodies

- Villagers have proper waists, belts and folded clothes below the chest. Before, a flat block of colour ran down behind the fence, so they looked stretched when they jumped.
- They jump lower and the back row stands lower, so nobody's clothes end above the fence. The pavilion's rail runs between its posts instead of across them.
- Validation: crowd reviewed at rest, clapping and cheering; 171 full fights at 60 fps with no problems; web export opened in Chromium.

## 2026-12-25 — Godot prototype: pixel-art arena with a living crowd

- The arena is redrawn on the fighters' own pixel grid, with one pixel size, a short palette and dark outlines. The ring, river, huts, pavilion and palms keep their places.
- The painted villagers behind the fence are replaced by two rows of moving ones, built from the fighters' heads, faces and arms in village clothes. They sway, blink and turn to follow the fight, clap at good hits, throw up their arms at strong ones and skills, and keep cheering after a win. A cheer spreads along the fence from where the blow landed.
- The people along the bottom bob and hop with them. Banners wave and light moves on the river.
- The camera sits a little higher so the crowd can be seen.
- art/arena_painting.webp is the old picture. tools/make_arena.py draws everything from it. Add tests/crowd.gd for pictures of the crowd's moods.
- Rules, damage and results are unchanged. There is no crowd sound yet.
- Validation: crowd reviewed at rest, clapping and cheering and in filmed fights; 171 full fights at 60 fps with no problems, planted-foot slides or hidden attacks; web export opened in Chromium at desktop and phone sizes.

## 2026-12-25 — Godot prototype: missing parts, necks, outlines, swords, capes and spare javelins

- Front fists close over the shaft or handle on spears, axes, javelins and two-handed blades. Before, the shaft was painted over the hand.
- Every fighter has a neck that joins the head to the shoulders, so heads no longer float.
- Outlines are thicker (2 px instead of 1.6) on every part.
- Winning poses, salutes, wind-ups and blocks keep both arms and hands in sight where the move allows it.
- Shield Fighters use the sword as a sword: a longer handle with a crossguard, held point-up at rest and low when hit. They block with the shield thrust forward and the sword drawn back to strike. Skirmishers' knives get the same handles.
- Capes and shawls hold their angle until the cloth really moves. Before, their edges flickered on almost every frame. A stray striped piece under the olive Javelin Fighter's shawl is gone.
- Spare javelins sit against the back and go in behind the shoulder. Before, they stood clear of the body, most of all with one left.
- Add tests/limbs, which checks the head, fists and outline of all 57 fighters in every move, and tests/capes.gd, which counts how often a cape is redrawn at a new angle.
- Rules, damage and results are unchanged. Sound was not listened to.
- Validation: all 57 fighters measured in every move; 171 full fights at 60 fps with no problems, planted-foot slides or hidden attacks; tests/grip.gd finds no gap; capes change angle at most 4 times in 240 idle frames, down from about 232; web export opened in Chromium.

## 2026-12-25 — Godot prototype: Shield Fighters' hands

- The sword hand stays in sight. It swings back past the hips in the bash, ram, rise, parry and Hold the Line, and waits by the rim in the blocks. Before, it vanished and part of the blade showed under the skirt or behind the shield with no hand on it.
- Broad fighters turn their shoulders further so the arm clears the body.
- The shield no longer covers the whole face in dodges, staggers and the shin cut.
- The olive Datu shares these moves. Rules, damage and results are unchanged. Sound was not listened to.
- Validation: all six and the Datu reviewed in their moves; 171 full fights at 60 fps with no problems, planted-foot slides or hidden attacks; web export opened in Chromium.

## 2026-12-25 — Godot prototype: Skirmishers' hands and Archers' bow strings

- indigo-clay-skirmisher-b has real fists. The original sheet draws ring guards where the hands should be.
- Skirmishers block with the knives in front of the face instead of across the eyes. In the cross jab the other knife is held up in guard, and in low attacks the rear hand stays at the waist.
- The bow string runs in front of both arms and the clothes, and meets the bow at its nocks. Only the fist pulling it covers it.
- Bows bend as they are drawn, so the string keeps its length instead of stretching. Scraps of the old string and a kink above some grips are gone.
- A dropped bow keeps its string.
- Archers lift the bow clear of the face and ground when they kneel for an arrow.
- Rules, damage and results are unchanged. Sound was not listened to.
- Validation: all twelve reviewed in their moves; 171 full fights at 60 fps with no problems, planted-foot slides or hidden attacks; tests/grip.gd finds no gap; web export opened in Chromium.

## 2026-12-25 — Godot prototype: Javelin Fighters' hands and javelins

- Javelin Fighters hold the javelin in both hands, in front of the body, at rest and while blocking, dodging and thrusting. Before, most of the shaft was hidden and the near hand was idle.
- They throw with the near arm, so the hand and shaft can be seen all the way through and no longer pass behind the head. The other arm points ahead for balance.
- The next javelin is drawn from the back by hand. A javelin picked up is lifted in the hand before it goes to the back or into both hands. With none left they no longer reach back for one.
- The javelins in hand and on the back always match the number shown.
- Rules, damage and results are unchanged. Sound was not listened to.
- Validation: tests/grip.gd now covers Javelin Fighters and finds no gap; the count is checked throughout 171 full fights at 60 fps, with no planted-foot slides, hidden attacks or position jumps; all six reviewed in their moves and one full fight filmed; web export opened in Chromium.

## 2026-12-25 — Godot prototype: axe grips and bows

- Heavy Fighters hold the axe with both hands. Wide shoulders kept the rear hand short of the handle; the shoulder now rolls forward and the weapon comes in until both hands close on it. The same applies to spears and staffs.
- Archers hold the bow upright and clear of the body, so the whole bow and string can be seen at rest and while dodging, blocking or hurt. A drawn string comes to the chin and passes in front of the body, under the pulling hand.
- Add tests/grip.gd, which measures the rear hand's distance from the shaft in every move.
- Rules, damage and results are unchanged. Sound was not listened to.
- Validation: no gap between hand and shaft for all 19 fighters with long weapons; six Heavy Fighters and six Archers reviewed at rest, attacking, defending, hurt and celebrating; 171 full fights at 60 fps with no planted-foot slides, hidden attacks or position jumps; web export opened in Chromium.

## 2026-12-25 — Godot prototype: queued classes rebuilt, all 57 fighters repaired

- Rebuild the 30 queued characters as jointed fighters: Heavy, Brawler, Staff, Archer and Javelin for all three factions, each with its own attacks, defences, skill, victory, kneeling and fallen poses. Arrows and javelins fly, land and stay on the ground; Javelin Fighters walk over to pick theirs up. Names are placeholders.
- Port the five classes' rules to the prototype, unchanged from game-model.js. The fighter page now has a tab for each faction.
- Recheck all 57 fighters for missing parts. Hair keeps its real outline instead of filling into blocks, and cut-off buns, braids and ponytails are completed. Cape ends that were cut away are back. Long capes hang from the shoulder instead of tilting out with the body, and the Rust Sand Datu's cape has its inner side, so it no longer floats away from the back. Spare javelins and quivers run the full length of the back, with straps. Painted-in arms, hands and flat patches on chests and skirts are replaced with folded cloth, and two shield bearers get clean bare arms.
- The source sprites and the live browser game are unchanged. Sound was not listened to.
- Validation: 8,100 seeded bouts (266,751 events) match game-model.js; 171 full fights at 60 fps covering every fighter with no planted-foot slides, hidden attacks or position jumps; every fighter reviewed in guard and kneeling poses after the repairs; web export opened in Chromium at desktop and phone sizes.

## 2026-12-25 — Godot prototype: natural falls

- Replace the killed fighter's fall. The knees give, the fighter sits down hard, rolls onto the back and lies still, instead of being thrown back stiffly with an arm in the air and the skirt fanned out.
- Lying down, the legs are stretched out, one arm rests at the side and the other across the body, cloth settles, and dropped weapons and shields lie clear of the body.
- Validation: lying pose reviewed for all 27 fighters; three killing endings filmed in real fights; 108 full fights at 60 fps with no planted-foot slides, hidden attacks or position jumps; web export opened in Chromium.

## 2026-12-25 — Godot prototype: all 27 current fighters rebuilt

- Rebuild the other 25 fighters used by the live game as jointed characters: Blade, Spear, Shield and Skirmisher for all three factions, and the three Datus. Add Change fighter (portrait page) and Random pair. Names are placeholders.
- Repair missing pixels in each fighter's own colours: erased indigo cloth, pinholes, areas hidden behind arms and shields, and a missing upper chest on Rust Sand Shield B. Each fighter is built from one set of parts, so extra arms, missing hands and doubled shields or weapons from the source sheets cannot appear.
- Shield Fighters get seven attacks (bash, ram, rising rim, cut, stab, shin cut, turning cut), shield blocks and a Hold the Line stance. Skirmishers get eight two-knife attacks, crossed-knife blocks and Slip and Strike. Datus rally with a raised weapon.
- Improve older animation for everyone: caught weapons spring back, missed blows carry on forward, fighters salute before the bout, and long skirts follow the knees. Fix legs that stuck out below kneeling fighters.
- Port the Shield, Skirmisher and Datu rules to the prototype. Rules are unchanged from game-model.js. The source sprites and the live browser game are unchanged.
- Not done: the five queued classes (30 characters). Sound was not listened to.
- Validation: 3,200 seeded bouts over every class pairing and Datus (110,751 events) match game-model.js; 108 full fights at 60 fps covering all 27 fighters with no planted-foot slides, hidden attacks or position jumps; every fighter reviewed in guard, defence, hit, kneeling and fallen poses; web export opened in Chromium at desktop and phone sizes.

## 2026-12-25 — Godot prototype: more attacks, dodges and reactions

- Show each attack in two or three different ways: 10 regular attacks for the Blade Fighter and 11 for the Spearfighter (4 each before), plus each one's skill. New ones include a leaping cut, turning cut, low cut, feint, spear twirl, overhead slam and butt strike. A fighter never repeats the same version twice in a row when there is another.
- Match the defence to the attack: hop over low sweeps, duck high cuts, slip or spring back from thrusts, and an occasional Blade Fighter backflip. Add a low block and a parry.
- The Blade Fighter now holds the blade with both hands in guard, cuts, blocks and most dodges, on a longer grip. He lets go with one hand for long thrusts, the backflip, heavy staggers, falls and the victory pose.
- Vary hit reactions by where and how hard the blow lands. Add landing dust and a weapon pump on victory.
- Rules, damage and results are unchanged; versions are chosen for looks only, and Replay shows the same ones.
- Validation: 1,200 seeded bouts (33,380 events) match game-model.js; 120 full fights at 60 fps with no planted-foot slides, hidden attacks or position jumps; new moves reviewed in fight captures; web export opened in Chromium.

## 2026-12-25 — Godot prototype: fighters sized to the arena

- Draw the fighters at 62% of their previous size so they suit the fence, crowd and ring. Scale reach, spacing, footwork, sparks and labels with them; one constant (ART in fighter.gd) controls it.
- Keep the camera wider so more of the arena stays in view.
- Validation: 120 full fights at 60 fps with no planted-foot slides, hidden attacks or position jumps; strikes, both endings and the web export checked in captures.

## 2026-12-24 — Godot prototype: calmer mouths

- Keep fighters' mouths closed by default. Remove the silent talking between exchanges and the shout on every attack.
- Open them only for a cause: a shout on the heavy skill, brief clenched teeth on contact, pain, one cheer after winning, and slow breathing when beaten. Reduce how far the jaw drops.
- Validation: over 20 full fights the mouth is shut about three quarters of the time, and it opens wide only for the heavy skill and the victory cheer; 120 full fights at 60 fps with no planted-foot slides, hidden attacks or position jumps; victory cheer and web export checked in captures.

## 2026-12-24 — Godot prototype: the game's own fighters, repaired and jointed

- Replace the prototype's redrawn characters with the existing Olive Rattan Blade A and Indigo Clay Spear B art, cut into joints at native pixel size so they keep the live game's look with smooth movement.
- Repair the erased pixels on both: the indigo clothing, head cloth, beard and ear on the spearfighter, and pinholes in the blade fighter's hair. Paint the areas that arms and clothing used to hide.
- Draw ten expressions into the original faces, including moving mouths. Keep the kneeling and killed endings. Rename the placeholder spearfighter Dakila.
- The source sprites and the live browser game are unchanged; the erased pixels are still missing there.
- Validation: 1,200 seeded bouts (33,380 events) match game-model.js; 120 full fights at 60 fps with no planted-foot slides, hidden attacks or position jumps; poses and both endings reviewed frame by frame; web export opened in Chromium at desktop and phone sizes. Sound was not listened to.

## 2026-12-24 — Godot prototype: pixel-art fighters, faces and new endings

- Redraw the prototype Blade Fighter and Spearfighter as compact pixel art with bigger heads, new hair, clothing, weapons and a limited palette per fighter. They are still animated on the skeleton, so movement stays smooth.
- Add moving mouths and eyes: talking, blinking, shouting into attacks, gritted teeth on guards, pain, exhaustion and cheering.
- Replace the single downed pose. A spared fighter kneels, breathing hard; a killed fighter is thrown back, bounces once and lies stretched out beside their weapon. The winner steps back before celebrating.
- The live browser game and its files are unchanged.
- Validation: 1,200 seeded bouts (33,380 events) still match game-model.js; 120 full fights at 60 fps with no planted-foot slides, hidden attacks or position jumps; both endings reviewed frame by frame; web export opened in Chromium at desktop and phone sizes. Sound was not listened to.

## 2026-12-24 — Godot fight prototype (separate folder)

- Add godot-prototype/, a Godot 4.8 project with one automatic Blade Fighter vs Spearfighter bout. The live browser game and its files are unchanged.
- Redraw both fighters from scratch as jointed vector parts, animated on a skeleton with planted-foot stepping. A button switches the same fight between the new characters and the current sprites.
- Port the 1v1 Blade/Spear rules from game-model.js. Exchanges are spaced slightly further apart so each windup is visible.
- Validation: 1,200 seeded bouts (33,380 events) match game-model.js; 120 full fights at 60 fps with no planted-foot slides, hidden attacks or position jumps; web export opened in Chromium at desktop and phone sizes. Sound loads without errors but was not listened to.

## 2026-12-22 — Repository rename links

- Update README repository, clone, issue tracker, and GitHub Pages links for the renamed Eeeidolon/Dangal-ng-Nayon repository, including the local clone directory command.
- Preserve the original Bahaghari name in the project history and keep runtime files and assets unchanged.
- Validation: renamed repository, GitHub Pages game, and existing artwork URLs return HTTP 200; relative README references resolve to tracked files; git diff --check passes.

## 2026-12-22 — GitHub project presentation

- Give the README a player-focused introduction, prominent play/documentation links, a short gameplay overview, and quick-start guidance for New Campaign and Quick Battle.
- Showcase existing Indigo and Clay village background artwork with descriptive alt text and a caption distinguishing it from a gameplay screenshot.
- Preserve the existing setup, gameplay, combat, and maintenance documentation. No runtime files or game assets changed.
- Validation: all relative README links resolve to tracked files; the public game, issue tracker, and artwork URLs return HTTP 200; New Campaign and Quick Battle labels match index.html; the existing gameplay and technical sections are unchanged; git diff --check passes.

## 2026-12-20 — Relaxed village characters, measured walking and breathing

- Apply approved relaxed village sheets for all 54 Mandirigma looks (nine classes, two looks, three factions) and all three Datus. Keep faction identities and securely carried equipment consistent with their bout appearances.
- Use four authored directions with eight walk cells, preserving equipment sides rather than mirroring. Keep the existing character scale using measured frame registration.
- Slow the village animation clocks, especially the Datu's previously accelerated cycle. Keep world travel speed, combat timing, combat artwork, training practice and patient resting clips unchanged.
- Use a feet-down stopping pose instead of freezing a raised-foot passing pose. Add subtle 3.6-second idle breathing anchored at the feet; respect reduced-motion settings.
- Validation: JavaScript syntax; 57 clip registrations and directional aliases; unchanged combat/practice/rest banks; slower Datu cadence checks; 912 actual game-renderer samples across all identities and four directions. Local campaign checks passed exterior/interior entry and exit in all three factions without runtime exceptions or page scrolling. Player approved locally.
- Known art follow-up: some approved walking cells repeat. This release uses the approved sheets; it does not include deferred sprite repairs or redraw those cells.
- Scope: no compact-map or scenery-mask changes are included in this commit.
- Rollback: revert this commit to return to previous main 608ada8bb53fb4d71e3f7ba0c2deb4299bed106a. Campaign save data is unchanged.

## 2026-12-20 — Indigo and Clay / Rust and Sand villages and interiors

- Implement both approved faction layouts with matching buildings, faction palettes and motifs, northern boundary gates/palisades, rivers and connected paths.
- Keep Farm and Training Yard outdoors, workers and trainees visible, both farm entrances accessible, and the approved character scale and 1.4x following camera.
- Separate terrain and scenery layers. Keep crops behind people; sort narrow fence pieces independently. Fade roofs/leaves to 65% while keeping walls/trunks solid, and prevent duplicate roof pixels in the palisade layer.
- Add matching Healing House, Gathering Place and Arena staging interiors for both factions with .88 character scale, walk-in doors, five-fighter muster routes and purchased healing capacity capped at four. Correct table masks that could hide visitors with floor pixels.
- Preserve character sprites, saves and combat pacing. Reset the village spawn correctly when changing factions.
- Validation: syntax, 38 exterior destinations per layout including 20 training positions, all six interiors with automatic walk-in/walk-out, camera following, roof/leaf fade recovery, four-bed capacity and no scrolling/browser exceptions. Farm full-body visibility passed at 201 Indigo and Clay and 291 Rust and Sand positions. Player approved locally.
- Rollback: revert this commit to return to previous main 5b020a61b38c6ceb96ec4bc6712f29c28ecc359b. Sprite repairs remain deferred.

## 2026-12-20 — Compact Olive and Rattan village and matching interiors

- Replace the painted Olive and Rattan village with approved layered pixel scenery, connected paths, the northern boundary palisade, a shared two-row garden and an outdoor Training Yard. Keep workers and assigned trainees visible.
- Preserve character identity and combat pacing. Use the approved 1.4x following village camera, optional overview in the local walking page and proportional building/character scale.
- Fix farm occlusion throughout the aisle: soil and planted rows stay behind people; only isolated fence pieces can cover them. Keep both garden entrances accessible.
- Apply the approved Healing House, Gathering Place and Arena staging interiors. Use consistent .88 interior character scale, clear walk-in exits, reachable guides/visitors, furniture collision footprints and five-fighter rear-gate routes.
- Show the purchased number of beds from one through four using separate cot/stool pieces. Cap upgrades, effective treatment and bed rendering at four without charging for a fifth upgrade. Preserve older stored infirmary values while limiting effective capacity; healing rates and valid upgrade prices stay the same.
- Validate syntax, village routes, both garden entrances, 20 training slots, interior guides and exits, visitors, 1–4 bed slots, five-fighter muster paths and faction restoration. Browser checks covered actual campaign room entry, patients, automatic walk-out from all rooms, camera/overview, full-body visibility at 137 farm positions, and no scrolling or runtime exceptions.
- Rollback: revert this commit to return to previous main 26e5a0e. Other faction-specific village designs are the next local development step; sprite repairs remain deferred.

## Remodeled village and outdoor activities

- Replace the village environment with the approved river-side remodel, connected plaza and paths, repositioned buildings and natural terrain.
- Keep Farm and Training Yard activities outside. Both Farm access points stay in the village; nearby interaction opens management without entering a separate room.
- Route assigned Mandirigmas to visible outdoor practice posts. Keep farmer and weaver work locations and roaming in the village.
- Update service entrances, walkable areas, character scale and practice-prop scale. Move saved Datu positions out of newly blocked ground. Remove the flat brown training circle.
- This version uses a painted environment layer. Previous roof-and-leaf fading is unavailable; building footprints block movement.
- Validated syntax, attribute regression checks, service routes, all 20 trainee positions, worker routes and both Farm access points. Player approved the local remodel.
- To undo this release, revert this commit. Previous main was 7efa26d. Character sprite repairs remain deferred.

## Cinematic main menu

- Replace the staging scene with approved cinematic key art showing the Datu and all nine Mandirigma classes, including the Brawler and Staff Fighter.
- Recreate the approved title, sun emblem, tagline and restrained navigation as scalable interface elements. Show the actual saved campaign and next bout under Continue.
- Add subtle drifting embers, low mist and light around the scene's torches. Keep characters still and disable moving effects when reduced motion is enabled.
- Adapt menu layout for narrow and short screens. Existing campaign, Quick Battle, settings and fullscreen controls remain functional.
- Validated JavaScript syntax, Quick Battle caption regressions and local artwork availability. Player approved the implemented menu. Automated browser visual verification was unavailable.
- To undo this release, revert this commit. Previous main was f3cd0e8. In-game sprite repairs remain deferred.

## Campaign calendar and preparation days

- Add a calendar within the Rivalry panel showing upcoming bouts, the Datu showdown, fighter availability, injuries, training/rest status, visitor departures and community assignment return dates.
- Schedule regular bouts every other day from day 2 through day 20. Keep the random Datu showdown on days 15–20, replacing the regular bout on that day when applicable.
- Preserve past calendar entries and in-progress bouts when migrating existing campaigns to the new future schedule.
- Add End Day controls to the village toolbar and Rivalry panel. Preparation days can advance without visiting the Arena Gate. Scheduled bout days require completion of the bout.
- Validated syntax, attribute regression checks, alternate-day scheduling, preparation-day advancement, bout-day restrictions and save migration. Player approved locally.
- To undo this release, revert this commit. Previous main was 2784438. Sprite repairs remain deferred.

## Farmer and River Weaver interactions

- Let the Datu approach the Garden Tender and River Weaver and press E to talk.
- Show their purpose and short dialogue, food stores, daily production and consumption, projected supplies, gold and current community requests. Link to the steward for assignments.
- Keep residents roaming between work tasks and pause their movement during conversation.
- Add occasional ambient dialogue above residents without interaction. Alternate speakers with one five-second bubble per twelve seconds. Lines respond to food shortages and available requests. Respect reduced-motion settings.
- Validated JavaScript syntax, attribute regression checks and local HTTP availability. The player approved the interaction panels before adding ambient bubbles.
- To undo this release, revert this commit. Previous main was 54222f7. Sprite repairs remain deferred.

## Mandirigma village conversations and automatic healing

- Expand nearby Mandirigma profiles with dialogue responding to personality, fatigue, training, rest, injuries and the latest bout result.
- Show current assignment, training focus and XP alongside existing stats and skills. Show the latest five bout results and an expandable list of the latest twenty activity entries.
- Every injured fighter at home automatically recovers one care day at day end. Treatment beds add one care day and the matching healer specialty adds another. Preserve fresh-injury delay, bed priority, away assignments and existing injury penalties.
- Explain automatic recovery in the Healing House and label manual controls as optional treatment priority.
- Validated syntax, existing attribute regression checks and automatic recovery with bed bonuses, triage and fresh-injury delay. Player approved village interactions locally.
- To undo this release, revert this commit. Previous main was 2605bd3. Sprite repairs remain deferred.

## Visitor recruitment panel

- Show class advantages, passive and special skills, existing visitor background and personality dialogue before recruitment.
- Display recruitment cost, current gold, projected remaining gold and the additional daily food cost.
- Add a roster selector and comparison table for HP, attack, attacks per minute, block, dodge and all six attributes. Prefer a fighter of the same class when available.
- Compare current levels with both fighters rested, uninjured and in Balanced stance. Explain the selected roster fighter's current fatigue and injury separately.
- Validated JavaScript syntax and attribute regression checks. The local panel was tested and approved by the player.
- To undo this change, revert this commit. Previous main was 2db8feb. Sprite repairs remain deferred.

## Training and rest

- Training grants 3 XP, supports an attribute focus for the next level, and adds 1 fatigue up to the existing cap of 4.
- Add rest assignments at the Training Yard to remove up to 2 fatigue. Training and resting fighters sit out that day's bout.
- Prevent passive daily recovery from cancelling training fatigue or adding extra recovery to rest assignments. Clear daily rest assignments when the day ends.
- Show current fatigue, selected training focus and a rested-stat comparison in lineup preparation.
- Validated JavaScript syntax, attribute regression checks and training/rest assignment exclusivity. Local game served successfully for player testing and was approved.
- To undo this change, revert this commit. Previous main was 06b1efd. Sprite repairs remain deferred.

## 2026-12-15 — Faction leadership and Quick Battle randomizer

- Both sides use faction-specific Datu skills once per showdown. Campaign selection shows each skill. Existing command and sweep animations, walking speed, recovery and hit pauses remain in place.
- Olive and Rattan uses Rally Command for a 7 percentage point block bonus over 6 seconds for the Datu and up to two nearby allies. Green rings mark recipients.
- Indigo and Clay uses Measured Counter for 8 seconds. The Datu and up to four nearby allies can each earn one more accurate strike after a block or dodge. Blue diamonds brighten when ready. No extra turns.
- Rust and Sand uses Breaking Arc. Its gold sweep interrupts a combo on a clean hit and can be blocked or dodged.
- Quick Battle supports whole-team and single-slot rerolls, distinct faction colors and class appearances. Stat rerolls remain separate.
- Ran node scripts/check-leadership.cjs 2000 for 12,000 seeded mirrored 5v5 bouts across the original lineup and mixed rosters. Olive won 2,028/4,000 vs Indigo and 2,002/4,000 vs Rust. Indigo won 1,905/4,000 vs Rust. Checked campaign attributes, prototypes, bout rules, Quick Battle captions, all three Quick Battle formats and local 5v5 playback.
- Revert this commit to undo both changes. Previous main was 9a909f3. Sprite repairs remain deferred.

## 2026-12-15 — Mandirigma attributes and nine-class combat

- Add Accuracy, Evasion, Ferocity, Instinct, Strength and Toughness. Support existing saves, individual class rolls and Datu attributes derived from teammates. Show stats in lineup preparation and offer standard or rerolled attributes in Quick Battle.
- Enable Heavy Fighter, Brawler, Staff Fighter, Archer and Javelin Fighter in Quick Battle and through the new campaign option. Use the existing faction art and keep the temporary sprite substitutions.
- Track remaining ammunition in combat poses. Let ranged fighters recover projectiles and use melee when depleted. Keep archers behind allies while supplied and remove the repeated Rally text.
- Tune Ferocity and Toughness, the five added classes and matchups including Spear against Blade and Shield across 1v1, 2v2, 4v4 and 5v5. Preserve walking speed and hit pauses.
- Checked JavaScript syntax, 2,000 attribute profiles, 24 campaign showdowns, 720 prototype bouts, 2,244 ammunition and pose combinations, 750 range simulations, 512 bout-rule simulations, 480 targeting simulations, roster timing and Quick Battle captions.
- The team randomizer and unapproved sprite repair previews remain local. To undo this release, revert this commit. Previous main was b9092db.

## 2026-12-13 — Faction sprites and bout movement

- Use the new pixel roster for three Datus and 24 Mandirigma looks in village and combat. Pack 30 additional looks for future classes without enabling new mechanics.
- Center Datus for 5v5, support nearby allies, refine Rally Command and Breaking Arc, and show reactions when spectating. Match rival Datu art to the opposing faction.
- Allow a short spear retreat when clear and improve planting, combo transitions and recovery while retaining combat pacing.
- Track nine defective panels and 39 additional high guards in [the repair queue](SPRITE_REPAIRS.md). Temporary pose substitutions remain until redraws are approved. The Quick Battle randomizer stays local.
- Verified 1,686 packed frames and 5,616 unchanged clip timings. Pose transitions, 512 bout-rule simulations and 450 range simulations passed. Reviewed village and 5v5 locally.
- To undo this release, revert this commit. Previous main was 8dfaa81.

## 2026-12-13 — Health bars behind fighters

- Render thin fighter health bars before Mandirigma sprites so nearby fighters naturally cover bars behind them.
- Apply the drawing order to shared campaign/team-bout rendering and the solo Quick Battle renderer. Keep damage numbers in the foreground and retain existing bar spacing.
- Refresh rendering script versions in both entry points. No combat timing or balance changes.
- Validation passed JavaScript syntax checks for both renderers. Player approved the local layering change.
- Revert this commit to undo the layering adjustment. Unrelated local randomizer and team-color experiments are excluded.


## 2026-12-13 — Close spear jabs and health-bar spacing

- Raise close spear jab damage from 65 to 85 percent of base attack. Preserve range, timing, walking speed and impact pauses. Browser contact measurements showed close jabs dominate after enemies close; the adjustment improved sample duel results but overall balance remains provisional.
- Offset overlapping fighter health bars into separate rows below their feet, preserving thin bars and minimal HUD. Applies through shared campaign and Quick Battle rendering.
- Refresh weapon and rendering script versions in both entry points.
- Validation passed weapon-range checks across 450 seeded bouts and JavaScript syntax. Prior review compared 6,480 seeded bouts and browser contact measurements; player approved close-jab adjustment locally.
- Revert this commit to undo these changes. Local randomizer, team-color HUD experiments and review artifacts are excluded.


## 2026-12-13 — Skirmisher counter balance

- Ordinary dodge counters end as single strikes without starting a combo. A clean hit cancels a pending ordinary counter opening.
- Slip and Strike starts the shared 3.6-second counter cooldown and clears pending ordinary counters. Prevent repeated dodges from replacing an existing counter opening.
- Readying a counter no longer postpones an already earlier attack; forced recovery still applies. Preserve dodge chance, existing roll/backstep animations, walking speed and impact pauses.
- Shared campaign and Quick Battle logic; refreshed both entry-point script versions.
- Validation passed syntax, 512 bout-rule checks, 480 targeting bouts and 450 weapon-range bouts. Tested 100 seeded bouts each in 1v1, 2v2, 4v4 and 5v5; ordinary attacks substantially outnumbered counters. Player approved local 4v4; overall balance remains provisional.
- Revert this commit to undo this balance adjustment. Unrelated local changes are excluded.


## 2026-12-13 — Blade Fighter pressure and punishment balance

- Keep the Blade combo-continuation bonus at 16 percentage points after a hit and reduce it to six after a block.
- Dodged third-strike finishers and Guard Breaks cancel combos and enforce the existing full recovery window. Existing missed-lunge penalties remain.
- Blade combo endings now use full recovery choreography rather than shortened chaining recovery. Other classes retain their choreography. Preserve walking speed, hit pauses and established combo beats.
- Shared campaign and Quick Battle behavior; refreshed both entry-point script versions.
- Validation passed syntax, 512 bout-rule checks, 480 targeting bouts and 450 weapon-range bouts. Tested 100 seeded bouts each in 1v1, 2v2, 4v4 and 5v5, verifying missed commitments respect recovery. Player approved local 4v4; overall balance remains provisional.
- Revert this commit to undo this balance adjustment. Unrelated local changes are excluded.


## 2026-12-13 — Shield Fighter protection and push balance

- Remove healthy close-range contact alone as a reason to push. Retain pushes for crowd pressure, edge pressure, hostile combos and wounded close defense so ordinary attacks remain the main action.
- Allow protective pushes for nearby allies below 65 percent HP or targeted by multiple enemies.
- Successful pushes cancel the recipient combo and enforce only the existing 210 ms stagger recovery. Blocked or dodged pushes do not interrupt. Preserve zero damage, cooldowns, walking speed and impact pauses.
- Shared campaign and Quick Battle logic; refreshed both entry-point script versions.
- Validation passed syntax, 512 bout-rule checks and 480 targeting bouts. Tested 100 seeded bouts each in 1v1, 2v2, 4v4 and 5v5; ordinary attacks substantially outnumbered pushes, and pushes could be blocked or dodged. Player approved local 4v4; overall balance remains provisional.
- Revert this commit to undo this balance adjustment. Unrelated local changes are excluded.


## 2026-12-13 — Spear Fighter opening thrust

- Keep at Bay now uses full-thrust weapon geometry and range data rather than generic special-attack contact spacing.
- An unused Keep at Bay can open the first exchange against a new opponent. A clean opening hit cancels the opponent combo and enforces a brief 650 ms interruption; blocks and dodges remain effective.
- Reactive interception requires a shorter-reach challenger and respects forced recovery. Close jabs, walking speed and impact pauses remain intact. Shared campaign and Quick Battle logic; refreshed both entry-point versions.
- Validation passed syntax, 512 bout-rule checks and 480 targeting bouts. Seeded opening-thrust checks covered 80 bouts each at 1v1, 2v2, 4v4 and 5v5. Player approved local 4v4; overall class balance remains provisional.
- Revert this commit to undo the opening-thrust changes. Unrelated local changes are excluded.


## 2026-12-13 — Full-thrust stopping distance

- Full spear thrusts stop the approach at the greater of authored sprite spacing and the configured thrust contact distance plus body clearance. This makes the longer reach visible without changing walking speed or attack timing.
- Place thrust contact effects on the receiving fighter. Close jabs retain their existing contact spacing when crowded.
- Shared campaign and Quick Battle choreography; refreshed script versions in both entry points.
- Validation passed JavaScript syntax, 450 seeded weapon-range bouts and 512 bout-rule checks. Player approved the local 4v4 spacing with existing sprites.
- Revert this commit to undo this stopping-distance adjustment. Unrelated local changes are excluded.


## 2026-12-13 — Skirmisher short exchanges and dodge counters

- Cap ordinary Skirmisher combos at two hits for short exchanges using existing attack sprites. Preserve existing mobile backsteps and dodge rolls.
- A successful dodge against the current opponent can ready an ordinary counter after 540 ms, respecting forced recovery, with a 3.6-second cooldown and a limited opening. Counters remain blockable and dodgeable; outnumbered fighters still prioritize frontal threats.
- Preserve the once-per-bout Slip and Strike special below half HP, walking speed, impact pauses and earlier class behavior. Apply through shared campaign and Quick Battle logic and refresh both entry-point script versions.
- Validation passed syntax checks, 512 bout-rule checks, 480 targeting bouts and 450 weapon-range bouts. Player approved the local 4v4 prototype. Class balance remains provisional.
- Revert this commit to undo these Skirmisher changes. Unrelated local randomizer and HUD changes are excluded.


## 2026-12-13 — Blade Fighter combos and guard pressure

- Raise Blade Fighter combo continuation chance by 16 percentage points while retaining existing combo timing, three-strike limit, defensive interruption and recovery rules.
- Use existing stepping-thrust and low-sweep poses for second and third combo strikes.
- Guard Break adds eight percentage points of block-chance reduction within the existing 12-point pressure cap. Successful blocks still prevent all damage.
- Shared campaign and Quick Battle behavior; preserve walking speed, hit pauses, planted evasion and earlier class improvements. Refresh both entry-point script versions.
- Validation passed syntax, 2,608 class-trait bouts, 512 bout-rule checks, 450 weapon-range bouts and 480 targeting bouts. Player approved local 4v4. Matchup balance remains provisional; Spear Fighters performed poorly in simulations.
- Revert this commit to undo these Blade changes. Unrelated local randomizer and HUD changes are excluded.


## 2026-12-13 — Spear Fighter usable range and close jabs

- Choose spear attacks from current fighter positions rather than remembered exchange spacing. Use weaker close jabs inside full-thrust range and full thrusts when shorter moves cannot reach.
- Hold feet in usable spear range instead of stepping closer for each attack pose. Preserve walking speed, impact pauses, planted evasion and Shield Fighter protection.
- Shared campaign and Quick Battle logic; refreshed both entry-point script versions.
- Updated the obsolete forced-backstep test to require no forced backsteps. Passed syntax checks, 450 weapon-range bouts, 512 bout-rule checks and 480 targeting bouts. Player approved the local 4v4 prototype.
- Revert this commit to undo these spear changes. Unrelated local randomizer and HUD changes are excluded.


## 2026-12-13 — Shield Fighter protection behavior

- Shield Fighters engage nearby enemies pressuring an injured or outnumbered teammate when free to help.
- Keep opponents already in usable weapon range, avoid distant rescue chases, and retain target stability under pressure. No waiting behavior or extra attack delays added.
- Applies through shared campaign and Quick Battle simulation. Preserve walking speed, impact pauses, planted evasion and situational pushes.
- Updated script versions for both entry points. Validation passed syntax checks, 512 bout rule checks and 480 targeting bouts; player approved the local 4v4 prototype.
- Revert this commit to undo protection targeting. Unrelated local randomizer and HUD changes are excluded.


## 2026-12-13 — Planted evasion and situational shield pushes

- Non-Skirmisher fighters evade in place with existing poses and a brief lean. Skirmishers keep mobile backsteps and rolls.
- Shield Fighters can replace a normal attack with a zero-damage shove under close pressure, near an edge, or while protecting a vulnerable ally. Shoves can be blocked or dodged, have a six-second cooldown, and cannot chain into a guaranteed combo.
- Successful pushes move the recipient back with a two-step stumble, backward lean and landing dust. Preserve current walking speed, hit pauses and planted evasion across campaign and Quick Battle sizes.
- Validation: JavaScript syntax, 512 bout rules checks, class checks, seeded shove checks across 1v1, 2v2, 4v4 and 5v5, and local 4v4 player review.
- Revert this commit to undo this prototype. Unrelated local randomizer and HUD changes are excluded.


## 2026-12-13 — Steadier combat targeting and footwork

- Start team bouts in opposing rows and choose opening targets from the same starting positions. Prefer an unclaimed opponent within 12 arena units of the closest option.
- Keep nearby targets through exchanges. When outnumbered, prioritize opponents in front and let challengers close the gap.
- Plant fighters in usable range, use close spear jabs and keep walking frames moving during short steps and transitions. Preserve walking speed and impact pauses.
- Updated campaign and Quick Battle script versions. The Quick Battle randomizer remains local.
- Validation included JavaScript syntax checks, opening assignments for 2v2, 4v4 and 5v5, and player review of local combat.

## 2026-12-13 — Expand the combat and animation roadmap

- Added provisional six-attribute baselines for current classes and the planned Archer and Javelin Fighter, with guidance to avoid overlap with existing combat stats. Combat behavior remains the first priority.
- Recorded planned attack types and their proposed defense/armor interactions, plus the requirement for a distinct authored animation for every attack, combo link, and finisher.
- Deferred upgradeable equipment as low priority and documented its visual requirements: faction-consistent gear art, matching poses, and appearance/stat previews.
- Refined the smoother-animation plan around a representative review set, purposeful transitions, and preserving established movement speed, bout pacing, and impact pauses.
- Validation: documentation review and `git diff --check` passed. No gameplay code or artwork changed; runtime tests were not needed.

## 2026-12-10 — Spread team-fight contact positions

- Give each multi-fighter attack pair a nearby open contact pocket based on the positions of other standing fighters. The attacker and defender shift together so weapon contact stays aligned, reducing visual pileups without adding circling or body-avoidance detours.
- Keep 1v1 positioning unchanged, and preserve direct approaches, walking speed, hit pauses, and combat timing in team bouts.
- Validation: `node --check game.js`, `node --check main-menu.js`, `node scripts/check-target-focus.cjs` (480 bouts), `node scripts/check-bout-rules.cjs` (512 bouts), `git diff --check`, and browser 4v4 bout-motion regression passed. A local 4v4 playthrough confirmed the team-fight behavior.
- The in-progress Quick Battle randomizer and its related local UI edits remain excluded from this push.

## 2026-12-10 — Direct engagement and team support spacing

- Fighters open without a random first-attack delay, select the nearest living enemy, and approach directly after their current action or recovery. Teammates can join an ally's fight from distinct angles around the target, reducing single-point bunching.
- Removed crowd avoidance, body collision correction, lane clearing, and detours around fallen fighters from combat movement. Retained existing walking speed, move timing, hit pauses, weapon spacing, and class behavior; missed lunge recovery now survives later hit reactions.
- Applied the shared combat behavior to campaign and Quick Battle for 1v1, 2v2, and 4v4. Updated the combat-first roadmap and browser regression checks.
- The new Quick Battle team randomizer and shuffle controls are intentionally excluded from this push and remain local.
- Validation: `node --check game-model.js`, `node --check game.js`, `node scripts/check-target-focus.cjs` (480 bouts), `node scripts/check-bout-rules.cjs` (512 bouts), `node scripts/check-weapon-ranges.cjs` (450 bouts, including 1,706 missed lunges), `node scripts/check-class-traits.cjs` (2,608 bouts), and `git diff --check` passed. The browser animation regression was not run because the local preview server is unavailable.

## 2026-12-09 — Spread active team engagements

- Prevent multiple support attackers from converging on the same exact contact point by letting each direct approach keep a distinct angle around an occupied target.
- Preserve nearest-target selection, immediate attacks, through-body movement, current walk speed, and combat pauses. This behavior is included in the 2026-12-10 push above; the Quick Battle randomizer remains local.

## 2026-12-09 — Direct engagement playtest

- Let ready fighters advance directly toward the nearest living opponent, join an ally's current fight, and hold usable weapon range while waiting for their next action.
- Removed body avoidance, approach lane-clearing, and crowd-based spacing that caused detours or idle waits. Direct paths and overlapping movement are shared across campaign and Quick Battle.
- Kept walk speed and combat pause durations unchanged. This behavior is included in the 2026-12-10 push above.

Record the changes included in every GitHub push here, with the date and validation performed. Add new entries at the top.

## 2026-12-09 — Immediate opening engagement and nearest-target approach

- Removed the randomized opening attack delay so fighters enter their first exchange as the bout begins; travel and weapon windup still determine when contact occurs.
- Nearest-target choice now has no distance hysteresis margin; exact ties retain the current target or resolve in stable roster order.
- Fighters begin direct approach movement as soon as current recovery permits, then reach the existing weapon-contact spacing. Existing walk speed, strike windup/recovery, hit pauses, and obstacle detours remain unchanged.
- Applied shared model/rendering behavior to campaign and Quick Battle; bumped their model and game script cache versions.
- Validation: code reviewed against the agreed opening-behavior scope; `git diff --check` passed. Automated bout tests were not run in this turn.

## 2026-12-09 — Confirmed first combat behavior pass (planning only)

- Recorded the player's chosen rules: ready fighters attack immediately in usable weapon range, choose the nearest living enemy, and move directly toward that enemy until reaching usable range. No deliberate reading pause or circling.
- Clarified that actual attack/defense/recovery actions still finish before the next action, and exact distance ties should be deterministic to avoid flicker.
- Validation: reviewed the scope against the combat-first roadmap. Documentation only; no gameplay, artwork, or executable changes.

## 2026-12-09 — Agreed development roadmap (documentation only)

- Added ROADMAP.md with fighting engagement and unnecessary shuffling as the first priority. Further features wait until the player is satisfied with combat; the roadmap is not blanket implementation approval.
- Recorded class roles, balanced Datu leadership, campaign improvements, lively village routines and character interactions, five future classes, and limited ammunition with safe retrieval.
- Recorded distinct faction designs with two looks per class, including future classes; situational pushes starting with the Shield Fighter; and planted evasion with explicitly approved class exceptions.
- Added a coordinated sprite production checklist and animation quality plan covering identities, transitions, foot anchors, frame timing, contact synchronization, and review before applying artwork.
- Linked the roadmap from README.md and added future-session guidance in AGENTS.md.
- Validation: reviewed priority order and planning-only scope; git diff --check passed. No gameplay, balancing, executable code, or artwork changes; runtime tests were not required for documentation.

## 2026-12-09 — Body avoidance and closer-threat targeting in group bouts

- Added arena navigation with detour routes around bodies, route-length approach timing, collision separation, swept head-on crossing checks, boundary yielding and fixed fallen obstacles. Contact pairs retain their weapon offset while other fighters clear the lane. Group contact slots can reposition around a blocker without collapsing weapon spacing; recovery and lane-clearing movement are scheduled before impact.
- Shared collision-adjusted contact positions and facing between simulation and choreography, replacing the old orbit-based distance estimate for target decisions. Fighters finish their current action, then may change to an enemy more than three arena units closer; nearly equal threats retain the current focus. This lets a solo fighter answer a nearer enemy in a 2v1 without rapid one-pixel target flipping.
- Removed decorative support movement and disabled occupied-fighter assistance. Free fighters can still acquire an enemy already fighting an ally, but no one leaves a living engagement just to provide help. Preserved skills, zero-damage blocks, class timing, guard footwork, fallen poses, Datu sides and existing saves. Added navigation tests and updated model/renderer cache revisions.
- Validation: navigation tests cover four routes/13 obstacle segments, boundaries, swept crossing, crowded rigid contact pairs and fixed fallen blockers. The 480 group-bout focus tests covered 82,678 strikes, nearer-threat changes, distance ties, retargeting after falls and no occupied assistance. Existing 2,608 class/team bouts, 450 range bouts, 512 damage/mercy bouts, caption regression, transition and packed-sprite checks passed. Final browser regression passed 14,840 fighter samples, 124 exact/minimum-gap weapon contacts, 863 active-guard samples, six detour routes, 50 occupied defenses, a walking-continuity bound, and all fallen/Datu cases. Full 10v10 playback passed 1,521 sampled frames; standing/fallen body separation stayed above 19.98 arena units in both group fixtures. A playable 2v2 completed at 0:35 with no warnings/errors; visually reviewed group combat.

## 2026-12-09 — Meet approaching enemies and maintain an active guard

- Free opponents split the remaining approach distance, with both visibly walking before contact. Already occupied defenders keep their current engagement and defend against newcomers instead of walking away to greet them. Shared approaches respect previous recovery and retain weapon-specific contact spacing; initial approaches now start from their recorded origins rather than a moving patrol point.
- Added eased, small guard-weight shifts and occasional short step animations while idle within range. Shifts move away from the opponent, remain bounded, and stop for attacks, reactions, falls, finished bouts and reduced-motion mode. Main target locks, nearest-target acquisition, ally assistance, faster combat timing, walking speeds and saved campaigns remain intact. Bumped the renderer cache revision.
- Validation: browser regression passed 9,504 fighter samples, 499 active-guard samples, 60 guard-step samples, 29 shared approaches, 40 occupied defenses, eight explicit halfway/mid-approach cases across all classes and both facings, 80 exact/minimum-gap weapon contacts, eight in-range no-drift cases, 10v10 rendering, all passives, 24 fallen outcomes and Datu sides. A real 4v4 completed at 1:09 with no warnings/errors; visually reviewed combat. Existing 480 nearest-target/ally-focus bouts, 512 damage/block/mercy bouts, production caption regression, transition and syntax checks passed.

## 2026-12-09 — Nearest enemy acquisition and help without opponent swaps

- New targets are selected by proximity instead of ally-assistance, HP or crowd scores. Already engaged enemies remain eligible, allowing a newly free fighter to help an ally against the same opponent. Persistent focus keeps the receiving ally on its living target; assistance does not cause a chain of opponent exchanges. Existing reactive skills and faster combat timing remain intact.
- Recorded focus acquisition time for regression checks and updated the deterministic browser fixture to cover all four passives under the new nearest-target matchups. Updated the model cache revision and targeting documentation.
- Validation: 480 group bouts covered 78,708 strikes, 3,176 nearest-target selections, 518 joins to an ally's existing engagement, retained living targets and reacquisition after falls. Existing 2,608 class/team bouts, 450 range bouts and 512 damage/mercy bouts passed. Browser regression passed 9,264 fighter samples, 82 exact/minimum-gap contacts, eight stationary cases, seven focus changes only after falls, all class passives, 10v10 rendering and fallen/Datu checks; logs were clear.

## 2026-12-09 — Quicker combat and persistent group targets

- Shortened all four classes' base attack windups/recovery by about 30% and attack intervals by about 22%. Kept every class's movement speed and the shared playback rate unchanged, so walking does not speed up. Attack animation clocks now follow each planned exchange's actual windup/recovery, including shortened combo beats and missed-attack recovery.
- Added persistent model focus: fighters keep a living, reachable target until it falls or becomes invalid. Removed the score penalty for continuing against the previous opponent. Reactive specials may strike another attacker without replacing the main focus. Idle facing follows combat focus instead of the nearest enemy, and committed fighters avoid support-movement detours while their own target remains alive.
- Preserved class speed ordering, traits, once-per-bout skills, wide weapon contact/body spacing, successful blocks preventing all damage, approved fallen poses, Datu positions and campaign saves. Updated model/game cache revisions and the documented class timing table.
- Validation: new 480-bout group focus regression covered 89,004 strikes, target acquisition after falls, no abandonment of living focus, reactive specials and unchanged walking speeds. Existing 2,608 class/team bouts, 450 weapon-range bouts, 512 damage/mercy bouts, production caption regression, pose transitions and packed sprite tests (including 416 spacing checks) passed. Browser regression passed 10,848 samples, 90 weapon-contact/minimum-gap checks, eight stationary cases, eight focus changes only after falls, all passives, 10v10 rendering and fallen/Datu checks. A real 4v4 completed at 1:04 with no warnings/errors; visually reviewed combat and body spacing.

## 2026-12-09 — Fix Quick Battle freezing and increase body spacing

- Fixed the actual Quick Battle frame-loop exception: newer attack clips such as close spear jabs and knife lunges have no legacy move definition, but caption rendering dereferenced their label unconditionally. Captions now resolve native profile names first, then optional legacy labels, then a safe generic label. Added a regression that executes the production caption function for every native profile, legacy-only clips, unknown clips and skills.
- Moved unified hit contact to the defender's forward body edge instead of centre, moved guard contact slightly outward, and selected a more extended existing knife-strike painting. Ordinary attacks retain at least 24 arena units of horizontal body spacing while preserving exact weapon contact, separate class reach, lunges, stationary engagement, zero-damage blocks and existing skills. Updated affected script cache revisions.
- Validation: observed the reported label exception in the user's live Quick Battle logs. A real local 4v4 completed uninterrupted in 1:17 with a knockout result and no warnings/errors. Visually reviewed fighting distance. The browser regression passed 14,672 fighter samples, 93 exact/minimum-gap weapon contacts, eight stationary cases, 10v10 rendering, passive/lunge/recovery checks, fallen outcomes and Datu sides. Packed-sprite tests passed 416 spacing checks across all class/faction/visitor appearances, both looks and both bout directions. Caption regression, 450 range bouts, 512 block/mercy bouts, 2,608 class/team bouts, syntax and transition checks passed.

## 2026-12-09 — Stop advancing once the target is in reach

- Removed combat patrol drift between exchanges and the repeated translation of both fighters toward each other. Attackers now close only the distance needed for the selected weapon contact; engaged targets stay planted, and crowd adjustments cannot advance an already-in-range attacker.
- Fighters hold their last combat position until an approach, target change, dodge, pushback or attack-specific spacing requires movement. Preserved deliberate lunges, spear spacing, exact weapon contacts, class timing, passive/skill rules, falls and saved campaigns. Bumped the game script revision.
- Validation: browser regression passed 14,224 fighter samples, 91 weapon-contact checks, eight stationary-position cases (all four classes, both facings), in-range forward-motion assertions, physical lunges/recovery, four legal pushbacks, 10v10 rendering, 24 fallen outcomes and Datu spectator checks. Browser logs were clear. The 450 seeded weapon-range bouts, 512 damage/block/mercy bouts, syntax and transition checks passed.

## 2026-12-09 — Per-attack weapon spacing and committed lunges

- Added separate ordinary-attack profiles and painted contact points: close shield bashes/short cuts, long spear thrusts and compact jabs, medium blade cuts/stepping thrusts, and close knife strikes/lunges. Full thrusts require spacing; spears make room when possible and use a 65%-damage close jab when crowded. Class base reach now follows spear > blade > shield > knives.
- Blade and knife lunges move the body forward during windup. Dodged lunges add 400–480ms (blade) or 360ms (knives) of mandatory recovery. Pose selection, weapon contact and impact timing agree; fixed final-frame selection to honor per-class windup/recovery mapping. Added range explanations to Quick Battle and spacing/recovery notes to battle logs.
- Preserved once-per-bout special triggers, class passives/speeds, zero-damage blocks, saved campaigns, approved fallen poses/breathing and Datu sides. Updated script/cache revisions; existing painted assets are reused without weapon stretching.
- Validation: 450 new seeded range bouts covered every attack profile, 2,105 spacing backsteps, 1,261 crowded close jabs and 1,579 missed-lunge recoveries. Existing 2,608 class/team bouts, 512 block/mercy bouts, packed sprite/renderer checks, anatomical-height checks and transition tests passed. Browser regression passed 13,144 fighter samples, 91 exact weapon-contact checks, physical lunge/recovery assertions, all four passive activations, 10v10 rendering, 24 fallen outcomes and 72 collapse samples. Local browser logs were clear.

## 2026-12-09 — Repeatable class traits and separate combat speeds

- Added behavior-based class passives for every faction/look: Shield's Steady Guard ends blocked combos; Spear's Keep Your Distance pushes back clean approach hits with room behind the opponent; Blade's Relentless Pressure stacks a capped block-chance reduction on consecutive blocked strikes; Skirmisher's Exploit Opening improves closing speed and attack readiness after a dodge. Traits are independent of the opposing class and existing once-per-bout specials.
- Separated attack windup, movement and recovery by class. Shield fighters move slowly and remain planted while guarding; spears have deliberate thrusts and longer recovery after dodged attacks; blades step into clean-hit pressure; skirmishers close and recover quickly. Personal speed, injury, fatigue and capped level growth apply. Windup/recovery animation timing is mapped around the exact weapon-contact instant, and approaches account for individual movement speed and recovery.
- Added bounded, crowd-aware pushback choreography, passive combat cues respecting the Combat cues toggle, trait/speed descriptions in profiles and lineup guides, a Quick Battle class guide, and separate passive activation counts in campaign summaries. Preserved existing saves, special triggers and one-use limits, zero-damage blocks, falls/breathing, equal body heights and Datu spectator positions.
- Validation: 2,608 seeded class/team bouts covering all passives against multiple classes, both HP bands for dodge openings, speed/pressure caps, 2v2/4v4/10v10, skill limits, HP validity and summary totals. Existing 512-bout damage/mercy rules and pose-transition tests passed. Browser regression passed 14,520 fighter samples, all four passive activations, class speed profiles, seven legal pushbacks, 10v10 rendering, 24 fallen-outcome cases, 72 collapse samples and Datu checks. A playable 4v4 bout completed; inspected all four class guides; browser logs were clear. Updated model/game/duel cache versions.

## 2026-12-09 — Uniform character stature and corrected Datu sides

- Standardized the anatomical standing height of all current Mandirigmas, factions, looks, neutral recruits, Datus and villagers. Measured visible head/sole landmarks instead of entire sprite bounds so hair, weapons and ornaments do not alter body size; removed the spear class's special enlargement. Natural posture changes and existing artwork remain intact.
- Matched the collapse connecting poses to the shared body scale and rebuilt all 77 village/combat textures, directional contact points and packed frame metadata.
- Placed the player Datu at the left arena rail and the enemy Datu at the right, both facing inward. Corrected the player's entry walk and matched both Datus' arena body scale to the fighters.
- Validation: actual packed-pixel measurements for 77 appearances across 42 identities found a 94–95px forehead-to-sole range (one pixel of raster rounding). All sprite/renderer, 512-bout rule and transition checks passed. Browser regression passed all four classes, both facings, 24 fallen-outcome cases, 72 collapse samples and explicit player-left/enemy-right spectator assertions. Visually reviewed the arena and village lineup; browser logs were clear. Updated cache revisions to prevent old atlas layouts from being reused.

## 2026-12-09 — Natural falls into approved downed and dead poses

- Applied the approved unarmed connecting poses to all four Mandirigma classes, both looks, all factions and neutral recruits. Knees buckle and the body lowers through hip/shoulder contact before reaching the exact approved resting sprite. Fatal falls recoil backward onto the back, with feet toward the last attacker.
- Added class-specific gravity-eased equipment drops and 23 animation samples over 900ms. Preserved living chest breathing, motionless corpses, reduced motion, immediate knockout/mercy, all attack/impact timings, combat rules, campaign saves and both Datu spectators.
- Corrected faction palettes for the warm indigo shades in the new intermediate poses. Reused identical packed tiles across directional clips so the added animation does not inflate atlas memory. Saved the approved ImageGen sheet and prompt and updated cache revisions and rebuild documentation.
- Validation: sprite/renderer checks passed for 42 appearances, 77 textures, 3,752 directional clips, 30,710 frame checks and 5,432 draws; checked progressive body lowering, 900ms fall timing, transitions into breathing/resting poses and faction palettes throughout the fall. Existing 512-bout rules and transition checks passed. Browser regression passed a complete deterministic 4v4 bout, 24 class/outcome/attacker-side cases, 72 intermediate-collapse samples and both Datu spectator checks; browser logs were clear. Visually reviewed the integrated collapses, class equipment and corrected faction colors.

## 2026-12-09 — Approved grounded poses and rival Datu spectator

- Replaced rotated-standing fallen art with the approved side-lying downed and supine dead poses for all four Mandirigma classes, both looks, all three factions and neutral recruit appearances. Kept class-specific dropped weapons/shields and restrained blood patches, with consistent body scale and separate palettes for grounded clothing.
- Downed survivors have partly open eyes, an injury-clutching hand and subtle chest breathing; their heads, feet and equipment stay grounded. Dead fighters remain still after the victim reaction, with the entire pose mirrored so their feet point toward the last damaging attacker. Existing collapse durations, combat pacing, zero-damage blocks, immediate mercy and saves are preserved.
- Added the rival Datu watching from the opposite arena rail during entry, combat and results, using the enemy faction's appearance. Both Datus watch Quick Battle too; Datu bouts omit spectators to avoid duplicating fighting leaders.
- Saved ImageGen source sheets and exact prompts, updated the reproducible packer and documentation, and bumped texture/script cache revisions.
- Validation: 42-appearance sprite/renderer checks passed across 77 textures, 3,752 directional clips, 19,670 frame checks and 5,432 draws, including all grounded faction palettes, live breathing, still corpses and reduced motion. Existing 512-bout rules and transition tests passed. Browser regression completed a deterministic 4v4 bout with 16,552 fighter samples, 803 blends, 42 zero-damage blocks and 24 class/outcome/attacker-side cases; checked both spectators and their absence in Datu bouts. Visually inspected faction-colored grounded poses and both Datus in a playable 4v4 bout; browser logs were clear.

## 2026-12-09 — Distinct fallen states and zero-damage blocks

- Separated collapse, downed breathing and death animations for all fighting appearances. Survivors breathe subtly after settling; dead victims react and remain motionless in a distinct relaxed pose. Added DOWN/DEAD markers and respected reduced-motion settings.
- Fixed missing campaign death tracking with shared lifecycle initialization for campaign and Quick Battle, preserved collapse progress when a death outcome arrives, and kept survivor breathing active on result views. Mercy remains immediate and the victor performs no additional finishing strike.
- Made all successful blocks prevent HP damage, including normal attacks, combos and Guard Break. Guard Break remains a heavy overhead strike whose bonus damage requires an unblocked hit. Updated skill descriptions, class advantages and block logs; verified summaries and hit effects follow the HP changes.
- Added fallen-state preview controls and rebuilt/cache-versioned the packed combat textures and frame metadata.
- Validation: 512 simulated bouts covering 4,185 blocks, 1,105 blocked combo strikes, 145 blocked skill strikes, both Guard Break outcomes, immediate mercy and summary totals. Sprite/renderer checks covered 42 appearances, 3,752 directional clips, 19,606 frame checks and 5,432 draws, including living breathing, still corpses, markers and reduced motion. Browser regression passed a complete 4v4 bout with 42 zero-damage blocks and all 12 class/outcome combinations (spared, fatal and killed); browser logs contained no warnings or errors.

## 2026-12-09 — Smoother action transitions and left/right bouts

- Restricted bout facing to left/right while retaining free movement around the arena in both campaign and Quick Battle. Village walking remains available in all eight directions.
- Played connecting attack windup and recovery paintings within the existing move windows, eased guard/dodge anticipation, and reversed the guarded walk cycle for retreats. Total move durations and exact impact times are preserved across every class and move.
- Added brief foot-aligned entry/recovery blends, opaque body composition and clean interruption handling. Damage contacts, hit reactions, facing flips, reduced motion and knockout completion remain immediate.
- Updated campaign/arena entry points, cache versions, the animation review page and rebuild documentation.
- Validation: transition clock/interruption tests; 42-appearance renderer checks including 17,196 packed-frame checks and 4,942 draw calls, all move duration/impact comparisons and blend/pivot composition checks. The real browser renderer completed a deterministic 4v4 regression with 11,160 fighter samples, both side facings, 111 pixels of vertical travel, active pose blends, correct final knockout health and clean replay reset. Inspected the playable 4v4 bout and northwest village walking; browser checks reported no warnings or errors.

## 2026-12-09 — Unified character style for village and bouts

- Applied the approved compact pixel-art style to all four Mandirigma classes, both looks, all three factions, three Datus, village staff and roaming residents. Neutral travel outfits preserve recruit identities before faction clothing is equipped.
- Added separate village and armed bout movement in all eight directions, with class-specific attacks, guards, dodges, hit reactions, skills and collapses. Village weapons remain sheathed or strapped; Datus and staff use the same proportion and pixel-detail standard.
- Removed the forced side-facing presentation for the new fighters while retaining existing combat move timings, impact frames, automatic triggers, damage rules and campaign saves. Contact coordinates follow the new directional weapon poses.
- Added trimmed texture packing with individual frame pivots, crisp rendering and a loading guard that prevents old procedural sprites flashing while new sheets load. Updated both campaign and standalone Quick Battle entry points and expanded the save-independent sprite review page.
- Saved ImageGen source boards, exact prompts and the rebuild script under `art/sprites/unified`. Validation: 42 appearances, 77 packed textures, 3,472 directional clips, 16,268 frame checks and 4,942 actual renderer calls; legacy fallback checks, JavaScript syntax and entry-point checks. Inspected the village and roster portraits, resumed the existing local four-fighter campaign, and played browser 4v4 bouts ending by knockout at 36 and 42 seconds, with each side winning a bout. Campaign and Quick Battle logs reported no warnings or errors.

## 2026-12-09 — Uniform village Mandirigma outfits and movement

- Added dedicated village sprite sheets for all four classes, both looks, and all three factions (24 appearances), using the approved adult pixel-art style and lighter everyday outfits.
- Added relaxed breathing idles, twelve-frame walks in eight directions, and matching resting and unarmed training frames. Shields ride on backs, spears are strapped with covered points, blades stay sheathed at the hip, and knives stay in belt sheaths.
- Corrected the renderer that previously replaced village walking with armed combat animations. Village sheets keep their own faction palettes, pivots, and proportions, and use distance-based walking cadence. Existing saved fighter identities select their matching village look automatically. Visitors keep neutral travel cloth until recruited into the faction.
- Included six source turnarounds, generation prompts, a deterministic sheet builder, and a save-independent sprite review page. Combat sheets and campaign rules are unchanged.
- Validation: JavaScript syntax and diff checks; all 24 appearances, 384 directional clips, 3,072 frames, and 1,152 calls through the actual renderer checked for coverage, motion, clipping, pivots, and combat separation. In an isolated local browser campaign, recruited Lakambini, verified the same class and name, and reloaded to confirm the four-fighter roster and 40-gold balance. Inspected directional walking and rear-facing stowed gear, plus resting poses; browser logs contained no warnings or errors.

## 2026-12-09 — Live browser recruitment and campaign persistence

- Recruited Amihan through the live Gathering Place, confirmed the same name, class and personality, and resumed the saved campaign after reload.
- Played Amihan’s day-3 campaign bout through its 44-second result and verified the saved day-4 progression and 72-gold balance after reloading.
- Advanced into rivalry two to exercise the paid-hire path. Recruited Liway Sinta for 24 gold, confirmed the balance changed from 136 to 112 once, reopened recruitment to check that the offer was gone, and reloaded to verify the same level-2 Merciful Blade Fighter and payment history.
- The exercised browser flows reported no warnings or errors. No reproducible defect was found, so this update records validation.

## 2026-12-09 — Campaign, recruitment, and combat verification

- Verified the latest campaign can resume through the live main menu and enter the Gathering Place.
- Checked live visitor appearance previews and an animated Quick Battle with visible hit reactions and changing health.
- Exercised 30 complete twenty-day rivalries and 253 recruitments with isolated campaign data, including save serialization, unique fighter IDs, faction appearance, one-time payment, and repeated recruitment attempts.
- Validation found no reproducible failure in these flows. All literal local art references resolve. The observed live browser session reported no warnings or errors.

## 2026-12-08 — Dangal ng Nayon campaign, village, and combat update

- Introduced the Dangal ng Nayon main menu, campaign creation, settings, and Quick Battle with fighter appearance previews and compact class advantages, skills, and stats.
- Added fullscreen layouts and in-world campaign controls, resource icons, wooden building signs, proximity visibility, and softer sign occlusion.
- Expanded the village with updated terrain, proportioned trees, eight-direction Datu and villager walks, roaming between work tasks, depth sorting, and selective roof and leaf transparency.
- Added walk-in entrances and matching, character-scaled interiors for the Healing House, Training Yard, Gathering Place, Farm, and Arena Gate. Added staging and a transition into the circular arena.
- Integrated class-specific attacks, combos, blocks, dodges, hurt, and downed animations. Added two faction variants for each class for Olive and Rattan, Indigo and Clay, and Rust and Sand, with consistent village and battle identities and softer sprite lighting.
- Added the circular arena fence and animated audience, subtle blood and floor drops, distinct combat sounds, thin health bars, and small fading damage numbers.
- Slowed battle movement and action pacing; added local impact pauses, heavy-hit stagger, planted block recoil, clearer dodge recovery, and team support and target switching. Shared combat behavior covers campaign and Quick Battle formats.
- Extended rivalries to 20 days, scheduled bouts and visitors, and a saved random day from 15–20 for the 5v5 Datu showdown. Added Datu combat animations and Rally Command / Breaking Arc cues.
- Clarified fight rewards, wager profit or loss, and projected gold balances, with green gains and red losses.
- Added 24 neutral visitor appearance sets and before/after recruitment previews. Recruitment adopts the Datu's faction outfit while preserving the fighter's identity, stats, and existing village actor; fixed the recruitment ID transition.

Validation: JavaScript syntax and whitespace checks; faction animation and combat checks for 1v1, 2v2, 4v4, and 5v5; 24 visitor identity, recruitment, and asset checks; live browser recruitment verified the roster increase, one-time gold deduction, and saved campaign reload without console errors.
