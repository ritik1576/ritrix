import React from 'react';
import { AbsoluteFill, interpolate, spring, staticFile, useCurrentFrame, useVideoConfig } from 'remotion';
import { BrandTokens } from './theme';
import {
  ConnectedHuman,
  DatabaseCylinderNode,
  KineticTitle,
  MobileAppInteractive,
  ProgressiveRoute,
  ServerRackNode,
  useGsapSeek,
} from './primitives/MotionPrimitives';

const FONT_CSS = `
@font-face { font-family: 'Excalifont'; src: url('${staticFile('fonts/Excalifont-Regular.ttf')}') format('truetype'); }
@font-face { font-family: 'Caveat'; src: url('${staticFile('fonts/Caveat-Medium.ttf')}') format('truetype'); }
@font-face { font-family: 'JetBrainsMono'; src: url('${staticFile('fonts/JetBrainsMono-Regular.ttf')}') format('truetype'); }
`;

/**
 * Pure bounding-box layout solver for frame-driven vertical-first composition.
 * Content safe area: x in [48, 1032], y in [310, 1740].
 */
export function computeLayout(frame) {
  const kf = (frames, vals) =>
    interpolate(frame, frames, vals, { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });

  // Smartphone: Hero center -> Top-left -> Fade out for DB -> Top-left -> Hero center
  const phone = {
    x: kf([0, 62, 92, 145, 170, 295, 315, 355, 385, 420], [420, 420, 105, 105, 95, 105, 105, 105, 345, 345]),
    y: kf([0, 62, 92, 145, 170, 295, 315, 355, 385, 420], [500, 500, 380, 380, 375, 380, 380, 380, 510, 510]),
    scale: kf([0, 62, 92, 145, 170, 295, 315, 355, 385, 420], [1.85, 1.85, 1.15, 1.15, 1.00, 1.15, 1.15, 1.15, 1.75, 1.75]),
    opacity: kf([0, 218, 232, 292, 308, 420], [1, 1, 0, 0, 1, 1]),
    w: 236,
    h: 376,
  };

  // Customer avatar: Present in Scene 1 & Scene 6
  const human = {
    x: kf([0, 62, 355, 385, 420], [200, 200, 190, 190, 190]),
    y: kf([0, 62, 355, 385, 420], [820, 820, 820, 820, 820]),
    scale: kf([0, 62, 355, 385, 420], [1.35, 1.35, 1.30, 1.30, 1.30]),
    opacity: kf([0, 56, 70, 355, 372, 420], [1, 1, 0, 0, 1, 1]),
  };

  // API Server: Bottom-right (S2) -> Center-lower large (S3) -> Top-center (S4) -> Bottom-right (S5) -> Fade out (S6)
  const server = {
    x: kf([0, 62, 92, 145, 170, 222, 248, 295, 320, 420], [560, 560, 560, 560, 315, 315, 350, 350, 560, 560]),
    y: kf([0, 62, 92, 145, 170, 222, 248, 295, 320, 420], [920, 920, 920, 920, 890, 890, 370, 370, 920, 920]),
    scale: kf([0, 62, 92, 145, 170, 222, 248, 295, 320, 420], [1.22, 1.22, 1.22, 1.22, 1.55, 1.55, 1.30, 1.30, 1.22, 1.22]),
    opacity: kf([0, 64, 80, 350, 366, 420], [0, 0, 1, 1, 0, 0]),
    w: 290,
    h: 260,
  };

  // Orders DB: Bottom-center (S4) -> Fade out (S5)
  const db = {
    x: 350,
    y: 960,
    scale: 1.40,
    opacity: kf([0, 220, 236, 292, 308, 420], [0, 0, 1, 1, 0, 0]),
    w: 270,
    h: 244,
  };

  return { phone, human, server, db };
}

export function Episode04PoC() {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const layout = computeLayout(frame);

  // Immediate UI interaction in Scene 1
  const buttonPress = frame >= 24 && frame <= 42 ? Math.sin(((frame - 24) / 18) * Math.PI) : 0;
  const tapRipple = useGsapSeek(26, 24, 'power2.out');
  const morphOutSeek = useGsapSeek(50, 20, 'power2.in');
  const morphOut = frame >= 50 && frame <= 72 ? morphOutSeek : 0;

  const mobileState = frame < 70 ? 'order' : frame < 355 ? 'loading' : 'confirmed';
  const spinnerAngle = (frame * 14) % 360;
  const confirmPop = frame >= 355
    ? spring({ frame: frame - 355, fps, config: { damping: 12, stiffness: 170 } })
    : 1;

  // Routes & packets (derived directly from live component positions!)
  const reqDraw = useGsapSeek(74, 24, 'power2.inOut');
  const reqPacketSeek = useGsapSeek(86, 56, 'power2.inOut');
  const reqPacket = frame >= 86 && frame <= 146 ? reqPacketSeek : null;

  const srvStage = frame < 155 ? 0 : frame < 178 ? 1 : frame < 200 ? 2 : 3;
  const gearAngle = frame >= 155 && frame <= 235 ? (frame - 155) * 6 : 0;

  const dbDraw = useGsapSeek(232, 22, 'power2.inOut');
  const dbPacketSeek = useGsapSeek(242, 28, 'power2.inOut');
  const dbPacket = frame >= 242 && frame <= 272 ? dbPacketSeek : null;
  const dbInsertSeek = useGsapSeek(260, 32, 'power2.out');
  const dbInsert = frame >= 260 ? dbInsertSeek : 0;

  const resDraw = useGsapSeek(302, 20, 'power2.inOut');
  const resPacketSeek = useGsapSeek(312, 42, 'power2.inOut');
  const resPacket = frame >= 312 && frame <= 356 ? resPacketSeek : null;

  const phoneRight = [layout.phone.x + layout.phone.w * layout.phone.scale + 12, layout.phone.y + (layout.phone.h * layout.phone.scale) * 0.5];
  const serverTopCenter = [layout.server.x + (layout.server.w * layout.server.scale) * 0.5, layout.server.y - 10];
  const serverBottomCenter = [layout.server.x + (layout.server.w * layout.server.scale) * 0.5, layout.server.y + layout.server.h * layout.server.scale + 12];
  const serverLeft = [layout.server.x - 12, layout.server.y + (layout.server.h * layout.server.scale) * 0.45];
  const dbTopCenter = [layout.db.x + (layout.db.w * layout.db.scale) * 0.5, layout.db.y - 10];

  let heading = 'Tap Place Order.';
  let sub = 'Customer starts an order on mobile';
  if (frame >= 70 && frame < 145) {
    heading = 'Send API Request.';
    sub = 'Order data becomes POST /orders';
  } else if (frame >= 145 && frame < 225) {
    heading = 'Server Processes.';
    sub = 'Validate payload and build order #4821';
  } else if (frame >= 225 && frame < 295) {
    heading = 'Save to Database.';
    sub = 'Commit order record #4821';
  } else if (frame >= 295 && frame < 355) {
    heading = 'Return Response.';
    sub = 'Server replies 201 Created';
  } else if (frame >= 355) {
    heading = 'Order Confirmed!';
    sub = 'Customer receives confirmation';
  }

  return (
    <AbsoluteFill style={{ backgroundColor: BrandTokens.paper }}>
      <style>{FONT_CSS}</style>
      <svg width={1080} height={1920} viewBox="0 0 1080 1920">
        <defs>
          <filter id="paper-grain" x="0" y="0" width="100%" height="100%">
            <feTurbulence type="fractalNoise" baseFrequency="0.75" numOctaves="3" result="noise" />
            <feColorMatrix in="noise" type="matrix" values=".33 .33 .33 0 0 .33 .33 .33 0 0 .33 .33 .33 0 0 0 0 0 .018 0" result="grain" />
            <feBlend in="SourceGraphic" in2="grain" mode="multiply" />
          </filter>
        </defs>

        <rect width={1080} height={1920} fill={BrandTokens.paper} filter="url(#paper-grain)" />

        {/* Vertical-first coordinated layout inside safe area y=310..1740 */}
        <g opacity={layout.human.opacity}>
          <ConnectedHuman x={layout.human.x} y={layout.human.y} scale={layout.human.scale} label="Customer" tapLift={buttonPress} />
        </g>

        <g opacity={layout.phone.opacity}>
          <MobileAppInteractive
            x={layout.phone.x}
            y={layout.phone.y}
            scale={layout.phone.scale}
            state={mobileState}
            buttonPress={buttonPress}
            tapRipple={tapRipple}
            morphOut={morphOut}
            confirmPop={confirmPop}
            spinnerAngle={spinnerAngle}
          />
        </g>

        {frame >= 74 && frame < 225 && (
          <ProgressiveRoute
            points={[phoneRight, [phoneRight[0] + 110, phoneRight[1] + 90], serverTopCenter]}
            drawProgress={reqDraw}
            packetProgress={reqPacket}
            packetLabel="POST /orders"
            packetSub="{bowl_01, qty:1}"
            packetFill={BrandTokens.pastelYellow}
            stroke={BrandTokens.ink}
          />
        )}

        <g transform={`translate(${layout.server.x} ${layout.server.y}) scale(${layout.server.scale})`}>
          <ServerRackNode
            x={0}
            y={0}
            stage={srvStage}
            opacity={layout.server.opacity}
            gearAngle={gearAngle}
          />
        </g>

        {frame >= 232 && frame < 305 && (
          <ProgressiveRoute
            points={[serverBottomCenter, [serverBottomCenter[0], (serverBottomCenter[1] + dbTopCenter[1]) / 2], dbTopCenter]}
            drawProgress={dbDraw}
            packetProgress={dbPacket}
            packetLabel="INSERT #4821"
            packetFill={BrandTokens.pastelPink}
            stroke={BrandTokens.ink}
          />
        )}

        <g transform={`translate(${layout.db.x} ${layout.db.y}) scale(${layout.db.scale})`}>
          <DatabaseCylinderNode x={0} y={0} insertProgress={dbInsert} opacity={layout.db.opacity} />
        </g>

        {frame >= 302 && frame < 362 && (
          <ProgressiveRoute
            points={[serverLeft, [serverLeft[0] - 90, serverLeft[1] - 110], phoneRight]}
            drawProgress={resDraw}
            packetProgress={resPacket}
            packetLabel="201 Created"
            packetSub="order: #4821"
            packetFill={BrandTokens.pastelGreen}
            stroke={BrandTokens.accent}
            dashed
          />
        )}

        {/* Fixed Header (y=0..300) */}
        <rect x={0} y={0} width={1080} height={300} fill={BrandTokens.paper} opacity={0.96} />
        <rect x={76} y={72} width={310} height={44} rx={12} fill={BrandTokens.pastelBlue} stroke={BrandTokens.ink} strokeWidth={2.2} />
        <text x={231} y={102} textAnchor="middle" fontSize={22} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
          System Design · Part 4
        </text>
        <KineticTitle key={heading} text={heading} subtitle={sub} startFrame={0} />

        {/* Fixed Footer (y=1760..1920) */}
        <rect x={0} y={1760} width={1080} height={160} fill={BrandTokens.paper} opacity={0.96} />
        <text x={540} y={1845} textAnchor="middle" fontSize={28} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
          RITRIX · @ritrrix
        </text>
      </svg>
    </AbsoluteFill>
  );
}
