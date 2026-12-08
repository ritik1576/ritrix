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

function polygonPath(points) {
  return `M ${points.map(p => `${p.x} ${p.y}`).join(' L ')} Z`;
}

function roundedPolygonPath(points, radius = 10) {
  if (points.length < 3) return polygonPath(points);
  const entries = points.map((p, i) => {
    const prev = points[(i - 1 + points.length) % points.length];
    const next = points[(i + 1) % points.length];
    const prevLength = Math.hypot(prev.x - p.x, prev.y - p.y) || 1;
    const nextLength = Math.hypot(next.x - p.x, next.y - p.y) || 1;
    const r = Math.min(radius, prevLength * 0.22, nextLength * 0.22);
    return {
      control: p,
      entry: { x: p.x + (prev.x - p.x) * r / prevLength, y: p.y + (prev.y - p.y) * r / prevLength },
      exit: { x: p.x + (next.x - p.x) * r / nextLength, y: p.y + (next.y - p.y) * r / nextLength }
    };
  });
  let d = `M ${entries[0].entry.x} ${entries[0].entry.y}`;
  for (let i = 0; i < entries.length; i++) {
    const curr = entries[i];
    const next = entries[(i + 1) % entries.length];
    d += ` Q ${curr.control.x} ${curr.control.y} ${curr.exit.x} ${curr.exit.y}`;
    d += ` L ${next.entry.x} ${next.entry.y}`;
  }
  return `${d} Z`;
}

function isoBox(ox, oy, x, y, w, d, h, baseZ = 0, radius = 12) {
  const p0 = project(ox, oy, x, y, baseZ + h);
  const p1 = project(ox, oy, x + w, y, baseZ + h);
  const p2 = project(ox, oy, x + w, y + d, baseZ + h);
  const p3 = project(ox, oy, x, y + d, baseZ + h);
  const b1 = project(ox, oy, x + w, y, baseZ);
  const b2 = project(ox, oy, x + w, y + d, baseZ);
  const b3 = project(ox, oy, x, y + d, baseZ);
  return {
    p0, p1, p2, p3, b1, b2, b3,
    sides: roundedPolygonPath([p1, b1, b2, b3, p3, p2], radius),
    left: polygonPath([p3, p2, b2, b3]),
    right: polygonPath([p1, p2, b2, b1]),
    top: roundedPolygonPath([p0, p1, p2, p3], radius)
  };
}

function IsometricServer({
  ox = 540,
  oy = 800,
  x = 0,
  y = 0,
  w = 156,
  d = 132,
  h = 126,
  utilization = 0.25,
  label = 'App Server',
  stroke = BrandTokens.ink,
  strokeWidth = 2.2
}) {
  const g = isoBox(ox, oy, x, y, w, d, h, 0, 13);
  let statusColor = BrandTokens.pastelGreen;
  if (utilization > 0.85) statusColor = BrandTokens.accent;
  else if (utilization > 0.6) statusColor = BrandTokens.pastelYellow;
  const topCx = (g.p0.x + g.p1.x + g.p2.x + g.p3.x) / 4;
  const topCy = (g.p0.y + g.p1.y + g.p2.y + g.p3.y) / 4;
  const led = project(ox, oy, x + w * 0.78, y + d, h * 0.22);

  const shelves = [-10, 10].map((offset, i) => React.createElement('g', { key: `server-icon-row-${i}` }, [
    React.createElement('rect', {
      key: 'tray', x: topCx - 16, y: topCy + offset - 5, width: 32, height: 10, rx: 3,
      fill: BrandTokens.paper, stroke, strokeWidth: 1.5
    }),
    React.createElement('line', {
      key: 'slot', x1: topCx - 7, y1: topCy + offset, x2: topCx + 7, y2: topCy + offset,
      stroke, strokeWidth: 1.25, strokeLinecap: 'round'
    }),
    React.createElement('circle', {
      key: 'led', cx: topCx + 11, cy: topCy + offset, r: 1.6, fill: statusColor
    })
  ]));

  return React.createElement('g', { key: `server-${x}-${y}` }, [
    React.createElement('path', { key: 'side-hull', d: g.sides, fill: BrandTokens.isometric.purpleSide1 }),
    React.createElement('path', { key: 'left-face', d: g.left, fill: BrandTokens.isometric.purpleSide1 }),
    React.createElement('path', { key: 'right-face', d: g.right, fill: BrandTokens.isometric.purpleSide2 }),
    React.createElement('path', {
      key: 'side-outline', d: g.sides, fill: 'none', stroke, strokeWidth,
      strokeLinejoin: 'round', strokeLinecap: 'round'
    }),
    React.createElement('line', {
      key: 'front-corner', x1: g.p2.x, y1: g.p2.y, x2: g.b2.x, y2: g.b2.y,
      stroke, strokeWidth: strokeWidth * 0.78, strokeLinecap: 'round', opacity: 0.8
    }),
    React.createElement('path', {
      key: 'top-face', d: g.top, fill: BrandTokens.pastelPurple,
      stroke, strokeWidth, strokeLinejoin: 'round'
    }),
    React.createElement('g', { key: 'server-glyph', strokeLinejoin: 'round' }, shelves),
    React.createElement('circle', {
      key: 'status-led', cx: led.x, cy: led.y, r: 4.3, fill: statusColor,
      stroke, strokeWidth: 1.25
    }),
    React.createElement('text', {
      key: 'srv-lbl', x: (g.p0.x + g.p2.x) / 2, y: g.p0.y - 18,
      textAnchor: 'middle', fontSize: 22, fontFamily: BrandTokens.fonts.main, fill: BrandTokens.ink
    }, label)
  ]);
}

function IsometricDatabase({
  ox = 540,
  oy = 800,
  x = 0,
  y = 0,
  radius = 65,
  h = 150,
  label = 'Database',
  stroke = BrandTokens.ink,
  strokeWidth = 2.2
}) {
  const pTop = project(ox, oy, x, y, h);
  const pBottom = project(ox, oy, x, y, 0);
  const rx = radius * cosIso;
  const ry = radius * sinIso;
  const glyphY = pTop.y + h * 0.54;
  const bodyPath = `M ${pBottom.x - rx} ${pBottom.y} L ${pTop.x - rx} ${pTop.y} A ${rx} ${ry} 0 0 0 ${pTop.x + rx} ${pTop.y} L ${pBottom.x + rx} ${pBottom.y} A ${rx} ${ry} 0 0 1 ${pBottom.x - rx} ${pBottom.y} Z`;

  return React.createElement('g', { key: `db-${x}-${y}` }, [
    React.createElement('ellipse', {
      key: 'db-base-fill', cx: pBottom.x, cy: pBottom.y, rx, ry,
      fill: BrandTokens.isometric.pinkSide2
    }),
    React.createElement('path', {
      key: 'db-body', d: bodyPath, fill: BrandTokens.isometric.pinkSide1,
      stroke, strokeWidth, strokeLinejoin: 'round'
    }),
    React.createElement('path', {
      key: 'db-soft-highlight',
      d: `M ${pBottom.x - rx * 0.67} ${pBottom.y - 8} L ${pTop.x - rx * 0.67} ${pTop.y + 5}`,
      fill: 'none', stroke: BrandTokens.paper, strokeWidth: 2, opacity: 0.55, strokeLinecap: 'round'
    }),
    React.createElement('g', {
      key: 'database-glyph', fill: 'none', stroke, strokeWidth: 1.8, strokeLinecap: 'round'
    }, [
      React.createElement('ellipse', { key: 'top', cx: pTop.x, cy: glyphY - 7, rx: 15, ry: 4.5 }),
      React.createElement('line', { key: 'left', x1: pTop.x - 15, y1: glyphY - 7, x2: pTop.x - 15, y2: glyphY + 9 }),
      React.createElement('line', { key: 'right', x1: pTop.x + 15, y1: glyphY - 7, x2: pTop.x + 15, y2: glyphY + 9 }),
      React.createElement('path', { key: 'mid', d: `M ${pTop.x - 15} ${glyphY} C ${pTop.x - 8} ${glyphY + 6}, ${pTop.x + 8} ${glyphY + 6}, ${pTop.x + 15} ${glyphY}` }),
      React.createElement('path', { key: 'bottom', d: `M ${pTop.x - 15} ${glyphY + 9} C ${pTop.x - 8} ${glyphY + 15}, ${pTop.x + 8} ${glyphY + 15}, ${pTop.x + 15} ${glyphY + 9}` })
    ]),
    React.createElement('ellipse', {
      key: 'db-top', cx: pTop.x, cy: pTop.y, rx, ry,
      fill: BrandTokens.pastelPink, stroke, strokeWidth
    }),
    React.createElement('text', {
      key: 'db-lbl', x: pTop.x, y: pTop.y - ry - 14, textAnchor: 'middle',
      fontSize: 22, fontFamily: BrandTokens.fonts.main, fill: BrandTokens.ink
    }, label)
  ]);
}

function IsometricClient({
  ox = 540,
  oy = 800,
  x = 0,
  y = 0,
  platformWidth = 250,
  platformDepth = 180,
  platformHeight = 22,
  scale = 1,
  label = 'Client',
  stroke = BrandTokens.ink,
  strokeWidth = 2.2
}) {
  const platform = isoBox(ox, oy, x, y, platformWidth, platformDepth, platformHeight, 0, 18);
  const lx = x + platformWidth * 0.19;
  const ly = y + platformDepth * 0.10;
  const lw = 126 * scale;
  const ld = 88 * scale;
  const baseZ = platformHeight + 2;
  const baseH = 7 * scale;
  const keyboard = isoBox(ox, oy, lx, ly, lw, ld, baseH, baseZ, 5);
  // Put the hinge at the far edge of the base so the keyboard cannot cover
  // the display. The stand remains attached to the keyboard's back edge.
  const screenY = ly + ld * 0.98;
  const screenBaseZ = baseZ + baseH;
  const screenTopZ = screenBaseZ + 78 * scale;
  const screen = [
    project(ox, oy, lx, screenY, screenBaseZ),
    project(ox, oy, lx + lw, screenY, screenBaseZ),
    project(ox, oy, lx + lw, screenY, screenTopZ),
    project(ox, oy, lx, screenY, screenTopZ)
  ];
  const screenInner = [
    project(ox, oy, lx + 7 * scale, screenY - 1, screenBaseZ + 7 * scale),
    project(ox, oy, lx + lw - 7 * scale, screenY - 1, screenBaseZ + 7 * scale),
    project(ox, oy, lx + lw - 7 * scale, screenY - 1, screenTopZ - 7 * scale),
    project(ox, oy, lx + 7 * scale, screenY - 1, screenTopZ - 7 * scale)
  ];
  const projectScreenRect = (u1, u2, v1, v2) => [
    project(ox, oy, lx + lw * u1, screenY - 2, screenBaseZ + (screenTopZ - screenBaseZ) * v1),
    project(ox, oy, lx + lw * u2, screenY - 2, screenBaseZ + (screenTopZ - screenBaseZ) * v1),
    project(ox, oy, lx + lw * u2, screenY - 2, screenBaseZ + (screenTopZ - screenBaseZ) * v2),
    project(ox, oy, lx + lw * u1, screenY - 2, screenBaseZ + (screenTopZ - screenBaseZ) * v2)
  ];
  const keyMarks = [];
  for (let row = 0; row < 3; row++) {
    for (let col = 0; col < 6; col++) {
      const kx = lx + lw * (0.12 + col * 0.12);
      const ky = ly + ld * (0.19 + row * 0.12);
      const pts = [
        project(ox, oy, kx, ky, baseZ + baseH + 0.5),
        project(ox, oy, kx + 8 * scale, ky, baseZ + baseH + 0.5),
        project(ox, oy, kx + 8 * scale, ky + 5 * scale, baseZ + baseH + 0.5),
        project(ox, oy, kx, ky + 5 * scale, baseZ + baseH + 0.5)
      ];
      keyMarks.push(React.createElement('path', {
        key: `key-${row}-${col}`, d: polygonPath(pts), fill: 'none',
        stroke: BrandTokens.secondary, strokeWidth: 0.7, opacity: 0.58
      }));
    }
  }
  const labelY = project(ox, oy, x + platformWidth / 2, y + platformDepth, 0).y + 34;

  return React.createElement('g', { key: `client-${x}-${y}` }, [
    React.createElement('path', { key: 'platform-hull', d: platform.sides, fill: BrandTokens.isometric.platformSide }),
    React.createElement('path', { key: 'platform-left', d: platform.left, fill: BrandTokens.isometric.platformSide }),
    React.createElement('path', { key: 'platform-right', d: platform.right, fill: '#CEC9BD' }),
    React.createElement('path', { key: 'platform-outline', d: platform.sides, fill: 'none', stroke, strokeWidth, strokeLinejoin: 'round' }),
    React.createElement('path', { key: 'platform-top', d: platform.top, fill: BrandTokens.isometric.platformTop, stroke, strokeWidth, strokeLinejoin: 'round' }),
    React.createElement('path', { key: 'screen-shell', d: roundedPolygonPath(screen, 5 * scale), fill: BrandTokens.pastelBlue, stroke, strokeWidth: 2 * scale, strokeLinejoin: 'round' }),
    React.createElement('path', { key: 'screen-inner', d: polygonPath(screenInner), fill: BrandTokens.paper, stroke: BrandTokens.secondary, strokeWidth: 0.8, opacity: 0.92 }),
    React.createElement('path', { key: 'browser-bar', d: polygonPath(projectScreenRect(0.08, 0.92, 0.84, 0.96)), fill: BrandTokens.isometric.platformTop }),
    ...[0.12, 0.17, 0.22].map((u, i) => {
      const p = project(ox, oy, lx + lw * u, screenY - 2, screenBaseZ + (screenTopZ - screenBaseZ) * 0.90);
      return React.createElement('circle', { key: `browser-dot-${i}`, cx: p.x, cy: p.y, r: 1.5 * scale, fill: [BrandTokens.accent, BrandTokens.pastelYellow, BrandTokens.pastelGreen][i] });
    }),
    React.createElement('path', { key: 'screen-hero', d: polygonPath(projectScreenRect(0.12, 0.88, 0.37, 0.75)), fill: BrandTokens.pastelPurple }),
    React.createElement('path', { key: 'app-header', d: polygonPath(projectScreenRect(0.18, 0.56, 0.66, 0.70)), fill: BrandTokens.pastelYellow }),
    React.createElement('circle', { key: 'app-action', cx: project(ox, oy, lx + lw * 0.77, screenY - 2, screenBaseZ + (screenTopZ-screenBaseZ)*0.33).x, cy: project(ox, oy, lx + lw * 0.77, screenY - 2, screenBaseZ + (screenTopZ-screenBaseZ)*0.33).y, r: 4*scale, fill: BrandTokens.pastelGreen, stroke, strokeWidth: 0.8 }),
    React.createElement('path', { key: 'screen-line-1', d: polygonPath(projectScreenRect(0.12, 0.69, 0.26, 0.30)), fill: BrandTokens.isometric.platformSide }),
    React.createElement('path', { key: 'screen-line-2', d: polygonPath(projectScreenRect(0.12, 0.52, 0.16, 0.20)), fill: BrandTokens.isometric.platformSide }),
    React.createElement('path', { key: 'keyboard-hull', d: keyboard.sides, fill: BrandTokens.isometric.platformSide }),
    React.createElement('path', { key: 'keyboard-left', d: keyboard.left, fill: BrandTokens.isometric.platformSide }),
    React.createElement('path', { key: 'keyboard-right', d: keyboard.right, fill: '#D8D3C6' }),
    React.createElement('path', { key: 'keyboard-outline', d: keyboard.sides, fill: 'none', stroke, strokeWidth: 1.9, strokeLinejoin: 'round' }),
    React.createElement('path', { key: 'keyboard-top', d: keyboard.top, fill: BrandTokens.paper, stroke, strokeWidth: 1.9, strokeLinejoin: 'round' }),
    ...keyMarks,
    React.createElement('path', {
      key: 'trackpad', d: roundedPolygonPath([
        project(ox, oy, lx + lw * 0.37, ly + ld * 0.68, baseZ + baseH + 0.8),
        project(ox, oy, lx + lw * 0.64, ly + ld * 0.68, baseZ + baseH + 0.8),
        project(ox, oy, lx + lw * 0.64, ly + ld * 0.83, baseZ + baseH + 0.8),
        project(ox, oy, lx + lw * 0.37, ly + ld * 0.83, baseZ + baseH + 0.8)
      ], 2), fill: 'none', stroke: BrandTokens.secondary, strokeWidth: 0.9
    }),
    React.createElement('text', {
      key: 'client-label', x: project(ox, oy, x + platformWidth / 2, y + platformDepth / 2, 0).x,
      y: labelY, textAnchor: 'middle', fontSize: 22, fontFamily: BrandTokens.fonts.main, fill: BrandTokens.ink
    }, label)
  ]);
}

function IsometricMobileApp({ ox=540, oy=800, x=0, y=0, scale=1, label='Food delivery app', stroke=BrandTokens.ink }) {
  const platform=isoBox(ox,oy,x,y,210*scale,160*scale,14*scale,0,14*scale);
  const c=project(ox,oy,x+105*scale,y+80*scale,14*scale);
  const pw=86*scale, ph=148*scale, px=c.x-pw/2, py=c.y-ph+18*scale;
  const labelY=project(ox,oy,x+105*scale,y+165*scale,0).y+30*scale;
  return React.createElement('g',{key:`mobile-app-${x}-${y}`},[
    React.createElement('path',{key:'platform',d:platform.top,fill:BrandTokens.isometric.platformTop,stroke,strokeWidth:2}),
    React.createElement('path',{key:'platform-sides',d:platform.sides,fill:BrandTokens.isometric.platformSide1,stroke,strokeWidth:2}),
    React.createElement('rect',{key:'phone-shadow',x:px+5*scale,y:py+5*scale,width:pw,height:ph,rx:14*scale,fill:BrandTokens.isometric.purpleSide1,stroke,strokeWidth:2}),
    React.createElement('rect',{key:'phone-body',x:px,y:py,width:pw,height:ph,rx:14*scale,fill:BrandTokens.pastelBlue,stroke,strokeWidth:2.4}),
    React.createElement('rect',{key:'screen',x:px+6*scale,y:py+12*scale,width:pw-12*scale,height:ph-26*scale,rx:8*scale,fill:BrandTokens.paper,stroke,strokeWidth:1.6}),
    React.createElement('rect',{key:'speaker',x:px+pw/2-12*scale,y:py+5*scale,width:24*scale,height:3.5*scale,rx:2*scale,fill:stroke}),
    React.createElement('rect',{key:'app-header',x:px+10*scale,y:py+17*scale,width:pw-20*scale,height:18*scale,rx:4*scale,fill:BrandTokens.pastelPurple,stroke,strokeWidth:1.2}),
    React.createElement('rect',{key:'app-card',x:px+10*scale,y:py+41*scale,width:pw-20*scale,height:38*scale,rx:5*scale,fill:BrandTokens.pastelYellow,stroke,strokeWidth:1.2}),
    React.createElement('circle',{key:'app-pin',cx:px+pw/2,cy:py+60*scale,r:6*scale,fill:BrandTokens.accent}),
    React.createElement('rect',{key:'app-btn',x:px+14*scale,y:py+88*scale,width:pw-28*scale,height:22*scale,rx:6*scale,fill:BrandTokens.pastelGreen,stroke,strokeWidth:1.4}),
    React.createElement('rect',{key:'home-bar',x:px+pw/2-14*scale,y:py+ph-9*scale,width:28*scale,height:3.5*scale,rx:2*scale,fill:stroke}),
    label ? React.createElement('text',{key:'label',x:c.x,y:labelY,textAnchor:'middle',fontSize:22*scale,fontFamily:BrandTokens.fonts.main,fill:BrandTokens.ink},label) : null
  ]);
}

function IsometricHuman({ ox=540, oy=800, x=0, y=0, scale=1, label='Customer', stroke=BrandTokens.ink }) {
  const c=project(ox,oy,x+42*scale,y+64*scale,0);
  const labelY=c.y+34*scale;
  return React.createElement('g',{key:`human-${x}-${y}`},[
    React.createElement('ellipse',{key:'base',cx:c.x,cy:c.y+4*scale,rx:32*scale,ry:12*scale,fill:BrandTokens.isometric.platformTop,stroke:BrandTokens.secondary,strokeWidth:1.5}),
    React.createElement('path',{key:'torso',d:`M ${c.x-26*scale} ${c.y+2*scale} L ${c.x-26*scale} ${c.y-18*scale} Q ${c.x-26*scale} ${c.y-36*scale} ${c.x} ${c.y-36*scale} Q ${c.x+26*scale} ${c.y-36*scale} ${c.x+26*scale} ${c.y-18*scale} L ${c.x+26*scale} ${c.y+2*scale} Z`,fill:BrandTokens.pastelPurple,stroke,strokeWidth:2.2,strokeLinejoin:'round'}),
    React.createElement('circle',{key:'head',cx:c.x,cy:c.y-55*scale,r:19*scale,fill:BrandTokens.pastelBlue,stroke,strokeWidth:2.2}),
    label ? React.createElement('text',{key:'label',x:c.x,y:labelY,textAnchor:'middle',fontSize:22*scale,fontFamily:BrandTokens.fonts.main,fill:BrandTokens.ink},label) : null
  ]);
}

module.exports = {
  projectIso: project,
  IsoPlatform,
  IsometricServer,
  IsometricDatabase,
  IsometricClient,
  IsometricMobileApp,
  IsometricHuman
};
