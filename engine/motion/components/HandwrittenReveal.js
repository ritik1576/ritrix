const React = require('react');
const { BrandTokens } = require('../theme');

/**
 * HandwrittenReveal:
 * Animates text or strokes appearing via progressive clipping / stroke-dashoffset.
 * Guarantees zero text jumping.
 */
function HandwrittenReveal({
  text,
  x,
  y,
  fontSize = 32,
  fontFamily = 'Excalifont',
  color = BrandTokens.ink,
  align = 'start',
  progress = 1.0, // 0.0 to 1.0
  clipId
}) {
  const fontClass = fontFamily === 'Caveat' ? 'font-note' : (fontFamily === 'JetBrainsMono' ? 'font-code' : 'font-main');
  const anchor = align === 'center' ? 'middle' : (align === 'right' ? 'end' : 'start');
  const safeProgress = Math.max(0, Math.min(1, progress));

  if (safeProgress <= 0) return null;

  // Measure text approximately for clip mask width
  const approxWidth = text.length * fontSize * 0.58;
  const clipWidth = approxWidth * safeProgress;
  const currentClipId = clipId || `clip-${text.replace(/[^a-zA-Z0-9]/g, '')}-${Math.round(x)}`;

  return React.createElement('g', { key: `hw-${text}` }, [
    React.createElement('defs', { key: 'def' }, [
      React.createElement('clipPath', { id: currentClipId, key: 'cp' }, [
        React.createElement('rect', {
          x: align === 'center' ? x - approxWidth / 2 : (align === 'right' ? x - approxWidth : x),
          y: y - fontSize * 1.1,
          width: clipWidth,
          height: fontSize * 1.4
        })
      ])
    ]),
    React.createElement('text', {
      key: 'txt',
      x,
      y,
      textAnchor: anchor,
      fontSize,
      fontFamily: BrandTokens.fonts[fontFamily === 'Caveat' ? 'notes' : (fontFamily === 'JetBrainsMono' ? 'code' : 'main')],
      fill: color,
      clipPath: `url(#${currentClipId})`
    }, text)
  ]);
}

/**
 * AnimatedUnderline:
 * Hand-drawn accent underline drawing from left to right.
 */
function AnimatedUnderline({
  x1,
  y1,
  x2,
  y2,
  stroke = BrandTokens.accent,
  strokeWidth = 4.2,
  sag = 3.5,
  progress = 1.0
}) {
  const safeProgress = Math.max(0, Math.min(1, progress));
  if (safeProgress <= 0) return null;

  const currentX2 = x1 + (x2 - x1) * safeProgress;
  const currentY2 = y1 + (y2 - y1) * safeProgress;
  const midX = (x1 + currentX2) / 2;
  const midY = (y1 + currentY2) / 2 + sag * safeProgress;

  const d = `M ${x1} ${y1} Q ${midX} ${midY} ${currentX2} ${currentY2}`;

  return React.createElement('path', {
    d,
    fill: 'none',
    stroke,
    strokeWidth,
    strokeLinecap: 'round'
  });
}

module.exports = { HandwrittenReveal, AnimatedUnderline };
