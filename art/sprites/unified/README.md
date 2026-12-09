# Unified character artwork

All active character sprites use the approved compact adult pixel-art reference in `sources/style-reference.png`: dark outlines, visible pixel clusters, shaded depth and consistent head/body proportions.

Coverage includes 24 Mandirigma class/faction/look combinations, 8 neutral traveler looks, 3 Datus and 7 village staff/residents. Fighters have separate village and armed combat sheets. Class and variant identities share their hair, skin and clothing details across modes. Village weapons stay sheathed or strapped; combat weapons are drawn.

Artwork was created with the built-in ImageGen tool. Source boards and exact prompts are saved in `sources/prompts.json`, `sources/combat-prompts.json`, `sources/directional-action-prompts.json`, `sources/datu-combat-prompts.json` and `sources/approved-shield-prompts.txt`. The approved Shield Fighter source paintings were carried forward from the approval sample. The faction palettes are applied to cloth while keeping skin, hair and equipment colors. Visitor cloth uses a neutral travel palette until recruitment.

Run `node art/sprites/unified/build.cjs` to rebuild the packed PNG textures, `frames.json` and runtime `frames.js`. The builder extracts complete connected figures (including weapons that cross grid-cell boundaries), registers them at the torso and feet, and checks source bounds before packing. Transparent margins are trimmed per frame to reduce decoded texture memory. Metadata preserves each frame's width, height, foot pivot and measured attack contact points.

East-facing walks and representative attacks, defenses and skills use painted poses. Mandirigmas also have painted attack-contact and guard poses for all five primary directions. Authored turnarounds and contact poses use a compact animation rig for foot plants, knee lift, arm counter-swing, breathing, directional windup/recoil, and collapse. Three westward views mirror the corresponding eastward views. These are eight-direction sprites, with smooth turning between directions in the bout renderer.

`library.js` maps existing saved appearance IDs to the new assets without changing campaign saves. It preserves the existing combat move durations and impact timing. Generic attack, block, dodge and skill aliases point to the corresponding class animation. The existing skill effects and combat reactions remain active.

Run `node scripts/check-unified-sprites.cjs` to validate every appearance, directional animation, packed frame, renderer selection, image-loading fallback, faction color, saved identity and HTML entry point. Open `/sprite-preview.html` to inspect village movement, bout walking, attacks, blocks, dodges, hurt reactions and skills in any of eight directions using the real renderer, without loading campaign saves.
