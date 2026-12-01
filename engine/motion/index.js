/**
 * Engineering Whiteboard & Isometric Motion System
 * Reusable React / Remotion Animation Component Library
 */

const { BrandTokens } = require('./theme');
const { WhiteboardMotionCanvas } = require('./components/WhiteboardMotionCanvas');
const { HandwrittenReveal, AnimatedUnderline } = require('./components/HandwrittenReveal');
const { OrganicShapeDraw } = require('./components/OrganicShapeDraw');
const { AnimatedConnector } = require('./components/AnimatedConnector');
const { MarkerHighlightWipe } = require('./components/MarkerHighlightWipe');
const { projectIso, IsoPlatform, IsometricServer, IsometricDatabase, IsometricClient, IsometricMobileApp, IsometricHuman } = require('./components/IsometricObjects');
const { DynamicMetricPill, DynamicGraph } = require('./components/LiveMetricGraph');

module.exports = {
  BrandTokens,
  WhiteboardMotionCanvas,
  HandwrittenReveal,
  AnimatedUnderline,
  OrganicShapeDraw,
  AnimatedConnector,
  MarkerHighlightWipe,
  projectIso,
  IsoPlatform,
  IsometricServer,
  IsometricDatabase,
  IsometricClient,
  IsometricMobileApp,
  IsometricHuman,
  DynamicMetricPill,
  DynamicGraph
};
