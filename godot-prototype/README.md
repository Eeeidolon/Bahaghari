# Fight prototype (Godot 4.8)

One automatic bout between any two of 57 fighters: Blade, Spear, Shield,
Skirmisher, Heavy, Brawler, Staff, Archer and Javelin characters from all three
factions, plus the three Datus, rebuilt as jointed characters. The live browser
game is separate and unchanged.

Open this folder in Godot 4.8 and press Play. **Change fighter** and
**Random pair** choose who fights. The game opens with a main menu: the campaign "Three Seasons, One Honor" (Tagtanim, Tag-ulan and Tag-ani, then a new year); Quick Battle, from one against one to five against five with nothing at stake; and the Free Village, with its own levels, gold and injuries. The Free Village is small: walk with the arrow keys or WASD, or tap; **Arena Gate** leads to the fights and **Village** leads back.

| File | Purpose |
| --- | --- |
| `scripts/bout_sim.gd` | 1v1 rules for the nine classes and the Datus, ported from `../game-model.js` |
| `scripts/team_sim.gd` | Many against many: whom to fight, how to get there and whose turn it is, on the 1v1 rules |
| `scripts/team_view.gd`, `scripts/quick_board.gd` | How such a battle looks, and the board where it is put together |
| `scripts/poses.gd` | Every pose and move: edit these tables to change the animation |
| `scripts/ways.gd` | The River and Hawk sets of moves, set aside for now (`Poses.many`); `poses.gd` holds the Mountain set |
| `scripts/wardrobe.gd` | Mixes a random mandirigma from the cut sprites of their village: in the arena, in the village and as a portrait |
| `scripts/people.gd` | Names, traits, stories and looks of random mandirigmas, set aside for now (`People.random`) |
| `scripts/fighter.gd` | Planted-foot stepping, cloth motion, the fighter's picture in the arena |
| `scripts/puppet.gd` | Skeleton and part drawing on a small pixel grid |
| `scripts/pixel_part.gdshader` | Keeps turning parts in crisp, original-colour pixels |
| `scripts/shots.gd` | Arrows and javelins in flight and on the ground |
| `scripts/main.gd` | Fight timing, footwork, camera, interface |
| `tools/cut_parts.py` | Cuts the roster sprites into parts, repairs erased pixels, adds faces, packs `art/*_parts.png` (run from the repository root) |
| `tools/village_colors.py` | Measures the color card of each village from its fighters |
| `tools/make_village_heads.py` | Marks where the head is on every village figure, so that a random mandirigma can wear another one; `tests/new_people.gd` and `tests/walkers.gd` take pictures of random people |
| `tools/roster.py` | Where to cut each fighter: outlines, joints and hand repairs |
| `tools/pack_single_page.py` | Packs the web export into one HTML file |

Checks, run from this folder (tests/village.gd -- 0, 1 or 2 watches village life with one faction):

```sh
node tests/reference.cjs > /tmp/ref.json
godot --headless --path . --script tests/parity.gd -- /tmp/ref.json   # rules match the live game
godot --headless --path . --script tests/tribe.gd -- 0   # talent rules, and what each skill is worth (parts 0 to 3)
godot --headless --path . --script tests/balance.gd -- 0 # who beats whom, shots against close combat; 1 and 2: what attributes are worth
godot --headless --path . --script tests/matchup.gd   # the comparison before a fight shows what really happens in it; with a folder it takes pictures
godot --headless --path . --script tests/quick.gd   # quick battles keep nothing and leave every save alone
godot --headless --path . --script tests/team_rules.gd -- 200   # many against many: fair to sides and classes, always ends
godot --headless --path . --script tests/clash.gd -- 0 7   # and as shown: nobody jumps, every blow reaches, a replay is the same
godot --headless --path . --script tests/care.gd   # days, gold, injuries and healing beds
godot --headless --path . --script tests/season.gd -- 0 40   # the campaign's rules, saves and whole seasons (other part numbers: other seasons)
godot --path . --script tests/season_screens.gd -- 0 [folder] [seed]   # plays all three seasons by their buttons (0, 1 or 2: the village); after the seed "rain" or "six" starts in Tag-ulan, "harvest" or "third" in Tag-ani with eight fighters
godot --path . --script tests/lodge.gd -- /tmp   # presses the mandirigma screens and takes pictures
godot --headless --path . --script tests/soak.gd -- 1 171             # whole fights at 60 fps, every fighter
godot --headless --path . --script tests/grip.gd                       # both hands stay on long weapons
```

Known differences from the live game: exchanges are spaced out slightly so each
windup is visible, and fighters stand where the new weapons reach. Archers
and Javelin Fighters stand further back so their shots can be seen in flight. The rules
port uses the simple contact spacing in `game-model.js`, not the browser's
sprite-measured spacing, so a given seed can play out differently in the browser.
