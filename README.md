# Dangal ng Nayon

Dangal ng Nayon (originally Bahaghari) is a browser strategy game about a Datu leading a fictional, Philippines-inspired settlement. You manage Mandirigmas, choose who enters a bout, and pick their stances. Fighters move, choose targets, attack, and use their class skills automatically.

See [CHANGELOG.md](CHANGELOG.md) for the changes and validation recorded with each GitHub push.

[Play on GitHub Pages](https://eeeidolon.github.io/Bahaghari/)

## Continue on another device

Clone [Eeeidolon/Bahaghari](https://github.com/Eeeidolon/Bahaghari) and open the resulting folder as your workspace.

```sh
git clone https://github.com/Eeeidolon/Bahaghari.git
cd Bahaghari
```

On an existing clean checkout, run `git pull --ff-only` before editing. Commit and push code and any new assets before switching devices. The live game is published from `main` through GitHub Pages. Campaign progress is stored in the browser profile that played it.

To test locally, serve this folder with a static web server and open `index.html` through that server. The game has no install or build step. For example, with Python installed, run `python -m http.server 8000` and visit `http://localhost:8000`. The optional sprite preview lives at `art/sprites/mandirigmas/preview.html`.

## Current gameplay

- The village has a farm, Healing House, Training Yard, Gathering Place, and Arena Gate. The roster trains, heals, goes on community requests, and can grow through recruits.
- Twenty-day rivalries have bouts on days 3, 6, 9, and 12. A saved random day from 15–20 hosts a 5v5 showdown with four Mandirigmas and one Datu per side. Other days allow training, recovery, requests, and recruitment.
- Choose an outfit color when creating a campaign. The rival receives a different color. Visitors walk to the Gathering Place, remain for three days, and adopt your color when recruited.
- The four classes are Shield Fighter, Spearfighter, Blade Fighter, and Skirmisher. Each has two appearances, an automatic signature skill, and eight-direction combat sprites.
- Fighters step into weapon-specific range before a strike. The visible weapon tip, guard or hit point, and recoil share the same impact timing. Dodges clear the strike, and the bout ends on the final knockout or a decision.

## Project map

| File or folder | What it controls |
| --- | --- |
| `game-model.js` | Campaign state, roster rules, bout simulation, and results |
| `game.js` | Village interactions, campaign UI, save handling, and battle playback |
| `pixel-art.js` | Canvas drawing, animation frame selection, and combat effects |
| `index.html` and `styles.css` | Browser entry point and interface styling |
| `art/scenery/` | Village, arena, and room backgrounds |
| `art/sprites/mandirigmas/` | Generated sprite sheets and the source data and atlas for rebuilding them |

Rebuild the sprite sheets with Node.js when changing their source:

```sh
node art/sprites/mandirigmas/build-sheets.cjs
```

Commit the generated sheets and both atlas files with sprite changes. Update the asset version query strings when publishing changed scripts or sprite images so browsers load the new files.
