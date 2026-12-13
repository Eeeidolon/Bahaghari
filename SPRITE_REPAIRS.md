# Roster art repairs after the image limit resets

The original Dangal-Sprite-Review-57 sheets are the source of truth. Sheet numbers are 1-based, as are the row and column below. Keep corrections separate for approval before replacing any art. The temporary substitutions in art/sprites/unified/roster/playback.js reuse poses from the same character. Only the four live classes and Datus use the new playback. Queued classes are packed for later.

## Nine defective panels

| Sheet | Row, column | Pose and correction | Temporary pose |
|---|---|---|---|
| 43 Rust Shield B | 3,1 | High guard, remove extra arm under white braid. One raised shield, one sword in the other hand. | Ready |
| 26 Indigo Spear B | 2,1 | Thrust windup, remove extra upright spear | Plant |
| 26 Indigo Spear B | 2,3 | Close jab, remove extra upright spear | Full thrust |
| 26 Indigo Spear B | 2,5 | Combo link, remove extra upright spear | Sweep |
| 35 Indigo Staff A | 4,1 | Attack recovery, remove crossed duplicate | Guard return |
| 36 Indigo Staff B | 2,3 | Reverse sweep, remove crossed duplicate | Previous strike |
| 44 Rust Spear A | 2,3 | Close jab, remove crossed duplicate | Full thrust |
| 45 Rust Spear B | 2,3 | Close jab, remove crossed duplicate | Full thrust |
| 16 Olive Staff A | 4,1 | Attack recovery, straighten bent staff | Guard return |

## 39 other high guards to redraw or verify

Each is row 3, column 1. Keep the original for now. Sheet 43 is already counted above.

- [ ] 1, 23, 24, 42 (4). Make the partly hidden blade arm readable from shoulder to hand. Show one raised shield and one low blade.
- [ ] 6, 7, 10, 11, 16, 17, 20, 25, 26, 29, 30, 35, 36, 44, 45, 48, 49, 54, 55 (19). Upright pose reads as ready. Give the overhead silhouette a clear change.
- [ ] 14, 15, 18, 19, 33, 34, 37, 38, 52, 53, 56, 57 (12). Face looks exposed. Raise the free forearm and preserve the curved bows and ammunition counts.
- [ ] 9, 22, 28, 47 (4). Arm extended like a strike. Bring it closer to the brow.

## Secondary continuity checks

Check 7 close jab, 8 hook in roll and fall, 9 roll and rear walk, 24 falling sword, 27 rolling dagger, 30 side-walk axe, 39 rear sword, 42 dodge shield attachment and 46 seated and rolling blades. Check held plus carried counts at 6/3/0 arrows and 3/1/0 javelins, including pickup transitions.

## Acceptance

Preserve pixel scale, faces, faction outfits and silhouettes. Compare ready, windup, contact and recovery side by side. Verify both mirrored facings, no front-facing combat, no missing items, exactly one shield for shield users, straight shafts and consistent lengths. Check both hands and released items in falls and death. After approval, repack the corrected sources with scripts/pack-roster.cjs, remove only the corresponding substitutions, update the roster checks and review in campaign and Quick Battle.
