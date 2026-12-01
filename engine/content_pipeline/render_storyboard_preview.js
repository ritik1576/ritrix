#!/usr/bin/env node
/*
 * Produce a set of static keyframes for human storyboard review. This uses the
 * approved motion components as authored; it does not render a final video or
 * infer timing from the estimate in video_content.json.
 */
const fs = require('fs');
const path = require('path');
process.env.NODE_ENV = 'production';
const React = require('react');
const motion = require('../motion');

const ROOT = path.resolve(__dirname, '../..');
const FONT_DIR = path.join(ROOT, 'style-reference/fonts');
const OUTPUT = path.resolve(process.argv[3] || 'export/content/system-design-s01e01/production/visual_preview');
const storyboard = JSON.parse(fs.readFileSync(path.resolve(process.argv[2] || 'export/content/system-design-s01e01/storyboard.json'), 'utf8'));
const { BrandTokens: B, WhiteboardMotionCanvas, IsometricClient, IsometricServer, IsometricDatabase,
  AnimatedConnector, AnimatedUnderline, MarkerHighlightWipe, DynamicMetricPill, DynamicGraph } = motion;
const esc = value => String(value).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
const e = (type, props = {}, ...children) => React.createElement(type, props, ...children);
const text = (label, x, y, size = 34, color = B.ink, font = 'Excalifont, sans-serif', anchor = 'start', extras = {}) =>
  e('text', { x, y, fontSize: size, fill: color, fontFamily: font, textAnchor: anchor, ...extras }, label);
const note = (label, x, y, size = 34, color = B.secondary, anchor = 'start') => text(label, x, y, size, color, 'Caveat, cursive', anchor);
const rule = (x1, y1, x2, y2, color = B.ink, width = 3, extra = {}) =>
  e('line', { x1, y1, x2, y2, stroke: color, strokeWidth: width, strokeLinecap: 'round', ...extra });
const pill = (label, x, y, w, fill, size = 27) => e('g', {},
  e('rect', { x, y, width: w, height: 56, rx: 20, fill, stroke: B.ink, strokeWidth: 2.2 }),
  text(label, x + w / 2, y + 37, size, B.ink, 'Excalifont, sans-serif', 'middle'));
const arrow = (x1, y1, x2, y2, progress = 1, packet = null, color = B.ink, width = 3.2) =>
  e(AnimatedConnector, { x1, y1, x2, y2, curveOffset: 0, drawProgress: progress, packetProgress: packet, stroke: color, strokeWidth: width });

function composition(scene, i) {
  const frame = [
    // Hook: technology options recede behind the customer problem.
    () => [
      pill('Redis?', 96, 360, 210, B.pastelPink, 32), pill('Microservices?', 400, 360, 285, B.pastelPurple, 29), pill('Database?', 780, 360, 210, B.pastelBlue, 31),
      text('Which one first?', 540, 520, 47, B.ink, 'Excalifont, sans-serif', 'middle'),
      e(MarkerHighlightWipe, { x: 420, y: 550, width: 240, height: 16, color: B.pastelYellow, progress: 1 }),
      text('Not yet.', 540, 675, 70, B.accent, 'Excalifont, sans-serif', 'middle'),
      e(IsometricClient, { ox: 540, oy: 1450, x: -125, y: -10, platformWidth: 230, platformDepth: 170, label: 'Food delivery customer' }),
      note('Start with the user problem.', 540, 1630, 39, B.secondary, 'middle')
    ],
    // User journey: three stops and a confirmation returning to the customer.
    () => [
      e(IsometricClient, { ox: 175, oy: 1370, x: -40, y: -15, platformWidth: 205, platformDepth: 145, scale: 0.78, label: 'Customer' }),
      e(IsometricServer, { ox: 535, oy: 1170, x: -68, y: 0, w: 138, d: 112, h: 116, label: 'Order app' }),
      e(IsometricDatabase, { ox: 870, oy: 1380, x: 0, y: -10, radius: 54, h: 118, label: 'Order state' }),
      arrow(340, 1320, 490, 1245, 1, 0.60, B.accent, 4.2),
      arrow(635, 1260, 825, 1325, 1, 0.64, B.pastelPurple, 3.6),
      arrow(515, 1320, 365, 1405, 1, 0.75, B.pastelGreen, 3.2),
      pill('PLACE ORDER', 70, 670, 250, B.pastelBlue, 26),
      pill('CONFIRM', 415, 670, 220, B.pastelGreen, 26),
      pill('TRACK', 740, 670, 205, B.pastelYellow, 26),
      note('One clear journey. Three observable outcomes.', 540, 850, 34, B.secondary, 'middle')
    ],
    // Peak load: request burst above a single app node, with a separate load curve.
    () => [
      e(DynamicMetricPill, { x: 740, y: 420, width: 260, label: 'PEAK ORDERS', value: 4, unit: '×', status: 'warning' }),
      e(DynamicGraph, { x: 80, y: 400, width: 610, height: 300, progress: 0.93, currentLatency: 180 }),
      e(IsometricServer, { ox: 540, oy: 1440, x: -80, y: 0, w: 160, d: 128, h: 130, utilization: 0.8, label: 'Order service' }),
      ...[160, 310, 460, 610, 760, 910].map((x, k) => arrow(x, 840 + (k % 2) * 34, 540 + (k % 3 - 1) * 56, 1280, 1, 0.62, k % 2 ? B.pastelBlue : B.accent, 3.2)),
      note('Traffic is a workload input, not a guess.', 540, 1640, 35, B.secondary, 'middle')
    ],
    // Latency and payment failure are independent signals in one split composition.
    () => [
      e(DynamicGraph, { x: 66, y: 410, width: 455, height: 270, progress: 0.98, currentLatency: 240 }),
      e('rect', { x: 558, y: 410, width: 456, height: 270, rx: 22, fill: B.paper, stroke: B.ink, strokeWidth: 2.4 }),
      text('PAYMENT FAILS', 790, 470, 29, B.ink, 'Excalifont, sans-serif', 'middle'),
      pill('RETRY?', 604, 520, 162, B.pastelYellow, 24),
      pill('CHARGE AGAIN?', 790, 520, 202, B.pastelPink, 23),
      rule(785, 570, 785, 610, B.accent, 4), text('!', 785, 639, 40, B.accent, 'JetBrainsMono, monospace', 'middle'),
      note('A retry must not create a second charge.', 786, 666, 29, B.accent, 'middle'),
      e(IsometricClient, { ox: 240, oy: 1440, x: -95, y: 0, platformWidth: 190, platformDepth: 135, scale: 0.72, label: 'Customer' }),
      e(IsometricServer, { ox: 575, oy: 1265, x: -55, y: 0, w: 126, d: 102, h: 110, label: 'Payment' }),
      e(IsometricDatabase, { ox: 880, oy: 1445, x: 0, y: -5, radius: 48, h: 105, label: 'Order state' }),
      arrow(365, 1370, 515, 1320, 1, 0.55, B.pastelBlue, 3.7),
      arrow(650, 1325, 830, 1390, 1, 0.38, B.pastelPink, 4)
    ],
    // Decision map: each requirement points to the area of the design it constrains.
    () => [
      ...[
        { y: 470, tag: 'ORDER STATE', desc: 'What does “confirmed” mean?', fill: B.pastelPink },
        { y: 800, tag: 'PEAK LOAD', desc: 'How much work arrives at once?', fill: B.pastelYellow },
        { y: 1130, tag: 'PAYMENT FAILURE', desc: 'What makes a retry safe?', fill: B.pastelBlue }
      ].map(row => e('g', {},
        e('rect', { x: 86, y: row.y, width: 620, height: 200, rx: 24, fill: B.paper, stroke: B.ink, strokeWidth: 2.2 }),
        e('rect', { x: 106, y: row.y + 20, width: 254, height: 52, rx: 18, fill: row.fill, stroke: B.ink, strokeWidth: 1.7 }),
        text(row.tag, 233, row.y + 56, 24, B.ink, 'Excalifont, sans-serif', 'middle'),
        text(row.desc, 118, row.y + 118, 27, B.ink),
        arrow(720, row.y + 98, 823, row.y + 98, 1, 0.70, B.accent, 3.2))),
      e(IsometricDatabase, { ox: 938, oy: 640, x: 0, y: 0, radius: 42, h: 96, label: 'Data' }),
      e(IsometricServer, { ox: 930, oy: 1015, x: -47, y: 0, w: 94, d: 78, h: 84, label: 'Capacity' }),
      e(IsometricServer, { ox: 930, oy: 1350, x: -47, y: 0, w: 94, d: 78, h: 84, utilization: 0.45, label: 'Retry logic' }),
      note('Choose components after the constraints are clear.', 540, 1570, 36, B.secondary, 'middle')
    ],
    // Close: retain the resolved architecture while the brand and principle land.
    () => [
      e(IsometricClient, { ox: 190, oy: 1200, x: -55, y: 0, platformWidth: 190, platformDepth: 140, scale: 0.76, label: 'Customer' }),
      e(IsometricServer, { ox: 545, oy: 1030, x: -60, y: 0, w: 140, d: 112, h: 118, label: 'Order app' }),
      e(IsometricDatabase, { ox: 875, oy: 1205, x: 0, y: 0, radius: 52, h: 115, label: 'Order state' }),
      arrow(360, 1280, 494, 1190, 1, 0.73, B.pastelBlue, 4),
      arrow(645, 1190, 824, 1250, 1, 0.68, B.pastelPurple, 4),
      e(MarkerHighlightWipe, { x: 140, y: 1490, width: 795, height: 23, color: B.pastelYellow, progress: 1 }),
      text('Solve problems. Don’t collect technologies.', 540, 1530, 41, B.ink, 'Excalifont, sans-serif', 'middle'),
      note('System Design — From Zero to Scale · Part 01', 540, 1635, 31, B.secondary, 'middle'),
      text('@ritik1842ba22a', 540, 1740, 25, B.ink, 'JetBrainsMono, monospace', 'middle')
    ]
  ];
  return frame[i]();
}

function renderNode(node) {
  if (node == null || typeof node === 'boolean') return '';
  if (Array.isArray(node)) return node.map(renderNode).join('');
  if (typeof node === 'string' || typeof node === 'number') return esc(node);
  if (!React.isValidElement(node)) return '';
  if (typeof node.type === 'function') return renderNode(node.type(node.props));
  if (typeof node.type !== 'string') return renderNode(node.props.children);
  const attrs = Object.entries(node.props).filter(([k, v]) => !['children', 'key', 'ref'].includes(k) && v != null && typeof v !== 'object')
    .map(([k, v]) => {
      const attribute = k === 'viewBox' ? 'viewBox' : k.replace(/[A-Z]/g, m => `-${m.toLowerCase()}`).replace(/^class-name$/, 'class');
      return ` ${attribute}="${esc(v)}"`;
    }).join('');
  const children = renderNode(node.props.children);
  return children ? `<${node.type}${attrs}>${children}</${node.type}>` : `<${node.type}${attrs}/>`;
}

function svgFor(scene, i) {
  const heading = scene.heading || scene.scene;
  const titleLines = [];
  let titleLine = '';
  for (const word of heading.split(/\s+/)) {
    const candidate = titleLine ? `${titleLine} ${word}` : word;
    if (candidate.length > 25 && titleLine) { titleLines.push(titleLine); titleLine = word; }
    else titleLine = candidate;
  }
  if (titleLine) titleLines.push(titleLine);
  const titleBottom = 158 + (titleLines.length - 1) * 58;
  const sceneNodes = [
    text(`EPISODE 01  /  KEYFRAME ${String(i + 1).padStart(2, '0')}`, 72, 74, 18, B.secondary, 'JetBrainsMono, monospace'),
    ...titleLines.map((line, index) => text(line, 72, 158 + index * 58, 53, B.ink)),
    e(AnimatedUnderline, { x1: 74, y1: titleBottom + 22, x2: Math.min(830, 74 + Math.max(...titleLines.map(line => line.length)) * 27), y2: titleBottom + 22, stroke: B.accent, progress: 1 }),
    note(scene.composition?.previewSubheading || scene.annotation || scene.composition?.purpose || '', 76, titleBottom + 73, 29, B.secondary),
    ...composition(scene, i),
    text('KEYFRAME PREVIEW · SCENE TIMING WILL FOLLOW IMPORTED AUDIO', 72, 1850, 16, B.secondary, 'JetBrainsMono, monospace'),
  ];
  const keyedNodes = sceneNodes.map((node, index) => React.isValidElement(node) ? React.cloneElement(node, { key: `scene-${i}-node-${index}` }) : node);
  const canvas = e(WhiteboardMotionCanvas, { width: 1080, height: 1920, showGrid: i === 2 || i === 5, gridOrigin: { x: 540, y: 1160 }, gridSpacing: 72 }, keyedNodes);
  const content = renderNode(canvas);
  const excali = fs.readFileSync(path.join(FONT_DIR, 'Excalifont-Regular.ttf')).toString('base64');
  const caveat = fs.readFileSync(path.join(FONT_DIR, 'Caveat-Medium.ttf')).toString('base64');
  const jetbrains = fs.readFileSync(path.join(FONT_DIR, 'JetBrainsMono-Regular.ttf')).toString('base64');
  return content.replace('<defs>', `<defs><style>
    @font-face{font-family:Excalifont;src:url(data:font/ttf;base64,${excali}) format('truetype')}
    @font-face{font-family:Caveat;src:url(data:font/ttf;base64,${caveat}) format('truetype')}
    @font-face{font-family:JetBrainsMono;src:url(data:font/ttf;base64,${jetbrains}) format('truetype')}
  </style>`);
}

fs.mkdirSync(OUTPUT, { recursive: true });
const frames = [];
for (const [i, scene] of storyboard.scenes.entries()) {
  const name = `scene_${String(i + 1).padStart(2, '0')}.svg`;
  fs.writeFileSync(path.join(OUTPUT, name), svgFor(scene, i));
  frames.push({ name, heading: scene.heading || scene.scene, layout: scene.visualTemplate, purpose: scene.composition?.purpose || '' });
}
const html = `<!doctype html><meta charset="utf-8"><title>Episode 01 Storyboard Review</title>
<style>body{margin:0;background:#F4F1E8;color:#171717;font:16px system-ui;padding:32px}h1{font-family:Excalifont,serif;font-size:38px}p{color:#787872}.grid{display:grid;grid-template-columns:repeat(2,minmax(280px,1fr));gap:24px;max-width:1200px}.card{border:1px solid #787872;border-radius:12px;overflow:hidden;background:#F4F1E8}.card img{display:block;width:100%;height:auto}.label{padding:12px 16px;font-weight:600}.note{font-weight:400;color:#787872;font-size:14px;padding:0 16px 16px}</style>
<h1>System Design · Episode 01</h1><p>Static scene keyframes and a phrase-anchored motion plan for storyboard review. Exact visual event times require the imported Episode 01 narration audio.</p><div class="grid">${frames.map((f,i)=>`<article class="card"><img src="${f.name}" alt="${esc(f.heading)}"><div class="label">${String(i+1).padStart(2,'0')} · ${esc(f.heading)}</div><div class="note">${esc(f.purpose)}</div></article>`).join('')}</div>`;
fs.writeFileSync(path.join(OUTPUT, 'index.html'), html);
const eventManifest = {
  type: 'static_scene_keyframes_with_phrase_anchored_motion_plan',
  resolution: '1080x1920',
  scenes: storyboard.scenes.map((scene, i) => ({
    ...frames[i],
    visualEvents: scene.visualEvents.map(event => ({
      action: event.action,
      anchorPhrase: event.anchorPhrase,
      target: event.target,
      targetId: event.targetId,
      motionCue: event.motionCue,
      sequence: event.sequence,
      transitionDurationMs: event.transitionDurationMs,
      timingSource: 'imported_narration_phrase_timestamps'
    }))
  })),
  audioSynchronized: false,
  exactEventTimesAvailable: false,
  finalMp4Rendered: false,
  priorSilentPreviewIsSuperseded: true
};
fs.writeFileSync(path.join(OUTPUT, 'preview_manifest.json'), JSON.stringify(eventManifest, null, 2) + '\n');
console.log(`Wrote ${frames.length} distinct storyboard keyframes to ${OUTPUT}`);
