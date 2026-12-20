# Indigo and Clay / Rust and Sand — implementation

Both approved layouts are implemented in faction-villages.js. Shared integration uses the existing village facade, leaving combat untouched. Each faction has its own places, routes, worker tasks, houses, farm beds, yard, river boundary and north gate.

Scenery: art/scenery/indigo-clay and art/scenery/rust-sand. The approved village image supplies individually clipped scenery silhouettes; ground.png is the clean terrain beneath them. Roof and leaf clips fade to 65%; wall and trunk clips remain opaque. Only narrow fence clips occlude actors at the garden. Crops stay behind people; crop beds have collision footprints. Yard equipment and fence sections sort separately.

Interiors: art/scenery/interiors/indigo-clay and rust-sand. Healing House, Gathering Place and arena staging retain approved geometry, 0.88 character scale and an open central aisle. Faction cloth, motifs and building materials match the exteriors. Healing capacity remains 1–4 beds, not four beds granted for free.

Validation: scripts/check-faction-villages.cjs checks 38 exterior destinations per layout, faction switching, all room routes, 20 training slots, 1–4 bed visuals, solid walls/trunks and roof/leaf fade recovery. Isolated Chrome campaign tests verified all six interiors, exits and no page scrolling. Raster farm visibility checks passed at 201 Indigo and Clay and 291 Rust and Sand aisle/entrance positions. Additional browser tests and screenshots are in the workspace outputs directory.

Approved for GitHub release after local testing. Character artwork and combat pacing are unchanged. Generated assets used the built-in image_gen tool; exact prompts are in art/scenery/faction-village-prompts.json.
