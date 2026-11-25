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

function buildJwtPoster() {
  const validator = new LayoutValidator(1080, 1350, 60);
  const svgParts = [];

  // ==================== 1. HEADER SECTION ====================
  const badge = createAutoTextBox(65, 66, 'BACKEND / 01', {
    id: 'category-badge',
    paddingX: 24,
    paddingY: 11,
    fontSize: 21,
    letterSpacing: 1.2,
    radius: 23,
    fill: '#FCE79B',
    fillOpacity: 0.92,
    strokeWidth: 2.5,
    seed: 201,
    validator,
    elementType: 'badge'
  });
  svgParts.push(badge.svg);

  const burstX = badge.bbox.x + badge.bbox.width + 24;
  const burstY = badge.bbox.y + 16;
  svgParts.push(createAccentBurst(burstX, burstY, { seed: 202, len: 17, strokeWidth: 2.7 }));
  validator.registerElement('badge-accent', { x: burstX - 15, y: burstY - 17, width: 30, height: 20 }, 'accent');

  // Single-line headline
  const hlText = 'How JWT Authentication Works';
  const hlFontSize = 52;
  const hlM = textEngine.measureText(hlText, { fontSize: hlFontSize });
  const hlBaseY = Math.ceil(badge.bbox.y + badge.bbox.height + 24 + hlM.ascent);
  const hlBbox = validator.registerText('headline', 65, hlBaseY, hlText, { fontSize: hlFontSize, fontFamily: 'Excalifont', type: 'headline' });
  svgParts.push(`<text x="65" y="${hlBaseY}" class="font-main ink" font-size="${hlFontSize}">${escapeXml(hlText)}</text>`);

  // Underline "Authentication Works"
  const prefixW = textEngine.measureText('How JWT ', { fontSize: hlFontSize }).width;
  const targetW = textEngine.measureText('Authentication Works', { fontSize: hlFontSize }).width;
  const ulX1 = 65 + Math.round(prefixW) - 4;
  const ulX2 = 65 + Math.round(prefixW + targetW) + 6;
  const ulY = hlBaseY + 13;
  svgParts.push(createHandUnderline(ulX1, ulY, ulX2, ulY - 2, { strokeWidth: 4.4, sag: 3.5, seed: 204 }));
  const underlineBbox = { x: ulX1, y: ulY - 2, width: ulX2 - ulX1, height: 10 };
  validator.registerElement('headline-underline', underlineBbox, 'underline', { parentId: 'headline' });

  const subtitleText = 'Token anatomy, cryptographic signatures & claims verification';
  const subtitleY = ulY + 44;
  const subtitleBbox = validator.registerText('subtitle', 67, subtitleY, subtitleText, {
    fontSize: 27,
    fontFamily: 'Excalifont',
    type: 'subtitle'
  });
  svgParts.push(`<text x="67" y="${subtitleY}" class="font-main secondary" font-size="27">${escapeXml(subtitleText)}</text>`);

  validator.registerHeaderSpacing({ badgeBbox: badge.bbox, headlineBbox: hlBbox, underlineBbox, subtitleBbox });

  // ==================== 2. TOKEN ANATOMY (CONCEPT BREAKDOWN) ====================
  const anatY = Math.ceil(subtitleBbox.y + subtitleBbox.height + 26);
  const anatTitle = createFreeLabel(68, anatY, 'Anatomy of a JWT:  Header . Payload . Signature  (Base64URL encoded)', {
    id: 'title-anat',
    fontSize: 21,
    fontFamily: 'Excalifont',
    align: 'left',
    colorClass: 'ink',
    validator
  });
  svgParts.push(anatTitle.svg);

  const anatBoxesY = anatY + anatTitle.bbox.height + 14;
  const boxW = 300;
  const boxH = 142;
  const boxGap = 22;

  // 1. Header Box
  const hX = 68;
  svgParts.push(createOrganicShape(hX, anatBoxesY, boxW, boxH, 16, { fill: '#A9D7F5', strokeWidth: 2.6, seed: 211 }));
  validator.registerElement('box-header', { x: hX, y: anatBoxesY, width: boxW, height: boxH }, 'node');
  svgParts.push(`<text x="${hX + 16}" y="${anatBoxesY + 28}" class="font-main ink" font-size="20">1. Header (Meta)</text>`);
  svgParts.push(`<text x="${hX + 16}" y="${anatBoxesY + 62}" class="font-code ink" font-size="16">{\n  "alg": "HS256",\n  "typ": "JWT"\n}</text>`);
  svgParts.push(`<text x="${hX + 16}" y="${anatBoxesY + 124}" class="font-note secondary" font-size="17">algorithm & token type</text>`);

  // 2. Payload Box
  const pX = hX + boxW + boxGap;
  svgParts.push(createOrganicShape(pX, anatBoxesY, boxW, boxH, 16, { fill: '#BDEBB0', strokeWidth: 2.6, seed: 212 }));
  validator.registerElement('box-payload', { x: pX, y: anatBoxesY, width: boxW, height: boxH }, 'node');
  svgParts.push(`<text x="${pX + 16}" y="${anatBoxesY + 28}" class="font-main ink" font-size="20">2. Payload (Claims)</text>`);
  svgParts.push(`<text x="${pX + 16}" y="${anatBoxesY + 60}" class="font-code ink" font-size="15">"sub": "usr_42",</text>`);
  svgParts.push(`<text x="${pX + 16}" y="${anatBoxesY + 84}" class="font-code ink" font-size="15">"exp": 1735689600,</text>`);
  svgParts.push(`<text x="${pX + 16}" y="${anatBoxesY + 108}" class="font-code ink" font-size="15">"role": "admin"</text>`);
  svgParts.push(`<text x="${pX + 16}" y="${anatBoxesY + 130}" class="font-note secondary" font-size="17">readable data (not encrypted!)</text>`);

  // 3. Signature Box
  const sX = pX + boxW + boxGap;
  svgParts.push(createOrganicShape(sX, anatBoxesY, boxW, boxH, 16, { fill: '#F7C1C7', strokeWidth: 2.6, seed: 213 }));
  validator.registerElement('box-signature', { x: sX, y: anatBoxesY, width: boxW, height: boxH }, 'node');
  svgParts.push(`<text x="${sX + 16}" y="${anatBoxesY + 28}" class="font-main ink" font-size="20">3. Signature (Hash)</text>`);
  svgParts.push(`<text x="${sX + 16}" y="${anatBoxesY + 60}" class="font-code ink" font-size="14">HMACSHA256(</text>`);
  svgParts.push(`<text x="${sX + 16}" y="${anatBoxesY + 82}" class="font-code ink" font-size="14"> base64(H)+"."+base64(P),</text>`);
  svgParts.push(`<text x="${sX + 16}" y="${anatBoxesY + 104}" class="font-code ink" font-size="14"> secretKey )</text>`);
  svgParts.push(`<text x="${sX + 16}" y="${anatBoxesY + 130}" class="font-note secondary" font-size="17">detects payload tampering</text>`);

  // ==================== 3. TWO-STEP VERIFICATION FLOW ====================
  const flowY = anatBoxesY + boxH + 34;

  // Client Node
  const clientNode = createAutoTextBox(68, flowY, 'Client (Browser / App)\n\nsends Authorization:\nBearer <token>', {
    id: 'node-client',
    fixedWidth: 250,
    minHeight: 180,
    paddingX: 18,
    paddingY: 16,
    fontSize: 22,
    radius: 18,
    fill: '#A9D7F5',
    strokeWidth: 2.8,
    seed: 221,
    validator
  });
  svgParts.push(clientNode.svg);

  // Server Container (API Server with verification checklist)
  const srvX = 380;
  const srvW = 632;
  const srvH = 180;
  svgParts.push(createOrganicShape(srvX, flowY, srvW, srvH, 18, { fill: '#F4F1E8', strokeWidth: 2.8, seed: 222 }));
  validator.registerElement('node-server', { x: srvX, y: flowY, width: srvW, height: srvH }, 'card');

  // Server Title
  svgParts.push(`<text x="${srvX + 22}" y="${flowY + 30}" class="font-main ink" font-size="23">API Server / Gateway (Two-Step Verification)</text>`);

  // Step 1 check
  svgParts.push(createOrganicShape(srvX + 20, flowY + 46, srvW - 40, 52, 12, { fill: '#BDEBB0', strokeWidth: 2.2, seed: 223 }));
  svgParts.push(`<text x="${srvX + 36}" y="${flowY + 70}" class="font-main ink" font-size="20">Step 1: Cryptographic Signature Check</text>`);
  svgParts.push(`<text x="${srvX + 36}" y="${flowY + 90}" class="font-note secondary" font-size="18">Recompute hash with secret / public key. Mismatch = reject immediately.</text>`);

  // Step 2 check
  svgParts.push(createOrganicShape(srvX + 20, flowY + 106, srvW - 40, 56, 12, { fill: '#FCE79B', strokeWidth: 2.2, seed: 224 }));
  svgParts.push(`<text x="${srvX + 36}" y="${flowY + 130}" class="font-main ink" font-size="20">Step 2: Claims & Expiration Validation</text>`);
  svgParts.push(`<text x="${srvX + 36}" y="${flowY + 150}" class="font-note secondary" font-size="18">Verify exp > now, nbf <= now, and validate expected iss / aud claims.</text>`);

  // Arrow from Client to Server
  const arrowMidY = flowY + 90;
  svgParts.push(createHandwrittenArrow(clientNode.bbox.x + clientNode.bbox.width + 4, arrowMidY, srvX - 6, arrowMidY, { strokeWidth: 2.6, seed: 225 }));
  validator.registerConnector('conn-auth', clientNode.bbox.x + clientNode.bbox.width + 4, arrowMidY, srvX - 6, arrowMidY, 0, 4, 'lbl-auth');
  const authLbl = createFreeLabel(348, arrowMidY - 24, 'verify', {
    id: 'lbl-auth',
    fontSize: 18,
    fontFamily: 'Excalifont',
    align: 'center',
    colorClass: 'ink',
    validator
  });
  svgParts.push(authLbl.svg);

  // ==================== 4. ARCHITECTURAL REALITY & REVOCATION ====================
  const guideY = flowY + srvH + 34;
  const leftGuideText = 'Stateless Verification Advantages:\n• In-memory crypto verification: zero database queries\n• Scales horizontally across decoupled microservices\n• Any service with the public key can verify locally';
  const rightGuideText = 'Revocation & State Reality:\n• Stateless tokens cannot be revoked instantly without state\n• Industry standard: short-lived tokens (15m) + refresh rotation\n• Instant revocation requires a denylist or token version check';

  const boxColW = 456;
  const leftMeta = textEngine.layoutBlock(leftGuideText, { fixedWidth: boxColW, paddingX: 24, paddingY: 14, fontSize: 20, lineHeight: 1.25 });
  const rightMeta = textEngine.layoutBlock(rightGuideText, { fixedWidth: boxColW, paddingX: 24, paddingY: 14, fontSize: 20, lineHeight: 1.25 });
  const sharedGuideH = Math.max(leftMeta.boxHeight, rightMeta.boxHeight);

  const leftGuideBox = createAutoTextBox(65, guideY, leftGuideText, {
    id: 'guide-stateless',
    fixedWidth: boxColW,
    minHeight: sharedGuideH,
    paddingX: 24,
    paddingY: 14,
    fontSize: 20,
    lineHeight: 1.25,
    radius: 18,
    dashed: true,
    strokeWidth: 2.4,
    seed: 231,
    validator
  });
  svgParts.push(leftGuideBox.svg);

  const rightGuideBox = createAutoTextBox(559, guideY, rightGuideText, {
    id: 'guide-revocation',
    fixedWidth: boxColW,
    minHeight: sharedGuideH,
    paddingX: 24,
    paddingY: 14,
    fontSize: 20,
    lineHeight: 1.25,
    radius: 18,
    dashed: true,
    strokeWidth: 2.4,
    seed: 232,
    validator
  });
  svgParts.push(rightGuideBox.svg);

  // Marker Highlight
  const statText = 'Signature guarantees integrity, claims enforce expiration';
  const statW = textEngine.measureText(statText, { fontSize: 19 }).width + 24;
  const statX = 540 - statW / 2;
  const statY = guideY + sharedGuideH + 20;
  svgParts.push(createMarkerHighlight(statX, statY, statW, { height: 24, color: '#FCE79B', opacity: 0.72, seed: 235 }));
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
  const takeawayText = 'Sign once, verify anywhere.';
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
  svgParts.push(createHandUnderline(taUlX1, takeawayY + 14, taUlX2, takeawayY + 14, { strokeWidth: 4.2, sag: 3.5, seed: 241 }));
  svgParts.push(createSideAccent(taUlX1 - 24, takeawayY - 11, true, 242));
  svgParts.push(createSideAccent(taUlX2 + 24, takeawayY - 11, false, 243));

  const footerText = '@yourhandle';
  const footerY = Math.min(1270, takeawayY + 54);
  const footerBbox = validator.registerText('footer', 540, footerY, footerText, {
    fontSize: 25,
    fontFamily: 'Excalifont',
    align: 'center',
    type: 'footer'
  });
  const fLineGap = 18;
  svgParts.push(createHandLine(footerBbox.x - fLineGap - 58, footerY - 7, footerBbox.x - fLineGap, footerY - 7, { stroke: '#787872', strokeWidth: 2.0, seed: 244 }));
  svgParts.push(`<text x="540" y="${footerY}" text-anchor="middle" class="font-main secondary" font-size="25">${escapeXml(footerText)}</text>`);
  svgParts.push(createHandLine(footerBbox.x + footerBbox.width + fLineGap, footerY - 7, footerBbox.x + footerBbox.width + fLineGap + 58, footerY - 7, { stroke: '#787872', strokeWidth: 2.0, seed: 245 }));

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

const { svg, report } = buildJwtPoster();
const svgPath = path.join(EXPORT_DIR, 'jwt_authentication_linkedin.svg');
const htmlPath = path.join(EXPORT_DIR, 'jwt_authentication_linkedin.html');
const reportPath = path.join(EXPORT_DIR, 'jwt_authentication_validation_report.json');

fs.writeFileSync(svgPath, svg);
fs.writeFileSync(htmlPath, `<!DOCTYPE html><html><head><meta charset="utf-8"><style>*{margin:0;padding:0;box-sizing:border-box;}body{background:#F4F1E8;width:1080px;height:1350px;overflow:hidden;}svg{display:block;width:1080px;height:1350px;}</style></head><body>${svg}</body></html>`);
fs.writeFileSync(reportPath, JSON.stringify(report, null, 2));

console.log('JWT AUTHENTICATION VALIDATION PASSED! 0 Critical violations.');
console.log('Saved SVG:', svgPath);
