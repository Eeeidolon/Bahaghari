# Relaxed village sprites — local application

Applied the user-approved relaxed walking previews for all 54 faction Mandirigma looks and three Datus. Production PNGs and measured frame registration are in `art/sprites/unified/village/`; the preview gallery and its original prompts remain available separately.

Four authored views, eight walk cells per view. Diagonal travel uses the appropriate left/right authored view without mirroring equipment. Idle uses a calm passing pose. Original identities, faction artwork and securely carried equipment come from the approved previews. Known repeated gait poses remain recorded in the preview README; applying the approved sheets does not claim those art issues were redrawn.

No world movement speed, pathing, combat bank, combat timing, practice drill or resting-patient clip changes. The shared renderer respects optional per-frame scale metadata so the larger source cells retain the existing in-game character height. Frames without that metadata retain their previous sizing.

Validation: all 57 clip registrations, all directional aliases, existing combat/practice/rest preservation, JavaScript syntax, and campaign exterior/interior walking in all three factions. All nine room entry/exit checks passed with no runtime exceptions or page scrolling.

No commit or push. To undo this application, remove the two village scripts from `index.html` and revert only the optional `renderScale` support in `pixel-art.js`; preserve all other local village work.

## Walk cadence correction

The original movement-driven clocks advanced the Datu's new eight-pose cycle approximately 5–7 times per second. Relaxed walk clips now apply a dedicated clock rate: .18 for Datus and .32 for Mandirigmas. At the unchanged player travel speed this is approximately .92 cycles/s horizontally and 1.25 cycles/s vertically. Practice, rest and combat clips keep their original clocks. This corrects frantic pose switching using the approved art; it does not claim to redraw the known repeated gait poses.

## Standing and breathing

Idle now selects the feet-down contact pose instead of freezing a raised-foot passing pose. A subtle 3.6-second breathing cycle changes height by less than one percent around the fixed foot pivot. Disabled for reduced motion; never applied to walking, drills, patients or combat. Uses the approved existing art rather than generating a replacement identity.
