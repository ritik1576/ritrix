const fs = require('fs');
const path = require('path');
const {
  createOrganicBox,
  createHandwrittenArrow,
  createMarkerHighlight,
  createHandUnderline,
  createCurvedPointer,
  createAccentBurst,
  createSideAccent
} = require('./whiteboard_components');

const FONTS_DIR = '/Users/mindshine/Desktop/ritworkspace/test/style-reference/fonts';
const EXPORT_DIR = '/Users/mindshine/Desktop/ritworkspace/test/export';

// Load local fonts as base64
const excalifontBase64 = fs.readFileSync(path.join(FONTS_DIR, 'Excalifont-Regular.ttf')).toString('base64');
const caveatBase64 = fs.readFileSync(path.join(FONTS_DIR, 'Caveat-Medium.ttf')).toString('base64');

function buildRefinedSVG() {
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

    <!-- Subtle Paper Texture Filter (2-3% opacity) -->
    <filter id="paper-texture" x="0%" y="0%" width="100%" height="100%">
      <feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="4" result="noise" />
      <feColorMatrix type="matrix" values="0 0 0 0 0.957  0 0 0 0 0.945  0 0 0 0 0.910  0 0 0 0.035 0" in="noise" result="tintedNoise" />
      <feBlend mode="multiply" in="SourceGraphic" in2="tintedNoise" />
    </filter>
  </defs>

  <!-- Canvas Background with Subtle Texture -->
  <rect class="bg" width="1080" height="1350" filter="url(#paper-texture)" />

  <!-- ==================== 1. TOP HEADER ==================== -->
  <!-- Category Pill Badge: SYSTEM DESIGN / 02 (x: 70, y: 52) -->
  <g transform="translate(70, 52)">
    ${createOrganicBox(0, 0, 300, 46, 23, { fill: '#FCE79B', fillOpacity: 0.95, strokeWidth: 2.6, seed: 11 })}
    <text x="150" y="32" text-anchor="middle" class="font-main ink" font-size="22" letter-spacing="1.2">SYSTEM DESIGN / 02</text>
  </g>
  <!-- Accent rays top-right of badge -->
  <g transform="translate(395, 56)">
    ${createAccentBurst(0, 0, { seed: 12, len: 18, strokeWidth: 2.8 })}
  </g>

  <!-- Main Headline (Reduced ~15% from 82px to 70px for balanced breathing room) -->
  <text x="70" y="158" class="font-main ink" font-size="70" letter-spacing="-0.3">Why Redis Feels So Fast</text>
  
  <!-- Hand-drawn Orange-Red Underline under "Feels So Fast" (x: 470 to 865) -->
  ${createHandUnderline(470, 174, 865, 172, { strokeWidth: 4.4, sag: 4.0, seed: 14 })}

  <!-- Subtitle -->
  <text x="72" y="222" class="font-main secondary" font-size="31">A whiteboard view of cache vs database access</text>


  <!-- ==================== 2. MAIN FLOW DIAGRAM (TECHNICALLY ACCURATE) ==================== -->
  
  <!-- ----- LEFT COLUMN: CACHE-ASIDE (REDIS HIT) ----- -->
  <g id="left-column">
    <!-- Node 1: Client (x: 150, y: 280, w: 250, h: 62) -->
    ${createOrganicBox(150, 280, 250, 62, 19, { fill: '#A9D7F5', fillOpacity: 0.92, strokeWidth: 2.8, seed: 21 })}
    <text x="275" y="322" text-anchor="middle" class="font-main ink" font-size="32">Client</text>

    <!-- Arrow 1: Client -> App Server -->
    ${createHandwrittenArrow(275, 345, 275, 383, { strokeWidth: 2.8, seed: 22 })}

    <!-- Node 2: App Server (x: 140, y: 387, w: 270, h: 62) -->
    ${createOrganicBox(140, 387, 270, 62, 19, { fill: '#FCE79B', fillOpacity: 0.92, strokeWidth: 2.8, seed: 23 })}
    <text x="275" y="429" text-anchor="middle" class="font-main ink" font-size="32">App Server</text>

    <!-- Arrow 2: App Server -> Redis Cache -->
    ${createHandwrittenArrow(275, 452, 275, 490, { strokeWidth: 2.8, seed: 24 })}

    <!-- Side Accent burst left of Redis Cache -->
    <g transform="translate(98, 528)">
      ${createSideAccent(0, 0, true, 25)}
    </g>

    <!-- Node 3: Redis Cache (x: 130, y: 494, w: 290, h: 70) -->
    ${createOrganicBox(130, 494, 290, 70, 21, { fill: '#BDEBB0', fillOpacity: 0.92, strokeWidth: 3.0, seed: 26 })}
    <text x="275" y="539" text-anchor="middle" class="font-main ink" font-size="34">Redis Cache</text>

    <!-- Side Annotation: in-memory (RAM) with curved pointer -->
    <g transform="translate(435, 448)">
      <text x="32" y="24" class="font-note secondary" font-size="27">in-memory</text>
      <text x="44" y="52" class="font-note secondary" font-size="27">(RAM)</text>
      ${createCurvedPointer(34, 62, -5, 76, 16, 72, { seed: 27 })}
    </g>

    <!-- Organic Marker Highlight: ~ sub-ms lookup -->
    <g transform="translate(325, 565)">
      ${createMarkerHighlight(0, 0, 150, { height: 28, color: '#FCE79B', opacity: 0.75, seed: 28 })}
      <text x="75" y="21" text-anchor="middle" class="font-main ink" font-size="22">~ sub-ms</text>
    </g>

    <!-- Arrow 3: Redis Cache -> Response -->
    ${createHandwrittenArrow(275, 568, 275, 608, { strokeWidth: 2.8, seed: 29 })}

    <!-- Node 4: Response (x: 150, y: 612, w: 250, h: 62) -->
    ${createOrganicBox(150, 612, 250, 62, 19, { fill: '#D7C4F5', fillOpacity: 0.92, strokeWidth: 2.8, seed: 30 })}
    <text x="275" y="654" text-anchor="middle" class="font-main ink" font-size="32">Response</text>
  </g>

  <!-- ----- RIGHT COLUMN: DATABASE QUERY (POSTGRESQL) ----- -->
  <g id="right-column">
    <!-- Node 1: Client (x: 580, y: 280, w: 250, h: 62) -->
    ${createOrganicBox(580, 280, 250, 62, 19, { fill: '#A9D7F5', fillOpacity: 0.92, strokeWidth: 2.8, seed: 31 })}
    <text x="705" y="322" text-anchor="middle" class="font-main ink" font-size="32">Client</text>

    <!-- Arrow 1: Client -> App Server -->
    ${createHandwrittenArrow(705, 345, 705, 383, { strokeWidth: 2.8, seed: 32 })}

    <!-- Node 2: App Server (x: 570, y: 387, w: 270, h: 62) -->
    ${createOrganicBox(570, 387, 270, 62, 19, { fill: '#FCE79B', fillOpacity: 0.92, strokeWidth: 2.8, seed: 33 })}
    <text x="705" y="429" text-anchor="middle" class="font-main ink" font-size="32">App Server</text>

    <!-- Arrow 2: App Server -> PostgreSQL -->
    ${createHandwrittenArrow(705, 447, 705, 485, { strokeWidth: 2.8, seed: 34 })}

    <!-- Node 3: PostgreSQL (x: 560, y: 494, w: 290, h: 70) -->
    ${createOrganicBox(560, 494, 290, 70, 21, { fill: '#F7C1C7', fillOpacity: 0.92, strokeWidth: 3.0, seed: 35 })}
    <text x="705" y="539" text-anchor="middle" class="font-main ink" font-size="34">PostgreSQL</text>

    <!-- Side Annotation: disk + indexes with curved pointer -->
    <g transform="translate(865, 444)">
      <text x="14" y="24" class="font-note secondary" font-size="27">disk +</text>
      <text x="22" y="52" class="font-note secondary" font-size="27">indexes</text>
      <text x="14" y="80" class="font-note secondary" font-size="24">(e.g. B-Tree)</text>
      ${createCurvedPointer(10, 90, -10, 80, 0, 86, { seed: 36 })}
    </g>

    <!-- Organic Marker Highlight: usually slower than cache -->
    <g transform="translate(715, 565)">
      ${createMarkerHighlight(0, 0, 280, { height: 28, color: '#FCE79B', opacity: 0.75, seed: 37 })}
      <text x="140" y="21" text-anchor="middle" class="font-main ink" font-size="22">usually slower than cache</text>
    </g>

    <!-- Arrow 3: PostgreSQL -> Response -->
    ${createHandwrittenArrow(705, 568, 705, 608, { strokeWidth: 2.8, seed: 38 })}

    <!-- Node 4: Response (x: 580, y: 612, w: 250, h: 62) -->
    ${createOrganicBox(580, 612, 250, 62, 19, { fill: '#D7C4F5', fillOpacity: 0.92, strokeWidth: 2.8, seed: 39 })}
    <text x="705" y="654" text-anchor="middle" class="font-main ink" font-size="32">Response</text>
  </g>


  <!-- ==================== 3. MIDDLE DASHED GUIDANCE BOXES ==================== -->
  
  <!-- Left Dashed Box: Redis Best Practices (x: 120, y: 725, w: 320, h: 116) -->
  <g transform="translate(120, 725)">
    <!-- Accent rays top-left of box -->
    <g transform="translate(-18, -10)">
      ${createSideAccent(0, 0, true, 41)}
    </g>
    ${createOrganicBox(0, 0, 320, 116, 20, { dashed: true, strokeWidth: 2.4, disableMultiStroke: true, seed: 42 })}
    <text x="160" y="38" text-anchor="middle" class="font-main ink" font-size="26">Use Redis for</text>
    <text x="160" y="68" text-anchor="middle" class="font-main ink" font-size="26">sessions, caching,</text>
    <text x="160" y="98" text-anchor="middle" class="font-main ink" font-size="26">and rate limits.</text>
  </g>

  <!-- Right Dashed Box: Postgres Best Practices (x: 545, y: 725, w: 330, h: 116) -->
  <g transform="translate(545, 725)">
    <!-- Accent rays top-right of box -->
    <g transform="translate(335, -10)">
      ${createSideAccent(0, 0, false, 43)}
    </g>
    ${createOrganicBox(0, 0, 330, 116, 20, { dashed: true, strokeWidth: 2.4, disableMultiStroke: true, seed: 44 })}
    <text x="165" y="38" text-anchor="middle" class="font-main ink" font-size="26">Use Postgres for</text>
    <text x="165" y="68" text-anchor="middle" class="font-main ink" font-size="26">durable relational</text>
    <text x="165" y="98" text-anchor="middle" class="font-main ink" font-size="26">data.</text>
  </g>


  <!-- ==================== 4. COMPARISON CARD (BALANCED & SAFE MARGINS) ==================== -->
  <g transform="translate(65, 885)">
    <!-- Card Outer Box (w: 950, h: 265, rx: 22) -->
    ${createOrganicBox(0, 0, 950, 265, 22, { strokeWidth: 2.8, seed: 51 })}

    <!-- Center Dividing Line -->
    <path d="M 475 20 L 475 245" stroke="#171717" stroke-width="2.2" stroke-linecap="round" />

    <!-- Left Header: Redis Pill -->
    <g transform="translate(180, 16)">
      ${createOrganicBox(0, 0, 190, 44, 22, { fill: '#BDEBB0', fillOpacity: 0.95, strokeWidth: 2.4, seed: 53 })}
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
      ${createOrganicBox(0, 0, 240, 44, 22, { fill: '#F7C1C7', fillOpacity: 0.95, strokeWidth: 2.4, seed: 54 })}
      <text x="120" y="30" text-anchor="middle" class="font-main ink" font-size="28">PostgreSQL</text>
    </g>

    <!-- Right Bullet Points (Properly padded, ZERO right overflow) -->
    <g transform="translate(535, 108)" class="font-main ink" font-size="27">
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
  <g transform="translate(540, 1285)">
    <line x1="-145" y1="-7" x2="-85" y2="-7" stroke="#787872" stroke-width="2.0" stroke-linecap="round" />
    <text x="0" y="0" text-anchor="middle" class="font-main secondary" font-size="28">@yourhandle</text>
    <line x1="85" y1="-7" x2="145" y2="-7" stroke="#787872" stroke-width="2.0" stroke-linecap="round" />
  </g>
</svg>`;
}

const svgContent = buildRefinedSVG();
const svgPath = path.join(EXPORT_DIR, 'why_redis_feels_so_fast_linkedin.svg');
fs.writeFileSync(svgPath, svgContent);
console.log('Saved refined SVG to', svgPath);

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
console.log('Saved refined HTML to', htmlPath);
