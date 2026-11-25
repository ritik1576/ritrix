const React = require('react');
const { BrandTokens } = require('../theme');
const { createOrganicShape } = require('../../renderer/whiteboard_components');

/**
 * OrganicShapeDraw:
 * Draws an organic hand-drawn node box with progressive outline drawing
 * followed by soft translucent pastel fill fade-in.
 */
function OrganicShapeDraw({
  x,
  y,
  width,
  height,
  radius = 18,
  fill = BrandTokens.pastelBlue,
  stroke = BrandTokens.ink,
  strokeWidth = 2.8,
  dashed = false,
  seed = 42,
  progress = 1.0, // 0.0 to 1.0
  children
}) {
  const safeProgress = Math.max(0, Math.min(1, progress));
  if (safeProgress <= 0) return null;

  // Static shape path generator from whiteboard_components
  const rawSvg = createOrganicShape(x, y, width, height, radius, {
    fill,
    stroke,
    strokeWidth,
    dashed,
    seed
  });

  // Extract path 'd' attribute
  const dMatch = rawSvg.match(/d="([^"]+)"/);
  const pathD = dMatch ? dMatch[1] : `M ${x} ${y} h ${width} v ${height} h -${width} Z`;

  // Perimeter approximation for stroke-dasharray
  const perimeter = 2 * (width + height);
  const strokeDashoffset = perimeter * (1 - safeProgress);
  const fillOpacity = Math.max(0, (safeProgress - 0.4) / 0.6) * 0.92;

  return React.createElement('g', { key: `shape-${x}-${y}` }, [
    // Fill path (fades in once outline is partly drawn)
    React.createElement('path', {
      key: 'fill',
      d: pathD,
      fill,
      fillOpacity,
      stroke: 'none'
    }),
    // Outline path (draws progressively)
    React.createElement('path', {
      key: 'outline',
      d: pathD,
      fill: 'none',
      stroke,
      strokeWidth,
      strokeLinecap: 'round',
      strokeLinejoin: 'round',
      strokeDasharray: dashed ? '8 5' : perimeter,
      strokeDashoffset: dashed ? 0 : strokeDashoffset,
      opacity: safeProgress > 0.05 ? 1 : 0
    }),
    // Children (labels/text inside the shape, fade in when shape is mostly drawn)
    safeProgress > 0.6 && React.createElement('g', {
      key: 'children',
      opacity: (safeProgress - 0.6) / 0.4
    }, children)
  ]);
}

module.exports = { OrganicShapeDraw };
