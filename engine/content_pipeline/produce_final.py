#!/usr/bin/env python3
"""One-command Episode 01 production adapter using existing render infrastructure."""
import argparse,os,shutil,subprocess
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
def run(*args):subprocess.run(list(map(str,args)),cwd=ROOT,check=True)
def main():
 p=argparse.ArgumentParser();p.add_argument('--package',type=Path,required=True);p.add_argument('--protected-hashes',type=Path);a=p.parse_args()
 if not(os.environ.get('FFMPEG_BINARY') or shutil.which('ffmpeg')):raise SystemExit('Set FFMPEG_BINARY or put your existing FFmpeg on PATH')
 cache=ROOT/'tmp/render-cache/production-quality';cache.mkdir(parents=True,exist_ok=True)
 run('node','engine/content_pipeline/build_production_layers.js',a.package)
 binary=cache/'render_final'
 run('swiftc','-O','-module-cache-path',cache/'swift-cache','-framework','AppKit','-framework','AVFoundation','engine/content_pipeline/render_final_episode.swift','-o',binary)
 run(binary,a.package)
 args=['python3','engine/content_pipeline/production_quality_gate.py','--package',a.package]
 if a.protected_hashes:args+=['--protected-hashes',a.protected_hashes]
 run(*args)
 run('python3','engine/content_pipeline/production_contact_sheet.py','--package',a.package)
 print('Automated checks passed. Review decoded frames and record final subjective listening/publishing approval.')
if __name__=='__main__':main()
