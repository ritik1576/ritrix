const fs = require('fs');
const path = require('path');
const {
  textEngine,
  createOrganicShape,
  createMarkerHighlight,
  createHandwrittenArrow,
  createHandUnderline,
  createHandLine,
  createCurvedPointer,
  createAccentBurst,
  createSideAccent,
  createAutoTextBox,
  LayoutValidator,
  escapeXml
} = require('./whiteboard_components');

const FONTS_DIR = path.resolve(__dirname, '../../style-reference/fonts');
const EXPORT_DIR = path.resolve(__dirname, '../../export');

const excalifontBase64 = fs.readFileSync(path.join(FONTS_DIR, 'Excalifont-Regular.ttf')).toString('base64');
const caveatBase64 = fs.readFileSync(path.join(FONTS_DIR, 'Caveat-Medium.ttf')).toString('base64');
const jetbrainsBase64 = fs.readFileSync(path.join(FONTS_DIR, 'JetBrainsMono-Regular.ttf')).toString('base64');

function createFreeLabel(x, topY, text, options = {}) {
  const {
    id,
    fontSize = 22,
    fontFamily = 'Excalifont',
    lineHeight = 1.22,
    align = 'center',
    colorClass = 'secondary',
    type = 'edge-label',
    validator = null
  } = options;

  const layout = textEngine.layoutBlock(text, { fontSize, fontFamily, lineHeight, paddingX: 0, paddingY: 0 });
  const fontClass = fontFamily === 'Caveat' ? 'font-note' : (fontFamily === 'JetBrainsMono' ? 'font-code' : 'font-main');
  const anchor = align === 'center' ? 'middle' : (align === 'right' ? 'end' : 'start');

  const svg = layout.lines.map(l =>
    `<text x="${x}" y="${(topY + l.baselineOffset).toFixed(1)}" text-anchor="${anchor}" class="${fontClass} ${colorClass}" font-size="${fontSize}">${escapeXml(l.text)}</text>`
  ).join('\n  ');

  const leftX = align === 'center' ? x - layout.maxLineWidth / 2 : (align === 'right' ? x - layout.maxLineWidth : x);
  const bbox = { x: leftX, y: topY, width: layout.maxLineWidth, height: layout.contentHeight };

  if (validator && id) {
    validator.registerElement(id, bbox, type);
  }
  return { svg, bbox, layout };
}

function buildEventLoopPoster() {
  const validator = new LayoutValidator(1080, 1350, 60);
  const svgParts = [];

  // ==================== 1. HEADER SECTION ====================
  const badge = createAutoTextBox(65, 66, 'FRONTEND / 01', {
    id: 'category-badge',
    paddingX: 24,
    paddingY: 11,
    fontSize: 21,
    letterSpacing: 1.2,
    radius: 23,
    fill: '#FCE79B',
    fillOpacity: 0.92,
    strokeWidth: 2.5,
    seed: 101,
    validator,
    elementType: 'badge'
  });
  svgParts.push(badge.svg);

  const burstX = badge.bbox.x + badge.bbox.width + 24;
  const burstY = badge.bbox.y + 16;
  svgParts.push(createAccentBurst(burstX, burstY, { seed: 102, len: 17, strokeWidth: 2.7 }));
  validator.registerElement('badge-accent', { x: burstX - 15, y: burstY - 17, width: 30, height: 20 }, 'accent');

  // 2-line headline
  const hlLine1 = 'How The JavaScript';
  const hlLine2 = 'Event Loop Works';
  const hlFontSize = 54;
  const hlM1 = textEngine.measureText(hlLine1, { fontSize: hlFontSize });
  const hlM2 = textEngine.measureText(hlLine2, { fontSize: hlFontSize });

  const hlBase1 = Math.ceil(badge.bbox.y + badge.bbox.height + 22 + hlM1.ascent);
  const hlBase2 = hlBase1 + 72;

  const hlBbox1 = validator.registerText('headline-1', 65, hlBase1, hlLine1, { fontSize: hlFontSize, fontFamily: 'Excalifont', type: 'headline' });
  const hlBbox2 = validator.registerText('headline-2', 65, hlBase2, hlLine2, { fontSize: hlFontSize, fontFamily: 'Excalifont', type: 'headline' });
  svgParts.push(`<text x="65" y="${hlBase1}" class="font-main ink" font-size="${hlFontSize}">${escapeXml(hlLine1)}</text>`);
  svgParts.push(`<text x="65" y="${hlBase2}" class="font-main ink" font-size="${hlFontSize}">${escapeXml(hlLine2)}</text>`);

  // Underline line 2
  const ulX1 = 65;
  const ulX2 = 65 + Math.round(hlM2.width) + 8;
  const ulY = hlBase2 + 13;
  svgParts.push(createHandUnderline(ulX1, ulY, ulX2, ulY - 2, { strokeWidth: 4.4, sag: 3.5, seed: 104 }));
  const underlineBbox = { x: ulX1, y: ulY - 2, width: ulX2 - ulX1, height: 10 };
  validator.registerElement('headline-underline', underlineBbox, 'underline', { parentId: 'headline-2' });

  const subtitleText = 'Code evaluation order: Call stack, microtasks & tasks';
  const subtitleY = ulY + 44;
  const subtitleBbox = validator.registerText('subtitle', 67, subtitleY, subtitleText, {
    fontSize: 27,
    fontFamily: 'Excalifont',
    type: 'subtitle'
  });
  svgParts.push(`<text x="67" y="${subtitleY}" class="font-main secondary" font-size="27">${escapeXml(subtitleText)}</text>`);

  validator.registerHeaderSpacing({ badgeBbox: badge.bbox, headlineBbox: hlBbox1, underlineBbox, subtitleBbox });

  // ==================== 2. CODE WALKTHROUGH SECTION ====================
  const codeSecY = Math.ceil(subtitleBbox.y + subtitleBbox.height + 26);

  // Left: Realistic Code Snippet Container
  const codeW = 515;
  const codeH = 200;
  svgParts.push(createOrganicShape(68, codeSecY, codeW, codeH, 16, { strokeWidth: 2.6, seed: 110 }));
  validator.registerElement('code-container', { x: 68, y: codeSecY, width: codeW, height: codeH }, 'card');

  // Code label
  svgParts.push(`<text x="88" y="${codeSecY + 26}" class="font-main secondary" font-size="18">// JavaScript Code</text>`);

  const codeLines = [
    { text: "console.log('1. Sync Start');", y: codeSecY + 56, color: 'ink' },
    { text: "setTimeout(() => console.log('2. Task'), 0);", y: codeSecY + 88, color: 'accent' },
    { text: "Promise.resolve()", y: codeSecY + 120, color: 'ink' },
    { text: "  .then(() => console.log('3. Micro'));", y: codeSecY + 148, color: 'ink' },
    { text: "console.log('4. Sync End');", y: codeSecY + 180, color: 'ink' }
  ];

  codeLines.forEach((cl, i) => {
    svgParts.push(`<text x="88" y="${cl.y}" class="font-code ${cl.color}" font-size="18">${escapeXml(cl.text)}</text>`);
    validator.registerText(`code-line-${i}`, 88, cl.y, cl.text, { fontSize: 18, fontFamily: 'JetBrainsMono', parentId: 'code-container' });
  });

  // Right: Evaluated Output Box
  const outW = 415;
  const outX = 597;
  svgParts.push(createOrganicShape(outX, codeSecY, outW, codeH, 16, { fill: '#FCE79B', fillOpacity: 0.88, strokeWidth: 2.6, seed: 115 }));
  validator.registerElement('output-container', { x: outX, y: codeSecY, width: outW, height: codeH }, 'card');

  svgParts.push(`<text x="${outX + 18}" y="${codeSecY + 26}" class="font-main ink" font-size="20">Console Execution Order:</text>`);
  const outLines = [
    { text: '1. Sync Start', desc: '→ call stack (LIFO)', y: codeSecY + 62 },
    { text: '4. Sync End', desc: '→ call stack (LIFO)', y: codeSecY + 98 },
    { text: '3. Micro', desc: '★ microtask queue', y: codeSecY + 134, hl: true },
    { text: '2. Task', desc: '→ timer task queue', y: codeSecY + 170 }
  ];

  outLines.forEach((ol, i) => {
    const textColor = ol.hl ? 'accent' : 'ink';
    svgParts.push(`<text x="${outX + 18}" y="${ol.y}" class="font-code ${textColor}" font-size="18">${escapeXml(ol.text)}</text>`);
    svgParts.push(`<text x="${outX + 175}" y="${ol.y}" class="font-note secondary" font-size="19">${escapeXml(ol.desc)}</text>`);
    validator.registerText(`out-line-${i}`, outX + 18, ol.y, ol.text, { fontSize: 18, fontFamily: 'JetBrainsMono', parentId: 'output-container' });
    validator.registerText(`out-desc-${i}`, outX + 175, ol.y, ol.desc, { fontSize: 19, fontFamily: 'Caveat', parentId: 'output-container' });
  });

  // ==================== 3. RUNTIME ARCHITECTURE DIAGRAM ====================
  const diagY = codeSecY + codeH + 34;

  // Left Column Top: Call Stack
  const callStackNode = createAutoTextBox(68, diagY, 'Call Stack\n(Single Thread LIFO)', {
    id: 'node-callstack',
    fixedWidth: 345,
    minHeight: 80,
    paddingX: 20,
    paddingY: 12,
    fontSize: 23,
    radius: 18,
    fill: '#A9D7F5',
    strokeWidth: 2.8,
    seed: 121,
    validator
  });
  svgParts.push(callStackNode.svg);

  // Right Column Top: Web APIs
  const webApiNode = createAutoTextBox(545, diagY, 'Web APIs (Browser Background)\nfetch • setTimeout • DOM events', {
    id: 'node-webapis',
    fixedWidth: 467,
    minHeight: 80,
    paddingX: 20,
    paddingY: 12,
    fontSize: 23,
    radius: 18,
    fill: '#FCE79B',
    strokeWidth: 2.8,
    seed: 122,
    validator
  });
  svgParts.push(webApiNode.svg);

  // Arrow 1: Call Stack -> Web APIs
  const arrow1Y = diagY + 40;
  svgParts.push(createHandwrittenArrow(callStackNode.bbox.x + callStackNode.bbox.width + 4, arrow1Y, webApiNode.bbox.x - 6, arrow1Y, { strokeWidth: 2.6, seed: 123 }));
  validator.registerConnector('conn-offload', callStackNode.bbox.x + callStackNode.bbox.width + 4, arrow1Y, webApiNode.bbox.x - 6, arrow1Y, 0, 4, 'lbl-offload');
  const offloadLbl = createFreeLabel(482, arrow1Y - 24, '1. offload', {
    id: 'lbl-offload',
    fontSize: 20,
    fontFamily: 'Excalifont',
    align: 'center',
    colorClass: 'ink',
    validator
  });
  svgParts.push(offloadLbl.svg);

  // Right Column Middle: Microtask Queue (VIP Priority)
  const microNodeY = diagY + webApiNode.bbox.height + 34;
  const microNode = createAutoTextBox(545, microNodeY, 'Microtask Queue (VIP Priority)\nPromises (.then), await, queueMicrotask', {
    id: 'node-microtask',
    fixedWidth: 467,
    minHeight: 72,
    paddingX: 22,
    paddingY: 12,
    fontSize: 22,
    radius: 18,
    fill: '#BDEBB0',
    strokeWidth: 2.8,
    seed: 124,
    validator
  });
  svgParts.push(microNode.svg);

  // Arrow 2: Web APIs down into Queues
  const arrow2X = 778;
  svgParts.push(createHandwrittenArrow(arrow2X, webApiNode.bbox.y + webApiNode.bbox.height + 4, arrow2X, microNode.bbox.y - 6, { strokeWidth: 2.5, seed: 125 }));
  validator.registerConnector('conn-ready', arrow2X, webApiNode.bbox.y + webApiNode.bbox.height + 4, arrow2X, microNode.bbox.y - 6, 0, 4, 'lbl-ready');
  const readyLbl = createFreeLabel(arrow2X + 12, webApiNode.bbox.y + webApiNode.bbox.height + 10, '2. callback ready', {
    id: 'lbl-ready',
    fontSize: 18,
    fontFamily: 'Caveat',
    align: 'left',
    colorClass: 'secondary',
    validator
  });
  svgParts.push(readyLbl.svg);

  // Right Column Bottom: Task Queue (Macrotasks)
  const macroNodeY = microNodeY + microNode.bbox.height + 16;
  const macroNode = createAutoTextBox(545, macroNodeY, 'Task Queue (Macrotasks)\nsetTimeout, setInterval, I/O callbacks', {
    id: 'node-macrotask',
    fixedWidth: 467,
    minHeight: 72,
    paddingX: 22,
    paddingY: 12,
    fontSize: 22,
    radius: 18,
    fill: '#F7C1C7',
    strokeWidth: 2.8,
    seed: 126,
    validator
  });
  svgParts.push(macroNode.svg);

  // Left Column Bottom: The Event Loop Coordinator
  const loopCenterY = microNodeY + 8;
  const loopBadge = createAutoTextBox(68, loopCenterY, 'The Event Loop\n(Checks: Stack empty?)', {
    id: 'node-eventloop',
    fixedWidth: 345,
    minHeight: 80,
    paddingX: 20,
    paddingY: 14,
    fontSize: 24,
    radius: 18,
    fill: '#D7C4F5',
    strokeWidth: 2.8,
    seed: 127,
    validator
  });
  svgParts.push(loopBadge.svg);

  // Arrow 3: From Queues left into Event Loop
  const arrow3Y = loopCenterY + 40;
  svgParts.push(createHandwrittenArrow(545 - 4, arrow3Y, loopBadge.bbox.x + loopBadge.bbox.width + 4, arrow3Y, { strokeWidth: 2.6, seed: 128 }));
  validator.registerConnector('conn-drain', 545 - 4, arrow3Y, loopBadge.bbox.x + loopBadge.bbox.width + 4, arrow3Y, 0, 4, 'lbl-drain');
  const drainLbl = createFreeLabel(482, arrow3Y - 24, '3. pick', {
    id: 'lbl-drain',
    fontSize: 19,
    fontFamily: 'Excalifont',
    align: 'center',
    colorClass: 'ink',
    validator
  });
  svgParts.push(drainLbl.svg);

  // Arrow 4: From Event Loop straight UP to Call Stack
  const arrow4X = 240;
  svgParts.push(createHandwrittenArrow(arrow4X, loopBadge.bbox.y - 4, arrow4X, callStackNode.bbox.y + callStackNode.bbox.height + 4, { strokeWidth: 2.6, seed: 129 }));
  validator.registerConnector('conn-push-stack', arrow4X, loopBadge.bbox.y - 4, arrow4X, callStackNode.bbox.y + callStackNode.bbox.height + 4, 0, 4, 'lbl-push-stack');
  const pushLbl = createFreeLabel(arrow4X + 12, loopBadge.bbox.y - 28, '4. push to stack', {
    id: 'lbl-push-stack',
    fontSize: 19,
    fontFamily: 'Excalifont',
    align: 'left',
    colorClass: 'ink',
    validator
  });
  svgParts.push(pushLbl.svg);

  // ==================== 4. HTML LIVING STANDARD EXECUTION RULES ====================
  const guideY = macroNodeY + macroNode.bbox.height + 34;
  const leftGuideText = '1. Microtask Checkpoint (VIP):\nAfter every task, the engine drains the entire\nmicrotask queue until completely empty, including\nany microtasks enqueued during execution.';
  const rightGuideText = '2. Task Execution & UI Render:\nOnly 1 macrotask runs per iteration.\nThe browser may recalculate styles & paint\nbetween tasks, keeping the UI responsive.';

  const boxColW = 456;
  const leftMeta = textEngine.layoutBlock(leftGuideText, { fixedWidth: boxColW, paddingX: 24, paddingY: 14, fontSize: 20, lineHeight: 1.25 });
  const rightMeta = textEngine.layoutBlock(rightGuideText, { fixedWidth: boxColW, paddingX: 24, paddingY: 14, fontSize: 20, lineHeight: 1.25 });
  const sharedGuideH = Math.max(leftMeta.boxHeight, rightMeta.boxHeight);

  const leftGuideBox = createAutoTextBox(65, guideY, leftGuideText, {
    id: 'guide-micro',
    fixedWidth: boxColW,
    minHeight: sharedGuideH,
    paddingX: 24,
    paddingY: 14,
    fontSize: 20,
    lineHeight: 1.25,
    radius: 18,
    dashed: true,
    strokeWidth: 2.4,
    seed: 141,
    validator
  });
  svgParts.push(leftGuideBox.svg);

  const rightGuideBox = createAutoTextBox(559, guideY, rightGuideText, {
    id: 'guide-macro',
    fixedWidth: boxColW,
    minHeight: sharedGuideH,
    paddingX: 24,
    paddingY: 14,
    fontSize: 20,
    lineHeight: 1.25,
    radius: 18,
    dashed: true,
    strokeWidth: 2.4,
    seed: 142,
    validator
  });
  svgParts.push(rightGuideBox.svg);

  // Marker Highlight under rules
  const vipText = 'Microtasks drain completely before the next macrotask or UI repaint';
  const vipW = textEngine.measureText(vipText, { fontSize: 19 }).width + 24;
  const vipX = 540 - vipW / 2;
  const vipY = guideY + sharedGuideH + 18;
  svgParts.push(createMarkerHighlight(vipX, vipY, vipW, { height: 24, color: '#FCE79B', opacity: 0.72, seed: 145 }));
  validator.registerElement('highlight-vip', { x: vipX, y: vipY, width: vipW, height: 24 }, 'highlight');
  const vipLbl = createFreeLabel(540, vipY + 1, vipText, {
    id: 'lbl-vip',
    fontSize: 19,
    fontFamily: 'Excalifont',
    align: 'center',
    colorClass: 'ink',
    type: 'highlight-text',
    validator
  });
  svgParts.push(vipLbl.svg);

  // ==================== 5. TAKEAWAY & FOOTER ====================
  const takeawayText = 'Sync runs first. Microtasks drain. Tasks wait.';
  const takeawayY = vipY + 68;
  const takeawayBbox = validator.registerText('takeaway', 540, takeawayY, takeawayText, {
    fontSize: 40,
    fontFamily: 'Excalifont',
    align: 'center',
    type: 'takeaway'
  });
  svgParts.push(`<text x="540" y="${takeawayY}" text-anchor="middle" class="font-main accent" font-size="40">${escapeXml(takeawayText)}</text>`);

  const taUlX1 = Math.round(takeawayBbox.x - 6);
  const taUlX2 = Math.round(takeawayBbox.x + takeawayBbox.width + 6);
  svgParts.push(createHandUnderline(taUlX1, takeawayY + 14, taUlX2, takeawayY + 14, { strokeWidth: 4.2, sag: 3.5, seed: 151 }));
  svgParts.push(createSideAccent(taUlX1 - 24, takeawayY - 11, true, 152));
  svgParts.push(createSideAccent(taUlX2 + 24, takeawayY - 11, false, 153));

  const footerText = '@yourhandle';
  const footerY = Math.min(1270, takeawayY + 54);
  const footerBbox = validator.registerText('footer', 540, footerY, footerText, {
    fontSize: 25,
    fontFamily: 'Excalifont',
    align: 'center',
    type: 'footer'
  });
  const fLineGap = 18;
  svgParts.push(createHandLine(footerBbox.x - fLineGap - 58, footerY - 7, footerBbox.x - fLineGap, footerY - 7, { stroke: '#787872', strokeWidth: 2.0, seed: 154 }));
  svgParts.push(`<text x="540" y="${footerY}" text-anchor="middle" class="font-main secondary" font-size="25">${escapeXml(footerText)}</text>`);
  svgParts.push(createHandLine(footerBbox.x + footerBbox.width + fLineGap, footerY - 7, footerBbox.x + footerBbox.width + fLineGap + 58, footerY - 7, { stroke: '#787872', strokeWidth: 2.0, seed: 155 }));

  const report = validator.assertValid({ minContainerPaddingX: 18, minContainerPaddingY: 8, minBadgeHeadingGap: 18 });

  const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1080 1350" width="1080" height="1350">
  <defs>
    <style>
      @font-face {
        font-family: 'Excalifont';
        src: url('data:font/truetype;charset=utf-8;base64,${excalifontBase64}') format('truetype');
        font-weight: normal;
        font-style: normal;
      }
      @font-face {
        font-family: 'Caveat';
        src: url('data:font/truetype;charset=utf-8;base64,${caveatBase64}') format('truetype');
        font-weight: 500;
        font-style: normal;
      }
      @font-face {
        font-family: 'JetBrainsMono';
        src: url('data:font/truetype;charset=utf-8;base64,${jetbrainsBase64}') format('truetype');
        font-weight: normal;
        font-style: normal;
      }
      .bg { fill: #F4F1E8; }
      .font-main { font-family: 'Excalifont', sans-serif; }
      .font-note { font-family: 'Caveat', cursive; }
      .font-code { font-family: 'JetBrainsMono', monospace; }
      .ink { fill: #171717; }
      .secondary { fill: #787872; }
      .accent { fill: #D64B32; }
    </style>
    <filter id="paper-texture" x="0%" y="0%" width="100%" height="100%">
      <feTurbulence type="fractalNoise" baseFrequency="0.75" numOctaves="4" result="noise" />
      <feColorMatrix type="matrix" values="0.33 0.33 0.33 0 0  0.33 0.33 0.33 0 0  0.33 0.33 0.33 0 0  0 0 0 0.018 0" in="noise" result="grain" />
      <feBlend mode="multiply" in="SourceGraphic" in2="grain" />
    </filter>
  </defs>
  <rect class="bg" width="1080" height="1350" filter="url(#paper-texture)" />
  ${svgParts.join('\n  ')}
</svg>`;

  return { svg, report };
}

const { svg, report } = buildEventLoopPoster();
const svgPath = path.join(EXPORT_DIR, 'javascript_event_loop_linkedin.svg');
const htmlPath = path.join(EXPORT_DIR, 'javascript_event_loop_linkedin.html');
const reportPath = path.join(EXPORT_DIR, 'javascript_event_loop_validation_report.json');

fs.writeFileSync(svgPath, svg);
fs.writeFileSync(htmlPath, `<!DOCTYPE html><html><head><meta charset="utf-8"><style>*{margin:0;padding:0;box-sizing:border-box;}body{background:#F4F1E8;width:1080px;height:1350px;overflow:hidden;}svg{display:block;width:1080px;height:1350px;}</style></head><body>${svg}</body></html>`);
fs.writeFileSync(reportPath, JSON.stringify(report, null, 2));

console.log('EVENT LOOP VALIDATION PASSED! 0 Critical violations.');
console.log('Saved SVG:', svgPath);
