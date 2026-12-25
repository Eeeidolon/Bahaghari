# Dangal ng Nayon development roadmap

Agreed with the player on 2026-12-09. Planning only: this document does not authorize implementing the features below. Values and skill details are proposals to test, not final balance commitments.

[Sprite repair queue](SPRITE_REPAIRS.md) tracks nine defective poses and 39 additional high guards.

## Priority and approval gate

**Fix fighting behavior first.** The player wants the fights to match their taste before improving other aspects of the game. Do not move on to campaign expansion, village features, or new classes until the player is satisfied with the fighting and asks to proceed.

Order: fighting behavior → existing class and Datu combat clarity → campaign depth → lively tribe → new classes.

## 1. Fix fighting behavior

Goal: independent instincts, purposeful engagement, and readable exchanges rather than idle spectators or unnecessary shuffling.

- **Agreed behavior under local playtest:** open without a random first-attack wait; select the nearest living enemy with deterministic ties; after recovery, move directly toward the target when out of usable range and arrive at weapon-contact spacing. Attackers can join an ally's current fight immediately. Fighters move through one another and downed bodies without collision avoidance or lane-clearing detours.
- A fighter still completes genuine attack, hit, block, dodge, and recovery animation already in progress before beginning another action. When ready, they hold usable weapon range and attack as soon as their action is ready.
- Support attackers use distinct direct approach angles around an occupied target so the fight spreads without body avoidance or circling detours.
- For the first pass, nearest means nearest by current combat-space distance, without a distance-margin delay that keeps a farther enemy selected. Handle truly equal distances deterministically to avoid flicker.
- Ready fighters engage reachable enemies. An ally engaging a target must not automatically prevent help; multiple teammates may attack the same nearest target.
- Support is active: intercept another enemy, protect an exposed ally, or move into a useful striking position. Loosen restrictive lead-attacker permission rules.
- Keep a target while an exchange makes sense. Switch for immediate threats, endangered allies, or an obstructed approach; avoid constant target swapping.
- Move directly to close distance or regain useful range. Do not detour around allies, enemies, or downed bodies; fighters push through one another while moving. Remove decorative circling and repeated tiny adjustments.
- Accept a useful position, plant, and fight instead of seeking an exact ideal distance.
- Detect stalled approaches and choose another route or nearby opponent.
- Pauses should visibly belong to attacks, hits, blocks, dodges, and recovery, not unexplained indecision. Do not eliminate deliberate recovery simply to increase activity.
- Class instincts are preferences, not restrictions that prevent action.

Apply shared improvements to campaign and Quick Battle, across 1v1, 2v2, 4v4, and 5v5 where available. Evaluate 2v2 first, then larger fights, and verify solo behavior. Preserve established movement speed and impact pauses unless the player explicitly requests an adjustment.

Success: no prolonged unexplained watching, fewer purposeless steps, visible reasons for support and target switches, and player approval of the resulting fight feel.

### Add a six-attribute foundation after engagement feels right

Attributes are a later combat-depth layer, not a replacement for fixing engagement and unnecessary shuffling. Treat these starting values as discussion baselines only; they are not final balance commitments or implementation authorization.

- Use a provisional 0–5 scale and an equal 18-point class budget for the profiles below, so each class has a distinct strength without a larger starting total.
- Keep the existing readable battle stats (HP, attack, movement, block, dodge) available to players. Decide and document how attributes influence them before implementation; avoid double-counting the same effect (for example, Accuracy versus hit chance, Evasion versus dodge, Strength versus attack, and Toughness versus HP).
- Prefer observable behavioral effects as well as numerical modifiers: Instinct may inform timely reactions or support; Evasion should normally preserve world position except for approved class moves; Toughness may reduce stagger; Strength may affect pushes and impact. Ferocity should have a clear tradeoff so it does not simply raise damage for free.
- Test each attribute's contribution in matched 1v1, 2v2, and 4v4 bouts, then verify campaign outcomes. Keep fighters active and purposeful; no attribute should introduce waiting, circling, or forced retreat.

| Class | Accuracy | Evasion | Ferocity | Instinct | Strength | Toughness | Intended emphasis |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Shield Fighter | 2 | 1 | 3 | 3 | 4 | 5 | Endurance, holding ground, and protection. |
| Spearfighter | 4 | 2 | 2 | 3 | 4 | 3 | Precise attacks and controlling approach distance. |
| Blade Fighter | 3 | 2 | 4 | 3 | 4 | 2 | Forceful pressure and combo follow-through. |
| Skirmisher | 3 | 5 | 3 | 4 | 2 | 1 | Evasion, reactions, and exploiting openings. |
| Archer (planned) | 5 | 2 | 3 | 4 | 2 | 2 | Ranged precision with low physical durability. |
| Javelin Fighter (planned) | 4 | 3 | 4 | 3 | 3 | 1 | Aggressive throws and mobile transitions to melee. |

- The Archer and Javelin Fighter profiles preserve their planned limited ammunition and projectile-recovery mechanics as separate class rules, not attribute effects.
- Set baselines for Heavy Fighter, Brawler, Staff Fighter, and any later classes after their combat roles and tradeoffs are agreed. For faction-specific looks and Mandirigma variants, retain class baselines unless a separately balanced character-growth system is approved.
- Later progression may vary individual attributes through training, injury, or recruitment only after the base effects are readable and balanced.

### Mandirigmas made from layers (Godot prototype, player's direction)

- New mandirigmas are put together from separate pieces: build, face, hair, beard, clothes, wraps and weapon, picked at random by rules. The art style must not change, and redrawing pieces and weapons is allowed as long as they keep their identity.
- Three builds: Heavy always big; Shield and Brawler sometimes; the others slim or medium. A big body has a big head. Heavy Fighters are clearly taller and broader than everyone else, because that is who they are; everyone else differs only a little in height, also within a class, so nobody looks like a dwarf. Size gives no hidden bonus.
- Every village has a color card measured from its fighters, and its own clothes, patterns and weapons; a recolor of another village is not enough. New people must pass the color check.
- Everything stays open for new factions. Each faction is a pack of its own (color card, clothes, patterns, hair, weapons, shields, armor, names) read by one shared maker; bodies, joints, movements and class rules are shared.
- Equipment has the same four tiers as the skill tree: Plain, Fine, Master and Heirloom, opening after 0, 5, 11 and 17 points. Weapons, shields and armor look better with each tier through shape and material, not only color. Points allow a tier; the item itself still has to be made, traded for or earned.
- Mandirigmas can die: the more fights behind them, the less likely. No scars.
- **Decided after the player's review:** mandirigmas painted by code do not match the art style and are gone. The 54 known mandirigmas and three Datus stay as cut from their own sprites, and a random mandirigma is mixed only from the cut sprites of their own village. This replaces the color cards and packs above; a new faction brings its own sprites.
- **Set aside for now (player's wish):** random mandirigmas and the River and Hawk movements. Only the 54 known mandirigmas and the three Datus fight, looking and standing as they did before the big changes. `People.random` and `Poses.many` turn them on again; the branch `claude/random-mandirigmas` also has true, checked heights for random people.
- **Built, partly set aside as above:** random mandirigmas from cut pieces, three sets of movements for each class (Mountain, River, Hawk), earned equipment in four tiers. The tiers count in a fight but do not show yet: better weapons and armor are to be built on the existing ones, one village first for review. Still open: whether the second year is too hard, and whether Tagtanim has the right length.

### Attack types, distinct move animations, and equipment upgrades

Plan this layer only after the player is satisfied with engagement and core fight feel. Attack type and gear effects are proposals to discuss and balance, not final rules or implementation authorization.

- Give each individual attack its own authored animation that communicates its weapon path, timing, contact, and recovery. Do not reuse one generic animation for every attack in a category. Combo links and finishers need their own readable poses and transitions; blocks, parries, dodges, and hit reactions must respond to the actual attack.
- Assign each move one primary attack type, while keeping reach, speed, commitment, and recovery as separate move properties. Initial categories to evaluate: **cut**, **thrust**, **blunt**, **unarmed**, and **projectile**. Projectile may later distinguish arrows from javelins where their behavior differs.
- Make type differences affect combat feel and defense interactions as well as damage against armor. Initial hypotheses: cuts are more mitigated by armor; thrusts concentrate force but can be parried or slipped; blunt attacks retain impact and can cause recoil/stagger while still allowing a planted block to stop damage; unarmed strikes have short reach and low armor penetration; projectiles have readable travel, limited ammunition, and recoverable blocked/missed shots.
- Do not create automatic type-versus-type bonus damage or make a correctly timed block silently deal damage. Communicate outcomes through weapon contact, recoil, stagger, damage, and the distinct attack animation.
- **Upgradeable equipment is deferred and low priority.** Do not begin it while engagement, unnecessary shuffling, and core combat feel remain unresolved or before the player chooses to prioritize gear.
- When approved, treat equipment as both gameplay data and visible character art: item changes must update the Mandirigma's appearance as well as their stats. Use distinct authored shapes/material details, not whole-character tinting, and preserve that fighter's identity and Datu/faction motifs.
- Begin with one equipment slot and a small set of visually distinct items. Weapons are the suggested first slot because they are central to attack silhouettes and animations; armor and class-appropriate shields can follow.
- Each usable item needs matching art for all poses it affects, including village/battle views, attacks, blocks, and downed poses as needed. If an item changes weapon handling, silhouette, or animation, author the corresponding poses rather than reusing an incompatible animation.
- Show an appearance preview, cost, and clear stat comparison before equipping. Upgrades should have readable benefits and tradeoffs (for example, reach or penetration versus weight, speed, or recovery), not a single universally best item or a flat power ladder. Connect campaign acquisition to a clear source and decide separately how Quick Battle uses gear so matchups remain comparable.
- Prototype and test visual readability and combat balance together in 1v1, 2v2, and 4v4. Expand gear and its animation matrix only after the player approves the first small set.

## 2. Clarify existing combat roles and Datu leadership

| Class | Instinct and role | Visible advantage / tradeoff |
| --- | --- | --- |
| Shield Fighter | Protect exposed allies and hold space; avoid distant chases. | Planted catches and interception create openings; limited pursuit and offensive pressure. |
| Spearfighter | Control distance and intercept approaches; reposition when crowded. | Stops an approach before shorter weapons connect; disadvantaged inside spear reach. |
| Blade Fighter | Pressure guards and exploit offensive openings. | Sustained pressure and clear guard-breaking strikes; exposed after a missed committed combo. |
| Skirmisher | Punish misses, take short flanks, and disengage. | Visible dodge-counter opportunities; vulnerable when caught in recovery. |

Avoid permanent attack queues or rigid one-attacker limits. Keep exchanges readable without making support passive. Show roles through contact, interruption, recoil, and recovery before adding more HUD effects. Every class remains capable in 1v1.

### Datus in the 5v5 showdown

- Advance with the team, slightly behind initial contact; engage nearby threats and help outnumbered allies by occupying additional attackers.
- Join openings, recover, and reassess. Adapt as allies fall; no endless retreat.
- All Datus share competent support behavior, equivalent overall power budgets, and identical rules on either side.
- Start with similar overall stats and one signature activation per bout. Skills must be telegraphed, interruptible during windup, and respect recovery and local impact pauses.
- A Datu falling does not automatically end the fight or collapse the team.

| Datu | Leadership style | Proposed signature |
| --- | --- | --- |
| Olive and Rattan | Protection: stays near the frontline and rescues exposed allies. | **Rally Command:** briefly reduces damage on successful blocks by nearby allies. Small status markers identify recipients; stronger catch feedback on empowered blocks. No healing, guard-break immunity, or cancellation of stagger. |
| Indigo and Clay | Coordination: moves between nearby exchanges and exploits recovery openings. | **Measured Counter:** nearby allies gain improved accuracy for their next attack after a successful block or dodge, once each within a short duration. No guaranteed hit, bonus immediate attack, or recovery bypass. |
| Rust and Sand | Disruption: advances with an ally and opens crowded positions. | **Breaking Arc:** a telegraphed forward sweep with moderate damage and clear stagger; limited arc and targets, blockable/dodgeable, reduced displacement on block, punishable recovery. |

Skills belong to Datu identity, not player/enemy status. Avoid stacking command bonuses; refresh rather than stack where applicable. All styles should support any class composition. Test mirrored lineups with sides swapped and several runs; assess useful support, damage, survival, and skill value as well as wins.

## 3. Deepen the campaign

Core loop: scout the rival → prepare fighters → fight → manage consequences.

- Meaningful non-bout choices: training, rest, village work, and community requests.
- Training benefits with time and fatigue tradeoffs, rather than automatic daily stat increases.
- Recruits with backgrounds, strengths, weaknesses, personality traits, wages/upkeep, and clear recruitment information.
- Fighter histories and relationships that give the player reasons to care about individuals.
- Rival Datus with recognizable tactics, grievances, preferred compositions, and actionable scouting information.
- Clear injuries, treatment, and recovery times that encourage rotation without stalling the campaign.
- Visible village upgrades that unlock decisions, such as healing capacity, training stations, and food storage.
- Small events: harvest problems, traders, festivals, disputes, and fighter disagreements, with understandable consequences.
- Anticipation and consequences around the Datu showdown and next rivalry.
- Compact battle explanations: successful defense, support, fatigue, and matchups that influenced the outcome.
- A compact calendar clarifying tomorrow's events, fighter availability, preparation needs, and expiring opportunities.
- Save export/import for backups and moving between devices.

First milestone: one satisfying complete rivalry with meaningful preparation, a valued recruit, a recognizable rival, and consequences after the showdown. Do not prioritize adding more campaign length first.

## 4. Make the tribe lively and interactive

Residents roam freely within sensible areas and travel between purposeful tasks, rest, training, and social activities rather than circle continuously. Examples: farmer visits crops/tools; healer gathers supplies and returns to the Healing House; Mandirigmas train, rest, and socialize.

Talking opens a compact panel with name, role/purpose, short dialogue, relevant information, and actions.

| Character | Information and actions |
| --- | --- |
| Mandirigma | Appearance, class, stats, skills, personality, health, fatigue, assignments, recent bouts; training/rest choices. |
| Visiting recruit | Background, abilities, recruitment cost, ongoing upkeep, and outfit transition preview. |
| Trader | Stock, prices, purchases, and departure timing. |
| Healer | Treatment explanation, injured fighters, costs, and expected recovery. |
| Farmer | Food production, harvest timing, problems, and ways to help. |
| Training master | Training benefits, duration, and fatigue costs. |
| Steward | Requests, visitors, events, and settlement needs. |
| Arena keeper | Bout schedule, rules, and lineup preparation. |
| Other villagers | Stories, reactions, rumors, and occasional requests; not everyone needs a management service. |

- Dialogue responds to victories, injuries, recruitment, and upcoming events.
- Occasional ambient conversations use brief, staggered bubbles to keep the screen calm.
- Characters stop at a comfortable distance during conversation and resume routines afterward.
- Nearby-only interaction prompts and a Village Places → Find character option keep services discoverable.
- Buildings retain service access when the relevant person is temporarily away.
- Exploring or watching routines does not itself advance campaign days or cause missed events.

Suggested sequence: talkable characters and useful panels → routines → event-reactive dialogue.

## 5. Add future classes

Each new class must have a recognizable instinct, readable action, and punishable weakness. Heavy Fighter is the suggested first addition; ranged classes follow after navigation and engagement feel good.

| Class | Normal attacks | Conditional combos | Proposed once-per-bout signature |
| --- | --- | --- | --- |
| Heavy Fighter | Diagonal chop, short haft strike, overhead blow. | Haft → chop; chop → overhead finisher. | **Crushing Blow:** telegraphed overhead with stronger guard damage and clean-hit stagger; long recovery on miss. |
| Brawler | Straight punch, elbow, body strike, low kick. | Body → elbow; straight → body → pushing kick. | **Inside Break:** after a successful close evade, enters with a short defendable combination. |
| Archer | Aimed shot, quicker less accurate shot, weak emergency bow shove. | Shove → backstep → shot only when space opens; no rapid arrow chains. | **Piercing Aim:** long visible draw, powerful accurate shot, one arrow cost, interruptible and blockable/dodgeable. |
| Staff Fighter | Jab, horizontal strike, low sweep, close butt-end strike. | Jab → horizontal; butt strike → sweep. | **Turning Guard:** frontal melee catch followed by a space-making sweep; vulnerable from other directions. |
| Javelin Fighter | Deliberate throw, held-spear thrust, sidearm slash after throwing. | Thrust → retreating throw; sidearm slash → thrust when a javelin is available. | **Driving Cast:** committed throw with stronger clean-hit stagger, one javelin cost, clear windup/recovery. |

Combos follow real openings and can stop on misses, strong blocks, interruption, or lost range. Heavy Fighters use weapon guards/backsteps; Brawlers use slips and compact defense without catching blades on bare arms; Archers favor evasion; Staff Fighters redirect; Javelin Fighters parry with shaft or sidearm.

### Limited ammunition and retrieval

- Starting test values: six arrows and three javelins, subject to balance feedback.
- Evaded shots land along their flight path. Blocked shots may fall near contact or visibly lodge in a shield; only loose ammunition can be retrieved during combat.
- Ammunition from successful hits is unavailable during the exchange. Recovery after a knockout remains undecided.
- Broken ammunition is visibly distinct and unrecoverable; keep breakage uncommon initially.
- Pickup requires reaching the projectile and a short interruptible animation; no instant running collection.
- Retrieve nearby ammunition during safe openings, never pursue it blindly through an active fight.
- Start with own-ammunition retrieval only. Use subtle ground visuals and a small highlight when the owner considers collecting it.
- Out-of-ammunition Archers use emergency defense and seek nearby help; Javelin Fighters continue in melee. Neither retreats endlessly.

## Visual identity requirement for every faction and class

Each Datu must have a distinct personal appearance and a coherent visual style shared by their own Mandirigmas. Every class in every Datu's faction must have **two individual looks (A and B)**, including all future classes. This applies to Olive and Rattan, Indigo and Clay, Rust and Sand, and any future Datus/factions.

- Create faction-specific clothing, materials, armor, motifs, and equipment designs; a simple recolor of another faction is insufficient.
- Keep both variants recognizable as members of the same faction while distinguishing them through face, hair, silhouette, and outfit details. Both retain the same class rules and balance.
- Preserve each character's identity across village walking, portraits/previews, battle movement, attacks, combos, blocks, dodges, hurt, and downed/death poses.
- Use the approved detailed, slightly pixelated art style and consistent proportions across factions. Preserve chosen team-color readability without erasing faction identity.
- Visitors retain independent neutral travel clothing before recruitment and adopt the recruiting faction's outfit afterward while keeping their personal identity.
- Plan and review both looks for each faction/class before applying new artwork. This requirement does not move artwork ahead of fixing fighting behavior or authorize new sprite implementation now.

## Combat refinement: pushes and planted evasion

Engagement and unnecessary shuffling remain the first work. The following are agreed planning requirements, not authorization to implement now.

### Situational pushes — prototype Shield Fighter first

- Start with a planted, short-range shield shove. Its purpose is to create space when crowded, help an exposed ally, or escape pressure near an obstacle; do not use it randomly between attacks.
- Keep displacement short, with a clear anticipation, contact, and recovery. Give little or no damage and no guaranteed follow-up hit.
- Allow defensive responses and prevent repeated shove-locking through cooldown/recovery. Do not displace fighters through bodies, fences, or arena boundaries.
- Evaluate readability and movement before expanding to other classes. Possible later tools: spear/javelin shaft push, Blade shoulder check, Heavy haft shove, Brawler body shove, Archer emergency bow shove, and Staff redirection. Skirmishers primarily evade and may receive only a weak emergency push. These extensions remain proposals.
- Deliberate pushing is distinct from heavy-hit stagger and weapon recoil.

### Evasion should normally preserve position

- Default evasion uses a lean, slip, duck, or torso twist with planted feet and no movement of the fighter's world position. Animate the weapon passing clear of the body; do not teleport or slide the sprite.
- Displacing evasion is an explicit class/move exception, not a universal retreat: the Skirmisher's committed backstep/roll is the initial candidate. Other exceptions require review before implementation.
- Use clear anticipation/reaction and a brief recovery; no automatic retreat after every successful evade. Align collision and hit resolution with the actual evasion window.
- Resolve this requirement against earlier generic backstep proposals when designing each class: planted evasion is now the default. Heavy-hit stagger and deliberate push displacement remain separate reactions.

## Coordinated sprite production and smoother animation

The player wants one coordinated production pass incorporating each faction's new looks and the complete agreed movement set, rather than repeatedly replacing artwork as features are added. Prepare and approve the action/frame specification before generating final sprites. One production pass means a coordinated asset batch, not one giant image containing every character and action.

### Production preparation

- Inventory existing assets and distinguish reusable poses, missing actions, and actions requiring redesign.
- Lock the combat behavior and movement vocabulary first, beginning with engagement/shuffling. Test timing using existing sprites or placeholders before commissioning the full artwork batch.
- Prepare a matrix of faction × class × look A/B × action × required direction, covering existing classes, approved future classes, Datus, and neutral visitors as appropriate. Do not generate unapproved speculative moves.
- Approve identity/model sheets for each faction/class's two looks: face, hair, proportions, palette, clothing, armor, weapons, scale, and pivot conventions. Datus have their own designs/action sets. Visitors need the appropriate neutral clothing and identity-preserving recruitment transition.
- Include village eight-direction movement and battle left/right-facing movement; preserve the same character across both. Plan asymmetric weapon/shield handling explicitly rather than assuming every pose can simply be mirrored.
- Review a complete representative animation set before producing the remaining coordinated batch, and keep editable source sheets, frame metadata, and prompts.

### Required action checklist

- Village: relaxed idle, eight-direction walking with distinct planted/passing steps, turns and start/stop transitions; approved work/social poses for NPC roles.
- Combat locomotion: ready idle, forward/backward walk, lateral/depth reposition where used, start/stop and facing transitions.
- Offense: each normal attack's anticipation, contact, follow-through and recovery; combo links, finishers, misses, and interrupted attacks.
- Defense: braced guard, weapon-contact block, planted recoil, return to ready; class-specific parries and planted slips/ducks. Displacing backsteps/rolls only for approved exceptions.
- Space creation: Shield shove anticipation, extension/contact, recovery, plus recipient brace/stumble and blocked/missed shove outcomes. Later class pushes only when approved.
- Reactions: light hurt, heavy hurt/stagger, recovery, downed, distinct death, and any approved getting-up sequence. Keep grounded body/weapon positioning convincing.
- Signatures: each approved class/Datu skill, including command poses, anticipation and recovery. Keep effects and enemy attackers separate from character sheets.
- Future ranged classes: draw/aim/release/recovery, held-weapon and sidearm transitions, empty-ammunition state, pickup reach/grasp/rise, and carried/projectile equipment states.
- UI: consistent portraits and ready previews matching the playable identity.

### Animation quality approach

- Treat smoothness as purposeful poses and transitions, not simply slower playback. Preserve established walking speed, bout pacing, and impact pauses while improving the animation.
- First review a representative set at actual game size: a walk cycle, one attack, one block, one dodge, and one hurt reaction. Approve its timing, visual weight, and transitions before producing the remaining coordinated batch.
- Give every individual attack its own readable weapon path and authored sequence: anticipation, committed contact, follow-through, and recovery. Add in-between poses where body weight, silhouette, planted feet, or weapon direction changes substantially; do not merely repeat frames. Combo links and finishers also need clear transitions and poses of their own.
- Initial frame budgets for review: 6–8 distinct frames per walk cycle; approximately 6–10 for a normal attack and 8–12 for a heavy/special move, adjusted to the action rather than enforced universally.
- Use per-frame durations: readable preparation, fast committed strike, contact at the exact simulation impact, then deliberate follow-through/recovery. Smoothness must not erase impact or existing hit pauses.
- Maintain consistent body scale, ground baseline and per-frame foot anchors; match stride distance to world movement to prevent skating. Avoid stretching sprites or blending incompatible poses into ghosted silhouettes.
- Add short appropriate transition clips for ready-to-walk, walk-to-stop, facing changes, attacks back to guard, and interruptions. Do not interpolate weapon contacts across an impact or rotate an entire sprite to fake a turn.
- Drive animation phase from elapsed time, independent of render frame rate, and synchronize contact, effects, audio, damage, defense, and local pauses to shared events.
- Validate complete weapon bounds, frame pivots, silhouettes, color consistency, planted feet, and transitions at actual game scale. Compare village/battle appearance and all supported bout sizes.

## Following this roadmap

Read this document before planning the next development task. Agree on a bounded combat behavior change with the player first, test it in shared battle formats, and gather feedback before broadening scope. Do not treat this roadmap as approval to implement all planned work automatically.
