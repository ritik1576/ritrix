#!/usr/bin/env node
// Rasterize self-contained Episode SVG assets with local Chrome. This script
// never reaches the network and refuses external font/image dependencies.
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawnSync } = require('child_process');
const { pathToFileURL } = require('url');

const root = path.resolve(__dirname, '../..');
const pkg = path.resolve(process.argv[2] || 'export/content/system-design-s01e01');
const chrome = process.env.CHROME_BIN || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const coverOnly = process.argv.includes('--cover-only');
let assets = [
  ['assets/reel_cover.svg', 'assets/reel_cover.png', 1080, 1920],
  ['production/instagram_reel_cover.svg', 'production/instagram_reel_cover.png', 1080, 1920],
  ['production/linkedin/episode01_requirements_before_architecture.svg', 'production/linkedin/episode01_requirements_before_architecture.png', 1080, 1350],
];
for (let i = 1; i <= 6; i++) assets.push([
  `production/visual_preview/scene_${String(i).padStart(2, '0')}.svg`,
  `production/visual_preview/scene_${String(i).padStart(2, '0')}.png`, 1080, 1920,
]);
if (coverOnly) assets=assets.slice(0,2);
const platform = JSON.parse(fs.readFileSync(path.join(pkg, 'platform_assets.json'), 'utf8'));
const selected = coverOnly ? [] : (platform.linkedin?.productionSelection?.selectedFormats || []);
if (selected.includes('pdf_carousel')) {
  const slides = platform.linkedin?.formats?.pdf_carousel?.slides || [];
  if (!slides.length) throw new Error('LinkedIn PDF carousel selected but slides are empty.');
  slides.forEach((slide, i) => {
    if (!slide.sourceSvg) throw new Error(`Carousel slide ${i + 1} needs a package-relative sourceSvg.`);
    assets.push([slide.sourceSvg, `production/linkedin/carousel_page_${String(i + 1).padStart(2, '0')}.png`, 1080, 1350]);
  });
}
function dimensions(png) {
  const b = fs.readFileSync(png);
  if (b.toString('hex', 0, 8) !== '89504e470d0a1a0a') throw new Error(`Not a PNG: ${png}`);
  return [b.readUInt32BE(16), b.readUInt32BE(20)];
}
function validateInChrome(svgPath, width, height, profile) {
  const svg = fs.readFileSync(svgPath, 'utf8');
  const tempHtml = path.join(profile, 'check.html');
  const checker = `<script>
    document.fonts.ready.then(() => {
      const root = document.querySelector('svg');
      const text = [...root.querySelectorAll('text')].map(node => { const r=node.getBBox(); return {x:r.x,y:r.y,w:r.width,h:r.height}; });
      const bounds=node=>{const r=node.getBBox();return {x:r.x,y:r.y,w:r.width,h:r.height};};
      const coverContainer=root.querySelector('#episode-label-container');
      const coverText=root.querySelector('#episode-label');
      const result={fonts:{Excalifont:document.fonts.check('30px Excalifont'),Caveat:document.fonts.check('30px Caveat'),JetBrainsMono:document.fonts.check('20px JetBrainsMono')},text,
        coverEpisodeLabel:coverContainer&&coverText?{container:bounds(coverContainer),text:bounds(coverText)}:null};
      const bytes=new TextEncoder().encode(JSON.stringify(result));let binary='';for(const byte of bytes)binary+=String.fromCharCode(byte);
      document.documentElement.setAttribute('data-svg-validation',btoa(binary));
    });
  </script>`;
  fs.writeFileSync(tempHtml, `<!doctype html><html><head><meta charset="utf-8"><style>html,body{margin:0;width:${width}px;height:${height}px;overflow:hidden}svg{width:${width}px;height:${height}px;display:block}</style></head><body>${svg}${checker}</body></html>`);
  const result = spawnSync(chrome, [
    '--headless', '--disable-gpu', '--no-sandbox', '--dump-dom', '--virtual-time-budget=1500',
    `--window-size=${width},${height}`, `--user-data-dir=${path.join(profile, 'font-check-profile')}`, pathToFileURL(tempHtml).href,
  ], { encoding: 'utf8', timeout: 60000 });
  if (result.error || result.status !== 0) throw new Error(`Chrome font/bounds check failed for ${svgPath}: ${result.error || result.stderr}`);
  const encoded = result.stdout.match(/data-svg-validation="([^"]+)"/);
  if (!encoded) throw new Error(`Chrome did not return font/bounds metadata for ${svgPath}`);
  const report = JSON.parse(Buffer.from(encoded[1], 'base64').toString('utf8'));
  for (const [font, loaded] of Object.entries(report.fonts)) if (!loaded) throw new Error(`${font} did not load in ${svgPath}`);
  for (const box of report.text) {
    if (box.x < -1 || box.y < -1 || box.x + box.w > width + 1 || box.y + box.h > height + 1) throw new Error(`Text extends beyond SVG canvas in ${svgPath}`);
  }
  if (svgPath.endsWith('reel_cover.svg')) {
    const safeGroup = svg.match(/<g id="profile-crop-safe"[^>]*>([\s\S]*?)<\/g>/);
    const safeYs = safeGroup ? [...safeGroup[1].matchAll(/<text[^>]* y="(\d+)"/g)].map(m => Number(m[1])) : [];
    if (!safeYs.length || safeYs.some(y => y < 420 || y > 1500)) throw new Error(`Cover copy is outside the profile grid safe zone: ${svgPath}`);
    const label=report.coverEpisodeLabel;
    if (!label || label.text.x < label.container.x+8 || label.text.x+label.text.w > label.container.x+label.container.w-8 || label.text.y < label.container.y || label.text.y+label.text.h > label.container.y+label.container.h) throw new Error(`Episode label does not fit its yellow container: ${svgPath}`);
  }
}
for (const [svgRel, pngRel, width, height] of assets) {
  const svgPath = path.join(pkg, svgRel), pngPath = path.join(pkg, pngRel);
  const svg = fs.readFileSync(svgPath, 'utf8');
  if (!new RegExp(`viewBox=["']0 0 ${width} ${height}["']`).test(svg)) throw new Error(`Unexpected canvas in ${svgRel}`);
  if (!svg.includes('@font-face') || !svg.includes('data:font/ttf;base64,')) throw new Error(`Fonts are not embedded in ${svgRel}`);
  if (/(?:href|src)=["']https?:\/\//i.test(svg)) throw new Error(`External reference in ${svgRel}`);
  fs.mkdirSync(path.dirname(pngPath), { recursive: true });
  const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'episode-svg-chrome-'));
  const result = spawnSync(chrome, [
    '--headless', '--disable-gpu', '--no-sandbox', '--hide-scrollbars',
    '--run-all-compositor-stages-before-draw', '--virtual-time-budget=1500', `--window-size=${width},${height}`,
    `--user-data-dir=${profile}`, `--screenshot=${pngPath}`, pathToFileURL(svgPath).href,
  ], { encoding: 'utf8', timeout: 60000 });
  if (result.error || result.status !== 0) throw new Error(`Chrome failed for ${svgRel}: ${result.error || result.stderr}`);
  validateInChrome(svgPath, width, height, profile);
  const [actualWidth, actualHeight] = dimensions(pngPath);
  if (actualWidth !== width || actualHeight !== height) throw new Error(`${pngRel}: expected ${width}x${height}, got ${actualWidth}x${actualHeight}`);
  fs.rmSync(profile, { recursive: true, force: true });
  console.log(`${pngRel}: ${actualWidth}x${actualHeight}`);
}
