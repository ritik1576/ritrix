# Viral Reel Studio — Style Reference Guide

This folder contains style references, visual benchmarks, and editing guidelines for generating scroll-stopping, high-retention tech videos for LinkedIn and Instagram.

---

## 🎨 Visual Identity & Color Palette

| Token | Hex | Usage |
|---|---|---|
| **Background Dark** | `#090D16` / `#0B0F19` | Deep blueprint canvas background |
| **Surface Card** | `#131B2E` / `#161F36` | Bento box cards, browser window surfaces |
| **Grid Lines** | `#1E293B` (alpha 0.35) | 3D perspective grid lines & blueprint axes |
| **Border Stroke** | `#263452` | 1.5px subtle card borders |
| **Primary Text** | `#F8FAFC` | Main headlines & hook copy |
| **Muted Text** | `#94A3B8` | Subtitles, metadata, author handle |
| **Vibrant Red Pill** | `#EF4444` / `#F43F5E` | Urgent callouts, price/cost hooks (`TOTAL COST ₹0`) |
| **Electric Cyan** | `#38BDF8` | Technical keywords, progress indicators |
| **Neon Purple** | `#A855F7` | AI badges, tool category tags |
| **Terminal Green** | `#22C55E` | Live success states, percentages |

---

## 📐 Layout & Motion Rules

For narration-led Engineering Whiteboard explainers, use the shared
[`engine/motion/MOTION_GUIDELINES.md`](../engine/motion/MOTION_GUIDELINES.md)
rules for voice pacing, pauses, audio-derived scene timing, and duration.

1. **Aspect Ratios**:
   - **LinkedIn**: 4:5 vertical (`1080 × 1350`) — highest feed real-estate without black bars.
   - **Instagram Reels / YouTube Shorts**: 9:16 vertical (`1080 × 1920`).

2. **3D Perspective Canvas**:
   - Never use flat static solid backgrounds.
   - Tilt background grid in isometric / 3D space (`rotateX(55deg) rotateZ(-15deg)` or matrix projection) with ruler markings.

3. **2x2 Bento Grid**:
   - Numbered tool / feature cards (`01`, `02`, `03`, `04`).
   - Glowing hover/focus border when active tool is referenced.

4. **Typography Hierarchy**:
   - **Hook**: 44–48px Heavy Sans-Serif (`Helvetica Neue Heavy` / `Inter Bold`).
   - **Captions**: Dual-font pairing:
     - Standard words: Bold Sans-Serif.
     - Emphasized words / quotes: Italic Serif (`Georgia Italic` / `Playfair Display`) enclosed in red/cyan highlight pills.

5. **Retention & Pacing**:
   - Let total length follow measured narration plus the closing hold; do not force a 30-second duration.
   - Beat changes every 3–4 seconds (pan, zoom, card reveal, text switch).
   - Dynamic pan & zoom on mobile details (never show unreadable desktop UI).
