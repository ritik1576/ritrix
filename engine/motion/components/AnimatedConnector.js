const React = require('react');
const { BrandTokens } = require('../theme');

/**
 * AnimatedConnector:
 * Smooth hand-drawn arrow/connector path that draws from start to end,
 * optionally followed by moving data packets along its curve.
 */
function AnimatedConnector({
  x1,
  y1,
  x2,
  y2,
  curveOffset = 0,
  stroke = BrandTokens.ink,
  strokeWidth = 2.6,
  dashed = false,
  drawProgress = 1.0,   // 0.0 to 1.0 (draws the arrow)
  packetProgress = null // 0.0 to 1.0 (packet position along the path)
}) {
  const safeDraw = Math.max(0, Math.min(1, drawProgress));
  if (safeDraw <= 0) return null;

  // Compute quadratic bezier control point
  const midX = (x1 + x2) / 2;
  const midY = (y1 + y2) / 2;
  const dx = x2 - x1;
  const dy = y2 - y1;
  const dist = Math.hypot(dx, dy);
  const perpX = -dy / (dist || 1);
  const perpY = dx / (dist || 1);

  const ctrlX = midX + perpX * curveOffset;
  const ctrlY = midY + perpY * curveOffset;

  // Current end point based on draw progress
  const t = safeDraw;
  const currX = (1 - t) * (1 - t) * x1 + 2 * (1 - t) * t * ctrlX + t * t * x2;
  const currY = (1 - t) * (1 - t) * y1 + 2 * (1 - t) * t * ctrlY + t * t * y2;
  const currCtrlX = (1 - t) * x1 + t * ctrlX;
  const currCtrlY = (1 - t) * y1 + t * ctrlY;

  const d = `M ${x1} ${y1} Q ${currCtrlX} ${currCtrlY} ${currX} ${currY}`;

  // Arrowhead at end if mostly drawn
  let arrowhead = null;
  if (safeDraw > 0.85) {
    const headScale = (safeDraw - 0.85) / 0.15;
    const tangentX = 2 * (1 - t) * (ctrlX - x1) + 2 * t * (x2 - ctrlX);
    const tangentY = 2 * (1 - t) * (ctrlY - y1) + 2 * t * (y2 - ctrlY);
    const angle = Math.atan2(tangentY, tangentX);
    const headLen = 14 * headScale;
    const a1 = angle - Math.PI * 0.82;
    const a2 = angle + Math.PI * 0.82;

    const hx1 = currX + Math.cos(a1) * headLen;
    const hy1 = currY + Math.sin(a1) * headLen;
    const hx2 = currX + Math.cos(a2) * headLen;
    const hy2 = currY + Math.sin(a2) * headLen;

    arrowhead = React.createElement('path', {
      key: 'head',
      d: `M ${hx1} ${hy1} L ${currX} ${currY} L ${hx2} ${hy2}`,
      fill: 'none',
      stroke,
      strokeWidth,
      strokeLinecap: 'round',
      strokeLinejoin: 'round'
    });
  }

  // Data packet along path
  let packetElement = null;
  if (packetProgress !== null && packetProgress >= 0 && packetProgress <= 1) {
    const pt = packetProgress;
    const px = (1 - pt) * (1 - pt) * x1 + 2 * (1 - pt) * pt * ctrlX + pt * pt * x2;
    const py = (1 - pt) * (1 - pt) * y1 + 2 * (1 - pt) * pt * ctrlY + pt * pt * y2;

    packetElement = React.createElement('g', { key: 'packet' }, [
      // Glow/pulse
      React.createElement('circle', {
        cx: px,
        cy: py,
        r: 10,
        fill: BrandTokens.pastelYellow,
        fillOpacity: 0.5
      }),
      // Solid packet dot
      React.createElement('circle', {
        cx: px,
        cy: py,
        r: 6,
        fill: BrandTokens.ink,
        stroke: BrandTokens.paper,
        strokeWidth: 2
      })
    ]);
  }

  return React.createElement('g', { key: `conn-${x1}-${y1}` }, [
    React.createElement('path', {
      key: 'line',
      d,
      fill: 'none',
      stroke,
      strokeWidth,
      strokeLinecap: 'round',
      strokeDasharray: dashed ? '8 5' : 'none'
    }),
    arrowhead,
    packetElement
  ]);
}

module.exports = { AnimatedConnector };
