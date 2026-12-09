# Change history

Record the changes included in every GitHub push here, with the date and validation performed. Add new entries at the top.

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
