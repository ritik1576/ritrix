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

  // S0 (0-263): Hero Phone + Customer
  // S1 (263-502): Phone centered as "Client (Your App)"
  // S2 (502-728): Phone top-left + Server bottom-right
  // S3a (728-890): Phone top-left + Server center-lower large
  // S3b (890-998): Phone fades out; Server moves to top-center; DB fades in at bottom-center (zero overlap!)
  // S4a (998-1145): DB fades out; Server bottom-right; Phone top-left
  // S4b (1145-1213): Server fades out; Phone moves to center hero confirmed
  // S5 (1213-1562): Phone fades out; Recap + Part 5 + Follow CTA
  const phone = {
    x: kf([0, 260, 290, 496, 524, 728, 890, 998, 1020, 1145, 1175, 1213, 1562],
          [390, 390, 355, 355, 105, 95, 95, 105, 105, 105, 345, 345, 345]),
    y: kf([0, 260, 290, 496, 524, 728, 890, 998, 1020, 1145, 1175, 1213, 1562],
          [470, 470, 480, 480, 375, 365, 365, 375, 375, 375, 490, 490, 490]),
    scale: kf([0, 260, 290, 496, 524, 728, 890, 998, 1020, 1145, 1175, 1213, 1562],
              [1.92, 1.92, 1.65, 1.65, 1.15, 0.96, 0.96, 1.15, 1.15, 1.15, 1.72, 1.72, 1.72]),
    opacity: kf([0, 882, 898, 1015, 1030, 1205, 1225, 1562], [1, 1, 0, 0, 1, 1, 0, 0]),
    w: 236,
    h: 376,
  };

  const human = {
    x: kf([0, 260, 1145, 1175, 1213, 1562], [185, 185, 185, 185, 185, 185]),
    y: kf([0, 260, 1145, 1175, 1213, 1562], [800, 800, 800, 800, 800, 800]),
    scale: 1.38,
    opacity: kf([0, 250, 268, 1162, 1178, 1205, 1225, 1562], [1, 1, 0, 0, 1, 1, 0, 0]),
  };

  const server = {
    x: kf([0, 526, 728, 758, 890, 916, 1006, 1026, 1562],
          [560, 560, 560, 325, 325, 350, 350, 560, 560]),
    y: kf([0, 526, 728, 758, 890, 916, 1006, 1026, 1562],
          [900, 900, 900, 840, 840, 360, 360, 900, 900]),
    scale: kf([0, 526, 728, 758, 890, 916, 1006, 1026, 1562],
              [1.22, 1.22, 1.22, 1.50, 1.50, 1.28, 1.28, 1.20, 1.20]),
    opacity: kf([0, 526, 542, 1140, 1158, 1562], [0, 0, 1, 1, 0, 0]),
    w: 290,
    h: 260,
  };

  // DB only fades in at f920 AFTER server reaches y=360 (bottom=693 < 960)!
  const db = {
    x: 350,
    y: 960,
    scale: 1.40,
    opacity: kf([0, 920, 936, 990, 1005, 1562], [0, 0, 1, 1, 0, 0]),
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

  // Audio-aligned triggers
  // tap-order: 1.44s (f43), pack-request: 20.30s (f609), send-network: 22.60s (f678)
  // server-validates: 27.77s (f833), db-save: 30.96s (f929)
  // return-response: 34.97s (f1049), ui-confirmed: 38.54s (f1156)
  const buttonPress = frame >= 36 && frame <= 56 ? Math.sin(((frame - 36) / 20) * Math.PI) : 0;
  const tapRipple = useGsapSeek(40, 26, 'power2.out');
  const morphOutSeek = useGsapSeek(598, 22, 'power2.in');
  const morphOut = frame >= 598 && frame <= 622 ? morphOutSeek : 0;

  const mobileState = frame < 618 ? 'order' : frame < 1156 ? 'loading' : 'confirmed';
  const spinnerAngle = (frame * 12) % 360;
  const confirmPop = frame >= 1156
    ? spring({ frame: frame - 1156, fps, config: { damping: 12, stiffness: 160 } })
    : 1;

  // Routes & packets
  const reqDraw = useGsapSeek(535, 28, 'power2.inOut');
  const reqPacketSeek = useGsapSeek(615, 85, 'power2.inOut');
  const reqPacket = frame >= 615 && frame <= 705 ? reqPacketSeek : null;

  const srvStage = frame < 765 ? 0 : frame < 815 ? 1 : frame < 855 ? 2 : 3;
  const gearAngle = frame >= 765 && frame <= 920 ? (frame - 765) * 5 : 0;

  const dbDraw = useGsapSeek(930, 20, 'power2.inOut');
  const dbPacketSeek = useGsapSeek(938, 28, 'power2.inOut');
  const dbPacket = frame >= 938 && frame <= 970 ? dbPacketSeek : null;
  const dbInsertSeek = useGsapSeek(956, 32, 'power2.out');
  const dbInsert = frame >= 956 ? dbInsertSeek : 0;

  const resDraw = useGsapSeek(1025, 22, 'power2.inOut');
  const resPacketSeek = useGsapSeek(1045, 95, 'power2.inOut');
  const resPacket = frame >= 1045 && frame <= 1145 ? resPacketSeek : null;

  const phoneRight = [layout.phone.x + layout.phone.w * layout.phone.scale + 12, layout.phone.y + (layout.phone.h * layout.phone.scale) * 0.5];
  const serverTopCenter = [layout.server.x + (layout.server.w * layout.server.scale) * 0.5, layout.server.y - 10];
  const serverBottomCenter = [layout.server.x + (layout.server.w * layout.server.scale) * 0.5, layout.server.y + layout.server.h * layout.server.scale + 12];
  const serverLeft = [layout.server.x - 12, layout.server.y + (layout.server.h * layout.server.scale) * 0.45];
  const dbTopCenter = [layout.db.x + (layout.db.w * layout.db.scale) * 0.5, layout.db.y - 10];

  // Dynamic heading synced to actual audio scene boundaries
  let heading = 'Tap Place Order.';
  let sub = 'System Design · Part 4';
  if (tSec >= 8.76 && tSec < 16.74) {
    heading = 'What is a client?';
    sub = 'Your app sends requests';
  } else if (tSec >= 16.74 && tSec < 24.28) {
    heading = 'Send API Request.';
    sub = 'Order data becomes POST /orders';
  } else if (tSec >= 24.28 && tSec < 33.28) {
    heading = 'Server & Database.';
    sub = 'Validate, compute, and store #4821';
  } else if (tSec >= 33.28 && tSec < 40.44) {
    heading = 'Order Confirmed!';
    sub = '201 Created returns to your app';
  } else if (tSec >= 40.44) {
    heading = 'Clients ask. Servers answer.';
    sub = 'APIs connect them';
  }

  // Scene 1 client badge & Scene 5 ending cards
  const clientBadgeOp = interpolate(frame, [285, 305, 490, 505], [0, 1, 1, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const recapOp = interpolate(frame, [1220, 1245], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const nextOp = interpolate(frame, [1345, 1370], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const ctaOp = interpolate(frame, [1435, 1460], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });

  // Active word-aligned subtitle cue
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

        {clientBadgeOp > 0.01 && (
          <g opacity={clientBadgeOp} transform="translate(220 1160)">
            <rect x={0} y={0} width={640} height={110} rx={22} fill={BrandTokens.pastelBlue} stroke={BrandTokens.ink} strokeWidth={3} />
            <text x={320} y={48} textAnchor="middle" fontSize={32} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
              Client = Your Mobile App
            </text>
            <text x={320} y={86} textAnchor="middle" fontSize={24} fontFamily={BrandTokens.fonts.note} fill={BrandTokens.secondary}>
              Sends requests for menus &amp; orders
            </text>
          </g>
        )}

        {frame >= 535 && frame < 730 && (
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

        {frame >= 930 && frame < 1000 && (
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

        {frame >= 1025 && frame < 1152 && (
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

        {/* Scene 5: Takeaway + Part 5 teaser + Follow CTA */}
        {recapOp > 0.01 && (
          <g opacity={recapOp} transform="translate(100 390)">
            <rect x={0} y={0} width={880} height={240} rx={26} fill={BrandTokens.pastelGreen} stroke={BrandTokens.ink} strokeWidth={3.2} />
            <text x={440} y={96} textAnchor="middle" fontSize={38} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
              Clients ask · Servers process
            </text>
            <text x={440} y={162} textAnchor="middle" fontSize={34} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
              APIs connect them cleanly
            </text>
          </g>
        )}
        {nextOp > 0.01 && (
          <g opacity={nextOp} transform="translate(100 685)">
            <rect x={0} y={0} width={880} height={240} rx={26} fill={BrandTokens.pastelYellow} stroke={BrandTokens.ink} strokeWidth={3.2} />
            <text x={440} y={96} textAnchor="middle" fontSize={40} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
              Next: Part 5
            </text>
            <text x={440} y={162} textAnchor="middle" fontSize={36} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
              Choose a Data Model &amp; Storage
            </text>
          </g>
        )}
        {ctaOp > 0.01 && (
          <g opacity={ctaOp} transform="translate(140 990)">
            <rect x={0} y={0} width={800} height={190} rx={26} fill={BrandTokens.pastelPurple} stroke={BrandTokens.ink} strokeWidth={3.2} />
            <text x={400} y={84} textAnchor="middle" fontSize={38} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
              Follow RITRIX (@ritrrix)
            </text>
            <text x={400} y={140} textAnchor="middle" fontSize={32} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
              for Part 5!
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

        {/* Word-aligned Subtitles (y=1560..1740) & Footer */}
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
