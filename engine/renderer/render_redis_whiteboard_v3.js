const fs = require('fs');
const path = require('path');
const {
  createOrganicBox,
  createHandwrittenArrow,
  createMarkerHighlight,
  createHandUnderline,
  createCurvedPointer,
  createAccentBurst,
  createSideAccent,
  measureTextWidth,
  wrapText,
  LayoutValidator
} = require('./whiteboard_components');

const FONTS_DIR = '/Users/mindshine/Desktop/ritworkspace/test/style-reference/fonts';
const EXPORT_DIR = '/Users/mindshine/Desktop/ritworkspace/test/export';

// Load local fonts as base64
const excalifontBase64 = fs.readFileSync(path.join(FONTS_DIR, 'Excalifont-Regular.ttf')).toString('base64');
const caveatBase64 = fs.readFileSync(path.join(FONTS_DIR, 'Caveat-Medium.ttf')).toString('base64');

function buildCacheAsideSVG() {
  const validator = new LayoutValidator(1080, 1350, 60);

  // Define layout elements for validation
  // 1. Header & Badge
  validator.registerElement('badge', { x: 65, y: 62, width: 290, height: 44 }, 'node');
  validator.registerContainer('badge', { x: 65, y: 62, width: 290, height: 44 }, 'SYSTEM DESIGN / 02', 22, 'Excalifont', 20, 6);

  validator.registerElement('headline', { x: 65, y: 156, width: 790, height: 75 }, 'text');
  validator.registerElement('subtitle', { x: 68, y: 220, width: 620, height: 35 }, 'text');

  // 2. Scenario 1 (Cache Hit) Elements
  validator.registerElement('hit-badge', { x: 195, y: 258, width: 160, height: 38 }, 'node');
  validator.registerContainer('hit-badge', { x: 195, y: 258, width: 160, height: 38 }, 'CACHE HIT', 20, 'Excalifont', 18, 5);

  validator.registerElement('hit-client', { x: 150, y: 308, width: 250, height: 58 }, 'node');
  validator.registerContainer('hit-client', { x: 150, y: 308, width: 250, height: 58 }, 'Client', 32, 'Excalifont', 20, 8);

  validator.registerElement('hit-appserver', { x: 140, y: 404, width: 270, height: 58 }, 'node');
  validator.registerContainer('hit-appserver', { x: 140, y: 404, width: 270, height: 58 }, 'App Server', 32, 'Excalifont', 20, 8);

  validator.registerElement('hit-redis', { x: 130, y: 500, width: 290, height: 66 }, 'node');
  validator.registerContainer('hit-redis', { x: 130, y: 500, width: 290, height: 66 }, 'Redis Cache', 34, 'Excalifont', 20, 8);

  validator.registerElement('hit-annotation', { x: 435, y: 445, width: 110, height: 60 }, 'annotation');
  validator.registerElement('hit-highlight', { x: 325, y: 566, width: 155, height: 30 }, 'highlight');

  validator.registerElement('hit-response', { x: 150, y: 612, width: 250, height: 58 }, 'node');
  validator.registerContainer('hit-response', { x: 150, y: 612, width: 250, height: 58 }, 'Response', 32, 'Excalifont', 20, 8);

  // 3. Scenario 2 (Cache Miss) Elements
  validator.registerElement('miss-badge', { x: 625, y: 258, width: 170, height: 38 }, 'node');
  validator.registerContainer('miss-badge', { x: 625, y: 258, width: 170, height: 38 }, 'CACHE MISS', 20, 'Excalifont', 18, 5);

  validator.registerElement('miss-client', { x: 580, y: 308, width: 250, height: 58 }, 'node');
  validator.registerContainer('miss-client', { x: 580, y: 308, width: 250, height: 58 }, 'Client', 32, 'Excalifont', 20, 8);

  validator.registerElement('miss-appserver', { x: 570, y: 404, width: 270, height: 58 }, 'node');
  validator.registerContainer('miss-appserver', { x: 570, y: 404, width: 270, height: 58 }, 'App Server', 32, 'Excalifont', 20, 8);

  validator.registerElement('miss-postgres', { x: 560, y: 500, width: 290, height: 66 }, 'node');
  validator.registerContainer('miss-postgres', { x: 560, y: 500, width: 290, height: 66 }, 'PostgreSQL', 34, 'Excalifont', 20, 8);

  validator.registerElement('miss-annotation', { x: 865, y: 440, width: 145, height: 85 }, 'annotation');
  validator.registerElement('miss-highlight', { x: 715, y: 566, width: 275, height: 30 }, 'highlight');

  validator.registerElement('miss-response', { x: 580, y: 612, width: 250, height: 58 }, 'node');
  validator.registerContainer('miss-response', { x: 580, y: 612, width: 250, height: 58 }, 'Response', 32, 'Excalifont', 20, 8);

  // 4. Middle Guidance Boxes
  const leftBoxLines = ['Use Redis for', 'sessions, caching,', 'and rate limits.'];
  validator.registerElement('left-guide-box', { x: 115, y: 718, width: 330, height: 124 }, 'node');
  validator.registerContainer('left-guide-box', { x: 115, y: 718, width: 330, height: 124 }, leftBoxLines, 25, 'Excalifont', 20, 10);

  const rightBoxLines = ['Use Postgres for', 'durable relational', 'data.'];
  validator.registerElement('right-guide-box', { x: 545, y: 718, width: 330, height: 124 }, 'node');
  validator.registerContainer('right-guide-box', { x: 545, y: 718, width: 330, height: 124 }, rightBoxLines, 25, 'Excalifont', 20, 10);

  // 5. Comparison Card
  validator.registerElement('comparison-card', { x: 65, y: 880, width: 950, height: 265 }, 'node');
  const rightBulletLines = ['• durable storage', '• rich queries (joins, filters, etc.)', '• source of truth'];
  validator.registerContainer('card-right-col', { x: 535, y: 975, width: 460, height: 150 }, rightBulletLines, 26, 'Excalifont', 20, 10);

  // 6. Takeaway & Footer (strictly within y=60..1290)
  validator.registerElement('takeaway', { x: 220, y: 1195, width: 640, height: 45 }, 'text');
  validator.registerElement('footer', { x: 395, y: 1255, width: 290, height: 26 }, 'text');

  // Run validation
  const validationResults = validator.validate();
  console.log('Automated Layout Validation Results:', JSON.stringify(validationResults, null, 2));

  if (!validationResults.valid) {
    throw new Error('Layout validation failed! Halting export: ' + JSON.stringify(validationResults));
  }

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

    <!-- Subtle, Minimal Monochrome Paper Grain Filter (microscopic tactile grain, zero color noise, clean & premium) -->
    <filter id="paper-texture" x="0%" y="0%" width="100%" height="100%">
      <feTurbulence type="fractalNoise" baseFrequency="0.75" numOctaves="4" result="noise" />
      <feColorMatrix type="matrix" values="0.33 0.33 0.33 0 0
                                           0.33 0.33 0.33 0 0
                                           0.33 0.33 0.33 0 0
                                           0    0    0    0.018 0" in="noise" result="grain" />
      <feBlend mode="multiply" in="SourceGraphic" in2="grain" />
    </filter>
  </defs>

  <!-- Canvas Background with Subtle Texture -->
  <rect class="bg" width="1080" height="1350" filter="url(#paper-texture)" />

  <!-- ==================== 1. TOP HEADER ==================== -->
  <!-- Category Pill Badge: SYSTEM DESIGN / 02 (x: 65, y: 62) -->
  <g transform="translate(65, 62)">
    ${createOrganicBox(0, 0, 290, 44, 22, { fill: '#FCE79B', fillOpacity: 0.92, strokeWidth: 2.6, seed: 11 })}
    <text x="145" y="30" text-anchor="middle" class="font-main ink" font-size="22" letter-spacing="1.2">SYSTEM DESIGN / 02</text>
  </g>
  <!-- Accent rays top-right of badge -->
  <g transform="translate(380, 66)">
    ${createAccentBurst(0, 0, { seed: 12, len: 18, strokeWidth: 2.8 })}
  </g>

  <!-- Main Headline (Excalifont ~70px, upright marker style) -->
  <text x="65" y="160" class="font-main ink" font-size="70" letter-spacing="-0.3">Why Redis Feels So Fast</text>
  
  <!-- Hand-drawn Orange-Red Underline under "Feels So Fast" (x: 470 to 860) -->
  ${createHandUnderline(470, 175, 860, 173, { strokeWidth: 4.4, sag: 4.0, seed: 14 })}

  <!-- Subtitle -->
  <text x="68" y="222" class="font-main secondary" font-size="31">A whiteboard view of cache vs database access</text>


  <!-- ==================== 2. MAIN FLOW DIAGRAM (CACHE-ASIDE PATTERN) ==================== -->
  
  <!-- ----- LEFT COLUMN: SCENARIO 1 — CACHE HIT (IN-MEMORY PATH) ----- -->
  <g id="left-column">
    <!-- Pillar Badge: CACHE HIT -->
    <g transform="translate(195, 258)">
      ${createOrganicBox(0, 0, 160, 38, 19, { fill: '#BDEBB0', fillOpacity: 0.90, strokeWidth: 2.2, seed: 19 })}
      <text x="80" y="26" text-anchor="middle" class="font-main ink" font-size="20" letter-spacing="0.8">CACHE HIT</text>
    </g>

    <!-- Node 1: Client (x: 150, y: 308, w: 250, h: 58) -->
    ${createOrganicBox(150, 308, 250, 58, 18, { fill: '#A9D7F5', fillOpacity: 0.90, strokeWidth: 2.8, seed: 21 })}
    <text x="275" y="348" text-anchor="middle" class="font-main ink" font-size="32">Client</text>

    <!-- Arrow 1: Client -> App Server -->
    ${createHandwrittenArrow(275, 368, 275, 400, { strokeWidth: 2.6, seed: 22 })}

    <!-- Node 2: App Server (x: 140, y: 404, w: 270, h: 58) -->
    ${createOrganicBox(140, 404, 270, 58, 18, { fill: '#FCE79B', fillOpacity: 0.90, strokeWidth: 2.8, seed: 23 })}
    <text x="275" y="444" text-anchor="middle" class="font-main ink" font-size="32">App Server</text>

    <!-- Arrow 2: App Server -> Redis Cache (1. check cache) -->
    ${createHandwrittenArrow(275, 464, 275, 496, { strokeWidth: 2.6, seed: 24 })}

    <!-- Side Accent burst left of Redis Cache -->
    <g transform="translate(98, 533)">
      ${createSideAccent(0, 0, true, 25)}
    </g>

    <!-- Node 3: Redis Cache (x: 130, y: 500, w: 290, h: 66) -->
    ${createOrganicBox(130, 500, 290, 66, 20, { fill: '#BDEBB0', fillOpacity: 0.90, strokeWidth: 3.0, seed: 26 })}
    <text x="275" y="544" text-anchor="middle" class="font-main ink" font-size="34">Redis Cache</text>

    <!-- Side Annotation: in-memory (RAM) with curved pointer -->
    <g transform="translate(435, 452)">
      <text x="32" y="24" class="font-note secondary" font-size="27">in-memory</text>
      <text x="44" y="52" class="font-note secondary" font-size="27">(RAM)</text>
      ${createCurvedPointer(34, 62, -5, 78, 16, 74, { seed: 27 })}
    </g>

    <!-- Natural Chisel-Tip Marker Highlight: ~ sub-ms lookup -->
    <g transform="translate(325, 568)">
      ${createMarkerHighlight(0, 0, 155, { height: 28, color: '#FCE79B', opacity: 0.72, seed: 28 })}
      <text x="77" y="21" text-anchor="middle" class="font-main ink" font-size="22">~ sub-ms</text>
    </g>

    <!-- Arrow 3: Redis Cache -> Response (2. instant hit return) -->
    ${createHandwrittenArrow(275, 570, 275, 608, { strokeWidth: 2.6, seed: 29 })}

    <!-- Node 4: Response (x: 150, y: 612, w: 250, h: 58) -->
    ${createOrganicBox(150, 612, 250, 58, 18, { fill: '#D7C4F5', fillOpacity: 0.90, strokeWidth: 2.8, seed: 30 })}
    <text x="275" y="652" text-anchor="middle" class="font-main ink" font-size="32">Response</text>
  </g>

  <!-- ----- RIGHT COLUMN: SCENARIO 2 — CACHE MISS (DATABASE LOOKUP & POPULATE) ----- -->
  <g id="right-column">
    <!-- Pillar Badge: CACHE MISS -->
    <g transform="translate(625, 258)">
      ${createOrganicBox(0, 0, 170, 38, 19, { fill: '#F7C1C7', fillOpacity: 0.90, strokeWidth: 2.2, seed: 38 })}
      <text x="85" y="26" text-anchor="middle" class="font-main ink" font-size="20" letter-spacing="0.8">CACHE MISS</text>
    </g>

    <!-- Node 1: Client (x: 580, y: 308, w: 250, h: 58) -->
    ${createOrganicBox(580, 308, 250, 58, 18, { fill: '#A9D7F5', fillOpacity: 0.90, strokeWidth: 2.8, seed: 31 })}
    <text x="705" y="348" text-anchor="middle" class="font-main ink" font-size="32">Client</text>

    <!-- Arrow 1: Client -> App Server -->
    ${createHandwrittenArrow(705, 368, 705, 400, { strokeWidth: 2.6, seed: 32 })}

    <!-- Node 2: App Server (x: 570, y: 404, w: 270, h: 58) -->
    ${createOrganicBox(570, 404, 270, 58, 18, { fill: '#FCE79B', fillOpacity: 0.90, strokeWidth: 2.8, seed: 33 })}
    <text x="705" y="444" text-anchor="middle" class="font-main ink" font-size="32">App Server</text>

    <!-- Arrow 2: App Server -> PostgreSQL (1. miss -> read database) -->
    ${createHandwrittenArrow(705, 464, 705, 496, { strokeWidth: 2.6, seed: 34 })}

    <!-- Node 3: PostgreSQL (x: 560, y: 500, w: 290, h: 66) -->
    ${createOrganicBox(560, 500, 290, 66, 20, { fill: '#F7C1C7', fillOpacity: 0.90, strokeWidth: 3.0, seed: 35 })}
    <text x="705" y="544" text-anchor="middle" class="font-main ink" font-size="34">PostgreSQL</text>

    <!-- Side Annotation: disk + indexes with curved pointer -->
    <g transform="translate(865, 446)">
      <text x="14" y="24" class="font-note secondary" font-size="27">disk +</text>
      <text x="22" y="52" class="font-note secondary" font-size="27">indexes</text>
      <text x="14" y="80" class="font-note secondary" font-size="24">(e.g. B-Tree)</text>
      ${createCurvedPointer(10, 90, -10, 82, 0, 86, { seed: 36 })}
    </g>

    <!-- Natural Chisel-Tip Marker Highlight: usually slower than cache -->
    <g transform="translate(715, 568)">
      ${createMarkerHighlight(0, 0, 275, { height: 28, color: '#FCE79B', opacity: 0.72, seed: 37 })}
      <text x="137" y="21" text-anchor="middle" class="font-main ink" font-size="22">usually slower than cache</text>
    </g>

    <!-- Arrow 3: PostgreSQL -> Response (2. returns data & populates cache) -->
    ${createHandwrittenArrow(705, 570, 705, 608, { strokeWidth: 2.6, seed: 39 })}

    <!-- Node 4: Response (x: 580, y: 612, w: 250, h: 58) -->
    ${createOrganicBox(580, 612, 250, 58, 18, { fill: '#D7C4F5', fillOpacity: 0.90, strokeWidth: 2.8, seed: 40 })}
    <text x="705" y="652" text-anchor="middle" class="font-main ink" font-size="32">Response</text>
  </g>


  <!-- ==================== 3. MIDDLE DASHED GUIDANCE BOXES ==================== -->
  
  <!-- Left Dashed Box: Cache Hit Best Practice (x: 115, y: 718, w: 330, h: 124) -->
  <g transform="translate(115, 718)">
    <!-- Accent rays top-left of box -->
    <g transform="translate(-18, -10)">
      ${createSideAccent(0, 0, true, 41)}
    </g>
    ${createOrganicBox(0, 0, 330, 124, 20, { dashed: true, strokeWidth: 2.4, disableMultiStroke: true, seed: 42 })}
    <text x="165" y="40" text-anchor="middle" class="font-main ink" font-size="25">Use Redis for</text>
    <text x="165" y="70" text-anchor="middle" class="font-main ink" font-size="25">sessions, caching,</text>
    <text x="165" y="100" text-anchor="middle" class="font-main ink" font-size="25">and rate limits.</text>
  </g>

  <!-- Right Dashed Box: Cache Miss / Durable DB Best Practice (x: 545, y: 718, w: 330, h: 124) -->
  <g transform="translate(545, 718)">
    <!-- Accent rays top-right of box -->
    <g transform="translate(335, -10)">
      ${createSideAccent(0, 0, false, 43)}
    </g>
    ${createOrganicBox(0, 0, 330, 124, 20, { dashed: true, strokeWidth: 2.4, disableMultiStroke: true, seed: 44 })}
    <text x="165" y="40" text-anchor="middle" class="font-main ink" font-size="25">Use Postgres for</text>
    <text x="165" y="70" text-anchor="middle" class="font-main ink" font-size="25">durable relational</text>
    <text x="165" y="100" text-anchor="middle" class="font-main ink" font-size="25">data.</text>
  </g>


  <!-- ==================== 4. COMPARISON CARD (BALANCED & SAFE MARGINS) ==================== -->
  <g transform="translate(65, 880)">
    <!-- Card Outer Box (w: 950, h: 265, rx: 22) -->
    ${createOrganicBox(0, 0, 950, 265, 22, { strokeWidth: 2.8, disableMultiStroke: true, seed: 51 })}

    <!-- Center Dividing Line -->
    <path d="M 475 20 L 475 245" stroke="#171717" stroke-width="2.2" stroke-linecap="round" />

    <!-- Left Header: Redis Pill -->
    <g transform="translate(180, 16)">
      ${createOrganicBox(0, 0, 190, 44, 22, { fill: '#BDEBB0', fillOpacity: 0.92, strokeWidth: 2.4, disableMultiStroke: true, seed: 53 })}
      <text x="95" y="30" text-anchor="middle" class="font-main ink" font-size="28">Redis</text>
    </g>

    <!-- Left Bullet Points -->
    <g transform="translate(65, 108)" class="font-main ink" font-size="28">
      <text x="0" y="0">• RAM (in-memory)</text>
      <text x="0" y="46">• fast lookup</text>
      <text x="0" y="92">• great for cache</text>
    </g>

    <!-- Right Header: PostgreSQL Pill -->
    <g transform="translate(610, 16)">
      ${createOrganicBox(0, 0, 240, 44, 22, { fill: '#F7C1C7', fillOpacity: 0.92, strokeWidth: 2.4, disableMultiStroke: true, seed: 54 })}
      <text x="120" y="30" text-anchor="middle" class="font-main ink" font-size="28">PostgreSQL</text>
    </g>

    <!-- Right Bullet Points (Properly padded, ZERO right overflow) -->
    <g transform="translate(535, 108)" class="font-main ink" font-size="26">
      <text x="0" y="0">• durable storage</text>
      <text x="0" y="46">• rich queries (joins, filters, etc.)</text>
      <text x="0" y="92">• source of truth</text>
    </g>
  </g>


  <!-- ==================== 5. TAKEAWAY & FOOTER (BALANCED VERTICAL COMPOSITION) ==================== -->
  
  <!-- Takeaway: Right tool, right workload. -->
  <g transform="translate(540, 1205)">
    <!-- Left Accent Marks -->
    <g transform="translate(-320, -10)">
      ${createSideAccent(0, 0, true, 61)}
    </g>

    <text x="0" y="0" text-anchor="middle" class="font-main accent" font-size="48">Right tool, right workload.</text>
    <!-- Accent underline -->
    ${createHandUnderline(-260, 16, 260, 16, { strokeWidth: 4.4, sag: 3.5, seed: 62 })}

    <!-- Right Accent Marks -->
    <g transform="translate(320, -10)">
      ${createSideAccent(0, 0, false, 63)}
    </g>
  </g>

  <!-- Creator Handle Footer (Clean padding around username, lines NEVER touch text) -->
  <g transform="translate(540, 1265)">
    <line x1="-145" y1="-7" x2="-85" y2="-7" stroke="#787872" stroke-width="2.0" stroke-linecap="round" />
    <text x="0" y="0" text-anchor="middle" class="font-main secondary" font-size="28">@yourhandle</text>
    <line x1="85" y1="-7" x2="145" y2="-7" stroke="#787872" stroke-width="2.0" stroke-linecap="round" />
  </g>
</svg>`;
}

const svgContent = buildCacheAsideSVG();
const svgPath = path.join(EXPORT_DIR, 'why_redis_feels_so_fast_linkedin.svg');
fs.writeFileSync(svgPath, svgContent);
console.log('Saved refined Cache-Aside SVG to', svgPath);

// HTML wrapper for Headless Chrome rendering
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
console.log('Saved refined Cache-Aside HTML to', htmlPath);
