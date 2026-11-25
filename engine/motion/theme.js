/**
 * Engineering Whiteboard & Isometric Motion System — Core Theme Tokens
 * Single source of truth for motion and static assets.
 */

const BrandTokens = {
  // Base Palette
  paper: '#F4F1E8',
  ink: '#171717',
  secondary: '#787872',
  accent: '#D64B32',

  // Semantic Pastel Fills (Top Faces)
  pastelBlue: '#A9D7F5',   // Client, input, browser, request
  pastelGreen: '#BDEBB0',  // Cache, success, healthy state
  pastelYellow: '#FCE79B', // Processing, middleware, notes, highlighter
  pastelPurple: '#D7C4F5', // Services, response, coordinator
  pastelPink: '#F7C1C7',   // Persistent database, warning state
  pastelMint: '#B7F0E1',   // Auxiliary, real-time connection

  // Isometric Side-Face Shading Tints (12-18% darker for depth without gradients)
  isometric: {
    blueSide1: '#8ABEE3',
    blueSide2: '#72A7CC',
    greenSide1: '#A2D893',
    greenSide2: '#8BC37C',
    yellowSide1: '#E8D27E',
    yellowSide2: '#D4BD63',
    purpleSide1: '#C0ABE3',
    purpleSide2: '#AA94CE',
    pinkSide1: '#E0A6AD',
    pinkSide2: '#C98F96',
    gridLine: 'rgba(120, 120, 114, 0.14)',
    platformTop: '#EAE6DB',
    platformSide: '#D8D3C6'
  },

  // Typography Configuration
  fonts: {
    main: 'Excalifont, sans-serif',
    notes: 'Caveat, cursive',
    code: 'JetBrainsMono, monospace'
  },

  // Easing Functions (Smooth hand-drawn motion, no spring overshoot)
  easing: {
    easeOutCubic: (t) => 1 - Math.pow(1 - t, 3),
    easeInOutCubic: (t) => t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2,
    easeOutQuad: (t) => 1 - (1 - t) * (1 - t),
    linear: (t) => t
  }
};

module.exports = { BrandTokens };
