# 🎬 Viral Reel Studio

> **Zero-Cost Automated Video Engine** for high-retention tech videos, LinkedIn carousels, and Instagram Reels.  
> Built with **Google Antigravity**, **HyperFrames motion design**, **Edge-TTS**, and **Whisper**.

---

## 🏗️ Studio Architecture

```
viral-reel-studio/
├── raw-footage/         # 📹 Raw screen recordings & screen captures (.mov, .mp4)
│   └── chatgpt_transformer_raw.mov
├── style-reference/     # 🎨 Aesthetic benchmarks, colors, fonts & editing rules
│   ├── README.md        # Style guide specifications
│   └── style_guide.json # Machine-readable config (dimensions, hex colors, fonts)
├── export/              # 🚀 Production-ready exported videos
│   ├── chatgpt-transformer-linkedin.mp4 (Dynamic zoom, Lo-Fi beat, 26s)
│   ├── load-balancing-linkedin.mp4
│   └── google-maps-astar.mp4
├── engine/              # ⚙️ Automated Video Engine & Templates
│   ├── run.py           # Master automation coordinator
│   ├── templates/       # 3D Blueprint & Bento motion templates
│   │   └── bento_blueprint.html
│   ├── voice/           # Edge-TTS Neural Voice generator (Hindi/Hinglish/English)
│   │   └── generate_voice.py
│   ├── subtitles/       # Whisper word-level timed captions
│   └── renderer/        # Hardware-accelerated compositor & encoder
├── package.json         # Studio project manifest
└── .venv/               # Isolated Python environment for zero-cost AI tools
```

---

## 🛠️ The 4 Free Tools (₹0 / $0 Cost Stack)

| Tool | Purpose | Status |
|---|---|---|
| **HyperFrames** | 3D blueprint grids, Bento Box cards, floating UI mockups | ✅ Configured in `engine/templates/` |
| **FFmpeg / AVFoundation** | Hardware-accelerated video decoding, pan & zoom, audio blending | ✅ Integrated |
| **Whisper** | Subtitle word-timing generator for animated kinetic captions | ✅ Configured |
| **Edge-TTS** | Free, zero-API-key neural voices (`hi-IN-MadhurNeural`, `en-US-ChristopherNeural`) | ✅ Installed in `.venv` & active |

---

## 🚀 How to Use

### 1. Trigger via Antigravity Prompt (Recommended)
Just prompt Antigravity:
```text
"Setup Video Engine on <Topic>"
```
Example:
> *"Setup Video Engine on: How Docker Networking works"*

Antigravity will automatically:
1. Generate the script and neural voiceover with Edge-TTS.
2. Align animated kinetic captions with word-level highlights.
3. Apply the 3D Blueprint & Bento Box visual layout.
4. Render the storyboard preview and export the final video to `export/`.

### 2. Manual CLI Generation
```bash
# Generate voiceover for a topic in Hindi (Madhur Neural)
python3 engine/voice/generate_voice.py --text "ChatGPT sentence nahi sochta..." --out export/voice.mp3 --voice hi-male

# Run studio pipeline status & inspection
python3 engine/run.py
```

---

## 🎨 Aesthetic & Brand Standard
- **Creator**: Ritik ([linkedin.com/in/ritik1842ba22a](https://www.linkedin.com/in/ritik1842ba22a/))
- **Palette**: Dark Blueprint `#090D16`, Vibrant Red Highlight `#EF4444`, Electric Cyan `#38BDF8`, Neon Purple `#A855F7`.
- **Target Formats**:
  - **LinkedIn**: 1080 × 1350 (4:5 vertical)
  - **Reels / Shorts**: 1080 × 1920 (9:16 vertical)
