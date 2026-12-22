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
import timingData from './data/ep04_timing.json';

const FONT_CSS = `
@font-face { font-family: 'Excalifont'; src: url('${staticFile('fonts/Excalifont-Regular.ttf')}') format('truetype'); }
@font-face { font-family: 'Caveat'; src: url('${staticFile('fonts/Caveat-Medium.ttf')}') format('truetype'); }
@font-face { font-family: 'JetBrainsMono'; src: url('${staticFile('fonts/JetBrainsMono-Regular.ttf')}') format('truetype'); }
`;

export function computeEp04Layout(frame) {
  const kf = (frames, vals) =>
    interpolate(frame, frames, vals, { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });

  // S0 (0-199): Hero Phone + Tap (0-55), then Phone shifts left + Behind-the-scenes tease (55-199)
  // S1 (199-417): Phone centered large for menu browsing & item selection
  // S2 (417-606): Phone top-left + Server bottom-right + POST /orders
  // S3a (606-725): Phone top-left + Server center-lower large
  // S3b (725-824): Phone fades out; Server top-center; DB bottom-center
  // S4a (824-920): DB fades out; Server bottom-right; Phone top-left; 201 Created in flight
  // S4b (920-985): Server fades out; Phone moves hero center confirmed
  // S5 (985-1261): Animated Client <-> API <-> Server recap + concise Part 5 & CTA
  const phone = {
    x: kf([0, 52, 82, 199, 228, 417, 444, 606, 725, 824, 845, 920, 950, 985, 1261],
          [390, 390, 120, 120, 330, 330, 105, 95, 95, 105, 105, 105, 345, 345, 345]),
    y: kf([0, 52, 82, 199, 228, 417, 444, 606, 725, 824, 845, 920, 950, 985, 1261],
          [460, 460, 450, 450, 395, 395, 375, 365, 365, 375, 375, 375, 480, 480, 480]),
    scale: kf([0, 52, 82, 199, 228, 417, 444, 606, 725, 824, 845, 920, 950, 985, 1261],
              [1.92, 1.92, 1.38, 1.38, 1.78, 1.78, 1.15, 0.96, 0.96, 1.15, 1.15, 1.15, 1.72, 1.72, 1.72]),
    opacity: kf([0, 715, 730, 840, 855, 980, 996, 1261], [1, 1, 0, 0, 1, 1, 0, 0]),
    w: 236,
    h: 376,
  };

  const human = {
    x: kf([0, 52, 82, 199, 920, 950, 985, 1261], [175, 175, 40, 40, 180, 180, 180, 180]),
    y: kf([0, 52, 82, 199, 920, 950, 985, 1261], [800, 800, 790, 790, 800, 800, 800, 800]),
    scale: kf([0, 52, 82, 199, 920, 950, 1261], [1.38, 1.38, 0.95, 0.95, 1.38, 1.38, 1.38]),
    opacity: kf([0, 188, 204, 925, 942, 980, 996, 1261], [1, 1, 0, 0, 1, 1, 0, 0]),
  };

  const server = {
    x: kf([0, 444, 606, 634, 725, 750, 828, 850, 1261],
          [560, 560, 560, 325, 325, 350, 350, 560, 560]),
    y: kf([0, 444, 606, 634, 725, 750, 828, 850, 1261],
          [880, 880, 880, 820, 820, 360, 360, 880, 880]),
    scale: kf([0, 444, 606, 634, 725, 750, 828, 850, 1261],
              [1.24, 1.24, 1.24, 1.50, 1.50, 1.28, 1.28, 1.22, 1.22]),
    opacity: kf([0, 444, 460, 916, 932, 1261], [0, 0, 1, 1, 0, 0]),
    w: 290,
    h: 260,
  };

  const db = {
    x: 350,
    y: 950,
    scale: 1.40,
    opacity: kf([0, 752, 768, 818, 832, 1261], [0, 0, 1, 1, 0, 0]),
    w: 270,
    h: 244,
  };

  return { phone, human, server, db };
}

export function Episode04Production() {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const tSec = frame / fps;
  const layout = computeEp04Layout(frame);

  // Opening immediate tap (f16..36)
  const buttonPress = frame >= 16 && frame <= 36 ? Math.sin(((frame - 16) / 20) * Math.PI) : 0;
  const tapRipple = useGsapSeek(22, 24, 'power2.out');

  // Behind-the-scenes silhouette tease in S0 (f65..198)
  const teaseOp = interpolate(frame, [65, 88, 184, 199], [0, 1, 1, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const teasePulse = (Math.sin((frame - 65) * 0.16) + 1) * 0.5;

  // Client menu browsing & item selection in S1 (f199..417)
  const browseScroll = interpolate(frame, [210, 275, 295, 355], [0, 0.85, 0.05, 0.05], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const browseSelected = frame >= 282;
  const clientBadgeOp = interpolate(frame, [225, 245, 405, 417], [0, 1, 1, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });

  // API Request morph & route in S2 (f417..606)
  const morphOutSeek = useGsapSeek(465, 22, 'power2.in');
  const morphOut = frame >= 465 && frame <= 488 ? morphOutSeek : 0;
  const reqDraw = useGsapSeek(445, 28, 'power2.inOut');
  const reqPacketSeek = useGsapSeek(485, 110, 'power2.inOut');
  const reqPacket = frame >= 485 && frame <= 598 ? reqPacketSeek : null;

  // Mobile state: order (S0) -> browse (S1) -> order/loading (S2..S4a) -> confirmed (S4b at f920!)
  let mobileState = 'order';
  if (frame >= 199 && frame < 417) mobileState = 'browse';
  else if (frame >= 480 && frame < 920) mobileState = 'loading';
  else if (frame >= 920) mobileState = 'confirmed';

  const spinnerAngle = (frame * 12) % 360;
  const confirmPop = frame >= 920
    ? spring({ frame: frame - 920, fps, config: { damping: 12, stiffness: 160 } })
    : 1;

  // Server & DB in S3 (f606..824)
  const srvStage = frame < 625 ? 0 : frame < 658 ? 1 : frame < 692 ? 2 : 3;
  const gearAngle = frame >= 625 && frame <= 750 ? (frame - 625) * 5 : 0;
  const dbDraw = useGsapSeek(758, 18, 'power2.inOut');
  const dbPacketSeek = useGsapSeek(766, 26, 'power2.inOut');
  const dbPacket = frame >= 766 && frame <= 796 ? dbPacketSeek : null;
  const dbInsertSeek = useGsapSeek(782, 28, 'power2.out');
  const dbInsert = frame >= 782 ? dbInsertSeek : 0;

  // Response in S4a (f824..920), Confirmation in S4b (f920..985)
  const resDraw = useGsapSeek(835, 18, 'power2.inOut');
  const resPacketSeek = useGsapSeek(850, 68, 'power2.inOut');
  const resPacket = frame >= 850 && frame <= 920 ? resPacketSeek : null;

  const phoneRight = [layout.phone.x + layout.phone.w * layout.phone.scale + 12, layout.phone.y + (layout.phone.h * layout.phone.scale) * 0.5];
  const serverTopCenter = [layout.server.x + (layout.server.w * layout.server.scale) * 0.5, layout.server.y - 10];
  const serverBottomCenter = [layout.server.x + (layout.server.w * layout.server.scale) * 0.5, layout.server.y + layout.server.h * layout.server.scale + 12];
  const serverLeft = [layout.server.x - 12, layout.server.y + (layout.server.h * layout.server.scale) * 0.45];
  const dbTopCenter = [layout.db.x + (layout.db.w * layout.db.scale) * 0.5, layout.db.y - 10];

  // Dynamic heading synced to actual VoxCPM2 Candidate 2 scene boundaries & response arrival
  let heading = 'Tap Place Order.';
  let sub = 'System Design · Part 4';
  if (tSec >= 6.63 && tSec < 13.90) {
    heading = 'What is a client?';
    sub = 'Your app asks the backend for data';
  } else if (tSec >= 13.90 && tSec < 20.21) {
    heading = 'How APIs Work.';
    sub = 'Structured POST /orders request';
  } else if (tSec >= 20.21 && tSec < 27.481) {
    heading = 'Server & Database.';
    sub = 'Validates, calculates, and saves';
  } else if (tSec >= 27.481 && frame < 920) {
    heading = 'Returning Response.';
    sub = 'Server replies 201 Created';
  } else if (frame >= 920 && tSec < 32.831) {
    heading = 'Order Confirmed!';
    sub = 'App updates from 201 Created';
  } else if (tSec >= 32.831) {
    heading = 'Clients ask. Servers reply.';
    sub = 'APIs connect them cleanly';
  }

  // Scene 5 animated recap + concise Part 5 & CTA
  const recapOp = interpolate(frame, [990, 1012], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const recapPhase = ((frame - 995) % 90) / 90; // continuous ping-pong packet loop
  const ctaOp = interpolate(frame, [1120, 1142], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });

  const activeCue = timingData.subtitleCues.find((c) => tSec >= c.start && tSec <= c.end);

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

        {/* Scene 0 Behind-the-scenes dashed tease (f65..199) */}
        {teaseOp > 0.01 && (
          <g opacity={teaseOp}>
            <path
              d="M 460 700 Q 540 650 610 700"
              fill="none"
              stroke={BrandTokens.accent}
              strokeWidth={4}
              strokeDasharray="10 8"
              opacity={0.45 + 0.55 * teasePulse}
            />
            <g transform="translate(615 560)">
              <rect x={0} y={0} width={350} height={360} rx={24} fill={BrandTokens.pastelYellow} fillOpacity={0.35} stroke={BrandTokens.ink} strokeWidth={2.8} strokeDasharray="10 8" />
              <text x={175} y={62} textAnchor="middle" fontSize={32} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.accent}>
                Behind the scenes?
              </text>
              <rect x={55} y={96} width={240} height={86} rx={16} fill={BrandTokens.pastelPurple} fillOpacity={0.7} stroke={BrandTokens.ink} strokeWidth={2.2} strokeDasharray="6 5" />
              <text x={175} y={148} textAnchor="middle" fontSize={26} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>API Server (?)</text>
              <line x1={175} y1={182} x2={175} y2={220} stroke={BrandTokens.ink} strokeWidth={2.4} strokeDasharray="5 4" />
              <rect x={65} y={220} width={220} height={86} rx={16} fill={BrandTokens.pastelPink} fillOpacity={0.7} stroke={BrandTokens.ink} strokeWidth={2.2} strokeDasharray="6 5" />
              <text x={175} y={272} textAnchor="middle" fontSize={26} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>Database (?)</text>
            </g>
          </g>
        )}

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
            browseScroll={browseScroll}
            browseSelected={browseSelected}
          />
        </g>

        {clientBadgeOp > 0.01 && (
          <g opacity={clientBadgeOp} transform="translate(150 1120)">
            <rect x={0} y={0} width={780} height={134} rx={24} fill={BrandTokens.pastelBlue} stroke={BrandTokens.ink} strokeWidth={3} />
            <text x={390} y={56} textAnchor="middle" fontSize={36} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
              Client = Asks Backend for Data
            </text>
            <text x={390} y={102} textAnchor="middle" fontSize={26} fontFamily={BrandTokens.fonts.note} fill={BrandTokens.secondary}>
              {browseSelected ? 'Picked Masala Bowl → ready to send request' : 'Browsing menu sends GET /menu requests'}
            </text>
          </g>
        )}

        {frame >= 445 && frame < 606 && (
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
          <ServerRackNode x={0} y={0} stage={srvStage} opacity={layout.server.opacity} gearAngle={gearAngle} />
        </g>

        {frame >= 758 && frame < 830 && (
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

        {frame >= 835 && frame < 928 && (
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

        {/* Scene 5: Animated Client-API-Server Recap + Concise Part 5 & CTA */}
        {recapOp > 0.01 && (
          <g opacity={recapOp}>
            {/* Client Box */}
            <g transform="translate(88 420)">
              <rect x={0} y={0} width={260} height={240} rx={24} fill={BrandTokens.pastelBlue} stroke={BrandTokens.ink} strokeWidth={3.2} />
              <text x={130} y={96} textAnchor="middle" fontSize={36} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>Client</text>
              <text x={130} y={144} textAnchor="middle" fontSize={24} fontFamily={BrandTokens.fonts.note} fill={BrandTokens.secondary}>Your App</text>
              <text x={130} y={196} textAnchor="middle" fontSize={22} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.ink}>Sends Request</text>
            </g>

            {/* Server Box */}
            <g transform="translate(732 420)">
              <rect x={0} y={0} width={260} height={240} rx={24} fill={BrandTokens.pastelPurple} stroke={BrandTokens.ink} strokeWidth={3.2} />
              <text x={130} y={96} textAnchor="middle" fontSize={36} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>Server</text>
              <text x={130} y={144} textAnchor="middle" fontSize={24} fontFamily={BrandTokens.fonts.note} fill={BrandTokens.secondary}>Backend</text>
              <text x={130} y={196} textAnchor="middle" fontSize={22} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.ink}>Sends Reply</text>
            </g>

            {/* Top Request Arrow + Moving Packet (phase 0..0.5) */}
            <line x1={356} y1={488} x2={724} y2={488} stroke={BrandTokens.ink} strokeWidth={3.2} />
            <polygon points="724,488 708,478 708,498" fill={BrandTokens.ink} />
            {recapPhase < 0.5 && (
              <g transform={`translate(${370 + (recapPhase / 0.5) * 230} 444)`}>
                <rect x={0} y={0} width={130} height={44} rx={12} fill={BrandTokens.pastelYellow} stroke={BrandTokens.ink} strokeWidth={2.4} />
                <text x={65} y={29} textAnchor="middle" fontSize={20} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.ink}>POST /orders</text>
              </g>
            )}

            {/* API Bridge Pill */}
            <rect x={445} y={518} width={190} height={54} rx={16} fill={BrandTokens.pastelGreen} stroke={BrandTokens.ink} strokeWidth={2.6} />
            <text x={540} y={554} textAnchor="middle" fontSize={28} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>API Contract</text>

            {/* Bottom Response Arrow + Moving Packet (phase 0.5..1.0) */}
            <line x1={724} y1={606} x2={356} y2={606} stroke={BrandTokens.accent} strokeWidth={3.2} strokeDasharray="10 6" />
            <polygon points="356,606 372,596 372,616" fill={BrandTokens.accent} />
            {recapPhase >= 0.5 && (
              <g transform={`translate(${600 - ((recapPhase - 0.5) / 0.5) * 230} 618)`}>
                <rect x={0} y={0} width={130} height={44} rx={12} fill={BrandTokens.pastelGreen} stroke={BrandTokens.accent} strokeWidth={2.4} />
                <text x={65} y={29} textAnchor="middle" fontSize={20} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.ink}>201 Created</text>
              </g>
            )}
          </g>
        )}

        {ctaOp > 0.01 && (
          <g opacity={ctaOp} transform="translate(110 780)">
            <rect x={0} y={0} width={860} height={164} rx={24} fill={BrandTokens.pastelYellow} stroke={BrandTokens.ink} strokeWidth={3.2} />
            <text x={430} y={66} textAnchor="middle" fontSize={36} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
              Next: Part 5 — Choose a Database
            </text>
            <text x={430} y={122} textAnchor="middle" fontSize={34} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.accent}>
              Follow RITRIX (@ritrrix) for Part 5!
            </text>
          </g>
        )}

        {/* Fixed Header (y=0..300) */}
        <rect x={0} y={0} width={1080} height={300} fill={BrandTokens.paper} opacity={0.96} />
        <rect x={76} y={72} width={310} height={44} rx={12} fill={BrandTokens.pastelBlue} stroke={BrandTokens.ink} strokeWidth={2.2} />
        <text x={231} y={102} textAnchor="middle" fontSize={22} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
          System Design · Part 4
        </text>
        <KineticTitle key={heading} text={heading} subtitle={sub} startFrame={0} />

        {/* Word-aligned Subtitles (y=1540..1760) & Footer */}
        <rect x={0} y={1540} width={1080} height={380} fill={BrandTokens.paper} opacity={0.96} />
        {activeCue && activeCue.lines.slice(0, 2).map((ln, idx) => (
          <text
            key={idx}
            x={540}
            y={1625 + idx * 54}
            textAnchor="middle"
            fontSize={40}
            fontFamily={BrandTokens.fonts.main}
            fill={BrandTokens.ink}
          >
            {ln}
          </text>
        ))}
        <text x={540} y={1845} textAnchor="middle" fontSize={28} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
          RITRIX · @ritrrix
        </text>
      </svg>
    </AbsoluteFill>
  );
}
