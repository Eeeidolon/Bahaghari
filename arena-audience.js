(function (root) {
  "use strict";

  let atlas;
  const columns = 10;
  const cellWidth = 116;
  const cellHeight = 152;
  // Regions around individual heads, shoulders, and hands on the 768×512 reference.
  // The two poses are cropped from registered paintings of the same crowd.
  const regions = [
    [0, 221, 12, 24], [0, 200, 12, 24], [2, 182, 16, 25], [5, 163, 19, 27], [21, 141, 19, 28], [46, 130, 18, 25],
    [60, 123, 17, 23], [75, 117, 18, 23], [86, 118, 17, 23], [97, 105, 18, 26], [115, 103, 17, 24], [128, 94, 17, 24],
    [140, 99, 17, 25], [148, 95, 17, 24], [155, 91, 16, 24], [165, 90, 17, 24], [174, 96, 17, 23], [185, 88, 16, 24],
    [196, 88, 15, 23], [203, 89, 15, 24], [211, 87, 15, 24], [223, 86, 16, 24], [235, 82, 15, 25], [244, 90, 13, 22],
    [255, 84, 15, 25], [267, 79, 16, 24], [281, 87, 15, 24], [296, 77, 17, 25], [361, 80, 17, 23], [380, 76, 16, 25],
    [395, 80, 17, 23], [456, 78, 16, 25], [470, 85, 15, 24], [486, 82, 17, 25], [506, 83, 16, 23], [523, 90, 15, 24],
    [539, 88, 17, 24], [552, 88, 15, 25], [564, 95, 16, 25], [574, 98, 17, 24], [590, 100, 17, 25], [601, 94, 16, 24],
    [611, 103, 17, 23], [625, 104, 16, 24], [638, 114, 16, 22], [646, 102, 16, 25], [662, 116, 17, 25], [669, 105, 15, 24],
    [680, 100, 17, 23], [684, 122, 16, 25], [698, 126, 16, 25], [710, 132, 15, 23], [718, 136, 17, 23], [732, 148, 17, 24],
    [744, 161, 16, 28], [752, 180, 16, 28], [758, 206, 10, 25], [0, 360, 14, 29], [5, 375, 20, 32], [17, 388, 23, 35],
    [34, 398, 25, 38], [54, 406, 26, 37], [75, 428, 32, 48], [95, 456, 27, 40], [129, 435, 57, 63], [193, 449, 46, 63],
    [250, 447, 50, 65], [300, 420, 28, 74], [335, 462, 46, 50], [373, 473, 25, 39], [417, 462, 52, 50], [461, 479, 32, 33],
    [482, 453, 53, 59], [541, 447, 35, 65], [576, 455, 24, 57], [591, 439, 52, 72], [634, 418, 47, 74], [676, 407, 25, 54],
    [690, 399, 36, 53], [710, 391, 36, 53], [731, 381, 29, 53], [739, 371, 24, 39], [752, 358, 16, 34]
  ];
  const poseRows = Math.ceil(regions.length / columns);
  const unchanged = y => y;

  function draw(ctx, cheerAge, mapY = unchanged) {
    if (cheerAge < 0 || cheerAge >= 1900) return;
    if (!atlas) {
      atlas = new Image();
      atlas.src = "art/scenery/arena-crowd-motion.png?v=1";
    }
    if (!atlas.naturalWidth) return;
    ctx.save();
    for (const [index, [left, top, width, height]] of regions.entries()) {
      const reactionAge = cheerAge - index * 137 % 810;
      if (reactionAge < 0 || reactionAge >= 1080) continue;
      const y = mapY(top / 2);
      const bottom = mapY((top + height) / 2);
      const column = index % columns;
      const row = Math.floor(index / columns) + poseRows;
      ctx.globalAlpha = .6 * Math.sin(Math.PI * reactionAge / 1080) ** 2;
      ctx.drawImage(atlas, column * cellWidth, row * cellHeight, width * 2, height * 2,
        left / 2, y, width / 2, bottom - y);
    }
    ctx.restore();
  }

  root.BahaghariArenaAudience = { draw };
})(globalThis);
