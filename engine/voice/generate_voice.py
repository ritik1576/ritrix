#!/usr/bin/env python3
"""
Viral Reel Studio — Edge TTS Voice Generator
Generates free, natural neural voiceovers with synchronized subtitles.
"""

import sys
import os
import subprocess
import argparse

VOICES = {
    "hi-male": "hi-IN-MadhurNeural",       # Natural Indian male voice (best for Hinglish tech reels)
    "hi-female": "hi-IN-SwaraNeural",      # Indian female voice
    "en-tech": "en-US-ChristopherNeural",  # Deep cinematic tech explainer voice
    "en-casual": "en-US-GuyNeural",        # Conversational American male
    "en-female": "en-US-AriaNeural"        # Clear tech documentary female
}

def generate_voice(text: str, output_path: str, voice_key: str = "hi-male", rate: str = "+5%"):
    voice = VOICES.get(voice_key, voice_key)
    os.makedirs(os.path.dirname(os.path.abspath(output_path)), exist_ok=True)
    vtt_path = os.path.splitext(output_path)[0] + ".vtt"
    
    # Locate edge-tts in venv or PATH
    venv_bin = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(__file__))), ".venv", "bin", "edge-tts")
    edge_bin = venv_bin if os.path.exists(venv_bin) else "edge-tts"
    
    cmd = [
        edge_bin,
        "--voice", voice,
        "--rate", rate,
        "--text", text,
        "--write-media", output_path,
        "--write-subtitles", vtt_path
    ]
    
    print(f"🎙️ Generating voiceover using {voice}...")
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        print(f"❌ Failed to generate audio: {res.stderr}")
        sys.exit(1)
        
    print(f"✅ Audio saved: {output_path}")
    print(f"✅ Subtitles saved: {vtt_path}")

def main():
    parser = argparse.ArgumentParser(description="Edge-TTS Voice Generator for Viral Reel Studio")
    parser.add_argument("--text", required=True, help="Text to speak")
    parser.add_argument("--out", required=True, help="Output MP3 path")
    parser.add_argument("--voice", default="hi-male", choices=list(VOICES.keys()) + list(VOICES.values()))
    parser.add_argument("--rate", default="+5%", help="Speed adjustment, e.g. +5%% or +10%%")
    args = parser.parse_args()

    generate_voice(args.text, args.out, args.voice, args.rate)

if __name__ == "__main__":
    main()
