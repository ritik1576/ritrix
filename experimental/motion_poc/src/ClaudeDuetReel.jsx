import React from 'react';
import { AbsoluteFill, Img, interpolate, spring, staticFile, useCurrentFrame, useVideoConfig } from 'remotion';
import { BrandTokens } from './theme';
import timingData from './data/claude_duet_timing.json';

const FONT_CSS = `
@font-face { font-family: 'Excalifont'; src: url('${staticFile('fonts/Excalifont-Regular.ttf')}') format('truetype'); }
@font-face { font-family: 'Caveat'; src: url('${staticFile('fonts/Caveat-Medium.ttf')}') format('truetype'); }
@font-face { font-family: 'JetBrainsMono'; src: url('${staticFile('fonts/JetBrainsMono-Regular.ttf')}') format('truetype'); }
`;

function PhoneFrame({ children, scale = 1, tiltDeg = 0, yOffset = 0 }) {
  return (
    <div
      style={{
        position: 'absolute',
        left: '50%',
        top: 860 + yOffset,
        width: 470,
        height: 820,
        transform: `translate(-50%, -50%) scale(${scale}) rotate(${tiltDeg}deg)`,
        borderRadius: 56,
        backgroundColor: '#1E1E22',
        padding: 16,
        boxShadow: '16px 22px 0px rgba(23,23,23,0.16), 0 18px 40px rgba(0,0,0,0.14)',
        border: `4px solid ${BrandTokens.ink}`,
      }}
    >
      {/* 2.5D side bezel depth */}
      <div
        style={{
          width: '100%',
          height: '100%',
          borderRadius: 42,
          backgroundColor: BrandTokens.paper,
          border: `3px solid ${BrandTokens.ink}`,
          overflow: 'hidden',
          display: 'flex',
          flexDirection: 'column',
          position: 'relative',
        }}
      >
        {/* Status bar */}
        <div
          style={{
            height: 48,
            padding: '10px 26px 0',
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            fontFamily: 'JetBrainsMono, monospace',
            fontSize: 18,
            fontWeight: 700,
            color: BrandTokens.ink,
          }}
        >
          <span>9:41</span>
          <div style={{ width: 96, height: 22, borderRadius: 12, backgroundColor: BrandTokens.ink }} />
          <span>5G</span>
        </div>
        <div style={{ flex: 1, padding: '16px 24px 24px', position: 'relative' }}>{children}</div>
      </div>
    </div>
  );
}

function Card({ bg = '#FFFFFF', children, style = {} }) {
  return (
    <div
      style={{
        backgroundColor: bg,
        border: `3px solid ${BrandTokens.ink}`,
        borderRadius: 22,
        boxShadow: '5px 6px 0px rgba(23,23,23,0.18)',
        padding: '16px 20px',
        ...style,
      }}
    >
      {children}
    </div>
  );
}

export function ClaudeDuetReel() {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = frame / fps;

  // Scene boundaries from claude_duet_timing.json:
  // S0 Hook: 0 -> 7.858s (0 -> 236)
  // S1 Remote Control & Deploy: 7.858 -> 19.58s (236 -> 587)
  // S2 Credits & CTA: 19.58 -> 30.044s (587 -> 901)
  const s0 = t < 7.858;
  const s1 = t >= 7.858 && t < 19.58;
  const s2 = t >= 19.58;

  // Dynamic hero phone zoom & subtle tilt
  const phoneScale = interpolate(
    frame,
    [0, 14, 180, 236, 255, 587, 608, 740, 765, 901],
    [0.82, 1.06, 1.06, 0.98, 1.02, 1.02, 0.98, 1.0, 1.05, 1.05],
    { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' }
  );
  const phoneTilt = interpolate(
    frame,
    [0, 18, 236, 255, 587, 608, 765, 901],
    [-2.5, 0, 0, 1.2, 0, -1.2, 0, 0],
    { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' }
  );

  // Header content per scene
  let badgeText = 'AI UPDATE · CLAUDE DUET';
  let titleText = 'Har Week $500 Free Credits?';
  let subText = 'Anthropic ka naya proactive AI app';
  if (s1) {
    badgeText = 'PROACTIVE AI AGENT';
    titleText = 'Remote Control + Deploy!';
    subText = 'Kahin se bhi computer & plugins chalao';
  } else if (s2 && t < 23.8) {
    badgeText = 'WEEKLY CREDITS';
    titleText = '$500 Har Week Milenge!';
    subText = 'Pro · Max · Ultra · Team subscribers';
  } else if (s2) {
    badgeText = 'GET DETAILS IN DM';
    titleText = 'Comment "SEND" Below!';
    subText = 'Link & setup guide seedha DM mein';
  }

  // Animated $500 counter in Hook
  const creditCounter = Math.round(
    interpolate(frame, [65, 115], [0, 500], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' })
  );

  // Scan progress in Scene 1
  const scanProg = interpolate(frame, [255, 385], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const cloudProg = interpolate(frame, [405, 555], [0, 100], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });

  // Comment / DM pop in Scene 2
  const dmPop = spring({ frame: Math.max(0, frame - 750), fps, config: { damping: 14, stiffness: 160 } });

  // Current subtitle cue
  const activeCue = timingData.cues.find((c) => t >= c.start - 0.08 && t <= c.end + 0.14);

  return (
    <AbsoluteFill style={{ backgroundColor: BrandTokens.paper, fontFamily: 'Excalifont, sans-serif', color: BrandTokens.ink }}>
      <style>{FONT_CSS}</style>

      {/* Subtle warm grid */}
      <svg width="1080" height="1920" style={{ position: 'absolute', inset: 0, opacity: 0.25 }}>
        <defs>
          <pattern id="grid" width="48" height="48" patternUnits="userSpaceOnUse">
            <path d="M 48 0 L 0 0 0 48" fill="none" stroke="#D8D2C5" strokeWidth="1.5" />
          </pattern>
        </defs>
        <rect width="1080" height="1920" fill="url(#grid)" />
      </svg>

      {/* Top safe header */}
      <div style={{ position: 'absolute', top: 105, left: 72, right: 72, textAlign: 'center' }}>
        <div
          style={{
            display: 'inline-block',
            backgroundColor: BrandTokens.pastelBlue,
            border: `2.5px solid ${BrandTokens.ink}`,
            borderRadius: 999,
            padding: '8px 22px',
            fontFamily: 'JetBrainsMono, monospace',
            fontSize: 21,
            fontWeight: 700,
            letterSpacing: 1.2,
            marginBottom: 16,
          }}
        >
          {badgeText}
        </div>
        <div style={{ fontSize: 60, lineHeight: 1.08, fontWeight: 400 }}>{titleText}</div>
        <div
          style={{
            width: 340,
            height: 6,
            backgroundColor: BrandTokens.accent,
            borderRadius: 4,
            margin: '12px auto 10px',
          }}
        />
        <div style={{ fontFamily: 'Caveat, sans-serif', fontSize: 34, color: BrandTokens.secondary }}>{subText}</div>
      </div>

      {/* Hero 2.5D Phone */}
      <PhoneFrame scale={phoneScale} tiltDeg={phoneTilt} yOffset={30}>
        {s0 && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 18, height: '100%', justifyContent: 'center' }}>
            <Card bg="#FFFFFF" style={{ textAlign: 'center', padding: '18px 16px' }}>
              <div style={{ fontFamily: 'JetBrainsMono, monospace', fontSize: 18, fontWeight: 700, color: BrandTokens.secondary, marginBottom: 10 }}>
                ANTHROPIC LAUNCH
              </div>
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 14 }}>
                <Img
                  src={staticFile('images/claude_logo.png')}
                  style={{ width: 92, height: 92, objectFit: 'contain', borderRadius: 18 }}
                />
                <span style={{ fontSize: 34, fontWeight: 700, color: BrandTokens.accent }}>→</span>
                <Img
                  src={staticFile('images/claude_duet_logo.jpg')}
                  style={{ width: 215, height: 92, objectFit: 'contain', borderRadius: 14 }}
                />
              </div>
              <div style={{ fontSize: 22, color: BrandTokens.secondary, marginTop: 10 }}>
                Standalone Proactive AI App
              </div>
            </Card>

            <Card
              bg={BrandTokens.pastelGreen}
              style={{
                textAlign: 'center',
                padding: '26px 18px',
                transform: `scale(${spring({ frame: Math.max(0, frame - 50), fps, config: { damping: 12 } })})`,
              }}
            >
              <div style={{ fontFamily: 'JetBrainsMono, monospace', fontSize: 20, fontWeight: 700 }}>
                PROMO CREDITS
              </div>
              <div style={{ fontSize: 72, lineHeight: 1.05, fontFamily: 'JetBrainsMono, monospace', fontWeight: 700 }}>
                ${creditCounter}
              </div>
              <div
                style={{
                  display: 'inline-block',
                  marginTop: 8,
                  backgroundColor: BrandTokens.pastelYellow,
                  border: `2.5px solid ${BrandTokens.ink}`,
                  borderRadius: 12,
                  padding: '6px 18px',
                  fontSize: 26,
                }}
              >
                FREE EVERY WEEK
              </div>
            </Card>

            <div style={{ textAlign: 'center', fontFamily: 'Caveat, sans-serif', fontSize: 30, color: BrandTokens.accent }}>
              iOS · Android · Mac · Web
            </div>
          </div>
        )}

        {s1 && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 16, paddingTop: 6 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10, backgroundColor: '#FFFFFF', border: `2px solid ${BrandTokens.ink}`, borderRadius: 14, padding: '4px 12px' }}>
                <Img
                  src={staticFile('images/claude_duet_logo.jpg')}
                  style={{ width: 138, height: 42, objectFit: 'contain' }}
                />
              </div>
              <span
                style={{
                  backgroundColor: BrandTokens.pastelMint,
                  border: `2px solid ${BrandTokens.ink}`,
                  borderRadius: 999,
                  padding: '4px 14px',
                  fontFamily: 'JetBrainsMono, monospace',
                  fontSize: 17,
                  fontWeight: 700,
                }}
              >
                ACTIVE AGENT
              </span>
            </div>

            <Card bg={BrandTokens.pastelYellow}>
              <div style={{ fontFamily: 'JetBrainsMono, monospace', fontSize: 18, fontWeight: 700, marginBottom: 6 }}>
                REMOTE COMPUTER CONTROL
              </div>
              <div style={{ fontSize: 24, marginBottom: 8 }}>
                • Phone se apna Mac / PC control ✓
              </div>
              <div style={{ fontSize: 24 }}>
                • Terminal, files & browser ready ✓
              </div>
              <div
                style={{
                  marginTop: 10,
                  height: 10,
                  borderRadius: 6,
                  backgroundColor: '#FFF',
                  border: `2px solid ${BrandTokens.ink}`,
                  overflow: 'hidden',
                }}
              >
                <div style={{ width: `${Math.round(scanProg * 100)}%`, height: '100%', backgroundColor: BrandTokens.pastelGreen }} />
              </div>
            </Card>

            <Card bg={BrandTokens.pastelBlue}>
              <div style={{ fontFamily: 'JetBrainsMono, monospace', fontSize: 18, fontWeight: 700, marginBottom: 6 }}>
                PLUGINS · GITHUB & VERCEL
              </div>
              <div style={{ fontSize: 24, marginBottom: 10 }}>
                Kahin se bhi live deployment!
              </div>
              <div style={{ display: 'flex', justifyContent: 'space-between', fontFamily: 'JetBrainsMono, monospace', fontSize: 18 }}>
                <span>{cloudProg >= 99 ? 'Deployed Live ✓' : 'Deploying to Vercel...'}</span>
                <span>{Math.round(cloudProg)}%</span>
              </div>
              <div
                style={{
                  marginTop: 8,
                  height: 12,
                  borderRadius: 6,
                  backgroundColor: '#FFF',
                  border: `2px solid ${BrandTokens.ink}`,
                  overflow: 'hidden',
                }}
              >
                <div style={{ width: `${Math.round(cloudProg)}%`, height: '100%', backgroundColor: BrandTokens.accent }} />
              </div>
            </Card>

            <Card bg="#FFFFFF" style={{ padding: '12px 18px' }}>
              <div style={{ fontSize: 22, color: BrandTokens.secondary }}>
                Safety: Live push se pehle approval
              </div>
            </Card>
          </div>
        )}

        {s2 && t < 23.8 && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 18, height: '100%', justifyContent: 'center' }}>
            <div style={{ display: 'flex', justifyContent: 'center', alignItems: 'center', gap: 14, backgroundColor: '#FFFFFF', border: `2.5px solid ${BrandTokens.ink}`, borderRadius: 18, padding: '10px 16px' }}>
              <Img src={staticFile('images/claude_logo.png')} style={{ width: 56, height: 56, objectFit: 'contain' }} />
              <span style={{ fontSize: 24, color: BrandTokens.secondary }}>+</span>
              <Img src={staticFile('images/claude_duet_logo.jpg')} style={{ width: 150, height: 56, objectFit: 'contain' }} />
            </div>
            <Card bg={BrandTokens.pastelGreen} style={{ textAlign: 'center', padding: '24px 18px' }}>
              <div style={{ fontFamily: 'JetBrainsMono, monospace', fontSize: 20, fontWeight: 700 }}>
                RECURRING WEEKLY RESET
              </div>
              <div style={{ fontSize: 64, fontFamily: 'JetBrainsMono, monospace', fontWeight: 700, marginTop: 6 }}>
                $500 / wk
              </div>
              <div style={{ fontSize: 26, marginTop: 6 }}>Har week fresh credits milenge!</div>
            </Card>

            <Card bg={BrandTokens.pastelYellow}>
              <div style={{ fontFamily: 'JetBrainsMono, monospace', fontSize: 18, fontWeight: 700, marginBottom: 10 }}>
                ELIGIBLE PAID PLANS
              </div>
              <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10 }}>
                {['Pro', 'Max', 'Ultra', 'Team'].map((tier) => (
                  <span
                    key={tier}
                    style={{
                      backgroundColor: '#FFFFFF',
                      border: `2.5px solid ${BrandTokens.ink}`,
                      borderRadius: 12,
                      padding: '8px 18px',
                      fontSize: 25,
                      fontFamily: 'JetBrainsMono, monospace',
                      fontWeight: 700,
                    }}
                  >
                    {tier} ✓
                  </span>
                ))}
              </div>
            </Card>
          </div>
        )}

        {s2 && t >= 23.8 && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 18, height: '100%', justifyContent: 'center' }}>
            <div style={{ fontSize: 32, textAlign: 'center' }}>Comments</div>
            <Card bg="#FFFFFF" style={{ padding: '14px 18px' }}>
              <div style={{ fontFamily: 'JetBrainsMono, monospace', fontSize: 18, color: BrandTokens.secondary }}>
                @dev_rahul
              </div>
              <div style={{ fontSize: 34, marginTop: 4 }}>SEND</div>
            </Card>

            <Card
              bg={BrandTokens.pastelGreen}
              style={{
                padding: '20px 18px',
                transform: `scale(${dmPop})`,
              }}
            >
              <div style={{ fontFamily: 'JetBrainsMono, monospace', fontSize: 18, fontWeight: 700 }}>
                @ritrrix · AUTO DM SENT ✓
              </div>
              <div style={{ fontSize: 26, marginTop: 6 }}>
                Claude Duet link + setup details aapke DM mein bhej di!
              </div>
            </Card>

            <div
              style={{
                textAlign: 'center',
                backgroundColor: BrandTokens.pastelYellow,
                border: `3px solid ${BrandTokens.ink}`,
                borderRadius: 18,
                padding: '14px 18px',
                fontSize: 30,
              }}
            >
              Comment "SEND" + Follow!
            </div>
          </div>
        )}
      </PhoneFrame>

      {/* Bottom Subtitles in Safe Area */}
      {activeCue && (
        <div
          style={{
            position: 'absolute',
            bottom: 185,
            left: 72,
            right: 72,
            display: 'flex',
            justifyContent: 'center',
          }}
        >
          <div
            style={{
              backgroundColor: 'rgba(255, 255, 255, 0.94)',
              border: `3px solid ${BrandTokens.ink}`,
              borderRadius: 20,
              padding: '14px 26px',
              boxShadow: '4px 5px 0px rgba(23,23,23,0.16)',
              fontSize: 36,
              lineHeight: 1.25,
              textAlign: 'center',
              maxWidth: 920,
            }}
          >
            {activeCue.text}
          </div>
        </div>
      )}

      {/* Footer */}
      <div
        style={{
          position: 'absolute',
          bottom: 92,
          left: 0,
          right: 0,
          textAlign: 'center',
          fontFamily: 'JetBrainsMono, monospace',
          fontSize: 22,
          color: BrandTokens.secondary,
        }}
      >
        RITRIX · @ritrrix
      </div>
    </AbsoluteFill>
  );
}
