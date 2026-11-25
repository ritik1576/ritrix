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

/**
 * Helper to render a multi-line free label (e.g. edge label or annotation)
 * and register its combined bounding box in LayoutValidator.
 */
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

  const layout = textEngine.layoutBlock(text, {
    fontSize,
    fontFamily,
    lineHeight,
    paddingX: 0,
    paddingY: 0
  });

  const fontClass = fontFamily === 'Caveat' ? 'font-note' : 'font-main';
  const anchor = align === 'center' ? 'middle' : (align === 'right' ? 'end' : 'start');

  const svg = layout.lines.map(l =>
    `<text x="${x}" y="${(topY + l.baselineOffset).toFixed(1)}" text-anchor="${anchor}" class="${fontClass} ${colorClass}" font-size="${fontSize}">${escapeXml(l.text)}</text>`
  ).join('\n  ');

  const leftX = align === 'center' ? x - layout.maxLineWidth / 2 : (align === 'right' ? x - layout.maxLineWidth : x);
  const bbox = {
    x: leftX,
    y: topY,
    width: layout.maxLineWidth,
    height: layout.contentHeight
  };

  if (validator && id) {
    validator.registerElement(id, bbox, type);
  }

  return { svg, bbox, layout };
}

function buildCacheAsidePoster() {
  const validator = new LayoutValidator(1080, 1350, 60);
  const svgParts = [];

  // ==================== 1. HEADER SECTION ====================
  // Category Pill Badge (top >= 60px safe margin, accent burst top >= 60px)
  const badge = createAutoTextBox(65, 66, 'SYSTEM DESIGN / 02', {
    id: 'category-badge',
    paddingX: 24,
    paddingY: 11,
    fontSize: 21,
    letterSpacing: 1.2,
    radius: 23,
    fill: '#FCE79B',
    fillOpacity: 0.92,
    strokeWidth: 2.5,
    seed: 11,
    validator,
    elementType: 'badge'
  });
  svgParts.push(badge.svg);

  // Accent burst positioned cleanly inside >=60px top margin
  const burstX = badge.bbox.x + badge.bbox.width + 24;
  const burstY = badge.bbox.y + 16; // top ray is at burstY - 17 = 65 >= 60
  svgParts.push(createAccentBurst(burstX, burstY, { seed: 12, len: 17, strokeWidth: 2.7 }));
  validator.registerElement('badge-accent', { x: burstX - 15, y: burstY - 17, width: 30, height: 20 }, 'accent');

  // Headline (dynamically placed with >=22px clearance below badge)
  const headlineText = 'Why Redis Feels So Fast';
  const headlineSize = 68;
  const headlineM = textEngine.measureText(headlineText, { fontSize: headlineSize });
  const headlineBaselineY = Math.ceil(badge.bbox.y + badge.bbox.height + 24 + headlineM.ascent);
  const headlineBbox = validator.registerText('headline', 65, headlineBaselineY, headlineText, {
    fontSize: headlineSize,
    fontFamily: 'Excalifont',
    type: 'headline'
  });
  svgParts.push(`<text x="65" y="${headlineBaselineY}" class="font-main ink" font-size="${headlineSize}">${escapeXml(headlineText)}</text>`);

  // Hand-drawn underline precisely under "Feels So Fast"
  const prefixWidth = textEngine.measureText('Why Redis ', { fontSize: headlineSize }).width;
  const targetWidth = textEngine.measureText('Feels So Fast', { fontSize: headlineSize }).width;
  const ulX1 = 65 + prefixWidth - 4;
  const ulX2 = 65 + prefixWidth + targetWidth + 6;
  const ulY = headlineBaselineY + 13;
  svgParts.push(createHandUnderline(ulX1, ulY, ulX2, ulY - 2, { strokeWidth: 4.4, sag: 4.0, seed: 14 }));
  const underlineBbox = { x: ulX1, y: ulY - 2, width: ulX2 - ulX1, height: 10 };
  validator.registerElement('headline-underline', underlineBbox, 'underline', { parentId: 'headline' });

  // Subtitle
  const subtitleText = 'How the cache-aside pattern handles hits and misses';
  const subtitleY = ulY + 42;
  const subtitleBbox = validator.registerText('subtitle', 67, subtitleY, subtitleText, {
    fontSize: 28,
    fontFamily: 'Excalifont',
    type: 'subtitle'
  });
  svgParts.push(`<text x="67" y="${subtitleY}" class="font-main secondary" font-size="28">${escapeXml(subtitleText)}</text>`);

  validator.registerHeaderSpacing({
    badgeBbox: badge.bbox,
    headlineBbox,
    underlineBbox,
    subtitleBbox
  });

  // ==================== 2. CACHE-ASIDE ARCHITECTURE DIAGRAM ====================
  const row1Y = Math.ceil(subtitleBbox.y + subtitleBbox.height + 46); // plenty of clearance below subtitle

  // Top Row: Client -> App Server -> Redis Cache
  const clientNode = createAutoTextBox(68, row1Y, 'Client', {
    id: 'node-client',
    fixedWidth: 170,
    minHeight: 58,
    paddingX: 20,
    paddingY: 14,
    fontSize: 30,
    radius: 18,
    fill: '#A9D7F5',
    strokeWidth: 2.8,
    seed: 21,
    validator
  });
  svgParts.push(clientNode.svg);

  const appNode = createAutoTextBox(348, row1Y, 'App Server', {
    id: 'node-app-server',
    fixedWidth: 230,
    minHeight: 58,
    paddingX: 22,
    paddingY: 14,
    fontSize: 30,
    radius: 18,
    fill: '#FCE79B',
    strokeWidth: 2.8,
    seed: 23,
    validator
  });
  svgParts.push(appNode.svg);

  const redisNode = createAutoTextBox(752, row1Y - 4, 'Redis Cache', {
    id: 'node-redis',
    fixedWidth: 256,
    minHeight: 66,
    paddingX: 24,
    paddingY: 15,
    fontSize: 31,
    radius: 20,
    fill: '#BDEBB0',
    strokeWidth: 3.0,
    seed: 26,
    validator
  });
  svgParts.push(redisNode.svg);

  // Annotation above Redis Cache: "in-memory (RAM)" placed safely below subtitle & above Redis
  const redisRamNote = createFreeLabel(880, redisNode.bbox.y - 36, 'in-memory (RAM)', {
    id: 'note-redis-ram',
    fontSize: 24,
    fontFamily: 'Caveat',
    align: 'center',
    colorClass: 'secondary',
    type: 'annotation',
    validator
  });
  svgParts.push(redisRamNote.svg);

  // Arrow: Client -> App Server ("request")
  const midRow1Y = row1Y + clientNode.bbox.height / 2;
  svgParts.push(createHandwrittenArrow(clientNode.bbox.x + clientNode.bbox.width + 4, midRow1Y, appNode.bbox.x - 4, midRow1Y, { strokeWidth: 2.6, seed: 22 }));
  validator.registerConnector('conn-request', clientNode.bbox.x + clientNode.bbox.width + 4, midRow1Y, appNode.bbox.x - 4, midRow1Y, 0);
  const reqLbl = createFreeLabel((clientNode.bbox.x + clientNode.bbox.width + appNode.bbox.x) / 2, midRow1Y - 34, 'request', {
    id: 'lbl-request',
    fontSize: 22,
    fontFamily: 'Caveat',
    align: 'center',
    colorClass: 'secondary',
    validator
  });
  svgParts.push(reqLbl.svg);

  // Arrow 1: App Server -> Redis Cache ("1. check Redis") - top path
  const gapCenter = (appNode.bbox.x + appNode.bbox.width + redisNode.bbox.x) / 2;
  const arrow1Y = row1Y + 12;
  svgParts.push(createHandwrittenArrow(appNode.bbox.x + appNode.bbox.width + 4, arrow1Y, redisNode.bbox.x - 4, arrow1Y, { strokeWidth: 2.6, seed: 24 }));
  validator.registerConnector('conn-check-redis', appNode.bbox.x + appNode.bbox.width + 4, arrow1Y, redisNode.bbox.x - 4, arrow1Y, 0, 4, 'lbl-check-redis');
  const checkLbl = createFreeLabel(gapCenter, arrow1Y - 26, '1. check Redis', {
    id: 'lbl-check-redis',
    fontSize: 18,
    fontFamily: 'Excalifont',
    align: 'center',
    colorClass: 'ink',
    validator
  });
  svgParts.push(checkLbl.svg);

  // Arrow 2a (HIT): Redis Cache -> App Server - middle path
  const arrowHitY = row1Y + 36;
  svgParts.push(createHandwrittenArrow(redisNode.bbox.x - 4, arrowHitY, appNode.bbox.x + appNode.bbox.width + 4, arrowHitY, { strokeWidth: 2.6, seed: 25 }));
  validator.registerConnector('conn-hit-return', redisNode.bbox.x - 4, arrowHitY, appNode.bbox.x + appNode.bbox.width + 4, arrowHitY, 0, 4, 'lbl-hit');

  // Natural chisel-tip MarkerHighlight on HIT label
  const hitText = '2a. HIT (RAM)';
  const hitTextW = textEngine.measureText(hitText, { fontSize: 17 }).width;
  const hitHlW = Math.ceil(hitTextW + 16);
  const hitHlX = gapCenter - hitHlW / 2;
  const hitHlY = arrowHitY - 11;
  svgParts.push(createMarkerHighlight(hitHlX, hitHlY, hitHlW, { height: 22, color: '#FCE79B', opacity: 0.72, seed: 28 }));
  validator.registerElement('highlight-hit', { x: hitHlX, y: hitHlY, width: hitHlW, height: 22 }, 'highlight');
  const hitLbl = createFreeLabel(gapCenter, hitHlY + 1, hitText, {
    id: 'lbl-hit',
    fontSize: 17,
    fontFamily: 'Excalifont',
    align: 'center',
    colorClass: 'ink',
    type: 'highlight-text',
    validator
  });
  svgParts.push(hitLbl.svg);

  // Arrow 3 (POPULATE REDIS): App Server -> Redis Cache - bottom write-back path
  const arrowPopY = row1Y + 58;
  svgParts.push(createHandwrittenArrow(appNode.bbox.x + appNode.bbox.width + 4, arrowPopY, redisNode.bbox.x - 4, arrowPopY, { strokeWidth: 2.4, dashed: true, seed: 38 }));
  validator.registerConnector('conn-populate-redis', appNode.bbox.x + appNode.bbox.width + 4, arrowPopY, redisNode.bbox.x - 4, arrowPopY, 0, 4, 'lbl-populate-redis');
  const popLbl = createFreeLabel(gapCenter, arrowPopY + 7, '3. populate Redis', {
    id: 'lbl-populate-redis',
    fontSize: 17,
    fontFamily: 'Excalifont',
    align: 'center',
    colorClass: 'ink',
    validator
  });
  svgParts.push(popLbl.svg);

  // Bottom Row: Response (left) & PostgreSQL (bottom-right)
  const row2Y = row1Y + 216;
  const responseNode = createAutoTextBox(72, row2Y, 'Response', {
    id: 'node-response',
    fixedWidth: 205,
    minHeight: 58,
    paddingX: 22,
    paddingY: 14,
    fontSize: 30,
    radius: 18,
    fill: '#D7C4F5',
    strokeWidth: 2.8,
    seed: 30,
    validator
  });
  svgParts.push(responseNode.svg);

  const postgresNode = createAutoTextBox(692, row2Y - 4, 'PostgreSQL', {
    id: 'node-postgres',
    fixedWidth: 276,
    minHeight: 66,
    paddingX: 24,
    paddingY: 15,
    fontSize: 31,
    radius: 20,
    fill: '#F7C1C7',
    strokeWidth: 3.0,
    seed: 35,
    validator
  });
  svgParts.push(postgresNode.svg);

  // Arrow 4: App Server -> Response ("4. response") & Response -> Client ("to client")
  svgParts.push(createHandwrittenArrow(382, appNode.bbox.y + appNode.bbox.height + 4, 272, responseNode.bbox.y - 4, { strokeWidth: 2.6, curveOffset: -10, seed: 29 }));
  validator.registerConnector('conn-response', 382, appNode.bbox.y + appNode.bbox.height + 4, 272, responseNode.bbox.y - 4, -10);
  const respLbl = createFreeLabel(298, row1Y + 114, '4. response', {
    id: 'lbl-response',
    fontSize: 21,
    fontFamily: 'Excalifont',
    align: 'right',
    colorClass: 'ink',
    validator
  });
  svgParts.push(respLbl.svg);

  svgParts.push(createHandwrittenArrow(155, responseNode.bbox.y - 4, 155, clientNode.bbox.y + clientNode.bbox.height + 4, { strokeWidth: 2.4, dashed: true, seed: 31 }));
  validator.registerConnector('conn-to-client', 155, responseNode.bbox.y - 4, 155, clientNode.bbox.y + clientNode.bbox.height + 4, 0);
  const toClientLbl = createFreeLabel(142, row1Y + 126, 'to client', {
    id: 'lbl-to-client',
    fontSize: 22,
    fontFamily: 'Caveat',
    align: 'right',
    colorClass: 'secondary',
    validator
  });
  svgParts.push(toClientLbl.svg);

  // Arrow 2b (MISS): App Server -> PostgreSQL ("2b. MISS\nquery DB")
  svgParts.push(createHandwrittenArrow(548, appNode.bbox.y + appNode.bbox.height + 4, 718, postgresNode.bbox.y - 4, { strokeWidth: 2.6, curveOffset: -12, seed: 34 }));
  validator.registerConnector('conn-miss-query', 548, appNode.bbox.y + appNode.bbox.height + 4, 718, postgresNode.bbox.y - 4, -12, 6);
  const missLbl = createFreeLabel(746, row1Y + 104, '2b. MISS\nquery DB', {
    id: 'lbl-miss',
    fontSize: 20,
    fontFamily: 'Excalifont',
    lineHeight: 1.2,
    align: 'center',
    colorClass: 'ink',
    validator
  });
  svgParts.push(missLbl.svg);

  // Return Data Arrow: PostgreSQL -> App Server ("DB result")
  svgParts.push(createHandwrittenArrow(postgresNode.bbox.x - 4, row2Y + 26, 472, appNode.bbox.y + appNode.bbox.height + 4, { strokeWidth: 2.5, curveOffset: 24, seed: 36 }));
  validator.registerConnector('conn-db-result', postgresNode.bbox.x - 4, row2Y + 26, 472, appNode.bbox.y + appNode.bbox.height + 4, 24, 6);
  const dbResLbl = createFreeLabel(525, row2Y - 14, 'DB result', {
    id: 'lbl-db-result',
    fontSize: 22,
    fontFamily: 'Caveat',
    align: 'right',
    colorClass: 'secondary',
    validator
  });
  svgParts.push(dbResLbl.svg);

  // PostgreSQL Annotation + Organic Marker Highlight (placed dynamically below postgresNode.bbox)
  const pgNoteY = postgresNode.bbox.y + postgresNode.bbox.height + 10;
  const pgNote = createFreeLabel(830, pgNoteY, 'disk + indexes + RAM buffer cache', {
    id: 'note-pg-cache',
    fontSize: 23,
    fontFamily: 'Caveat',
    align: 'center',
    colorClass: 'secondary',
    type: 'annotation',
    validator
  });
  svgParts.push(pgNote.svg);

  const pgHlText = 'usually slower on disk reads';
  const pgHlTextW = textEngine.measureText(pgHlText, { fontSize: 19 }).width;
  const pgHlW = Math.ceil(pgHlTextW + 24);
  const pgHlX = 830 - pgHlW / 2;
  const pgHlY = pgNote.bbox.y + pgNote.bbox.height + 6;
  svgParts.push(createMarkerHighlight(pgHlX, pgHlY, pgHlW, { height: 24, color: '#FCE79B', opacity: 0.72, seed: 37 }));
  validator.registerElement('highlight-pg', { x: pgHlX, y: pgHlY, width: pgHlW, height: 24 }, 'highlight');
  const pgHlLbl = createFreeLabel(830, pgHlY + 1, pgHlText, {
    id: 'lbl-pg-hl',
    fontSize: 19,
    fontFamily: 'Excalifont',
    align: 'center',
    colorClass: 'ink',
    type: 'highlight-text',
    validator
  });
  svgParts.push(pgHlLbl.svg);


  // ==================== 3. MIDDLE DASHED GUIDANCE BOXES (AUTO-WRAPPED & SIZED) ====================
  const guideY = Math.ceil(pgHlY + 42);
  const leftGuideText = 'Cache Hit:\nRedis lookup succeeds.\nServed from RAM without\nhitting PostgreSQL.';
  const rightGuideText = 'Cache Miss:\nQuery PostgreSQL (which also\nuses RAM buffer cache), write\nback to Redis, then respond.';

  const boxColW = 456;
  const leftMeta = textEngine.layoutBlock(leftGuideText, { fixedWidth: boxColW, paddingX: 24, paddingY: 16, fontSize: 21, lineHeight: 1.26 });
  const rightMeta = textEngine.layoutBlock(rightGuideText, { fixedWidth: boxColW, paddingX: 24, paddingY: 16, fontSize: 21, lineHeight: 1.26 });
  const sharedGuideH = Math.max(leftMeta.boxHeight, rightMeta.boxHeight);

  const leftGuideBox = createAutoTextBox(65, guideY, leftGuideText, {
    id: 'guide-hit',
    fixedWidth: boxColW,
    minHeight: sharedGuideH,
    paddingX: 24,
    paddingY: 16,
    fontSize: 21,
    lineHeight: 1.26,
    radius: 20,
    dashed: true,
    strokeWidth: 2.4,
    seed: 42,
    validator
  });
  svgParts.push(leftGuideBox.svg);

  const rightGuideBox = createAutoTextBox(559, guideY, rightGuideText, {
    id: 'guide-miss',
    fixedWidth: boxColW,
    minHeight: sharedGuideH,
    paddingX: 24,
    paddingY: 16,
    fontSize: 21,
    lineHeight: 1.26,
    radius: 20,
    dashed: true,
    strokeWidth: 2.4,
    seed: 44,
    validator
  });
  svgParts.push(rightGuideBox.svg);


  // ==================== 4. COMPARISON CARD (TEXTLAYOUT ENGINE SIZED) ====================
  const cardX = 65;
  const cardW = 950;
  const cardY = guideY + sharedGuideH + 26;
  const halfW = cardW / 2; // 475
  const bulletPadX = 40;
  const bulletInnerWrapW = halfW - bulletPadX - 28; // guaranteed >=28px clearance before divider/border

  const leftBulletsRaw = [
    '• RAM (in-memory store)',
    '• fast O(1) key lookup',
    '• ideal for hot cache'
  ];
  const rightBulletsRaw = [
    '• durable storage (ACID)',
    '• rich queries (joins, filters, etc.)',
    '• also caches hot pages in RAM'
  ];

  const bulletFontSize = 23;
  const leftWrapped = [];
  for (const b of leftBulletsRaw) {
    leftWrapped.push(...textEngine.wrapText(b, bulletInnerWrapW, { fontSize: bulletFontSize }));
  }
  const rightWrapped = [];
  for (const b of rightBulletsRaw) {
    rightWrapped.push(...textEngine.wrapText(b, bulletInnerWrapW, { fontSize: bulletFontSize }));
  }

  const leftCardMeta = textEngine.layoutBlock(leftWrapped, {
    fixedWidth: halfW,
    paddingX: bulletPadX,
    paddingY: 14,
    fontSize: bulletFontSize,
    lineHeight: 1.36
  });
  const rightCardMeta = textEngine.layoutBlock(rightWrapped, {
    fixedWidth: halfW,
    paddingX: bulletPadX,
    paddingY: 14,
    fontSize: bulletFontSize,
    lineHeight: 1.36
  });

  const pillAreaH = 72;
  const cardH = Math.max(210, pillAreaH + Math.max(leftCardMeta.boxHeight, rightCardMeta.boxHeight) + 8);

  svgParts.push(createOrganicShape(cardX, cardY, cardW, cardH, 22, { strokeWidth: 2.8, seed: 51 }));
  validator.registerElement('comparison-card', { x: cardX, y: cardY, width: cardW, height: cardH }, 'card');
  svgParts.push(createHandLine(cardX + halfW, cardY + 20, cardX + halfW, cardY + cardH - 20, { strokeWidth: 2.2, seed: 52 }));

  const redisPill = createAutoTextBox(cardX + 145, cardY + 18, 'Redis', {
    id: 'card-redis-pill',
    fixedWidth: 185,
    minHeight: 42,
    paddingX: 20,
    paddingY: 8,
    fontSize: 26,
    radius: 21,
    fill: '#BDEBB0',
    strokeWidth: 2.4,
    seed: 53,
    validator,
    elementType: 'pill'
  });
  svgParts.push(redisPill.svg);

  const pgPill = createAutoTextBox(cardX + halfW + 120, cardY + 18, 'PostgreSQL', {
    id: 'card-pg-pill',
    fixedWidth: 235,
    minHeight: 42,
    paddingX: 20,
    paddingY: 8,
    fontSize: 26,
    radius: 21,
    fill: '#F7C1C7',
    strokeWidth: 2.4,
    seed: 54,
    validator,
    elementType: 'pill'
  });
  svgParts.push(pgPill.svg);

  const bulletStartY = cardY + pillAreaH;
  leftCardMeta.lines.forEach((line, idx) => {
    const lx = cardX + bulletPadX;
    const ly = bulletStartY + line.baselineOffset;
    svgParts.push(`<text x="${lx}" y="${ly.toFixed(1)}" class="font-main ink" font-size="${bulletFontSize}">${escapeXml(line.text)}</text>`);
    validator.registerText(`card-left-line-${idx}`, lx, ly, line.text, {
      fontSize: bulletFontSize,
      type: 'card-text',
      parentId: 'comparison-card'
    });
  });

  rightCardMeta.lines.forEach((line, idx) => {
    const rx = cardX + halfW + bulletPadX;
    const ry = bulletStartY + line.baselineOffset;
    svgParts.push(`<text x="${rx}" y="${ry.toFixed(1)}" class="font-main ink" font-size="${bulletFontSize}">${escapeXml(line.text)}</text>`);
    validator.registerText(`card-right-line-${idx}`, rx, ry, line.text, {
      fontSize: bulletFontSize,
      type: 'card-text',
      parentId: 'comparison-card'
    });
  });


  // ==================== 5. TAKEAWAY & FOOTER (STRICTLY WITHIN 60px SAFE MARGIN) ====================
  const takeawayText = 'Right tool, right workload.';
  const takeawayY = cardY + cardH + 58;
  const takeawayBbox = validator.registerText('takeaway', 540, takeawayY, takeawayText, {
    fontSize: 44,
    fontFamily: 'Excalifont',
    align: 'center',
    type: 'takeaway'
  });
  svgParts.push(`<text x="540" y="${takeawayY}" text-anchor="middle" class="font-main accent" font-size="44">${escapeXml(takeawayText)}</text>`);

  const taUlX1 = Math.round(takeawayBbox.x - 6);
  const taUlX2 = Math.round(takeawayBbox.x + takeawayBbox.width + 6);
  svgParts.push(createHandUnderline(taUlX1, takeawayY + 14, taUlX2, takeawayY + 14, { strokeWidth: 4.2, sag: 3.5, seed: 62 }));
  svgParts.push(createSideAccent(taUlX1 - 24, takeawayY - 12, true, 61));
  svgParts.push(createSideAccent(taUlX2 + 24, takeawayY - 12, false, 63));

  const footerText = '@yourhandle';
  const footerY = Math.min(1272, takeawayY + 66);
  const footerBbox = validator.registerText('footer', 540, footerY, footerText, {
    fontSize: 26,
    fontFamily: 'Excalifont',
    align: 'center',
    type: 'footer'
  });
  const fLineGap = 18;
  svgParts.push(createHandLine(footerBbox.x - fLineGap - 58, footerY - 7, footerBbox.x - fLineGap, footerY - 7, { stroke: '#787872', strokeWidth: 2.0, seed: 64 }));
  svgParts.push(`<text x="540" y="${footerY}" text-anchor="middle" class="font-main secondary" font-size="26">${escapeXml(footerText)}</text>`);
  svgParts.push(createHandLine(footerBbox.x + footerBbox.width + fLineGap, footerY - 7, footerBbox.x + footerBbox.width + fLineGap + 58, footerY - 7, { stroke: '#787872', strokeWidth: 2.0, seed: 65 }));

  // ==================== 6. RUN LAYOUT VALIDATOR (FAIL EXPORT ON CRITICAL ERRORS) ====================
  validator.elements.forEach(el => {
    if (el.id === 'card-redis-pill' || el.id === 'card-pg-pill') {
      el.parentId = 'comparison-card';
    }
  });

  const report = validator.assertValid({
    minContainerPaddingX: 18,
    minContainerPaddingY: 8,
    minBadgeHeadingGap: 18
  });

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
      .bg { fill: #F4F1E8; }
      .font-main { font-family: 'Excalifont', sans-serif; }
      .font-note { font-family: 'Caveat', cursive; }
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

const { svg, report } = buildCacheAsidePoster();
const svgPath = path.join(EXPORT_DIR, 'why_redis_feels_so_fast_linkedin.svg');
const htmlPath = path.join(EXPORT_DIR, 'why_redis_feels_so_fast_linkedin.html');
const reportPath = path.join(EXPORT_DIR, 'why_redis_feels_so_fast_validation_report.json');

fs.writeFileSync(svgPath, svg);
fs.writeFileSync(htmlPath, `<!DOCTYPE html><html><head><meta charset="utf-8"><style>*{margin:0;padding:0;box-sizing:border-box;}body{background:#F4F1E8;width:1080px;height:1350px;overflow:hidden;}svg{display:block;width:1080px;height:1350px;}</style></head><body>${svg}</body></html>`);
fs.writeFileSync(reportPath, JSON.stringify(report, null, 2));

console.log('VALIDATION REPORT:', JSON.stringify(report, null, 2));
console.log('Saved SVG:', svgPath);
console.log('Saved Report:', reportPath);
