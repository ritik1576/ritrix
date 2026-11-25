#!/usr/bin/env python3
"""
Viral Reel Studio — Master Video Engine
Automates high-retention tech video creation using:
- 3D Blueprint & Bento Motion Architecture
- Edge-TTS Neural Voice Generator
- Subtitles & Word Timing
- Hardware-accelerated Video Export
"""

import os
import sys
import json
import argparse
import subprocess

WORKSPACE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STYLE_GUIDE_PATH = os.path.join(WORKSPACE, "style-reference", "style_guide.json")
RAW_FOOTAGE_DIR = os.path.join(WORKSPACE, "raw-footage")
EXPORT_DIR = os.path.join(WORKSPACE, "export")
VOICE_GEN_SCRIPT = os.path.join(WORKSPACE, "engine", "voice", "generate_voice.py")

def load_config():
    if os.path.exists(STYLE_GUIDE_PATH):
        with open(STYLE_GUIDE_PATH, "r", encoding="utf-8") as f:
            return json.load(f)
    return {}

def print_banner():
    print("""
===================================================================
🎬  VIRAL REEL STUDIO — VIDEO ENGINE v1.0
⚡  Architecture: Google Antigravity + HyperFrames + Edge-TTS + Whisper
===================================================================
""")

def list_raw_footage():
    files = [f for f in os.listdir(RAW_FOOTAGE_DIR) if f.endswith((".mov", ".mp4", ".mkv", ".webm"))]
    return files

def run_pipeline(topic: str = None, voice: str = "hi-male", format_type: str = "linkedin"):
    print_banner()
    cfg = load_config()
    print(f"📁 Workspace: {WORKSPACE}")
    print(f"🎨 Style Guide: {cfg.get('name', 'Viral Reel Studio')} by {cfg.get('author', 'Ritik')}")
    print(f"📱 Target Format: {format_type.upper()}")
    
    # 1. Check raw footage
    raw_files = list_raw_footage()
    print(f"\n[Step 1/4] Inspecting Raw Footage ({len(raw_files)} files found):")
    for rf in raw_files:
        print(f"  • raw-footage/{rf}")
        
    # 2. Check Voice Generation
    if topic:
        print(f"\n[Step 2/4] Generating Neural Voiceover for Topic: '{topic}'...")
        voice_out = os.path.join(WORKSPACE, "engine", "voice", "generated_voice.mp3")
        venv_python = os.path.join(WORKSPACE, ".venv", "bin", "python3")
        py_bin = venv_python if os.path.exists(venv_python) else sys.executable
        
        # Example script for prompt
        sample_script = f"Dosto, aaj baat karte hain {topic} ke baare me. Kaise kaam karta hai under the hood? Chaliye dekhte hain live probabilities."
        cmd = [
            py_bin, VOICE_GEN_SCRIPT,
            "--text", sample_script,
            "--out", voice_out,
            "--voice", voice
        ]
        res = subprocess.run(cmd, capture_output=True, text=True)
        if res.returncode == 0:
            print(f"  ✅ Voiceover generated: {voice_out}")
        else:
            print(f"  ⚠️ Voice generation output: {res.stderr or res.stdout}")
    else:
        print("\n[Step 2/4] Skipping Voiceover (No topic specified). Using existing audio/video.")

    # 3. Motion Graphics & Templates
    print("\n[Step 3/4] Motion Graphics Templates Ready:")
    template_path = os.path.join(WORKSPACE, "engine", "templates", "bento_blueprint.html")
    if os.path.exists(template_path):
        print(f"  ✅ 3D Blueprint Bento Template: engine/templates/bento_blueprint.html")
        
    # 4. Status and Exports
    print("\n[Step 4/4] Existing Production Exports:")
    exports = [f for f in os.listdir(EXPORT_DIR) if f.endswith(".mp4")]
    for exp in exports:
        size_mb = os.path.getsize(os.path.join(EXPORT_DIR, exp)) / (1024 * 1024)
        print(f"  🚀 export/{exp} ({size_mb:.2f} MB)")
        
    print("\n" + "="*65)
    print("✨ STUDIO READY! Prompt Antigravity with your video topic to generate.")
    print("="*65 + "\n")

def main():
    parser = argparse.ArgumentParser(description="Viral Reel Studio Pipeline")
    parser.add_argument("--topic", help="Video topic to generate, e.g. 'How ChatGPT works'")
    parser.add_argument("--voice", default="hi-male", choices=["hi-male", "hi-female", "en-tech", "en-casual"])
    parser.add_argument("--format", default="linkedin", choices=["linkedin", "reels"])
    args = parser.parse_args()

    run_pipeline(args.topic, args.voice, args.format)

if __name__ == "__main__":
    main()
