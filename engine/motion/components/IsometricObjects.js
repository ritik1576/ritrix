const React = require('react');
const { BrandTokens } = require('../theme');

// Isometric projection constants (28 degree projection)
const cosIso = 0.8829;
const sinIso = 0.4695;

function project(ox, oy, x, y, z) {
  return {
    x: ox + (x - y) * cosIso,
    y: oy + (x + y) * sinIso - z
  };
}

/**
 * IsoPlatform:
 * Elevated 2.5D base with clean shaded side faces and marker outlines.
 */
function IsoPlatform({
  ox = 540,
  oy = 800,
  x = 0,
  y = 0,
  w = 320,
  d = 240,
  h = 24,
  fillTop = BrandTokens.isometric.platformTop,
  fillSide1 = BrandTokens.isometric.platformSide,
  fillSide2 = BrandTokens.isometric.platformSide,
  stroke = BrandTokens.ink,
  strokeWidth = 2.4,
  progress = 1.0 // for elevation or appearance
}) {
  const elevH = h * Math.min(1, Math.max(0, progress));
  const p0 = project(ox, oy, x, y, elevH);
  const p1 = project(ox, oy, x + w, y, elevH);
  const p2 = project(ox, oy, x + w, y + d, elevH);
  const p3 = project(ox, oy, x, y + d, elevH);

  const b1 = project(ox, oy, x + w, y, 0);
  const b2 = project(ox, oy, x + w, y + d, 0);
  const b3 = project(ox, oy, x, y + d, 0);

  return React.createElement('g', { key: `platform-${x}-${y}` }, [
    // Right side face
    React.createElement('polygon', {
      key: 'side-r',
      points: `${p1.x},${p1.y} ${p2.x},${p2.y} ${b2.x},${b2.y} ${b1.x},${b1.y}`,
      fill: fillSide1,
      stroke,
      strokeWidth
    }),
    // Left side face
    React.createElement('polygon', {
      key: 'side-l',
      points: `${p3.x},${p3.y} ${p2.x},${p2.y} ${b2.x},${b2.y} ${b3.x},${b3.y}`,
      fill: fillSide2,
      stroke,
      strokeWidth
    }),
    // Top face
    React.createElement('polygon', {
      key: 'top',
      points: `${p0.x},${p0.y} ${p1.x},${p1.y} ${p2.x},${p2.y} ${p3.x},${p3.y}`,
      fill: fillTop,
      stroke,
      strokeWidth
    })
  ]);
}

/**
 * IsometricServer:
 * 2.5D server box with dynamic utilization bar, processing pulse, and status LED.
 */
function IsometricServer({
  ox = 540,
  oy = 800,
  x = 0,
  y = 0,
  w = 140,
  d = 140,
  h = 180,
  utilization = 0.25, // 0.0 to 1.0
  label = 'App Server',
  stroke = BrandTokens.ink,
  strokeWidth = 2.6
}) {
  const p0 = project(ox, oy, x, y, h);
  const p1 = project(ox, oy, x + w, y, h);
  const p2 = project(ox, oy, x + w, y + d, h);
  const p3 = project(ox, oy, x, y + d, h);

  const b0 = project(ox, oy, x, y, 0);
  const b1 = project(ox, oy, x + w, y, 0);
  const b2 = project(ox, oy, x + w, y + d, 0);
  const b3 = project(ox, oy, x, y + d, 0);

  // Status color based on utilization
  let statusColor = BrandTokens.pastelGreen;
  if (utilization > 0.85) statusColor = BrandTokens.accent;
  else if (utilization > 0.6) statusColor = BrandTokens.pastelYellow;

  return React.createElement('g', { key: `server-${x}-${y}` }, [
    // Right face
    React.createElement('polygon', {
      key: 'r-face',
      points: `${p1.x},${p1.y} ${p2.x},${p2.y} ${b2.x},${b2.y} ${b1.x},${b1.y}`,
      fill: BrandTokens.isometric.purpleSide1,
      stroke,
      strokeWidth
    }),
    // Left face (Front-facing)
    React.createElement('polygon', {
      key: 'l-face',
      points: `${p3.x},${p3.y} ${p2.x},${p2.y} ${b2.x},${b2.y} ${b3.x},${b3.y}`,
      fill: BrandTokens.isometric.purpleSide2,
      stroke,
      strokeWidth
    }),
    // Top face
    React.createElement('polygon', {
      key: 'top-face',
      points: `${p0.x},${p0.y} ${p1.x},${p1.y} ${p2.x},${p2.y} ${p3.x},${p3.y}`,
      fill: BrandTokens.pastelPurple,
      stroke,
      strokeWidth
    }),
    // Server Rack Slots on front-left face
    [0.25, 0.5, 0.75].map((level, i) => {
      const zSlot = h * level;
      const s1 = project(ox, oy, x + 15, y + d, zSlot);
      const s2 = project(ox, oy, x + w - 15, y + d, zSlot);
      return React.createElement('line', {
        key: `slot-${i}`,
        x1: s1.x,
        y1: s1.y,
        x2: s2.x,
        y2: s2.y,
        stroke,
        strokeWidth: 1.8
      });
    }),
    // Active LED indicator on front
    (() => {
      const ledP = project(ox, oy, x + 24, y + d, h - 22);
      return React.createElement('circle', {
        key: 'led',
        cx: ledP.x,
        cy: ledP.y,
        r: 5,
        fill: statusColor,
        stroke,
        strokeWidth: 1.5
      });
    })(),
    // Label above server
    React.createElement('text', {
      key: 'srv-lbl',
      x: p0.x + (p2.x - p0.x) / 2,
      y: p0.y - 18,
      textAnchor: 'middle',
      fontSize: 22,
      fontFamily: BrandTokens.fonts.main,
      fill: BrandTokens.ink
    }, label)
  ]);
}

/**
 * IsometricDatabase:
 * 2.5D cylinder database with stratified storage disks.
 */
function IsometricDatabase({
  ox = 540,
  oy = 800,
  x = 0,
  y = 0,
  radius = 65,
  h = 170,
  label = 'Database',
  stroke = BrandTokens.ink,
  strokeWidth = 2.6
}) {
  const pTop = project(ox, oy, x, y, h);
  const pBottom = project(ox, oy, x, y, 0);

  const rx = radius * cosIso;
  const ry = radius * sinIso;

  return React.createElement('g', { key: `db-${x}-${y}` }, [
    // Bottom ellipse
    React.createElement('ellipse', {
      key: 'db-bot',
      cx: pBottom.x,
      cy: pBottom.y,
      rx,
      ry,
      fill: BrandTokens.isometric.pinkSide2,
      stroke,
      strokeWidth
    }),
    // Cylinder body side rectangle
    React.createElement('path', {
      key: 'db-body',
      d: `M ${pBottom.x - rx} ${pBottom.y} L ${pTop.x - rx} ${pTop.y} A ${rx} ${ry} 0 0 0 ${pTop.x + rx} ${pTop.y} L ${pBottom.x + rx} ${pBottom.y} A ${rx} ${ry} 0 0 1 ${pBottom.x - rx} ${pBottom.y}`,
      fill: BrandTokens.isometric.pinkSide1,
      stroke,
      strokeWidth
    }),
    // Stratified ring lines
    [0.33, 0.66].map((pct, idx) => {
      const ringY = pBottom.y - h * pct;
      return React.createElement('path', {
        key: `ring-${idx}`,
        d: `M ${pBottom.x - rx} ${ringY} A ${rx} ${ry} 0 0 0 ${pBottom.x + rx} ${ringY}`,
        fill: 'none',
        stroke,
        strokeWidth: 2.0
      });
    }),
    // Top ellipse
    React.createElement('ellipse', {
      key: 'db-top',
      cx: pTop.x,
      cy: pTop.y,
      rx,
      ry,
      fill: BrandTokens.pastelPink,
      stroke,
      strokeWidth
    }),
    // Label above DB
    React.createElement('text', {
      key: 'db-lbl',
      x: pTop.x,
      y: pTop.y - ry - 14,
      textAnchor: 'middle',
      fontSize: 22,
      fontFamily: BrandTokens.fonts.main,
      fill: BrandTokens.ink
    }, label)
  ]);
}

module.exports = {
  projectIso: project,
  IsoPlatform,
  IsometricServer,
  IsometricDatabase
};
