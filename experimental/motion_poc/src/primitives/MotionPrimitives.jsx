import React, { useMemo } from 'react';
import { interpolate, spring, useCurrentFrame, useVideoConfig } from 'remotion';
import gsap from 'gsap';
import { MotionPathPlugin } from 'gsap/MotionPathPlugin';
import { CustomEase } from 'gsap/CustomEase';
import { line, curveCatmullRom } from 'd3-shape';
import { BrandTokens } from '../theme';

gsap.registerPlugin(MotionPathPlugin, CustomEase);
const WB_EASE = CustomEase.create('wbEase', 'M0,0 C0.22,1 0.36,1 1,1');

/**
 * Deterministic GSAP-eased progress helper driven strictly by Remotion frame.
 */
export function useGsapSeek(startFrame, durationFrames, ease = WB_EASE) {
  const frame = useCurrentFrame();
  const raw = Math.max(0, Math.min(1, (frame - startFrame) / Math.max(1, durationFrames)));
  return useMemo(() => {
    const state = { v: 0 };
    const tl = gsap.timeline({ paused: true });
    tl.to(state, { v: 1, duration: 1, ease });
    tl.progress(raw);
    return state.v;
  }, [raw, ease]);
}

/**
 * Bounding-box-aware CameraRig: maps world (cx, cy) to usable viewport center (540, 1030)
 * between header (y=0..300) and footer (y=1760..1920), with smooth GSAP-eased keyframes.
 */
export function CameraRig({ keyframes, children }) {
  const frame = useCurrentFrame();
  const frames = keyframes.map((k) => k.frame);
  const cx = interpolate(frame, frames, keyframes.map((k) => k.x), { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const cy = interpolate(frame, frames, keyframes.map((k) => k.y), { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const s = interpolate(frame, frames, keyframes.map((k) => k.scale), { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });

  const tx = 540 - cx * s;
  const ty = 1030 - cy * s;
  return (
    <g transform={`translate(${tx.toFixed(2)} ${ty.toFixed(2)}) scale(${s.toFixed(4)})`}>
      {children}
    </g>
  );
}

/**
 * ProgressiveRoute: D3 Catmull-Rom curve + GSAP MotionPathPlugin exact packet positioning + arrowhead.
 */
export function ProgressiveRoute({
  points,
  drawProgress = 1,
  packetProgress = null,
  packetLabel = '',
  packetSub = '',
  packetFill = BrandTokens.pastelYellow,
  stroke = BrandTokens.ink,
  strokeWidth = 4,
  dashed = false,
}) {
  const pathGen = useMemo(() => line().x((d) => d[0]).y((d) => d[1]).curve(curveCatmullRom.alpha(0.5)), []);
  const d = useMemo(() => pathGen(points), [pathGen, points]);
  const rawPath = useMemo(() => {
    const rp = MotionPathPlugin.stringToRawPath(d);
    MotionPathPlugin.cacheRawPathMeasurements(rp);
    return rp;
  }, [d]);
  const totalLen = rawPath.totalLength || 200;

  if (drawProgress <= 0) return null;

  const endPt = MotionPathPlugin.getPositionOnPath(rawPath, Math.min(1, drawProgress), true);
  let pkt = null;
  if (packetProgress !== null && packetProgress >= 0 && packetProgress <= 1) {
    pkt = MotionPathPlugin.getPositionOnPath(rawPath, packetProgress, false);
  }

  return (
    <g>
      <path
        d={d}
        fill="none"
        stroke={stroke}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeDasharray={dashed ? '12 9' : `${totalLen} ${totalLen}`}
        strokeDashoffset={dashed ? 0 : totalLen * (1 - Math.min(1, drawProgress))}
      />
      {drawProgress > 0.88 && (
        <g transform={`translate(${endPt.x.toFixed(1)} ${endPt.y.toFixed(1)}) rotate(${endPt.angle.toFixed(1)})`}>
          <path d="M -14 -9 L 2 0 L -14 9" fill="none" stroke={stroke} strokeWidth={strokeWidth} strokeLinecap="round" strokeLinejoin="round" />
        </g>
      )}
      {pkt && (
        <g transform={`translate(${pkt.x.toFixed(1)} ${pkt.y.toFixed(1)})`}>
          <rect x={-88} y={-28} width={176} height={packetSub ? 60 : 48} rx={14} fill={packetFill} stroke={BrandTokens.ink} strokeWidth={2.8} />
          <text x={0} y={packetSub ? -4 : 6} textAnchor="middle" fontSize={18} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.ink}>
            {packetLabel}
          </text>
          {packetSub && (
            <text x={0} y={18} textAnchor="middle" fontSize={14} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.secondary}>
              {packetSub}
            </text>
          )}
        </g>
      )}
    </g>
  );
}

/**
 * KineticTitle: Spring-driven heading reveal with hand-drawn underline.
 */
export function KineticTitle({ text, subtitle, startFrame = 0 }) {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const p = spring({ frame: Math.max(0, frame - startFrame), fps, config: { damping: 16, stiffness: 140 } });
  const yOff = interpolate(p, [0, 1], [16, 0]);
  const lineP = useGsapSeek(startFrame + 4, 14, 'power3.out');

  return (
    <g opacity={p} transform={`translate(0 ${yOff.toFixed(1)})`}>
      <text x={76} y={185} fontSize={58} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>
        {text}
      </text>
      <line x1={76} y1={208} x2={76 + 560 * lineP} y2={208} stroke={BrandTokens.accent} strokeWidth={5} strokeLinecap="round" />
      {subtitle && (
        <text x={76} y={252} fontSize={28} fontFamily={BrandTokens.fonts.note} fill={BrandTokens.secondary}>
          {subtitle}
        </text>
      )}
    </g>
  );
}

/**
 * ConnectedHuman: Clean, connected human avatar with subtle tap motion.
 */
export function ConnectedHuman({ x, y, scale = 1, label = 'Customer', tapLift = 0 }) {
  return (
    <g transform={`translate(${x} ${y - tapLift * 8}) scale(${scale})`}>
      <ellipse cx={0} cy={64} rx={36} ry={13} fill={BrandTokens.isometric.platformTop} stroke={BrandTokens.secondary} strokeWidth={1.6} />
      <path d="M -28 62 L -28 38 Q -28 16 0 16 Q 28 16 28 38 L 28 62 Z" fill={BrandTokens.pastelPurple} stroke={BrandTokens.ink} strokeWidth={2.6} strokeLinejoin="round" />
      <circle cx={0} cy={-4} r={21} fill={BrandTokens.pastelBlue} stroke={BrandTokens.ink} strokeWidth={2.6} />
      <text x={0} y={102} textAnchor="middle" fontSize={24} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>{label}</text>
    </g>
  );
}

/**
 * MobileAppInteractive: Hero smartphone with button press scale, order-card-to-packet morph, loading, and 201 Created payoff.
 */
export function MobileAppInteractive({
  x,
  y,
  scale = 1,
  state = 'order',
  buttonPress = 0,
  tapRipple = 0,
  morphOut = 0,
  confirmPop = 1,
  spinnerAngle = 0,
  browseScroll = 0,
  browseSelected = false,
}) {
  const pw = 236, ph = 376;
  const btnScale = 1 - 0.09 * buttonPress;
  const cardShiftX = morphOut * 140;
  const cardShiftY = morphOut * -20;
  const cardScale = 1 - 0.35 * morphOut;
  const cardOpacity = 1 - morphOut;

  return (
    <g transform={`translate(${x} ${y}) scale(${scale})`}>
      <rect x={9} y={9} width={pw} height={ph} rx={32} fill={BrandTokens.isometric.purpleSide1} stroke={BrandTokens.ink} strokeWidth={2.8} />
      <rect x={0} y={0} width={pw} height={ph} rx={32} fill={BrandTokens.pastelBlue} stroke={BrandTokens.ink} strokeWidth={3} />
      <rect x={14} y={26} width={pw - 28} height={ph - 56} rx={18} fill={BrandTokens.paper} stroke={BrandTokens.ink} strokeWidth={1.8} />
      <rect x={pw / 2 - 28} y={10} width={56} height={6} rx={3} fill={BrandTokens.ink} />
      <rect x={pw / 2 - 36} y={ph - 17} width={72} height={6} rx={3} fill={BrandTokens.ink} />

      <rect x={24} y={40} width={pw - 48} height={40} rx={12} fill={BrandTokens.pastelPurple} stroke={BrandTokens.ink} strokeWidth={1.8} />
      <text x={pw / 2} y={66} textAnchor="middle" fontSize={20} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>Food App</text>

      {state === 'browse' && (
        <g>
          <clipPath id="menu-clip">
            <rect x={22} y={88} width={pw - 44} height={198} rx={10} />
          </clipPath>
          <g clipPath="url(#menu-clip)">
            <g transform={`translate(0 ${(-browseScroll * 52).toFixed(1)})`}>
              <rect x={26} y={94} width={pw - 52} height={54} rx={12} fill={browseSelected ? BrandTokens.pastelGreen : '#FFFFFF'} stroke={BrandTokens.ink} strokeWidth={browseSelected ? 2.4 : 1.6} />
              <text x={38} y={118} fontSize={17} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>Masala Bowl</text>
              <text x={38} y={138} fontSize={14} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.secondary}>₹299 {browseSelected ? '· Added ✓' : ''}</text>

              <rect x={26} y={156} width={pw - 52} height={54} rx={12} fill="#FFFFFF" stroke={BrandTokens.ink} strokeWidth={1.6} />
              <text x={38} y={180} fontSize={17} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>Garlic Naan</text>
              <text x={38} y={200} fontSize={14} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.secondary}>₹60 · Fresh</text>

              <rect x={26} y={218} width={pw - 52} height={54} rx={12} fill="#FFFFFF" stroke={BrandTokens.ink} strokeWidth={1.6} />
              <text x={38} y={242} fontSize={17} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>Mango Lassi</text>
              <text x={38} y={262} fontSize={14} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.secondary}>₹90 · Chilled</text>
            </g>
          </g>
          <rect x={26} y={292} width={pw - 52} height={38} rx={12} fill={browseSelected ? BrandTokens.pastelYellow : BrandTokens.pastelBlue} stroke={BrandTokens.ink} strokeWidth={1.8} />
          <text x={pw / 2} y={316} textAnchor="middle" fontSize={16} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.ink}>
            {browseSelected ? 'Cart: 1 item (₹299)' : 'GET /menu · Browsing'}
          </text>
        </g>
      )}

      {state === 'order' && (
        <g>
          <g transform={`translate(${cardShiftX.toFixed(1)} ${cardShiftY.toFixed(1)}) scale(${cardScale.toFixed(3)})`} opacity={cardOpacity}>
            <rect x={24} y={96} width={pw - 48} height={110} rx={14} fill="#FFFFFF" stroke={BrandTokens.ink} strokeWidth={1.8} />
            <text x={38} y={128} fontSize={20} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>1x Masala Bowl</text>
            <text x={38} y={158} fontSize={17} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.secondary}>qty: 1 · ₹299</text>
            <text x={38} y={186} fontSize={15} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.accent}>item_id: bowl_01</text>
          </g>

          <g transform={`translate(${pw / 2} 252) scale(${btnScale.toFixed(3)}) translate(${-pw / 2} -252)`}>
            <rect x={28} y={224} width={pw - 56} height={58} rx={16} fill={buttonPress > 0.2 ? BrandTokens.pastelGreen : BrandTokens.pastelYellow} stroke={BrandTokens.ink} strokeWidth={2.6} />
            <text x={pw / 2} y={260} textAnchor="middle" fontSize={22} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>Place Order</text>
          </g>

          {tapRipple > 0 && tapRipple < 1 && (
            <circle cx={pw / 2} cy={252} r={16 + tapRipple * 44} fill="none" stroke={BrandTokens.accent} strokeWidth={4 * (1 - tapRipple)} opacity={1 - tapRipple} />
          )}
        </g>
      )}

      {state === 'loading' && (
        <g>
          <rect x={24} y={108} width={pw - 48} height={170} rx={16} fill="#FFFFFF" stroke={BrandTokens.secondary} strokeWidth={1.8} />
          <g transform={`translate(${pw / 2} 174) rotate(${spinnerAngle})`}>
            <circle cx={0} cy={0} r={28} fill="none" stroke={BrandTokens.pastelBlue} strokeWidth={6} />
            <path d="M 0 -28 A 28 28 0 0 1 28 0" fill="none" stroke={BrandTokens.accent} strokeWidth={6} strokeLinecap="round" />
          </g>
          <text x={pw / 2} y={242} textAnchor="middle" fontSize={19} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.secondary}>Waiting for API...</text>
        </g>
      )}

      {state === 'confirmed' && (
        <g transform={`translate(${pw / 2} 195) scale(${confirmPop.toFixed(3)}) translate(${-pw / 2} -195)`}>
          <rect x={24} y={100} width={pw - 48} height={192} rx={18} fill={BrandTokens.pastelGreen} stroke={BrandTokens.ink} strokeWidth={2.6} />
          <circle cx={pw / 2} cy={154} r={28} fill="#FFFFFF" stroke={BrandTokens.ink} strokeWidth={2.6} />
          <path d={`M ${pw / 2 - 13} 156 L ${pw / 2 - 3} 166 L ${pw / 2 + 15} 143`} fill="none" stroke={BrandTokens.ink} strokeWidth={5} strokeLinecap="round" strokeLinejoin="round" />
          <text x={pw / 2} y={216} textAnchor="middle" fontSize={22} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>Order Confirmed!</text>
          <text x={pw / 2} y={246} textAnchor="middle" fontSize={17} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.ink}>Order #4821</text>
          <text x={pw / 2} y={272} textAnchor="middle" fontSize={16} fontFamily={BrandTokens.fonts.note} fill={BrandTokens.secondary}>Preparing your food</text>
        </g>
      )}
    </g>
  );
}

/**
 * ServerRackNode: Shows meaningful data transformation (Payload -> Validate & Price -> Order #4821).
 */
export function ServerRackNode({ x, y, stage = 0, opacity = 1, gearAngle = 0 }) {
  if (opacity <= 0.01) return null;
  const led = stage === 0 ? BrandTokens.pastelBlue : stage < 3 ? BrandTokens.pastelYellow : BrandTokens.pastelGreen;
  return (
    <g transform={`translate(${x} ${y})`} opacity={opacity}>
      <rect x={10} y={10} width={290} height={260} rx={24} fill={BrandTokens.isometric.purpleSide1} stroke={BrandTokens.ink} strokeWidth={2.8} />
      <rect x={0} y={0} width={290} height={260} rx={24} fill={BrandTokens.pastelPurple} stroke={BrandTokens.ink} strokeWidth={3} />
      <rect x={18} y={18} width={254} height={46} rx={12} fill={BrandTokens.paper} stroke={BrandTokens.ink} strokeWidth={2} />
      <circle cx={42} cy={41} r={10} fill={led} stroke={BrandTokens.ink} strokeWidth={2} />
      <text x={62} y={48} fontSize={22} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>API Server</text>
      <g transform={`translate(242 41) rotate(${gearAngle})`}>
        <circle cx={0} cy={0} r={10} fill="none" stroke={BrandTokens.ink} strokeWidth={2.2} strokeDasharray="4 3" />
      </g>

      {/* Step 1: Input JSON */}
      <rect x={18} y={78} width={254} height={48} rx={10} fill={stage >= 1 ? BrandTokens.pastelYellow : '#FFFFFF'} stroke={BrandTokens.ink} strokeWidth={1.8} />
      <text x={30} y={108} fontSize={16} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.ink}>
        {stage >= 1 ? 'IN: {bowl_01, qty: 1}' : 'Idle — waiting...'}
      </text>

      {/* Step 2: Transform / Compute */}
      <rect x={18} y={136} width={254} height={48} rx={10} fill={stage >= 2 ? BrandTokens.pastelBlue : '#FFFFFF'} stroke={BrandTokens.ink} strokeWidth={1.8} />
      <text x={30} y={166} fontSize={16} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.ink}>
        {stage >= 2 ? 'CALC: 1 × ₹299 = ₹299' : 'Validate & price...'}
      </text>

      {/* Step 3: Output Order Record */}
      <rect x={18} y={194} width={254} height={48} rx={10} fill={stage >= 3 ? BrandTokens.pastelGreen : '#FFFFFF'} stroke={BrandTokens.ink} strokeWidth={1.8} />
      <text x={30} y={224} fontSize={16} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.ink}>
        {stage >= 3 ? 'OUT: Order #4821 ready' : 'Build order record...'}
      </text>
    </g>
  );
}

/**
 * DatabaseCylinderNode: Database cylinder with existing rows + animated #4821 row insertion.
 */
export function DatabaseCylinderNode({ x, y, insertProgress = 0, opacity = 1 }) {
  if (opacity <= 0.01) return null;
  const dropY = interpolate(insertProgress, [0, 1], [-52, 134]);
  const committed = insertProgress > 0.85;

  return (
    <g transform={`translate(${x} ${y})`} opacity={opacity}>
      <path d="M 0 36 L 0 210 A 135 34 0 0 0 270 210 L 270 36 Z" fill={BrandTokens.pastelPink} stroke={BrandTokens.ink} strokeWidth={3} />
      <ellipse cx={135} cy={36} rx={135} ry={34} fill={BrandTokens.isometric.pinkSide1} stroke={BrandTokens.ink} strokeWidth={3} />
      <text x={135} y={43} textAnchor="middle" fontSize={22} fontFamily={BrandTokens.fonts.main} fill={BrandTokens.ink}>Orders DB</text>

      {/* Existing rows */}
      <rect x={28} y={76} width={214} height={24} rx={6} fill="#FFFFFF" opacity={0.85} stroke={BrandTokens.ink} strokeWidth={1.4} />
      <text x={40} y={93} fontSize={14} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.secondary}>#4819 · ₹420 · DONE</text>
      <rect x={28} y={105} width={214} height={24} rx={6} fill="#FFFFFF" opacity={0.85} stroke={BrandTokens.ink} strokeWidth={1.4} />
      <text x={40} y={122} fontSize={14} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.secondary}>#4820 · ₹180 · DONE</text>

      {/* Animated new row #4821 */}
      {insertProgress > 0 && (
        <g transform={`translate(28 ${dropY.toFixed(1)})`}>
          <rect x={0} y={0} width={214} height={32} rx={8} fill={committed ? BrandTokens.pastelGreen : BrandTokens.pastelYellow} stroke={BrandTokens.ink} strokeWidth={2.2} />
          <text x={107} y={21} textAnchor="middle" fontSize={15} fontFamily={BrandTokens.fonts.code} fill={BrandTokens.ink}>
            {committed ? '✓ #4821 · ₹299 · NEW' : 'INSERT #4821 · ₹299'}
          </text>
        </g>
      )}
    </g>
  );
}
