# Village Mandirigma artwork

Six transparent turnarounds cover three factions and two looks. Each has four class rows (shield, spear, blade, skirmisher) and five view columns (south, southeast, east, northeast, north). Westward directions mirror the corresponding eastward views.

The source art was generated with the built-in ImageGen tool using the approved village uniform sample (`approved-style.png`). Exact prompts are in `prompts.txt`. Source art keeps hands empty, uses lighter everyday clothing, and carries covered or sheathed equipment: back-mounted shields, strapped spears, hip scabbards, and belt knives. Visitors use the same appearance with neutral travel cloth until recruitment restores their faction colors; skin, hair, and stowed equipment retain their colors.

Run `node art/sprites/mandirigmas/build-village.cjs` from the repository root to rebuild the 24 runtime sheets. Each sheet has five rows of four idle frames followed by twelve walk frames. The sixth row contains twelve in-place training frames and four reclining rest frames. Animation is rigged from the painted turnarounds with alternating planted/swinging feet, hand counter-swing, and subtle breathing. West-facing frames are mirrored at runtime. The renderer uses a 160-pixel cell, pivot (80, 142), and density 2.

Run `node scripts/check-village-sprites.cjs` to validate directional coverage, bounds, motion frames, renderer priority, saved appearance selection, and separation from combat art. Open `/sprite-preview.html` through a local web server to review every appearance using the real renderer without accessing campaign saves.
