#!/usr/bin/env node
/* Self-contained Episode cover in the approved Engineering Whiteboard system. */
const fs=require('fs');
const path=require('path');
const root=path.resolve(__dirname,'../..');
const out=path.resolve(process.argv[2]||'export/content/system-design-s01e01/assets/reel_cover.svg');
const font=(name,file)=>`@font-face{font-family:${name};src:url(data:font/ttf;base64,${fs.readFileSync(path.join(root,'style-reference/fonts',file)).toString('base64')}) format('truetype');font-style:normal;font-weight:400}`;
const paper='#F4F1E8',ink='#171717',secondary='#787872',accent='#D64B32';
const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="1920" viewBox="0 0 1080 1920" role="img" aria-labelledby="title desc">
<title id="title">System Design Starts with the Problem · Part 01</title>
<desc id="desc">A customer follows a hand-drawn route to a food delivery order bag. Episode number and title sit inside the center square profile crop.</desc>
<defs><style>${font('Excalifont','Excalifont-Regular.ttf')}${font('Caveat','Caveat-Medium.ttf')}${font('JetBrainsMono','JetBrainsMono-Regular.ttf')}
.paper{fill:${paper}}.ink{fill:${ink}}.sub{fill:${secondary}}.accent{fill:${accent}}
.main{font-family:Excalifont,sans-serif}.note{font-family:Caveat,cursive}.code{font-family:JetBrainsMono,monospace}
</style>
<filter id="paper-texture" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".75" numOctaves="3" result="noise"/><feColorMatrix in="noise" type="matrix" values=".33 .33 .33 0 0 .33 .33 .33 0 0 .33 .33 .33 0 0 0 0 0 .018 0" result="grain"/><feBlend in="SourceGraphic" in2="grain" mode="multiply"/></filter>
</defs>
<rect width="1080" height="1920" class="paper" filter="url(#paper-texture)"/>
<!-- Profile-grid safe region: y=420..1500. All key cover copy and the episode number stay inside it. -->
<g id="profile-crop-safe" data-safe-y="420" data-safe-height="1080">
  <text x="540" y="510" text-anchor="middle" class="code sub" font-size="20" letter-spacing="1.1">SYSTEM DESIGN  ·  FROM ZERO TO SCALE</text>
  <path id="episode-label-container" d="M 330 548 C 336 544 744 545 750 549 L 744 608 C 610 612 470 610 336 606 Z" fill="#FCE79B" stroke="${ink}" stroke-width="2.4" stroke-linejoin="round"/>
  <text id="episode-label" x="540" y="587" text-anchor="middle" class="main ink" font-size="30">SEASON 01 · PART 01</text>
  <text x="540" y="735" text-anchor="middle" class="main ink" font-size="78">System design</text>
  <text x="540" y="825" text-anchor="middle" class="main ink" font-size="78">starts with the</text>
  <text x="540" y="915" text-anchor="middle" class="main accent" font-size="82">user problem</text>
  <path d="M 338 935 Q 540 950 742 934" fill="none" stroke="${accent}" stroke-width="5" stroke-linecap="round"/>
  <text x="540" y="990" text-anchor="middle" class="note sub" font-size="37">Start with a food delivery order.</text>

  <g id="delivery-illustration" transform="translate(540 1285) scale(1.08) translate(-540 -1285)">
  <!-- Customer -> order bag -> delivery location. Hand-drawn food delivery cue. -->
  <path d="M 260 1248 C 380 1156 439 1194 512 1227 S 673 1284 800 1187" fill="none" stroke="${ink}" stroke-width="3.6" stroke-dasharray="4 13" stroke-linecap="round"/>
  <path d="M 785 1188 L 800 1180 L 797 1199" fill="none" stroke="${accent}" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>
  <!-- Customer -->
  <circle cx="246" cy="1195" r="28" fill="#A9D7F5" stroke="${ink}" stroke-width="3"/>
  <path d="M 194 1290 C 197 1246 216 1228 246 1228 C 276 1228 295 1246 298 1290 Z" fill="#D7C4F5" stroke="${ink}" stroke-width="3" stroke-linejoin="round"/>
  <path d="M 210 1294 L 282 1294" stroke="${ink}" stroke-width="3" stroke-linecap="round"/>
  <!-- Order bag with takeout handles and simple utensils -->
  <path d="M 445 1220 Q 445 1207 459 1207 L 621 1207 Q 635 1207 635 1220 L 620 1354 Q 619 1367 606 1367 L 474 1367 Q 461 1367 460 1354 Z" fill="#FCE79B" stroke="${ink}" stroke-width="3.3" stroke-linejoin="round"/>
  <path d="M 482 1213 C 485 1162 511 1145 540 1145 C 569 1145 595 1162 598 1213" fill="none" stroke="${ink}" stroke-width="4" stroke-linecap="round"/>
  <path d="M 512 1260 L 512 1320 M 505 1260 L 505 1275 M 519 1260 L 519 1275" stroke="${accent}" stroke-width="5" stroke-linecap="round"/>
  <path d="M 567 1259 C 581 1269 580 1287 569 1298 L 569 1320" fill="none" stroke="${ink}" stroke-width="4.6" stroke-linecap="round"/>
  <text x="540" y="1408" text-anchor="middle" class="main ink" font-size="22">ORDER</text>
  <!-- Delivery pin -->
  <path d="M 800 1118 C 761 1118 740 1147 740 1179 C 740 1224 800 1288 800 1288 C 800 1288 860 1224 860 1179 C 860 1147 839 1118 800 1118 Z" fill="#BDEBB0" stroke="${ink}" stroke-width="3.3" stroke-linejoin="round"/>
  <circle cx="800" cy="1178" r="19" fill="${paper}" stroke="${ink}" stroke-width="3"/>
  <path d="M 789 1178 L 797 1186 L 812 1168" fill="none" stroke="${accent}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>
  <text x="800" y="1332" text-anchor="middle" class="note sub" font-size="30">track the delivery</text>
  </g>
  <text x="540" y="1452" text-anchor="middle" class="code sub" font-size="19">ENGINEERING WHITEBOARD  ·  @ritik1842ba22a</text>
</g>
<text x="540" y="1840" text-anchor="middle" class="note sub" font-size="31">Requirements first. Technology choices after.</text>
</svg>`;
fs.mkdirSync(path.dirname(out),{recursive:true});fs.writeFileSync(out,svg);
console.log(`Saved self-contained cover source: ${out} (1080x1920)`);
