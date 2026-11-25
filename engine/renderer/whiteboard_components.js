const { TextLayoutEngine } = require('./text_layout_engine');

// Shared TextLayoutEngine instance loaded once with actual TTF font metrics
const textEngine = new TextLayoutEngine();

/**
 * Deterministic seeded PRNG (Mulberry32) so all shapes are 100% reproducible
 * across static SVGs and frame-based Remotion video compositions.
 */
function createRng(seed = 101) {
  let a = seed >>> 0;
  return function () {
    a |= 0;
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/**
 * Converts a closed loop of 2D points into a single C1-continuous closed SVG cubic Bezier path.
 * Eliminates disconnected corners and overlapping multi-stroke artifacts.
 */
function catmullRomClosedPath(points, tension = 1) {
  const n = points.length;
  if (n < 3) return '';
  let d = `M ${points[0].x.toFixed(2)} ${points[0].y.toFixed(2)} `;
  const factor = 6 * tension;

  for (let i = 0; i < n; i++) {
    const p0 = points[(i - 1 + n) % n];
    const p1 = points[i];
    const p2 = points[(i + 1) % n];
    const p3 = points[(i + 2) % n];

    const cp1x = p1.x + (p2.x - p0.x) / factor;
    const cp1y = p1.y + (p2.y - p0.y) / factor;
    const cp2x = p2.x - (p3.x - p1.x) / factor;
    const cp2y = p2.y - (p3.y - p1.y) / factor;

    d += `C ${cp1x.toFixed(2)} ${cp1y.toFixed(2)}, ${cp2x.toFixed(2)} ${cp2y.toFixed(2)}, ${p2.x.toFixed(2)} ${p2.y.toFixed(2)} `;
  }
  return d + 'Z';
}

/**
 * Converts an open list of 2D points into a smooth SVG cubic Bezier path.
 */
function catmullRomOpenPath(points) {
  const n = points.length;
  if (n < 2) return '';
  if (n === 2) {
    return `M ${points[0].x.toFixed(2)} ${points[0].y.toFixed(2)} L ${points[1].x.toFixed(2)} ${points[1].y.toFixed(2)}`;
  }
  let d = `M ${points[0].x.toFixed(2)} ${points[0].y.toFixed(2)} `;
  for (let i = 0; i < n - 1; i++) {
    const p0 = points[Math.max(0, i - 1)];
    const p1 = points[i];
    const p2 = points[i + 1];
    const p3 = points[Math.min(n - 1, i + 2)];

    const cp1x = p1.x + (p2.x - p0.x) / 6;
    const cp1y = p1.y + (p2.y - p0.y) / 6;
    const cp2x = p2.x - (p3.x - p1.x) / 6;
    const cp2y = p2.y - (p3.y - p1.y) / 6;

    d += `C ${cp1x.toFixed(2)} ${cp1y.toFixed(2)}, ${cp2x.toFixed(2)} ${cp2y.toFixed(2)}, ${p2.x.toFixed(2)} ${p2.y.toFixed(2)} `;
  }
  return d;
}

/**
 * Samples perimeter points + outward normals along a rounded rectangle clockwise.
 */
function sampleRoundedRectPerimeter(x, y, w, h, r, stepPx = 22) {
  const rad = Math.max(2, Math.min(r, w / 2, h / 2));
  const samples = [];

  const pushEdge = (x1, y1, x2, y2, nx, ny) => {
    const len = Math.hypot(x2 - x1, y2 - y1);
    const steps = Math.max(1, Math.round(len / stepPx));
    for (let i = 0; i < steps; i++) {
      const t = i / steps;
      samples.push({ x: x1 + (x2 - x1) * t, y: y1 + (y2 - y1) * t, nx, ny });
    }
  };

  const pushArc = (cx, cy, startAng, endAng) => {
    const arcLen = rad * Math.abs(endAng - startAng);
    const steps = Math.max(3, Math.round(arcLen / 10));
    for (let i = 0; i < steps; i++) {
      const a = startAng + (endAng - startAng) * (i / steps);
      const nx = Math.cos(a);
      const ny = Math.sin(a);
      samples.push({ x: cx + rad * nx, y: cy + rad * ny, nx, ny });
    }
  };

  // Top edge -> Top-right corner -> Right edge -> Bottom-right -> Bottom -> Bottom-left -> Left -> Top-left
  pushEdge(x + rad, y, x + w - rad, y, 0, -1);
  pushArc(x + w - rad, y + rad, -Math.PI / 2, 0);
  pushEdge(x + w, y + rad, x + w, y + h - rad, 1, 0);
  pushArc(x + w - rad, y + h - rad, 0, Math.PI / 2);
  pushEdge(x + w - rad, y + h, x + rad, y + h, 0, 1);
  pushArc(x + rad, y + h - rad, Math.PI / 2, Math.PI);
  pushEdge(x, y + h - rad, x, y + rad, -1, 0);
  pushArc(x + rad, y + rad, Math.PI, (3 * Math.PI) / 2);

  return samples;
}

/**
 * OrganicShape Component
 * Generates a single continuous, slightly irregular hand-drawn closed outline
 * using periodic harmonic perturbation + Catmull-Rom cubic Bezier closure.
 * Zero disconnected corners, zero overlapping border strokes.
 */
function createOrganicShape(x, y, w, h, r = 18, options = {}) {
  const {
    seed = 101,
    stroke = '#171717',
    strokeWidth = 2.8,
    fill = 'none',
    fillOpacity = 0.90,
    irregularity = 1.35, // subtle hand-drawn displacement in px
    dashed = false,
    dashArray = '10 7'
  } = options;

  const rng = createRng(seed);
  const rawSamples = sampleRoundedRectPerimeter(x, y, w, h, r, 24);
  const n = rawSamples.length;

  // Periodic harmonic phases ensure seamless C1 closure with zero seam/overlap
  const p2 = rng() * Math.PI * 2;
  const p3 = rng() * Math.PI * 2;
  const p5 = rng() * Math.PI * 2;
  const p7 = rng() * Math.PI * 2;

  const displaced = rawSamples.map((pt, idx) => {
    const theta = (2 * Math.PI * idx) / n;
    const offset = irregularity * (
      0.45 * Math.sin(2 * theta + p2) +
      0.30 * Math.sin(3 * theta + p3) +
      0.15 * Math.sin(5 * theta + p5) +
      0.10 * Math.sin(7 * theta + p7)
    );
    return {
      x: pt.x + pt.nx * offset,
      y: pt.y + pt.ny * offset
    };
  });

  const pathData = catmullRomClosedPath(displaced, 1.0);
  const fillAttr = fill !== 'none'
    ? `fill="${fill}" fill-opacity="${fillOpacity}"`
    : 'fill="none"';
  const strokeAttr = stroke !== 'none'
    ? `stroke="${stroke}" stroke-width="${strokeWidth}" stroke-linecap="round" stroke-linejoin="round"`
    : '';
  const dashAttr = dashed ? `stroke-dasharray="${dashArray}"` : '';

  return `<path d="${pathData}" ${fillAttr} ${strokeAttr} ${dashAttr} />`;
}

/**
 * MarkerHighlight Component
 * Generates an organic chisel-tip highlighter polygon with slightly uneven edges
 * and translucent pastel fill. Avoids pill-shaped capsules.
 */
function createMarkerHighlight(x, y, w, options = {}) {
  const {
    seed = 301,
    color = '#FCE79B',
    height = 28,
    opacity = 0.72,
    skew = 5.5
  } = options;

  const rng = createRng(seed);
  const segs = Math.max(5, Math.round(w / 28));
  const topPts = [];
  const botPts = [];

  // Subtle hand-arc and uneven top/bottom edges
  const arcSign = rng() > 0.5 ? 1 : -1;
  const arcAmp = 1.4;

  for (let i = 0; i <= segs; i++) {
    const t = i / segs;
    const px = x + t * w;
    const arc = arcSign * arcAmp * Math.sin(Math.PI * t);
    const jitterTop = (rng() - 0.5) * 2.2;
    const jitterBot = (rng() - 0.5) * 2.2;

    topPts.push({ x: px + skew * 0.55, y: y + arc + jitterTop });
    botPts.push({ x: px - skew * 0.55, y: y + height + arc + jitterBot });
  }

  // Build closed organic chisel-tip polygon
  // Start top-left -> along top -> right chisel bevel -> reverse along bottom -> left chisel bevel
  let d = `M ${topPts[0].x.toFixed(2)} ${topPts[0].y.toFixed(2)} `;
  for (let i = 1; i < topPts.length; i++) {
    const prev = topPts[i - 1];
    const curr = topPts[i];
    const mx = (prev.x + curr.x) / 2;
    const my = (prev.y + curr.y) / 2;
    d += `Q ${prev.x.toFixed(2)} ${prev.y.toFixed(2)}, ${mx.toFixed(2)} ${my.toFixed(2)} `;
  }
  const topEnd = topPts[topPts.length - 1];
  const botEnd = botPts[botPts.length - 1];
  d += `L ${topEnd.x.toFixed(2)} ${topEnd.y.toFixed(2)} `;
  // Slightly soft chisel right edge
  d += `Q ${(topEnd.x + 1.5).toFixed(2)} ${(y + height * 0.45).toFixed(2)}, ${botEnd.x.toFixed(2)} ${botEnd.y.toFixed(2)} `;

  for (let i = botPts.length - 2; i >= 0; i--) {
    const prev = botPts[i + 1];
    const curr = botPts[i];
    const mx = (prev.x + curr.x) / 2;
    const my = (prev.y + curr.y) / 2;
    d += `Q ${prev.x.toFixed(2)} ${prev.y.toFixed(2)}, ${mx.toFixed(2)} ${my.toFixed(2)} `;
  }
  const botStart = botPts[0];
  const topStart = topPts[0];
  d += `L ${botStart.x.toFixed(2)} ${botStart.y.toFixed(2)} `;
  // Slightly soft chisel left edge
  d += `Q ${(topStart.x - 1.5).toFixed(2)} ${(y + height * 0.55).toFixed(2)}, ${topStart.x.toFixed(2)} ${topStart.y.toFixed(2)} Z`;

  return `<path d="${d}" fill="${color}" fill-opacity="${opacity}" />`;
}

/**
 * Hand-drawn arrow with smooth organic curve and open-chevron sketched head.
 * Supports solid or dashed connectors (for async / cache-population paths).
 */
function createHandwrittenArrow(x1, y1, x2, y2, options = {}) {
  const {
    seed = 201,
    stroke = '#171717',
    strokeWidth = 2.6,
    curveOffset = 0,
    dashed = false,
    headLen = 13
  } = options;

  const rng = createRng(seed);
  const dx = x2 - x1;
  const dy = y2 - y1;
  const len = Math.hypot(dx, dy) || 1;
  // Normal perpendicular to direction
  const nx = -dy / len;
  const ny = dx / len;

  const steps = Math.max(3, Math.round(len / 35));
  const pts = [];
  for (let i = 0; i <= steps; i++) {
    const t = i / steps;
    const bow = Math.sin(Math.PI * t) * curveOffset;
    const wobble = (i === 0 || i === steps) ? 0 : (rng() - 0.5) * 1.4;
    pts.push({
      x: x1 + dx * t + nx * (bow + wobble),
      y: y1 + dy * t + ny * (bow + wobble)
    });
  }

  const stemPath = catmullRomOpenPath(pts);

  // Tangent near end for accurate arrowhead angle
  const pPrev = pts[pts.length - 2];
  const angle = Math.atan2(y2 - pPrev.y, x2 - pPrev.x);
  const spread = 0.46;
  const h1x = x2 - headLen * Math.cos(angle - spread) + (rng() - 0.5) * 1.0;
  const h1y = y2 - headLen * Math.sin(angle - spread) + (rng() - 0.5) * 1.0;
  const h2x = x2 - headLen * Math.cos(angle + spread) + (rng() - 0.5) * 1.0;
  const h2y = y2 - headLen * Math.sin(angle + spread) + (rng() - 0.5) * 1.0;

  const headPath = `M ${h1x.toFixed(2)} ${h1y.toFixed(2)} L ${x2.toFixed(2)} ${y2.toFixed(2)} L ${h2x.toFixed(2)} ${h2y.toFixed(2)}`;
  const dashAttr = dashed ? 'stroke-dasharray="8 6"' : '';

  return `<path d="${stemPath}" stroke="${stroke}" stroke-width="${strokeWidth}" ${dashAttr} fill="none" stroke-linecap="round" />` +
         `<path d="${headPath}" stroke="${stroke}" stroke-width="${strokeWidth}" fill="none" stroke-linecap="round" stroke-linejoin="round" />`;
}

/**
 * Hand-drawn orange-red underline with gentle organic sag and slight waviness.
 */
function createHandUnderline(x1, y1, x2, y2, options = {}) {
  const {
    seed = 401,
    color = '#D64B32',
    strokeWidth = 4.4,
    sag = 4.0
  } = options;

  const rng = createRng(seed);
  const steps = Math.max(4, Math.round(Math.abs(x2 - x1) / 55));
  const pts = [];
  for (let i = 0; i <= steps; i++) {
    const t = i / steps;
    const px = x1 + (x2 - x1) * t;
    const py = y1 + (y2 - y1) * t + Math.sin(Math.PI * t) * sag + (i === 0 || i === steps ? 0 : (rng() - 0.5) * 1.3);
    pts.push({ x: px, y: py });
  }
  return `<path d="${catmullRomOpenPath(pts)}" stroke="${color}" stroke-width="${strokeWidth}" fill="none" stroke-linecap="round" />`;
}

/**
 * Organic hand-drawn line (e.g. comparison divider or footer rule).
 */
function createHandLine(x1, y1, x2, y2, options = {}) {
  const { seed = 451, stroke = '#171717', strokeWidth = 2.2, wobble = 1.2 } = options;
  const rng = createRng(seed);
  const dx = x2 - x1;
  const dy = y2 - y1;
  const len = Math.hypot(dx, dy) || 1;
  const nx = -dy / len;
  const ny = dx / len;
  const steps = Math.max(3, Math.round(len / 45));
  const pts = [];
  for (let i = 0; i <= steps; i++) {
    const t = i / steps;
    const w = (i === 0 || i === steps) ? 0 : (rng() - 0.5) * wobble;
    pts.push({ x: x1 + dx * t + nx * w, y: y1 + dy * t + ny * w });
  }
  return `<path d="${catmullRomOpenPath(pts)}" stroke="${stroke}" stroke-width="${strokeWidth}" fill="none" stroke-linecap="round" />`;
}

/**
 * Curved pointer arrow for annotations.
 */
function createCurvedPointer(startX, startY, endX, endY, bendX, bendY, options = {}) {
  const { seed = 501, color = '#787872', strokeWidth = 2.2, headLen = 10 } = options;
  const rng = createRng(seed);
  const mx = bendX + (rng() - 0.5) * 1.5;
  const my = bendY + (rng() - 0.5) * 1.5;
  const stemPath = `M ${startX.toFixed(2)} ${startY.toFixed(2)} Q ${mx.toFixed(2)} ${my.toFixed(2)} ${endX.toFixed(2)} ${endY.toFixed(2)}`;

  const angle = Math.atan2(endY - my, endX - mx);
  const h1x = endX - headLen * Math.cos(angle - 0.46);
  const h1y = endY - headLen * Math.sin(angle - 0.46);
  const h2x = endX - headLen * Math.cos(angle + 0.46);
  const h2y = endY - headLen * Math.sin(angle + 0.46);

  return `<path d="${stemPath}" stroke="${color}" stroke-width="${strokeWidth}" fill="none" stroke-linecap="round" />` +
         `<path d="M ${h1x.toFixed(2)} ${h1y.toFixed(2)} L ${endX.toFixed(2)} ${endY.toFixed(2)} L ${h2x.toFixed(2)} ${h2y.toFixed(2)}" stroke="${color}" stroke-width="${strokeWidth}" fill="none" stroke-linecap="round" stroke-linejoin="round" />`;
}

/**
 * Triple accent marks (\ | /)
 */
function createAccentBurst(cx, cy, options = {}) {
  const { color = '#D64B32', strokeWidth = 2.8, len = 17, seed = 601 } = options;
  return (
    createHandLine(cx - 13, cy - len + 3, cx - 5, cy, { stroke, strokeWidth, wobble: 0.6, seed }) +
    createHandLine(cx, cy - len, cx, cy + 2, { stroke, strokeWidth, wobble: 0.6, seed: seed + 1 }) +
    createHandLine(cx + 13, cy - len + 3, cx + 5, cy, { stroke, strokeWidth, wobble: 0.6, seed: seed + 2 })
  ).replace(/stroke="undefined"/g, `stroke="${color}"`);
}

function createAccentBurstColored(cx, cy, options = {}) {
  const { color = '#D64B32', strokeWidth = 2.8, len = 17, seed = 601 } = options;
  return (
    createHandLine(cx - 13, cy - len + 3, cx - 5, cy, { stroke: color, strokeWidth, wobble: 0.6, seed }) +
    createHandLine(cx, cy - len, cx, cy + 2, { stroke: color, strokeWidth, wobble: 0.6, seed: seed + 1 }) +
    createHandLine(cx + 13, cy - len + 3, cx + 5, cy, { stroke: color, strokeWidth, wobble: 0.6, seed: seed + 2 })
  );
}

/**
 * Side accent marks (3 horizontal-ish emphasis strokes)
 */
function createSideAccent(cx, cy, isLeft = true, seed = 701) {
  const dir = isLeft ? -1 : 1;
  const color = '#D64B32';
  const sw = 2.8;
  return (
    createHandLine(cx + dir * 6, cy - 11, cx + dir * 21, cy - 15, { stroke: color, strokeWidth: sw, wobble: 0.5, seed }) +
    createHandLine(cx + dir * 6, cy, cx + dir * 23, cy, { stroke: color, strokeWidth: sw, wobble: 0.5, seed: seed + 1 }) +
    createHandLine(cx + dir * 6, cy + 11, cx + dir * 21, cy + 15, { stroke: color, strokeWidth: sw, wobble: 0.5, seed: seed + 2 })
  );
}

/**
 * Reusable Auto-Sizing Text Box Component
 * Measures real TTF metrics, wraps text, sizes container height automatically,
 * and registers both container & text elements directly into LayoutValidator.
 */
function createAutoTextBox(x, y, items, options = {}) {
  const {
    id = 'text-box',
    fixedWidth = null,
    maxWidth = null,
    minWidth = 0,
    minHeight = 0,
    paddingX = 24,
    paddingY = 18,
    fontSize = 26,
    fontFamily = 'Excalifont',
    lineHeight = 1.28,
    letterSpacing = 0,
    align = 'center', // 'center' or 'left'
    radius = 18,
    fill = 'none',
    fillOpacity = 0.90,
    stroke = '#171717',
    strokeWidth = 2.6,
    dashed = false,
    textColor = '#171717',
    seed = 101,
    validator = null
  } = options;

  const layout = textEngine.layoutBlock(items, {
    fontSize,
    fontFamily,
    letterSpacing,
    lineHeight,
    paddingX,
    paddingY,
    fixedWidth,
    maxWidth,
    minWidth,
    minHeight
  });

  const w = layout.boxWidth;
  const h = layout.boxHeight;
  const boxSvg = createOrganicShape(x, y, w, h, radius, {
    seed,
    stroke,
    strokeWidth,
    fill,
    fillOpacity,
    dashed
  });

  const fontClass = fontFamily === 'Caveat' ? 'font-note' : (fontFamily === 'JetBrainsMono' ? 'font-code' : 'font-main');
  const textAnchor = align === 'center' ? 'middle' : 'start';
  const textX = align === 'center' ? x + w / 2 : x + paddingX;

  const linesSvg = layout.lines.map(l => {
    const lsAttr = letterSpacing ? ` letter-spacing="${letterSpacing}"` : '';
    return `<text x="${textX.toFixed(1)}" y="${(y + l.baselineOffset).toFixed(1)}" text-anchor="${textAnchor}" class="${fontClass}" fill="${textColor}" font-size="${fontSize}"${lsAttr}>${escapeXml(l.text)}</text>`;
  }).join('\n    ');

  if (validator) {
    validator.registerBox({
      id,
      bbox: { x, y, width: w, height: h },
      layout,
      paddingX,
      paddingY,
      type: options.elementType || 'node'
    });
  }

  return {
    svg: `<g id="${id}">\n    ${boxSvg}\n    ${linesSvg}\n  </g>`,
    bbox: { x, y, width: w, height: h },
    layout
  };
}

function escapeXml(s) {
  return String(s)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

/**
 * Comprehensive Layout Validator
 * Enforces safe margins, real-metric text overflow, container padding,
 * header/badge clearance, and pairwise collision detection.
 */
class LayoutValidator {
  constructor(canvasWidth = 1080, canvasHeight = 1350, minSafeMargin = 60) {
    this.canvasWidth = canvasWidth;
    this.canvasHeight = canvasHeight;
    this.minSafeMargin = minSafeMargin;
    this.elements = [];
    this.containers = [];
    this.connectors = [];
    this.headerRefs = {};
  }

  registerElement(id, bbox, type = 'node', opts = {}) {
    this.elements.push({ id, bbox, type, parentId: opts.parentId || null, allowOverlapWith: opts.allowOverlapWith || [] });
  }

  /**
   * Registers an arrow/pointer path curve (sampled along quadratic bow) so the validator
   * catches any arrow stem crossing through labels or text.
   */
  registerConnector(id, x1, y1, x2, y2, curveOffset = 0, clearance = 4, associatedLabel = null) {
    const dx = x2 - x1;
    const dy = y2 - y1;
    const len = Math.hypot(dx, dy) || 1;
    const nx = -dy / len;
    const ny = dx / len;
    const samples = [];
    const N = 12;
    for (let i = 0; i <= N; i++) {
      const t = i / N;
      const bow = Math.sin(Math.PI * t) * curveOffset;
      samples.push({ x: x1 + dx * t + nx * bow, y: y1 + dy * t + ny * bow });
    }
    this.connectors.push({ id, samples, clearance, associatedLabel });
  }

  registerText(id, x, baselineY, text, options = {}) {
    const {
      fontSize = 26,
      fontFamily = 'Excalifont',
      letterSpacing = 0,
      align = 'left',
      type = 'text',
      parentId = null,
      allowOverlapWith = []
    } = options;
    const m = textEngine.measureText(text, { fontSize, fontFamily, letterSpacing });
    const leftX = align === 'center' ? x - m.width / 2 : (align === 'right' ? x - m.width : x);
    const bbox = {
      x: leftX,
      y: baselineY - m.ascent,
      width: m.width,
      height: m.height
    };
    this.elements.push({ id, bbox, type, parentId, allowOverlapWith, textMetrics: m });
    return bbox;
  }

  registerBox({ id, bbox, layout, paddingX, paddingY, type = 'node' }) {
    this.elements.push({ id, bbox, type, parentId: null, allowOverlapWith: [] });
    this.containers.push({ id, bbox, layout, paddingX, paddingY });
  }

  registerHeaderSpacing({ badgeBbox, headlineBbox, underlineBbox, subtitleBbox }) {
    this.headerRefs = { badgeBbox, headlineBbox, underlineBbox, subtitleBbox };
  }

  validate(options = {}) {
    const { minContainerPaddingX = 18, minContainerPaddingY = 10, minBadgeHeadingGap = 18 } = options;
    const critical = [];
    const warnings = [];

    // 1. Canvas Safe Margins Check
    for (const el of this.elements) {
      const { id, bbox } = el;
      const leftOk = bbox.x >= this.minSafeMargin;
      const rightOk = (bbox.x + bbox.width) <= (this.canvasWidth - this.minSafeMargin);
      const topOk = bbox.y >= this.minSafeMargin;
      const bottomOk = (bbox.y + bbox.height) <= (this.canvasHeight - this.minSafeMargin);
      if (!leftOk || !rightOk || !topOk || !bottomOk) {
        critical.push({
          rule: 'SAFE_MARGIN',
          id,
          bbox,
          message: `'${id}' violates >=${this.minSafeMargin}px safe margin: [x:${bbox.x.toFixed(1)}, y:${bbox.y.toFixed(1)}, r:${(bbox.x + bbox.width).toFixed(1)}, b:${(bbox.y + bbox.height).toFixed(1)}]`
        });
      }
    }

    // 2. Container Text Overflow & Internal Padding Check (using true TTF metrics + 1.5% browser tolerance)
    for (const c of this.containers) {
      const actualPadX = (c.bbox.width - c.layout.maxLineWidth * 1.015) / 2;
      const actualPadY = (c.bbox.height - c.layout.contentHeight) / 2;

      if (c.layout.maxLineWidth * 1.015 > c.bbox.width - 2 * minContainerPaddingX + 0.5) {
        critical.push({
          rule: 'TEXT_OVERFLOW_X',
          id: c.id,
          message: `Container '${c.id}' overflows horizontally or violates ${minContainerPaddingX}px padding (text width ${(c.layout.maxLineWidth * 1.015).toFixed(1)}px in box ${c.bbox.width}px; actual padX ${actualPadX.toFixed(1)}px).`
        });
      }
      if (c.layout.contentHeight > c.bbox.height - 2 * minContainerPaddingY + 0.5) {
        critical.push({
          rule: 'TEXT_OVERFLOW_Y',
          id: c.id,
          message: `Container '${c.id}' overflows vertically or violates ${minContainerPaddingY}px padding (content height ${c.layout.contentHeight.toFixed(1)}px in box ${c.bbox.height}px; actual padY ${actualPadY.toFixed(1)}px).`
        });
      }
    }

    // 3. Heading & Category Badge Spacing Check
    if (this.headerRefs.badgeBbox && this.headerRefs.headlineBbox) {
      const gap = this.headerRefs.headlineBbox.y - (this.headerRefs.badgeBbox.y + this.headerRefs.badgeBbox.height);
      if (gap < minBadgeHeadingGap) {
        critical.push({
          rule: 'HEADER_SPACING',
          id: 'badge-headline-gap',
          message: `Headline gap below category badge (${gap.toFixed(1)}px) is less than ${minBadgeHeadingGap}px.`
        });
      }
    }
    if (this.headerRefs.underlineBbox && this.headerRefs.subtitleBbox) {
      const gap = this.headerRefs.subtitleBbox.y - (this.headerRefs.underlineBbox.y + this.headerRefs.underlineBbox.height);
      if (gap < 8) {
        critical.push({
          rule: 'HEADER_SPACING',
          id: 'underline-subtitle-gap',
          message: `Subtitle overlaps or crowds headline underline (gap: ${gap.toFixed(1)}px).`
        });
      }
    }

    // 4. Pairwise Element Collision Check
    for (let i = 0; i < this.elements.length; i++) {
      for (let j = i + 1; j < this.elements.length; j++) {
        const a = this.elements[i];
        const b = this.elements[j];
        if (a.parentId === b.id || b.parentId === a.id) continue;
        if (a.allowOverlapWith.includes(b.id) || b.allowOverlapWith.includes(a.id)) continue;
        // Highlights are intended behind their own label
        if ((a.type === 'highlight' && b.type === 'highlight-text') ||
            (b.type === 'highlight' && a.type === 'highlight-text')) continue;

        if (this._intersects(a.bbox, b.bbox)) {
          critical.push({
            rule: 'ELEMENT_COLLISION',
            elements: [a.id, b.id],
            message: `Unintended collision between '${a.id}' (${a.type}) and '${b.id}' (${b.type}).`
          });
        }
      }
    }

    // 5. Connector vs Text/Label Collision Check
    const labelTypes = new Set(['edge-label', 'annotation', 'highlight-text', 'text', 'headline', 'subtitle']);
    for (const conn of this.connectors) {
      for (const el of this.elements) {
        if (!labelTypes.has(el.type)) continue;
        // If an edge-label is explicitly associated with this connector, skip self-collision check
        if (conn.associatedLabel === el.id) continue;
        const paddedBox = {
          x: el.bbox.x - conn.clearance,
          y: el.bbox.y - conn.clearance,
          width: el.bbox.width + 2 * conn.clearance,
          height: el.bbox.height + 2 * conn.clearance
        };
        if (this._polylineIntersectsBox(conn.samples, paddedBox)) {
          critical.push({
            rule: 'CONNECTOR_COLLISION',
            elements: [conn.id, el.id],
            message: `Connector '${conn.id}' crosses or crowds label '${el.id}'.`
          });
        }
      }
    }

    return {
      valid: critical.length === 0,
      checkedElements: this.elements.length,
      checkedContainers: this.containers.length,
      checkedConnectors: this.connectors.length,
      criticalViolations: critical,
      warnings
    };
  }

  assertValid(options = {}) {
    const report = this.validate(options);
    if (!report.valid) {
      throw new Error(`Layout validation failed with ${report.criticalViolations.length} critical violation(s):\n` +
        report.criticalViolations.map(v => ` - [${v.rule}] ${v.message}`).join('\n'));
    }
    return report;
  }

  _polylineIntersectsBox(pts, box) {
    for (let i = 0; i < pts.length - 1; i++) {
      if (this._segmentIntersectsBox(pts[i], pts[i + 1], box)) return true;
    }
    return false;
  }

  _segmentIntersectsBox(p1, p2, box) {
    let t0 = 0;
    let t1 = 1;
    const dx = p2.x - p1.x;
    const dy = p2.y - p1.y;
    const checks = [
      [-dx, p1.x - box.x],
      [dx, box.x + box.width - p1.x],
      [-dy, p1.y - box.y],
      [dy, box.y + box.height - p1.y]
    ];
    for (const [p, q] of checks) {
      if (Math.abs(p) < 1e-8) {
        if (q < 0) return false;
      } else {
        const r = q / p;
        if (p < 0) {
          if (r > t1) return false;
          if (r > t0) t0 = r;
        } else {
          if (r < t0) return false;
          if (r < t1) t1 = r;
        }
      }
    }
    return t0 <= t1;
  }

  _intersects(b1, b2) {
    return !(b2.x >= b1.x + b1.width ||
             b2.x + b2.width <= b1.x ||
             b2.y >= b1.y + b1.height ||
             b2.y + b2.height <= b1.y);
  }
}

module.exports = {
  textEngine,
  createOrganicShape,
  createOrganicBox: createOrganicShape, // backward-compatible alias
  createMarkerHighlight,
  createHandwrittenArrow,
  createHandUnderline,
  createHandLine,
  createCurvedPointer,
  createAccentBurst: createAccentBurstColored,
  createSideAccent,
  createAutoTextBox,
  LayoutValidator,
  escapeXml
};
