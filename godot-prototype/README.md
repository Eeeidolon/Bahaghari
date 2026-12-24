# Fight prototype (Godot 4.8)

One automatic bout, Blade Fighter vs Spearfighter, with newly drawn pixel-art
characters animated on a skeleton. The live browser game is separate and unchanged.

Open this folder in Godot 4.8 and press Play. **Showing: new/old** switches the
same fight between the new characters and the current sprites.

| File | Purpose |
| --- | --- |
| `scripts/bout_sim.gd` | 1v1 Blade/Spear rules, ported from `../game-model.js` |
| `scripts/poses.gd` | Every pose and move: edit these tables to change the animation |
| `scripts/fighter.gd` | Planted-foot stepping, cloth motion, the fighter's picture in the arena |
| `scripts/puppet.gd` | Skeleton and part drawing on a small pixel grid |
| `scripts/pixel_part.gdshader` | Snaps every part to whole pixels and the fighter's palette |
| `scripts/main.gd` | Fight timing, footwork, camera, interface |
| `tools/draw_parts.py` | Draws the characters and their ten facial expressions, packs `art/*_parts.png` |
| `tools/pack_single_page.py` | Packs the web export into one HTML file |

Checks, run from this folder:

```sh
node tests/reference.cjs > /tmp/ref.json
godot --headless --path . --script tests/parity.gd -- /tmp/ref.json   # rules match the live game
godot --headless --path . --script tests/soak.gd -- 1 60              # whole fights at 60 fps
```

Known differences from the live game: exchanges are spaced out slightly so each
windup is visible, and fighters stand where the new weapons reach. The rules
port uses the simple contact spacing in `game-model.js`, not the browser's
sprite-measured spacing, so a given seed can play out differently in the browser.
