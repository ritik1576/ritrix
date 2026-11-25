const fs = require('fs');
const path = require('path');
const rough = require('roughjs');

const FONTS_DIR = '/Users/mindshine/Desktop/ritworkspace/test/style-reference/fonts';
const EXPORT_DIR = '/Users/mindshine/Desktop/ritworkspace/test/export';

// Read fonts as base64
const excalifontBase64 = fs.readFileSync(path.join(FONTS_DIR, 'Excalifont-Regular.ttf')).toString('base64');
const caveatBase64 = fs.readFileSync(path.join(FONTS_DIR, 'Caveat-Medium.ttf')).toString('base64');

const gen = rough.generator();

// Convert rough.js Drawable ops to SVG path d string
function opsToPath(drawing) {
  let pathStr = '';
  for (const set of drawing.sets) {
    if (set.type === 'path') {
      for (const item of set.ops) {
        const data = item.data;
        switch (item.op) {
          case 'move':
            pathStr += `M ${data[0].toFixed(2)} ${data[1].toFixed(2)} `;
            break;
          case 'bcurveTo':
            pathStr += `C ${data[0].toFixed(2)} ${data[1].toFixed(2)}, ${data[2].toFixed(2)} ${data[3].toFixed(2)}, ${data[4].toFixed(2)} ${data[5].toFixed(2)} `;
            break;
          case 'lineTo':
            pathStr += `L ${data[0].toFixed(2)} ${data[1].toFixed(2)} `;
            break;
        }
      }
    }
  }
  return pathStr;
}

// Generate rough rounded rectangle path
function roughRoundedRect(x, y, w, h, r, options = {}) {
  // SVG path for rounded rect
  const svgPath = `M ${x + r} ${y} ` +
    `L ${x + w - r} ${y} ` +
    `Q ${x + w} ${y} ${x + w} ${y + r} ` +
    `L ${x + w} ${y + h - r} ` +
    `Q ${x + w} ${y + h} ${x + w - r} ${y + h} ` +
    `L ${x + r} ${y + h} ` +
    `Q ${x} ${y + h} ${x} ${y + h - r} ` +
    `L ${x} ${y + r} ` +
    `Q ${x} ${y} ${x + r} ${y} Z`;
  
  const d = gen.path(svgPath, {
    roughness: options.roughness || 1.1,
    bowing: options.bowing || 1.2,
    stroke: options.stroke || '#171717',
    strokeWidth: options.strokeWidth || 3.0,
    seed: options.seed || 101,
    fill: options.fill,
    fillStyle: options.fill ? 'solid' : undefined
  });
  return opsToPath(d);
}

// Generate rough line
function roughLine(x1, y1, x2, y2, options = {}) {
  const d = gen.line(x1, y1, x2, y2, {
    roughness: options.roughness || 1.1,
    bowing: options.bowing || 1.0,
    stroke: options.stroke || '#171717',
    strokeWidth: options.strokeWidth || 3.0,
    seed: options.seed || 102
  });
  return opsToPath(d);
}

// Generate rough arrow pointing downwards
function roughDownArrow(x, y1, y2, options = {}) {
  const stem = roughLine(x, y1, x, y2, options);
  const headLen = 14;
  const leftHead = roughLine(x, y2, x - 8, y2 - headLen, { ...options, seed: (options.seed || 100) + 1 });
  const rightHead = roughLine(x, y2, x + 8, y2 - headLen, { ...options, seed: (options.seed || 100) + 2 });
  return `<path d="${stem}" stroke="#171717" stroke-width="${options.strokeWidth || 3}" fill="none" stroke-linecap="round" />` +
         `<path d="${leftHead}" stroke="#171717" stroke-width="${options.strokeWidth || 3}" fill="none" stroke-linecap="round" />` +
         `<path d="${rightHead}" stroke="#171717" stroke-width="${options.strokeWidth || 3}" fill="none" stroke-linecap="round" />`;
}

// Generate rough curved pointer arrow (for side annotations)
function roughCurvedPointer(startX, startY, endX, endY, bendX, bendY, options = {}) {
  const svgPath = `M ${startX} ${startY} Q ${bendX} ${bendY} ${endX} ${endY}`;
  const d = gen.path(svgPath, {
    roughness: 1.0,
    bowing: 1.0,
    stroke: options.stroke || '#787872',
    strokeWidth: options.strokeWidth || 2.2,
    seed: options.seed || 201
  });
  // Arrowhead at endX, endY
  const angle = Math.atan2(endY - bendY, endX - bendX);
  const hlen = 12;
  const h1x = endX - hlen * Math.cos(angle - 0.5);
  const h1y = endY - hlen * Math.sin(angle - 0.5);
  const h2x = endX - hlen * Math.cos(angle + 0.5);
  const h2y = endY - hlen * Math.sin(angle + 0.5);
  const h1 = roughLine(endX, endY, h1x, h1y, { stroke: options.stroke || '#787872', strokeWidth: 2.2, seed: (options.seed || 201) + 1 });
  const h2 = roughLine(endX, endY, h2x, h2y, { stroke: options.stroke || '#787872', strokeWidth: 2.2, seed: (options.seed || 201) + 2 });
  
  return `<path d="${opsToPath(d)}" stroke="${options.stroke || '#787872'}" stroke-width="${options.strokeWidth || 2.2}" fill="none" stroke-linecap="round" />` +
         `<path d="${h1}" stroke="${options.stroke || '#787872'}" stroke-width="${options.strokeWidth || 2.2}" fill="none" stroke-linecap="round" />` +
         `<path d="${h2}" stroke="${options.stroke || '#787872'}" stroke-width="${options.strokeWidth || 2.2}" fill="none" stroke-linecap="round" />`;
}

// Accent marks (3 strokes \ | /)
function accentBurst(cx, cy, options = {}) {
  const color = options.color || '#D64B32';
  const sw = options.strokeWidth || 3.0;
  const len = options.len || 18;
  const s = options.seed || 301;
  const l1 = roughLine(cx - 14, cy - len + 4, cx - 6, cy, { stroke: color, strokeWidth: sw, seed: s });
  const l2 = roughLine(cx, cy - len, cx, cy + 2, { stroke: color, strokeWidth: sw, seed: s + 1 });
  const l3 = roughLine(cx + 14, cy - len + 4, cx + 6, cy, { stroke: color, strokeWidth: sw, seed: s + 2 });
  return `<path d="${l1}" stroke="${color}" stroke-width="${sw}" fill="none" stroke-linecap="round" />` +
         `<path d="${l2}" stroke="${color}" stroke-width="${sw}" fill="none" stroke-linecap="round" />` +
         `<path d="${l3}" stroke="${color}" stroke-width="${sw}" fill="none" stroke-linecap="round" />`;
}

// Side accent marks (3 horizontal-ish strokes)
function sideAccent(cx, cy, isLeft = true, seed = 401) {
  const dir = isLeft ? -1 : 1;
  const color = '#D64B32';
  const sw = 3.0;
  const l1 = roughLine(cx + dir * 6, cy - 12, cx + dir * 22, cy - 16, { stroke: color, strokeWidth: sw, seed });
  const l2 = roughLine(cx + dir * 6, cy, cx + dir * 24, cy, { stroke: color, strokeWidth: sw, seed: seed + 1 });
  const l3 = roughLine(cx + dir * 6, cy + 12, cx + dir * 22, cy + 16, { stroke: color, strokeWidth: sw, seed: seed + 2 });
  return `<path d="${l1}" stroke="${color}" stroke-width="${sw}" fill="none" stroke-linecap="round" />` +
         `<path d="${l2}" stroke="${color}" stroke-width="${sw}" fill="none" stroke-linecap="round" />` +
         `<path d="${l3}" stroke="${color}" stroke-width="${sw}" fill="none" stroke-linecap="round" />`;
}

// Underline curve
function roughUnderline(x1, y1, x2, y2, seed = 501) {
  const midX = (x1 + x2) / 2;
  const midY = (y1 + y2) / 2 + 5;
  const svgPath = `M ${x1} ${y1} Q ${midX} ${midY} ${x2} ${y2}`;
  const d = gen.path(svgPath, {
    roughness: 1.1,
    bowing: 1.2,
    stroke: '#D64B32',
    strokeWidth: 4.5,
    seed
  });
  return `<path d="${opsToPath(d)}" stroke="#D64B32" stroke-width="4.5" fill="none" stroke-linecap="round" />`;
}

// Dashed box generator (single stroke pass for clean dashes)
function roughDashedBox(x, y, w, h, r, seed = 601) {
  const baseRect = `M ${x + r} ${y} ` +
    `L ${x + w - r} ${y} ` +
    `Q ${x + w} ${y} ${x + w} ${y + r} ` +
    `L ${x + w} ${y + h - r} ` +
    `Q ${x + w} ${y + h} ${x + w - r} ${y + h} ` +
    `L ${x + r} ${y + h} ` +
    `Q ${x} ${y + h} ${x} ${y + h - r} ` +
    `L ${x} ${y + r} ` +
    `Q ${x} ${y} ${x + r} ${y} Z`;
  
  const d = gen.path(baseRect, {
    roughness: 0.8,
    bowing: 1.0,
    stroke: '#171717',
    strokeWidth: 2.4,
    disableMultiStroke: true,
    seed
  });
  return `<path d="${opsToPath(d)}" stroke="#171717" stroke-width="2.4" stroke-dasharray="9 6" fill="none" />`;
}

// Render complete SVG
function buildSVG() {
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1080 1350" width="1080" height="1350">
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
  </defs>

  <!-- Canvas Background -->
  <rect class="bg" width="1080" height="1350" />

  <!-- ==================== 1. TOP HEADER ==================== -->
  <!-- Category Pill Badge: SYSTEM DESIGN / 02 -->
  <g transform="translate(60, 36)">
    <rect x="0" y="0" width="310" height="46" rx="23" fill="#FCE79B" />
    <path d="${roughRoundedRect(0, 0, 310, 46, 23, { roughness: 1.0, strokeWidth: 2.6, seed: 11 })}" stroke="#171717" stroke-width="2.6" fill="none" />
    <text x="155" y="31" text-anchor="middle" class="font-main ink" font-size="24" letter-spacing="1.5">SYSTEM DESIGN / 02</text>
  </g>
  <!-- Accent rays top-right of badge -->
  <g transform="translate(390, 40)">
    ${accentBurst(0, 0, { seed: 12, len: 16 })}
  </g>

  <!-- Main Headline -->
  <text x="80" y="140" class="font-main ink" font-size="82" letter-spacing="-0.5">Why Redis Feels So Fast</text>
  <!-- Orange-Red Underline under "Feels So Fast" -->
  ${roughUnderline(460, 155, 960, 153, 14)}

  <!-- Subtitle -->
  <text x="85" y="196" class="font-main secondary" font-size="33">A whiteboard view of cache vs database access</text>


  <!-- ==================== 2. MAIN FLOW DIAGRAM ==================== -->
  
  <!-- ----- LEFT COLUMN: REDIS CACHE PATH ----- -->
  <g id="left-column">
    <!-- Node 1: Client (x: 145, y: 245, w: 250, h: 64) -->
    <rect x="145" y="245" width="250" height="64" rx="20" fill="#A9D7F5" />
    <path d="${roughRoundedRect(145, 245, 250, 64, 20, { seed: 21, strokeWidth: 2.8 })}" stroke="#171717" stroke-width="2.8" fill="none" />
    <text x="270" y="288" text-anchor="middle" class="font-main ink" font-size="34">Client</text>

    <!-- Arrow 1: Client -> Redis Cache -->
    ${roughDownArrow(270, 312, 360, { seed: 22, strokeWidth: 2.8 })}

    <!-- Side Accent burst left of Redis Cache -->
    ${sideAccent(110, 404, true, 23)}

    <!-- Node 2: Redis Cache (x: 125, y: 364, w: 290, h: 74) -->
    <rect x="125" y="364" width="290" height="74" rx="22" fill="#BDEBB0" />
    <path d="${roughRoundedRect(125, 364, 290, 74, 22, { seed: 24, strokeWidth: 3.2 })}" stroke="#171717" stroke-width="3.2" fill="none" />
    <text x="270" y="412" text-anchor="middle" class="font-main ink" font-size="35">Redis Cache</text>

    <!-- Side Annotation: in-memory (RAM) with curved pointer -->
    <g transform="translate(425, 325)">
      <text x="35" y="24" class="font-note secondary" font-size="28">in-memory</text>
      <text x="50" y="52" class="font-note secondary" font-size="28">(RAM)</text>
      ${roughCurvedPointer(35, 62, -5, 78, 15, 76, { seed: 25 })}
    </g>

    <!-- Highlight badge: ~ sub-ms -->
    <g transform="translate(345, 465)">
      <rect x="0" y="0" width="125" height="34" rx="10" fill="#FCE79B" />
      <text x="62" y="24" text-anchor="middle" class="font-main ink" font-size="23">~ sub-ms</text>
      <!-- Small orange-red accent underline -->
      ${roughUnderline(8, 38, 115, 38, 26)}
    </g>

    <!-- Arrow 2: Redis Cache -> Response -->
    ${roughDownArrow(270, 442, 546, { seed: 27, strokeWidth: 2.8 })}

    <!-- Node 3: Response (x: 145, y: 550, w: 250, h: 64) -->
    <rect x="145" y="550" width="250" height="64" rx="20" fill="#D7C4F5" />
    <path d="${roughRoundedRect(145, 550, 250, 64, 20, { seed: 28, strokeWidth: 2.8 })}" stroke="#171717" stroke-width="2.8" fill="none" />
    <text x="270" y="593" text-anchor="middle" class="font-main ink" font-size="34">Response</text>
  </g>

  <!-- ----- RIGHT COLUMN: DATABASE PATH ----- -->
  <g id="right-column">
    <!-- Node 1: Client (x: 585, y: 245, w: 250, h: 64) -->
    <rect x="585" y="245" width="250" height="64" rx="20" fill="#A9D7F5" />
    <path d="${roughRoundedRect(585, 245, 250, 64, 20, { seed: 31, strokeWidth: 2.8 })}" stroke="#171717" stroke-width="2.8" fill="none" />
    <text x="710" y="288" text-anchor="middle" class="font-main ink" font-size="34">Client</text>

    <!-- Arrow 1: Client -> App Server -->
    ${roughDownArrow(710, 312, 338, { seed: 32, strokeWidth: 2.8 })}

    <!-- Node 2: App Server (x: 575, y: 342, w: 270, h: 62) -->
    <rect x="575" y="342" width="270" height="62" rx="20" fill="#FCE79B" />
    <path d="${roughRoundedRect(575, 342, 270, 62, 20, { seed: 33, strokeWidth: 2.8 })}" stroke="#171717" stroke-width="2.8" fill="none" />
    <text x="710" y="385" text-anchor="middle" class="font-main ink" font-size="34">App Server</text>

    <!-- Arrow 2: App Server -> PostgreSQL -->
    ${roughDownArrow(710, 408, 434, { seed: 34, strokeWidth: 2.8 })}

    <!-- Node 3: PostgreSQL (x: 570, y: 438, w: 280, h: 66) -->
    <rect x="570" y="438" width="280" height="66" rx="20" fill="#F7C1C7" />
    <path d="${roughRoundedRect(570, 438, 280, 66, 20, { seed: 35, strokeWidth: 3.0 })}" stroke="#171717" stroke-width="3.0" fill="none" />
    <text x="710" y="482" text-anchor="middle" class="font-main ink" font-size="34">PostgreSQL</text>

    <!-- Side Annotation: disk + indexes with curved pointer -->
    <g transform="translate(865, 385)">
      <text x="15" y="26" class="font-note secondary" font-size="28">disk +</text>
      <text x="25" y="54" class="font-note secondary" font-size="28">indexes</text>
      <text x="15" y="82" class="font-note secondary" font-size="25">(e.g. B-Tree)</text>
      ${roughCurvedPointer(10, 92, -10, 78, 0, 88, { seed: 36 })}
    </g>

    <!-- Highlight badge: usually slower than cache -->
    <g transform="translate(775, 482)">
      <rect x="0" y="0" width="230" height="58" rx="22" fill="#FCE79B" />
      <text x="115" y="26" text-anchor="middle" class="font-main ink" font-size="22">usually slower</text>
      <text x="115" y="48" text-anchor="middle" class="font-main ink" font-size="22">than cache</text>
    </g>

    <!-- Arrow 3: PostgreSQL -> Response -->
    ${roughDownArrow(710, 508, 546, { seed: 37, strokeWidth: 2.8 })}

    <!-- Node 4: Response (x: 585, y: 550, w: 250, h: 64) -->
    <rect x="585" y="550" width="250" height="64" rx="20" fill="#D7C4F5" />
    <path d="${roughRoundedRect(585, 550, 250, 64, 20, { seed: 38, strokeWidth: 2.8 })}" stroke="#171717" stroke-width="2.8" fill="none" />
    <text x="710" y="593" text-anchor="middle" class="font-main ink" font-size="34">Response</text>
  </g>


  <!-- ==================== 3. MIDDLE DASHED SUMMARY BOXES ==================== -->
  
  <!-- Left Dashed Box: Redis Guidance -->
  <g transform="translate(135, 660)">
    <!-- Accent rays top-left of box -->
    <g transform="translate(-15, -10)">
      ${sideAccent(0, 0, true, 41)}
    </g>
    ${roughDashedBox(0, 0, 310, 102, 18, 42)}
    <text x="155" y="34" text-anchor="middle" class="font-main ink" font-size="26">Use Redis for</text>
    <text x="155" y="62" text-anchor="middle" class="font-main ink" font-size="26">sessions, caching,</text>
    <text x="155" y="90" text-anchor="middle" class="font-main ink" font-size="26">and rate limits.</text>
  </g>

  <!-- Right Dashed Box: Postgres Guidance -->
  <g transform="translate(555, 660)">
    <!-- Accent rays top-right of box -->
    <g transform="translate(325, -10)">
      ${sideAccent(0, 0, false, 43)}
    </g>
    ${roughDashedBox(0, 0, 320, 102, 18, 44)}
    <text x="160" y="34" text-anchor="middle" class="font-main ink" font-size="26">Use Postgres for</text>
    <text x="160" y="62" text-anchor="middle" class="font-main ink" font-size="26">durable relational</text>
    <text x="160" y="90" text-anchor="middle" class="font-main ink" font-size="26">data.</text>
  </g>


  <!-- ==================== 4. COMPARISON CARD ==================== -->
  <g transform="translate(60, 795)">
    <!-- Card Outer Box (w: 960, h: 220) -->
    <path d="${roughRoundedRect(0, 0, 960, 220, 24, { seed: 51, strokeWidth: 2.8 })}" stroke="#171717" stroke-width="2.8" fill="none" />

    <!-- Center Dividing Line -->
    <path d="${roughLine(480, 20, 480, 200, { seed: 52, strokeWidth: 2.0 })}" stroke="#171717" stroke-width="2.0" fill="none" />

    <!-- Left Header: Redis Pill -->
    <g transform="translate(195, 14)">
      <rect x="0" y="0" width="180" height="42" rx="21" fill="#BDEBB0" />
      <path d="${roughRoundedRect(0, 0, 180, 42, 21, { seed: 53, strokeWidth: 2.4 })}" stroke="#171717" stroke-width="2.4" fill="none" />
      <text x="90" y="30" text-anchor="middle" class="font-main ink" font-size="30">Redis</text>
    </g>

    <!-- Left Bullet Points -->
    <g transform="translate(70, 95)" class="font-main ink" font-size="29">
      <text x="0" y="0">• RAM (in-memory)</text>
      <text x="0" y="42">• fast lookup</text>
      <text x="0" y="84">• great for cache</text>
    </g>

    <!-- Right Header: PostgreSQL Pill -->
    <g transform="translate(620, 14)">
      <rect x="0" y="0" width="240" height="42" rx="21" fill="#F7C1C7" />
      <path d="${roughRoundedRect(0, 0, 240, 42, 21, { seed: 54, strokeWidth: 2.4 })}" stroke="#171717" stroke-width="2.4" fill="none" />
      <text x="120" y="30" text-anchor="middle" class="font-main ink" font-size="30">PostgreSQL</text>
    </g>

    <!-- Right Bullet Points -->
    <g transform="translate(545, 95)" class="font-main ink" font-size="28">
      <text x="0" y="0">• durable storage</text>
      <text x="0" y="42">• rich queries (joins, filters, etc.)</text>
      <text x="0" y="84">• source of truth</text>
    </g>
  </g>


  <!-- ==================== 5. TAKEAWAY & FOOTER ==================== -->
  
  <!-- Takeaway: Right tool, right workload. -->
  <g transform="translate(540, 1115)">
    <!-- Left Accent Marks -->
    <g transform="translate(-320, -10)">
      ${sideAccent(0, 0, true, 61)}
    </g>

    <text x="0" y="0" text-anchor="middle" class="font-main accent" font-size="48">Right tool, right workload.</text>
    <!-- Accent underline -->
    ${roughUnderline(-260, 16, 260, 16, 62)}

    <!-- Right Accent Marks -->
    <g transform="translate(320, -10)">
      ${sideAccent(0, 0, false, 63)}
    </g>
  </g>

  <!-- Creator Handle Footer -->
  <g transform="translate(540, 1205)">
    <line x1="-120" y1="-8" x2="-65" y2="-8" stroke="#787872" stroke-width="2.0" stroke-linecap="round" />
    <text x="0" y="0" text-anchor="middle" class="font-main secondary" font-size="28">@yourhandle</text>
    <line x1="65" y1="-8" x2="120" y2="-8" stroke="#787872" stroke-width="2.0" stroke-linecap="round" />
  </g>

</svg>`;
}

const svgContent = buildSVG();
const svgPath = path.join(EXPORT_DIR, 'why_redis_feels_so_fast_linkedin.svg');
fs.writeFileSync(svgPath, svgContent);
console.log('Saved SVG to', svgPath);

// Create an HTML wrapper for Headless Chrome rendering
const htmlContent = `<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body { background: #F4F1E8; width: 1080px; height: 1350px; overflow: hidden; }
    svg { display: block; width: 1080px; height: 1350px; }
  </style>
</head>
<body>
  ${svgContent}
</body>
</html>`;

const htmlPath = path.join(EXPORT_DIR, 'why_redis_feels_so_fast_linkedin.html');
fs.writeFileSync(htmlPath, htmlContent);
console.log('Saved HTML to', htmlPath);
