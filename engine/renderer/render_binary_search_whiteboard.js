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

function buildBinarySearchPoster() {
  const validator = new LayoutValidator(1080, 1350, 60);
  const svgParts = [];

  // ==================== 1. HEADER SECTION ====================
  const badge = createAutoTextBox(65, 66, 'DSA / 01', {
    id: 'category-badge',
    paddingX: 24,
    paddingY: 11,
    fontSize: 21,
    letterSpacing: 1.2,
    radius: 23,
    fill: '#FCE79B',
    fillOpacity: 0.92,
    strokeWidth: 2.5,
    seed: 301,
    validator,
    elementType: 'badge'
  });
  svgParts.push(badge.svg);

  const burstX = badge.bbox.x + badge.bbox.width + 24;
  const burstY = badge.bbox.y + 16;
  svgParts.push(createAccentBurst(burstX, burstY, { seed: 302, len: 17, strokeWidth: 2.7 }));
  validator.registerElement('badge-accent', { x: burstX - 15, y: burstY - 17, width: 30, height: 20 }, 'accent');

  // Single-line headline
  const hlText = 'Binary Search Explained Visually';
  const hlFontSize = 52;
  const hlM = textEngine.measureText(hlText, { fontSize: hlFontSize });
  const hlBaseY = Math.ceil(badge.bbox.y + badge.bbox.height + 24 + hlM.ascent);
  const hlBbox = validator.registerText('headline', 65, hlBaseY, hlText, { fontSize: hlFontSize, fontFamily: 'Excalifont', type: 'headline' });
  svgParts.push(`<text x="65" y="${hlBaseY}" class="font-main ink" font-size="${hlFontSize}">${escapeXml(hlText)}</text>`);

  // Underline "Explained Visually"
  const prefixW = textEngine.measureText('Binary Search ', { fontSize: hlFontSize }).width;
  const targetW = textEngine.measureText('Explained Visually', { fontSize: hlFontSize }).width;
  const ulX1 = 65 + Math.round(prefixW) - 4;
  const ulX2 = 65 + Math.round(prefixW + targetW) + 6;
  const ulY = hlBaseY + 13;
  svgParts.push(createHandUnderline(ulX1, ulY, ulX2, ulY - 2, { strokeWidth: 4.4, sag: 3.5, seed: 304 }));
  const underlineBbox = { x: ulX1, y: ulY - 2, width: ulX2 - ulX1, height: 10 };
  validator.registerElement('headline-underline', underlineBbox, 'underline', { parentId: 'headline' });

  const subtitleText = 'Eliminating half the search space in O(log n) time';
  const subtitleY = ulY + 44;
  const subtitleBbox = validator.registerText('subtitle', 67, subtitleY, subtitleText, {
    fontSize: 27,
    fontFamily: 'Excalifont',
    type: 'subtitle'
  });
  svgParts.push(`<text x="67" y="${subtitleY}" class="font-main secondary" font-size="27">${escapeXml(subtitleText)}</text>`);

  validator.registerHeaderSpacing({ badgeBbox: badge.bbox, headlineBbox: hlBbox, underlineBbox, subtitleBbox });

  // ==================== 2. CODE IMPLEMENTATION SNIPPET ====================
  const codeY = Math.ceil(subtitleBbox.y + subtitleBbox.height + 26);
  const codeW = 600;
  const codeH = 186;
  svgParts.push(createOrganicShape(68, codeY, codeW, codeH, 16, { strokeWidth: 2.6, seed: 310 }));
  validator.registerElement('code-container', { x: 68, y: codeY, width: codeW, height: codeH }, 'card');

  svgParts.push(`<text x="88" y="${codeY + 26}" class="font-main secondary" font-size="18">// Binary Search (Iterative O(1) space)</text>`);
  const codeLines = [
    { text: "let low = 0, high = arr.length - 1;", y: codeY + 48 },
    { text: "while (low <= high) {", y: codeY + 72 },
    { text: "  const mid = low + Math.floor((high - low) / 2);", y: codeY + 96, hl: true },
    { text: "  if (arr[mid] === target) return mid;", y: codeY + 120 },
    { text: "  if (arr[mid] < target) low = mid + 1;", y: codeY + 144 },
    { text: "  else high = mid - 1;", y: codeY + 168 }
  ];

  codeLines.forEach((cl, i) => {
    const textColor = cl.hl ? 'accent' : 'ink';
    svgParts.push(`<text x="88" y="${cl.y}" class="font-code ${textColor}" font-size="17">${escapeXml(cl.text)}</text>`);
    validator.registerText(`code-line-${i}`, 88, cl.y, cl.text, { fontSize: 17, fontFamily: 'JetBrainsMono', parentId: 'code-container' });
  });

  // Right Side Target Goal Box
  const targetBoxX = 696;
  const targetBoxW = 316;
  svgParts.push(createOrganicShape(targetBoxX, codeY, targetBoxW, codeH, 16, { fill: '#FCE79B', fillOpacity: 0.88, strokeWidth: 2.6, seed: 315 }));
  validator.registerElement('target-container', { x: targetBoxX, y: codeY, width: targetBoxW, height: codeH }, 'card');

  svgParts.push(`<text x="${targetBoxX + 20}" y="${codeY + 30}" class="font-main ink" font-size="22">Search Goal:</text>`);
  svgParts.push(`<text x="${targetBoxX + 20}" y="${codeY + 74}" class="font-main accent" font-size="34">Target = 23</text>`);
  svgParts.push(`<text x="${targetBoxX + 20}" y="${codeY + 114}" class="font-note secondary" font-size="19">• Array must be sorted</text>`);
  svgParts.push(`<text x="${targetBoxX + 20}" y="${codeY + 140}" class="font-note secondary" font-size="19">• Requires O(1) random index access</text>`);
  svgParts.push(`<text x="${targetBoxX + 20}" y="${codeY + 166}" class="font-note secondary" font-size="19">• Halves search space each step</text>`);

  validator.registerText('target-desc-1', targetBoxX + 20, codeY + 114, 'Array must be sorted', { fontSize: 19, fontFamily: 'Caveat', parentId: 'target-container' });
  validator.registerText('target-desc-2', targetBoxX + 20, codeY + 140, 'Requires O(1) random index access', { fontSize: 19, fontFamily: 'Caveat', parentId: 'target-container' });
  validator.registerText('target-desc-3', targetBoxX + 20, codeY + 166, 'Halves search space each step', { fontSize: 19, fontFamily: 'Caveat', parentId: 'target-container' });

  // ==================== 3. VISUAL MEMORY TRACE (STEP-BY-STEP) ====================
  const traceStartY = codeY + codeH + 34;

  // Step 1 Title
  const step1Title = createFreeLabel(68, traceStartY, 'Step 1:  L = 0, R = 7  →  Mid = (0+7)//2 = 3  [arr[3] = 12 < 23 → Discard Left Half]', {
    id: 'title-step1',
    fontSize: 20,
    fontFamily: 'Excalifont',
    align: 'left',
    colorClass: 'ink',
    validator
  });
  svgParts.push(step1Title.svg);

  const cellY1 = traceStartY + step1Title.bbox.height + 16;
  const values = [2, 5, 8, 12, 19, 23, 37, 51];
  const cellW = 96;
  const cellGap = 16;
  const cellStartX = 68;

  // Render 8 cells for Step 1
  values.forEach((val, idx) => {
    const cx = cellStartX + idx * (cellW + cellGap);
    const isDiscarded = idx < 4; // 0..3 discarded
    const isMid = idx === 3;
    const isL = idx === 0;
    const isR = idx === 7;

    let fill = '#F4F1E8';
    if (isMid) fill = '#FCE79B'; // yellow for current mid
    else if (isDiscarded) fill = '#F4F1E8';

    svgParts.push(createOrganicShape(cx, cellY1, cellW, 52, 12, {
      fill,
      stroke: isDiscarded ? '#787872' : '#171717',
      strokeWidth: isDiscarded ? 2.0 : 2.6,
      dashed: isDiscarded,
      seed: 320 + idx
    }));
    validator.registerElement(`s1-cell-${idx}`, { x: cx, y: cellY1, width: cellW, height: 52 }, 'node');

    svgParts.push(`<text x="${cx + cellW / 2}" y="${cellY1 - 7}" text-anchor="middle" class="font-note secondary" font-size="18">[${idx}]</text>`);
    const valClass = isDiscarded ? 'secondary' : 'ink';
    svgParts.push(`<text x="${cx + cellW / 2}" y="${cellY1 + 35}" text-anchor="middle" class="font-main ${valClass}" font-size="27">${val}</text>`);

    if (isL) {
      svgParts.push(`<text x="${cx + cellW / 2}" y="${cellY1 + 76}" text-anchor="middle" class="font-main accent" font-size="19">▲ L</text>`);
    } else if (isMid) {
      svgParts.push(`<text x="${cx + cellW / 2}" y="${cellY1 + 76}" text-anchor="middle" class="font-main ink" font-size="19">▲ Mid</text>`);
    } else if (isR) {
      svgParts.push(`<text x="${cx + cellW / 2}" y="${cellY1 + 76}" text-anchor="middle" class="font-main accent" font-size="19">▲ R</text>`);
    }
  });

  const pointerBbox1 = { x: cellStartX, y: cellY1 + 58, width: 8 * (cellW + cellGap), height: 22 };
  validator.registerElement('s1-pointers', pointerBbox1, 'annotation');

  // Step 2 Title
  const step2Y = cellY1 + 96;
  const step2Title = createFreeLabel(68, step2Y, 'Step 2:  L = 4, R = 7  →  Mid = (4+7)//2 = 5  [arr[5] = 23 == 23 → MATCH FOUND!]', {
    id: 'title-step2',
    fontSize: 20,
    fontFamily: 'Excalifont',
    align: 'left',
    colorClass: 'ink',
    validator
  });
  svgParts.push(step2Title.svg);

  const cellY2 = step2Y + step2Title.bbox.height + 16;

  // Render cells 4..7 in Step 2
  values.forEach((val, idx) => {
    if (idx < 4) return;
    const cx = cellStartX + idx * (cellW + cellGap);
    const isTarget = idx === 5;
    const isL = idx === 4;
    const isR = idx === 7;

    const fill = isTarget ? '#BDEBB0' : '#F4F1E8';
    svgParts.push(createOrganicShape(cx, cellY2, cellW, 52, 12, {
      fill,
      strokeWidth: isTarget ? 3.0 : 2.6,
      seed: 340 + idx
    }));
    validator.registerElement(`s2-cell-${idx}`, { x: cx, y: cellY2, width: cellW, height: 52 }, 'node');

    svgParts.push(`<text x="${cx + cellW / 2}" y="${cellY2 - 7}" text-anchor="middle" class="font-note secondary" font-size="18">[${idx}]</text>`);
    svgParts.push(`<text x="${cx + cellW / 2}" y="${cellY2 + 35}" text-anchor="middle" class="font-main ink" font-size="27">${val}</text>`);

    if (isTarget) {
      svgParts.push(`<text x="${cx + cellW / 2}" y="${cellY2 + 76}" text-anchor="middle" class="font-main accent" font-size="19">▲ Mid (FOUND!)</text>`);
    } else if (isL) {
      svgParts.push(`<text x="${cx + cellW / 2}" y="${cellY2 + 76}" text-anchor="middle" class="font-main ink" font-size="19">▲ L</text>`);
    } else if (isR) {
      svgParts.push(`<text x="${cx + cellW / 2}" y="${cellY2 + 76}" text-anchor="middle" class="font-main ink" font-size="19">▲ R</text>`);
    }
  });

  const pointerBbox2 = { x: cellStartX + 4 * (cellW + cellGap), y: cellY2 + 58, width: 4 * (cellW + cellGap), height: 22 };
  validator.registerElement('s2-pointers', pointerBbox2, 'annotation');

  // ==================== 4. ALGORITHMIC & ARCHITECTURAL TRADE-OFFS ====================
  const guideY = cellY2 + 96;
  const leftGuideText = 'The Power of O(log n) Halving:\n• N = 1,000 → max 10 comparisons\n• N = 1,000,000 → max 20 comparisons\n• N = 1,000,000,000 → max 30 comparisons\n• Applies to any monotonic answer range';
  const rightGuideText = 'Cache Locality & Trade-Offs:\n• Binary search eliminates massive search spaces\n• Linear search benefits from contiguous CPU cache lines\n• Binary search jumps memory pages non-contiguously\n• Always sort once if performing frequent queries';

  const boxColW = 456;
  const leftMeta = textEngine.layoutBlock(leftGuideText, { fixedWidth: boxColW, paddingX: 24, paddingY: 14, fontSize: 20, lineHeight: 1.25 });
  const rightMeta = textEngine.layoutBlock(rightGuideText, { fixedWidth: boxColW, paddingX: 24, paddingY: 14, fontSize: 20, lineHeight: 1.25 });
  const sharedGuideH = Math.max(leftMeta.boxHeight, rightMeta.boxHeight);

  const leftGuideBox = createAutoTextBox(65, guideY, leftGuideText, {
    id: 'guide-scale',
    fixedWidth: boxColW,
    minHeight: sharedGuideH,
    paddingX: 24,
    paddingY: 14,
    fontSize: 20,
    lineHeight: 1.25,
    radius: 18,
    dashed: true,
    strokeWidth: 2.4,
    seed: 361,
    validator
  });
  svgParts.push(leftGuideBox.svg);

  const rightGuideBox = createAutoTextBox(559, guideY, rightGuideText, {
    id: 'guide-cache',
    fixedWidth: boxColW,
    minHeight: sharedGuideH,
    paddingX: 24,
    paddingY: 14,
    fontSize: 20,
    lineHeight: 1.25,
    radius: 18,
    dashed: true,
    strokeWidth: 2.4,
    seed: 362,
    validator
  });
  svgParts.push(rightGuideBox.svg);

  // Marker Highlight
  const statText = 'Logarithmic scaling: 1,000,000 items checked in at most ~20 steps';
  const statW = textEngine.measureText(statText, { fontSize: 19 }).width + 24;
  const statX = 540 - statW / 2;
  const statY = guideY + sharedGuideH + 20;
  svgParts.push(createMarkerHighlight(statX, statY, statW, { height: 24, color: '#FCE79B', opacity: 0.72, seed: 370 }));
  validator.registerElement('highlight-stat', { x: statX, y: statY, width: statW, height: 24 }, 'highlight');
  const statLbl = createFreeLabel(540, statY + 1, statText, {
    id: 'lbl-stat',
    fontSize: 19,
    fontFamily: 'Excalifont',
    align: 'center',
    colorClass: 'ink',
    type: 'highlight-text',
    validator
  });
  svgParts.push(statLbl.svg);

  // ==================== 5. TAKEAWAY & FOOTER ====================
  const takeawayText = 'Halve the problem at every step.';
  const takeawayY = statY + 68;
  const takeawayBbox = validator.registerText('takeaway', 540, takeawayY, takeawayText, {
    fontSize: 42,
    fontFamily: 'Excalifont',
    align: 'center',
    type: 'takeaway'
  });
  svgParts.push(`<text x="540" y="${takeawayY}" text-anchor="middle" class="font-main accent" font-size="42">${escapeXml(takeawayText)}</text>`);

  const taUlX1 = Math.round(takeawayBbox.x - 6);
  const taUlX2 = Math.round(takeawayBbox.x + takeawayBbox.width + 6);
  svgParts.push(createHandUnderline(taUlX1, takeawayY + 14, taUlX2, takeawayY + 14, { strokeWidth: 4.2, sag: 3.5, seed: 381 }));
  svgParts.push(createSideAccent(taUlX1 - 24, takeawayY - 11, true, 382));
  svgParts.push(createSideAccent(taUlX2 + 24, takeawayY - 11, false, 383));

  const footerText = '@yourhandle';
  const footerY = Math.min(1270, takeawayY + 54);
  const footerBbox = validator.registerText('footer', 540, footerY, footerText, {
    fontSize: 25,
    fontFamily: 'Excalifont',
    align: 'center',
    type: 'footer'
  });
  const fLineGap = 18;
  svgParts.push(createHandLine(footerBbox.x - fLineGap - 58, footerY - 7, footerBbox.x - fLineGap, footerY - 7, { stroke: '#787872', strokeWidth: 2.0, seed: 384 }));
  svgParts.push(`<text x="540" y="${footerY}" text-anchor="middle" class="font-main secondary" font-size="25">${escapeXml(footerText)}</text>`);
  svgParts.push(createHandLine(footerBbox.x + footerBbox.width + fLineGap, footerY - 7, footerBbox.x + footerBbox.width + fLineGap + 58, footerY - 7, { stroke: '#787872', strokeWidth: 2.0, seed: 385 }));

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

const { svg, report } = buildBinarySearchPoster();
const svgPath = path.join(EXPORT_DIR, 'binary_search_whiteboard.svg');
const htmlPath = path.join(EXPORT_DIR, 'binary_search_whiteboard.html');
const reportPath = path.join(EXPORT_DIR, 'binary_search_validation_report.json');

fs.writeFileSync(svgPath, svg);
fs.writeFileSync(htmlPath, `<!DOCTYPE html><html><head><meta charset="utf-8"><style>*{margin:0;padding:0;box-sizing:border-box;}body{background:#F4F1E8;width:1080px;height:1350px;overflow:hidden;}svg{display:block;width:1080px;height:1350px;}</style></head><body>${svg}</body></html>`);
fs.writeFileSync(reportPath, JSON.stringify(report, null, 2));

console.log('BINARY SEARCH VALIDATION PASSED! 0 Critical violations.');
console.log('Saved SVG:', svgPath);
