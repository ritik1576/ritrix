#!/usr/bin/env node
/**
 * Permanent reusable safe-area & pair-wise overlap validator across all frames.
 */
const SAFE = { minX: 48, maxX: 1032, minY: 310, maxY: 1530 };

function lerp(frame, frames, vals) {
  if (frame <= frames[0]) return vals[0];
  if (frame >= frames[frames.length - 1]) return vals[vals.length - 1];
  for (let i = 0; i < frames.length - 1; i++) {
    if (frame >= frames[i] && frame <= frames[i + 1]) {
      const t = (frame - frames[i]) / Math.max(1e-6, frames[i + 1] - frames[i]);
      return vals[i] + (vals[i + 1] - vals[i]) * t;
    }
  }
  return vals[vals.length - 1];
}

function computeEp04Layout(frame) {
  const phone = {
    x: lerp(frame, [0, 260, 290, 496, 524, 728, 890, 998, 1020, 1145, 1175, 1213, 1562],
          [390, 390, 355, 355, 105, 95, 95, 105, 105, 105, 345, 345, 345]),
    y: lerp(frame, [0, 260, 290, 496, 524, 728, 890, 998, 1020, 1145, 1175, 1213, 1562],
          [470, 470, 480, 480, 375, 365, 365, 375, 375, 375, 490, 490, 490]),
    scale: lerp(frame, [0, 260, 290, 496, 524, 728, 890, 998, 1020, 1145, 1175, 1213, 1562],
              [1.92, 1.92, 1.65, 1.65, 1.15, 0.96, 0.96, 1.15, 1.15, 1.15, 1.72, 1.72, 1.72]),
    opacity: lerp(frame, [0, 882, 898, 1015, 1030, 1205, 1225, 1562], [1, 1, 0, 0, 1, 1, 0, 0]),
    w: 236, h: 376,
  };
  const human = {
    x: 185 - 36 * 1.38, y: 800 - 26 * 1.38, scale: 1.38,
    opacity: lerp(frame, [0, 250, 268, 1162, 1178, 1205, 1225, 1562], [1, 1, 0, 0, 1, 1, 0, 0]),
    w: 72, h: 130,
  };
  const server = {
    x: lerp(frame, [0, 526, 728, 758, 890, 916, 1006, 1026, 1562],
          [560, 560, 560, 325, 325, 350, 350, 560, 560]),
    y: lerp(frame, [0, 526, 728, 758, 890, 916, 1006, 1026, 1562],
          [900, 900, 900, 840, 840, 360, 360, 900, 900]),
    scale: lerp(frame, [0, 526, 728, 758, 890, 916, 1006, 1026, 1562],
              [1.22, 1.22, 1.22, 1.50, 1.50, 1.28, 1.28, 1.20, 1.20]),
    opacity: lerp(frame, [0, 526, 542, 1140, 1158, 1562], [0, 0, 1, 1, 0, 0]),
    w: 290, h: 260,
  };
  const db = {
    x: 350, y: 960, scale: 1.40,
    opacity: lerp(frame, [0, 920, 936, 990, 1005, 1562], [0, 0, 1, 1, 0, 0]),
    w: 270, h: 244,
  };
  return { phone, human, server, db };
}

function overlaps(a, b) {
  return !(a.x2 <= b.x1 || b.x2 <= a.x1 || a.y2 <= b.y1 || b.y2 <= a.y1);
}

const errors = [];
for (let f = 0; f < 1562; f++) {
  const L = computeEp04Layout(f);
  const boxes = [];
  for (const [name, c] of Object.entries(L)) {
    if (c.opacity <= 0.05) continue;
    const box = { name, x1: c.x, y1: c.y, x2: c.x + c.w * c.scale, y2: c.y + c.h * c.scale };
    if (box.x1 < SAFE.minX || box.x2 > SAFE.maxX || box.y1 < SAFE.minY || box.y2 > SAFE.maxY) {
      errors.push(`frame=${f} ${name} out of bounds: [${box.x1.toFixed(1)}, ${box.y1.toFixed(1)}, ${box.x2.toFixed(1)}, ${box.y2.toFixed(1)}]`);
    }
    boxes.push(box);
  }
  for (let i = 0; i < boxes.length; i++) {
    for (let j = i + 1; j < boxes.length; j++) {
      if (overlaps(boxes[i], boxes[j])) {
        errors.push(`frame=${f} overlap: ${boxes[i].name} vs ${boxes[j].name}`);
      }
    }
  }
}

if (errors.length) {
  console.error('BOUNDS/OVERLAP CHECK FAILED:\n' + errors.slice(0, 10).join('\n'));
  process.exit(1);
}
console.log('PASS: All 1,562 frames verified within safe bounds [48..1032, 310..1530] with ZERO component overlaps.');
