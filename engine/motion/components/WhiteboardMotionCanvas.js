const React = require('react');
const { BrandTokens } = require('../theme');

/**
 * WhiteboardMotionCanvas:
 * 1080 x 1920 (9:16 vertical) or custom dimensions.
 * Provides paper canvas, subtle monochrome fractal grain, and optional isometric background grid.
 */
function WhiteboardMotionCanvas({
  width = 1080,
  height = 1920,
  showGrid = false,
  gridOrigin = { x: 540, y: 960 },
  gridSpacing = 64,
  children
}) {
  const cos30 = 0.866;
  const sin30 = 0.5;

  return React.createElement('svg', {
    xmlns: 'http://www.w3.org/2000/svg',
    viewBox: `0 0 ${width} ${height}`,
    width,
    height,
    style: { display: 'block', backgroundColor: BrandTokens.paper }
  }, [
    React.createElement('defs', { key: 'defs' }, [
      // Subtle monochrome paper texture
      React.createElement('filter', {
        key: 'grain',
        id: 'motion-paper-grain',
        x: '0%',
        y: '0%',
        width: '100%',
        height: '100%'
      }, [
        React.createElement('feTurbulence', {
          key: 'turb',
          type: 'fractalNoise',
          baseFrequency: '0.75',
          numOctaves: '3',
          result: 'noise'
        }),
        React.createElement('feColorMatrix', {
          key: 'matrix',
          type: 'matrix',
          values: '0.33 0.33 0.33 0 0  0.33 0.33 0.33 0 0  0.33 0.33 0.33 0 0  0 0 0 0.018 0',
          in: 'noise',
          result: 'grain'
        }),
        React.createElement('feBlend', {
          key: 'blend',
          mode: 'multiply',
          in: 'SourceGraphic',
          in2: 'grain'
        })
      ])
    ]),
    // Base paper background
    React.createElement('rect', {
      key: 'bg-rect',
      width,
      height,
      fill: BrandTokens.paper,
      filter: 'url(#motion-paper-grain)'
    }),
    // Optional subtle isometric grid
    showGrid && React.createElement('g', {
      key: 'iso-grid',
      stroke: BrandTokens.isometric.gridLine,
      strokeWidth: 1.2
    }, renderIsometricGrid(gridOrigin, gridSpacing, width, height)),
    children
  ]);
}

function renderIsometricGrid(origin, spacing, w, h) {
  const lines = [];
  const range = 18;
  const cosIso = 0.8829;
  const sinIso = 0.4695;

  for (let i = -range; i <= range; i++) {
    // Axis 1: along x
    const p1 = { x: origin.x + (i * spacing - range * spacing) * cosIso, y: origin.y + (i * spacing + range * spacing) * sinIso };
    const p2 = { x: origin.x + (i * spacing + range * spacing) * cosIso, y: origin.y + (i * spacing - range * spacing) * sinIso };
    lines.push(React.createElement('line', { key: `g1-${i}`, x1: p1.x, y1: p1.y, x2: p2.x, y2: p2.y }));

    // Axis 2: along y
    const q1 = { x: origin.x + (-range * spacing - i * spacing) * cosIso, y: origin.y + (-range * spacing + i * spacing) * sinIso };
    const q2 = { x: origin.x + (range * spacing - i * spacing) * cosIso, y: origin.y + (range * spacing + i * spacing) * sinIso };
    lines.push(React.createElement('line', { key: `g2-${i}`, x1: q1.x, y1: q1.y, x2: q2.x, y2: q2.y }));
  }
  return lines;
}

module.exports = { WhiteboardMotionCanvas };
