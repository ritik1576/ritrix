const React = require('react');
const { BrandTokens } = require('../theme');

/**
 * MarkerHighlightWipe:
 * Organic chisel-tip highlighter stroke wiping from left to right behind text.
 */
function MarkerHighlightWipe({
  x,
  y,
  width,
  height = 24,
  color = BrandTokens.pastelYellow,
  opacity = 0.72,
  progress = 1.0 // 0.0 to 1.0
}) {
  const safeProgress = Math.max(0, Math.min(1, progress));
  if (safeProgress <= 0) return null;

  const currentW = width * safeProgress;

  // Chisel tip polygon: top slightly shifted, soft rounded corners
  const p1 = `${x},${y + 4}`;
  const p2 = `${x + currentW - 3},${y}`;
  const p3 = `${x + currentW},${y + height - 2}`;
  const p4 = `${x + 2},${y + height}`;

  return React.createElement('polygon', {
    points: `${p1} ${p2} ${p3} ${p4}`,
    fill: color,
    fillOpacity: opacity * Math.min(1, safeProgress * 2),
    stroke: 'none'
  });
}

module.exports = { MarkerHighlightWipe };
