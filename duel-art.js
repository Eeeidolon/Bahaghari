(function (root) {
  "use strict";

  const reach = 32;
  const guard = 7;
  const strikeHeight = -24;
  const swordLength = 21;
  const ink = "#241e1e";
  const palettes = [
    { hair: "#332325", skin: "#ce8860", light: "#eca675", shade: "#90533e",
      cloth: "#a85c42", fold: "#674031", sheen: "#c57650", trim: "#e4ad76", leg: "#996748" },
    { hair: "#272633", skin: "#b88063", light: "#dfa487", shade: "#82584c",
      cloth: "#676e80", fold: "#41404d", sheen: "#8b8b9a", trim: "#cbba96", leg: "#786153" }
  ];
  const teamCloth = {
    indigo: { cloth: "#535a78", fold: "#34394e", sheen: "#7c85a7", trim: "#c6bd9c" },
    crimson: { cloth: "#a45445", fold: "#663532", sheen: "#ca7660", trim: "#e5b57c" },
    jade: { cloth: "#506b43", fold: "#304331", sheen: "#789558", trim: "#d1bc7b" },
    gold: { cloth: "#95713a", fold: "#5d492b", sheen: "#bd9550", trim: "#f0d28c" }
  };
  const profileClips = root.BahaghariSpriteAtlas.classes.blade.looks.map(look => look.clips["battle-idle-east"]);
  const profileSheet = new Image();
  profileSheet.src = "art/sprites/mandirigmas/" + profileClips[0].file + "?v=18";

  // Torso lean, knee bend, lead foot, rear foot, sword hand x/y, blade angle.
  const ready = [0, 0, 9, -9, 9, -22, -38];
  const swings = [
    [[-5, 3, 9, -11, -8, -35, -115], [6, 4, 13, -11, 11, -24, 0], [5, 5, 13, -10, 11, -15, 55]],
    [[0, 5, 11, -10, 1, -14, 85], [7, 5, 14, -10, 12, -17, -20], [4, 2, 13, -10, 8, -32, -58]],
    [[-5, 0, 10, -12, -5, -45, -125], [10, 7, 16, -12, 12, -31, 20], [7, 8, 15, -11, 14, -12, 48]]
  ];
  const brace = [-4, 5, 8, -13, guard, -14, -90];
  const flinch = [-10, 3, 8, -13, -1, -14, 38];
  const evade = [-5, 6, 4, -16, 5, -16, -12];
  const bitmap = document.createElement("canvas");
  const pixelDensity = 2;
  bitmap.width = 128 * pixelDensity;
  bitmap.height = 72 * pixelDensity;
  const g = bitmap.getContext("2d");

  function blend(from, to, t) {
    const unit = Math.max(0, Math.min(1, t));
    return from.map((value, i) => value + (to[i] - value) * unit);
  }

  function poseFor({ action, age, step, walk, reducedMotion }) {
    if (action === "attack" && age >= -260 && age < 290) {
      const [windup, contact, follow] = swings[step - 1];
      if (reducedMotion) return contact;
      if (age < -105) return blend(ready, windup, (age + 260) / 155);
      if (age < 0) return blend(windup, contact, (age + 105) / 105);
      if (age < 115) return blend(contact, follow, age / 115);
      return blend(follow, ready, (age - 115) / 175);
    }
    if (action === "block" && age >= -110 && age < 235) {
      return age < 0 ? blend(ready, brace, (age + 110) / 110)
        : blend(brace, ready, (age - 65) / 170);
    }
    if (action === "hit" && age >= 0 && age < 250) {
      return blend(flinch, ready, (age - 25) / 225);
    }
    if (action === "dodge" && age >= -155 && age < 155) {
      return blend(ready, evade, 1 - Math.abs(age) / 155);
    }
    if (walk === null) return ready;
    const stride = Math.sin(walk / 66);
    return [2, Math.abs(stride) * 2, 3 + 11 * stride, -3 - 11 * stride, 9, -23, -34];
  }

  function rect(color, x, y, width, height) {
    g.fillStyle = color;
    g.fillRect(Math.round(x), Math.round(y), width, height);
  }

  function poly(color, points) {
    g.fillStyle = color;
    g.beginPath();
    points.forEach(([x, y], i) => {
      if (i === 0) g.moveTo(Math.round(x), Math.round(y));
      else g.lineTo(Math.round(x), Math.round(y));
    });
    g.closePath();
    g.fill();
  }

  function limb(color, width, ...points) {
    g.beginPath();
    points.forEach(([x, y], i) => {
      if (i === 0) g.moveTo(Math.round(x), Math.round(y));
      else g.lineTo(Math.round(x), Math.round(y));
    });
    g.lineCap = "square";
    g.lineJoin = "bevel";
    g.strokeStyle = ink;
    g.lineWidth = width + 2;
    g.stroke();
    g.strokeStyle = color;
    g.lineWidth = width;
    g.stroke();
  }

  function fighter(ctx, x, ground, options) {
    const { gear, scale, facing, down, age, reducedMotion } = options;
    const [lean, sink, front, rear, handX, handY, degrees] = poseFor(options);
    const p = { ...palettes[gear], ...teamCloth[options.teamColor] };
    const shoulder = [lean, -39 + sink];
    const hip = lean * .34;
    const hipY = -21 + sink;
    const headX = lean + 1;
    const headY = -58 + sink;
    const angle = degrees * Math.PI / 180;
    const tip = [handX + swordLength * Math.cos(angle), handY + swordLength * Math.sin(angle)];

    g.clearRect(0, 0, bitmap.width, bitmap.height);
    g.save();
    g.scale(pixelDensity, pixelDensity);
    g.imageSmoothingEnabled = false;
    g.translate(63, 64);
    if (down) g.rotate(-Math.PI / 2 * (reducedMotion ? 1 : Math.min(1, age / 315)));

    // Both characters share the same sagittal plane and foot baseline.
    const knee = [(hip + front) / 2 + 4, -12];
    limb(p.shade, 5, [hip - 2, hipY], [(hip + rear) / 2 - 2, -12], [rear, -3]);
    poly(ink, [[rear - 3, -5], [rear + 3, -5], [rear + 4, -3], [rear + 8, -2], [rear + 8, 0], [rear - 4, 0]]);
    rect(p.fold, rear - 2, -3, 8, 2);
    limb(p.leg, 6, [hip + 2, hipY], knee, [front, -3]);
    poly(ink, [[front - 3, -5], [front + 3, -5], [front + 5, -3], [front + 9, -2],
      [front + 9, 0], [front - 4, 0]]);
    rect(p.leg, front - 3, -3, 10, 2);
    poly(p.fold, [[knee[0] - 3, -13], [knee[0] + 3, -14], [front + 3, -5], [front - 2, -5]]);
    poly(p.trim, [[knee[0] - 3, -12], [knee[0] + 3, -13], [knee[0] + 3, -11], [knee[0] - 2, -10]]);
    rect(p.trim, front - 2, -7, 5, 1);
    rect(p.shade, front + 1, -2, 5, 1);
    limb(p.shade, 3, [lean - 1, -36 + sink], [lean - 7, -26 + sink], [lean - 2, -22 + sink]);

    poly(ink, [[lean - 6, -46 + sink], [lean + 5, -46 + sink], [lean + 9, -39 + sink],
      [hip + 6, -26 + sink], [hip + 7, -17 + sink], [hip - 7, -17 + sink], [lean - 8, -35 + sink]]);
    poly(p.cloth, [[lean - 5, -44 + sink], [lean + 4, -44 + sink], [lean + 7, -39 + sink],
      [hip + 5, -26 + sink], [hip + 6, -19 + sink], [hip - 6, -19 + sink], [lean - 6, -35 + sink]]);
    poly(p.fold, [[lean - 6, -40 + sink], [lean - 1, -42 + sink], [hip + 1, -20 + sink], [hip - 6, -20 + sink]]);
    poly(p.trim, [[lean - 5, -43 + sink], [lean - 2, -45 + sink], [hip + 5, -26 + sink], [hip + 3, -24 + sink]]);
    poly(p.sheen, [[hip - 6, -23 + sink], [hip + 5, -25 + sink], [hip + 7, -19 + sink],
      [hip + 4, -17 + sink], [hip - 6, -18 + sink]]);
    poly(p.fold, [[hip - 5, -21 + sink], [hip + 5, -23 + sink], [hip + 5, -21 + sink], [hip - 5, -19 + sink]]);
    rect(ink, hip - 6, -26 + sink, 13, 3);
    rect(p.trim, hip - 6, -25 + sink, 12, 1);
    rect(p.trim, hip + 2, -26 + sink, 3, 4);

    if (gear === 0) {
      poly(ink, [[lean - 4, -45 + sink], [lean - 9, -44 + sink], [lean - 12, -26 + sink],
        [lean - 17, -20 + sink], [lean - 10, -19 + sink], [lean - 5, -24 + sink]]);
      poly(p.cloth, [[lean - 5, -44 + sink], [lean - 8, -43 + sink], [lean - 11, -25 + sink],
        [lean - 15, -21 + sink], [lean - 10, -21 + sink], [lean - 6, -26 + sink]]);
      poly(p.sheen, [[lean - 7, -41 + sink], [lean + 2, -44 + sink], [lean + 7, -40 + sink],
        [lean + 4, -36 + sink], [lean - 4, -35 + sink], [lean - 9, -32 + sink]]);
      poly(p.fold, [[lean - 9, -35 + sink], [lean + 6, -39 + sink], [lean + 3, -36 + sink], [lean - 9, -32 + sink]]);
      poly(p.trim, [[lean - 10, -33 + sink], [lean + 4, -37 + sink], [lean + 3, -35 + sink], [lean - 10, -31 + sink]]);
      poly(p.sheen, [[lean - 8, -31 + sink], [lean - 9, -27 + sink], [lean - 12, -23 + sink], [lean - 11, -27 + sink]]);
    } else {
      poly(ink, [[headX - 5, headY + 6], [headX - 10, headY + 9], [headX - 10, headY + 26],
        [headX - 7, headY + 30], [headX - 5, headY + 24], [headX - 6, headY + 13]]);
      for (let y = headY + 13; y < headY + 24; y += 3) {
        rect("#4d3a33", headX - 10, y, 3, 1);
        rect("#705446", headX - 9, y - 1, 2, 1);
      }
      rect(p.trim, headX - 9, headY + 23, 3, 2);
      poly(p.fold, [[lean - 3, -40 + sink], [lean + 6, -40 + sink], [hip + 5, -35 + sink], [hip - 3, -34 + sink]]);
      poly(p.sheen, [[lean - 3, -39 + sink], [lean + 5, -39 + sink], [hip + 4, -37 + sink], [hip - 3, -36 + sink]]);
      poly(p.trim, [[hip - 7, -23 + sink], [hip - 5, -24 + sink], [hip - 8, -17 + sink], [hip - 10, -17 + sink]]);
    }

    rect(ink, headX - 2, headY + 10, 6, 6);
    rect(p.shade, headX - 1, headY + 10, 4, 5);
    if (profileSheet.naturalWidth) {
      const { x, y } = profileClips[gear].frames[0];
      g.drawImage(profileSheet, x + 32, y + 12, 31, 22,
        Math.round(headX - 11), Math.round(headY - 5), 22, 18);
    } else {
      poly(p.skin, [[headX - 4, headY + 3], [headX + 5, headY + 2], [headX + 6, headY + 6],
        [headX + 8, headY + 7], [headX + 6, headY + 8], [headX + 5, headY + 11],
        [headX, headY + 11], [headX - 4, headY + 8]]);
      poly(p.hair, [[headX - 8, headY + 3], [headX - 7, headY], [headX - 3, headY - 3],
        [headX + 4, headY - 3], [headX + 7, headY], [headX + 4, headY + 3], [headX - 2, headY + 4],
        [headX - 3, headY + 9], [headX - 6, headY + 8]]);
      rect(ink, headX + 4, headY + 5, 2, 1);
    }

    const elbow = [Math.min(handX - 2, lean + 7), (handY + shoulder[1]) / 2 + 7];
    const cuff = [elbow[0] + (handX - elbow[0]) * .58, elbow[1] + (handY - elbow[1]) * .58];
    limb(p.skin, 4, shoulder, elbow, [handX, handY]);
    rect(p.light, shoulder[0] + 1, shoulder[1], 2, 3);
    rect(p.fold, cuff[0] - 2, cuff[1] - 1, 4, 3);
    rect(p.trim, cuff[0] - 2, cuff[1] - 1, 4, 1);
    const blade = (forward, across) => [
      handX + forward * Math.cos(angle) - across * Math.sin(angle),
      handY + forward * Math.sin(angle) + across * Math.cos(angle)
    ];
    limb("#6c4430", 2, blade(-3, 0), blade(5, 0));
    limb(p.trim, 1, blade(4, -2), blade(4, 2));
    poly(ink, [blade(5, -2), blade(14, -3), blade(19, -2), tip, blade(18, 4), blade(11, 4), blade(5, 2)]);
    poly("#859388", [blade(6, -1), blade(15, -2), tip, blade(17, 3), blade(11, 3), blade(6, 1)]);
    poly("#e1ddba", [blade(6, 1), blade(13, 1), tip, blade(17, 3), blade(11, 3)]);
    rect(p.light, handX - 1, handY - 1, 3, 3);
    g.restore();

    ctx.save();
    ctx.imageSmoothingEnabled = false;
    ctx.translate(Math.round(x), ground);
    if (options.blockLean) ctx.transform(1, 0, -options.blockLean, 1, 0, 0);
    ctx.scale(facing, 1);
    ctx.drawImage(bitmap, -63 * scale, -64 * scale,
      bitmap.width * scale / pixelDensity, bitmap.height * scale / pixelDensity);
    ctx.restore();
  }

  root.BahaghariDuelArt = { reach, guard, strikeHeight, fighter };
})(globalThis);
