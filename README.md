# Dangal ng Nayon

**Honor binds the village.**

Lead a fictional, Philippines-inspired settlement as its Datu. Prepare your Mandirigmas, choose your lineup and stances, and watch automated arena bouts unfold. Originally named **Bahaghari**, the game runs in your browser with no installation or build step.

**[Play now](https://eeeidolon.github.io/Dangal-ng-Nayon/)** · [What's changed](CHANGELOG.md) · [Roadmap](ROADMAP.md) · [Report a bug](https://github.com/Eeeidolon/Dangal-ng-Nayon/issues)

![Indigo and Clay village scenery: thatched buildings, a training yard, gardens, and a riverside bridge](art/scenery/indigo-clay/village.png)

*Indigo and Clay village background artwork used by the game; characters and interface are rendered separately.*

## Your role as Datu

- **Prepare your village.** Train fighters, treat injuries, welcome recruits, and take on community requests.
- **Choose your team.** Pick the Mandirigmas and stances for each bout, balancing preparation with recovery.
- **Watch the fight unfold.** Fighters move, select targets, attack, and use class skills automatically.
- **Face your rival.** Lead your settlement through a twenty-day rivalry toward its final team showdown.

## Start playing

Open **[Dangal ng Nayon on GitHub Pages](https://eeeidolon.github.io/Dangal-ng-Nayon/)** and choose **New Campaign** to begin, or **Quick Battle** to try a bout. Campaign progress stays in the browser profile where you played.

This is a work in progress. Fighting behavior and readable combat are the current development priorities; see the [roadmap](ROADMAP.md) for agreed plans and the [changelog](CHANGELOG.md) for published changes and validation.

## Built with

JavaScript, HTML, CSS, and Canvas. The game is a static site published through GitHub Pages.

## Run locally or continue on another device

Clone [Eeeidolon/Dangal-ng-Nayon](https://github.com/Eeeidolon/Dangal-ng-Nayon) and open the resulting folder as your workspace.

```sh
git clone https://github.com/Eeeidolon/Dangal-ng-Nayon.git
cd Dangal-ng-Nayon
```

On an existing clean checkout, run `git pull --ff-only` before editing. Commit and push code and any new assets before switching devices. The live game is published from `main` through GitHub Pages. Campaign progress is stored in the browser profile that played it.

To test locally, serve this folder with a static web server and open `index.html` through that server. The game has no install or build step. For example, with Python installed, run `python -m http.server 8000` and visit `http://localhost:8000`. The optional sprite preview lives at `art/sprites/mandirigmas/preview.html`.

## Current gameplay

- The village has a farm, Healing House, Training Yard, Gathering Place, and Arena Gate. The roster trains, heals, goes on community requests, and can grow through recruits.
- Twenty-day rivalries have bouts on days 3, 6, 9, and 12. A saved random day from 15–20 hosts a 5v5 showdown with four Mandirigmas and one Datu per side. Other days allow training, recovery, requests, and recruitment.
- Choose an outfit color when creating a campaign. The rival receives a different color. Visitors walk to the Gathering Place, remain for three days, and adopt your color when recruited.
- The four classes are Shield Fighter, Spearfighter, Blade Fighter, and Skirmisher. Each has two appearances, a repeatable passive and an automatic once-per-bout signature skill. Village movement uses eight directions; bouts face left/right while moving freely.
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

## Class passives and combat speeds

Passives react to combat behavior rather than the opposing class. They apply to all current appearances and future opponents with compatible actions. Existing special skills remain separate and once per bout.

| Class | Passive | Base windup | Movement | Recovery |
| --- | --- | --- | --- | --- |
| Shield | Steady Guard ends an enemy combo when a combo strike is blocked; guarding slows movement. | 455ms | 0.78× | 735ms |
| Spear | Keep Your Distance pushes back a clean approach hit when there is space; a dodge against its thrust leaves longer recovery. | 500ms | 1.00× | 965ms |
| Blade | Relentless Pressure reduces the same target’s block chance by 4 points per consecutive blocked strike, capped at 12; resets on hit, dodge, target switch or 3.6s disengagement. Clean hits maintain forward pressure. | 350ms | 1.00× | 735ms |
| Skirmisher | Exploit Opening grants 1.1s of faster closing movement and earlier readiness after a dodge; taking a clean hit ends it. | 245ms | 1.20× | 560ms |

Personal speed, stance, fatigue and injury affect timing; level-based speed growth is capped. The model retains class attack cadence while separating recovery/readiness, and the renderer maps windup/recovery around the same exact impact instant. Fighters enter weapon range before windup. Pushback respects arena edges and nearby bodies. Successful blocks always prevent all damage, including Guard Break.

Fighter profiles and lineup guides show traits and speed stats. Quick Battle’s Battle Options includes a class guide. Combat cues can show passive activations, and campaign debriefs count them separately from special skills. Existing saves and past reports remain readable.

Run `node scripts/check-class-traits.cjs` for seeded class matchups, team bouts through 10v10, passive conditions, speed caps, skill limits and summary totals. The browser regression at `/scripts/bout-motion-check.html?mode=4v4` verifies actual movement profiles, all four passive activations, bounded pushbacks, large-team rendering and existing fallen/spectator behavior.

## Weapon spacing

Each ordinary attack has its own pose and contact point: shield bashes retain a visible body gap, blade cuts have medium reach, knives need a close approach, and full spear thrusts reach furthest. A spear makes space before another full thrust; if nearby bodies or arena edges prevent it, a compact jab deals 65% of ordinary damage. Spear combo jabs use 85%.

Blade and knife lunges take a visible forward step. When dodged, blade lunges add 400–480ms of recovery and knife lunges add 360ms, leaving time for a counter. Existing class speeds, passives and special-skill triggers remain in effect. Blocks prevent all damage. The class guide explains reach without displaying internal arena coordinates.

Run `node scripts/check-weapon-ranges.cjs` for spacing, crowded-jab, reach and missed-lunge recovery checks. The browser motion regression also checks selected attack poses, physical lunge steps, contact geometry, visible recovery and a minimum 24-unit horizontal body spacing at ordinary contacts. Unified contacts use the defender’s front rather than centre, and short knife strikes use the more extended painted pose.

Run `node scripts/check-quick-battle-labels.cjs` for the actual Quick Battle caption function, including newer attack clips that have no entry in the legacy sprite move list. This prevents missing display labels from stopping the frame loop.

Fighters finish their current action and choose a closer living threat when ready to attack. A three-unit distance margin keeps nearly equal threats from causing repeated flips. This lets a solo fighter respond to the nearer attacker in a 2v1. Occupied fighters do not take assistance detours; free fighters can acquire an enemy already fighting an ally. Assistance itself never causes the receiving ally to swap opponents. Idle facing follows combat focus. Run `node scripts/check-target-focus.cjs` for nearer-threat decisions, ties, invalid targets, occupied assistance and unchanged walking speed.

Group movement uses collision-safe detour paths around bodies, shared combat/contact positions for targeting, and separation with swept crossing checks. Attack pairs keep their weapon-contact offset while nearby fighters yield, and planned movement leaves time to clear crowded lanes. Fallen bodies remain fixed obstacles. Run `node scripts/check-arena-navigation.cjs` for routes, boundaries, head-on crossing and contact/fallen constraints.

Free opponents now share the remaining approach distance instead of leaving the defender waiting. A fighter occupied with another living target defends against newcomers without walking away from that engagement. Within range, quiet guard shifts and occasional small steps keep the stance active without advancing into the enemy; attack contacts, falls and reduced-motion mode suppress these offsets. Walking speed and combat cadence remain unchanged.
