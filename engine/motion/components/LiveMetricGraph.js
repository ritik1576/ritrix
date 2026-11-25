const React = require('react');
const { BrandTokens } = require('../theme');

/**
 * DynamicMetricPill:
 * Labeled status badge with live animated numerical counter and colored state bar.
 */
function DynamicMetricPill({
  x,
  y,
  width = 240,
  label = 'UTILIZATION',
  value = 24, // percentage or counter
  unit = '%',
  status = 'healthy' // 'healthy' | 'warning' | 'critical'
}) {
  let statusColor = BrandTokens.pastelGreen;
  if (status === 'warning') statusColor = BrandTokens.pastelYellow;
  if (status === 'critical') statusColor = BrandTokens.accent;

  return React.createElement('g', { key: `metric-${x}-${y}` }, [
    // Outer card
    React.createElement('rect', {
      key: 'bg',
      x,
      y,
      width,
      height: 64,
      rx: 14,
      fill: BrandTokens.paper,
      stroke: BrandTokens.ink,
      strokeWidth: 2.4
    }),
    // Status color bar at top
    React.createElement('path', {
      key: 'bar',
      d: `M ${x + 2} ${y + 12} A 12 12 0 0 1 ${x + 14} ${y + 2} L ${x + width - 14} ${y + 2} A 12 12 0 0 1 ${x + width - 2} ${y + 12} L ${x + 2} ${y + 12} Z`,
      fill: statusColor
    }),
    // Label
    React.createElement('text', {
      key: 'lbl',
      x: x + 16,
      y: y + 34,
      fontSize: 16,
      fontFamily: BrandTokens.fonts.main,
      fill: BrandTokens.secondary
    }, label),
    // Number value in JetBrains Mono
    React.createElement('text', {
      key: 'val',
      x: x + 16,
      y: y + 54,
      fontSize: 22,
      fontFamily: BrandTokens.fonts.code,
      fill: BrandTokens.ink
    }, `${Math.round(value)}${unit}`)
  ]);
}

/**
 * DynamicGraph:
 * Animated curve graph showing response latency vs rising load.
 * Features grid axes, animated path reveal, and active marker dot.
 */
function DynamicGraph({
  x,
  y,
  width = 440,
  height = 200,
  progress = 1.0, // 0.0 to 1.0 (graph timeline progression)
  currentLatency = 12 // in ms
}) {
  const safeP = Math.max(0, Math.min(1, progress));

  // Axes lines
  const ox = x + 50;
  const oy = y + height - 30;
  const gw = width - 70;
  const gh = height - 50;

  // Latency hockey-stick points
  // Flat initially (10-15ms), then curves sharply near capacity
  const points = [];
  const steps = 30;
  for (let i = 0; i <= steps; i++) {
    const t = i / steps;
    const px = ox + t * gw;
    // Hockey stick formula: baseline + exponential rise near end
    const normH = 0.08 + 0.12 * t + 0.80 * Math.pow(t, 4);
    const py = oy - normH * gh;
    points.push({ x: px, y: py, t });
  }

  // Slice visible points based on progress
  const visiblePoints = points.filter(p => p.t <= safeP);
  if (visiblePoints.length < 2 && points.length >= 2) {
    visiblePoints.push(points[0], points[1]);
  }

  const pathD = visiblePoints.reduce((acc, p, i) => {
    return i === 0 ? `M ${p.x} ${p.y}` : `${acc} L ${p.x} ${p.y}`;
  }, '');

  const lastPoint = visiblePoints[visiblePoints.length - 1];

  return React.createElement('g', { key: `graph-${x}-${y}` }, [
    // Graph container card
    React.createElement('rect', {
      key: 'g-bg',
      x,
      y,
      width,
      height,
      rx: 16,
      fill: BrandTokens.paper,
      stroke: BrandTokens.ink,
      strokeWidth: 2.4
    }),
    // Title
    React.createElement('text', {
      key: 'g-title',
      x: x + 18,
      y: y + 26,
      fontSize: 18,
      fontFamily: BrandTokens.fonts.main,
      fill: BrandTokens.ink
    }, 'Latency vs. Traffic Load'),
    // Y-Axis line
    React.createElement('line', {
      key: 'y-axis',
      x1: ox,
      y1: y + 40,
      x2: ox,
      y2: oy,
      stroke: BrandTokens.secondary,
      strokeWidth: 1.8
    }),
    // X-Axis line
    React.createElement('line', {
      key: 'x-axis',
      x1: ox,
      y1: oy,
      x2: ox + gw,
      y2: oy,
      stroke: BrandTokens.secondary,
      strokeWidth: 1.8
    }),
    // Axis labels
    React.createElement('text', {
      key: 'y-lbl',
      x: ox - 8,
      y: y + 48,
      textAnchor: 'end',
      fontSize: 14,
      fontFamily: BrandTokens.fonts.code,
      fill: BrandTokens.secondary
    }, 'Latency'),
    React.createElement('text', {
      key: 'x-lbl',
      x: ox + gw,
      y: oy + 20,
      textAnchor: 'end',
      fontSize: 14,
      fontFamily: BrandTokens.fonts.code,
      fill: BrandTokens.secondary
    }, 'Traffic (req/s) →'),
    // Animated latency curve
    pathD && React.createElement('path', {
      key: 'curve',
      d: pathD,
      fill: 'none',
      stroke: safeP > 0.75 ? BrandTokens.accent : BrandTokens.pastelPurple,
      strokeWidth: 3.2,
      strokeLinecap: 'round'
    }),
    // Active point dot
    lastPoint && React.createElement('g', { key: 'head-dot' }, [
      React.createElement('circle', {
        cx: lastPoint.x,
        cy: lastPoint.y,
        r: 6,
        fill: safeP > 0.75 ? BrandTokens.accent : BrandTokens.pastelPurple,
        stroke: BrandTokens.paper,
        strokeWidth: 2
      }),
      // Live value readout tag
      React.createElement('text', {
        x: lastPoint.x - 10,
        y: lastPoint.y - 12,
        textAnchor: 'end',
        fontSize: 16,
        fontFamily: BrandTokens.fonts.code,
        fill: safeP > 0.75 ? BrandTokens.accent : BrandTokens.ink
      }, `${Math.round(currentLatency)}ms`)
    ])
  ]);
}

module.exports = { DynamicMetricPill, DynamicGraph };
