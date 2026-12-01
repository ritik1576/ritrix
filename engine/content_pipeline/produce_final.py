#!/usr/bin/env python3
"""One-command Episode 01 production adapter using existing render infrastructure."""
import argparse,hashlib,json,os,shutil,subprocess
from pathlib import Path
from manage_content import require_approved
ROOT=Path(__file__).resolve().parents[2]
def run(*args):subprocess.run(list(map(str,args)),cwd=ROOT,check=True)
def protected_inputs(package,extra=None):
 baseline=json.loads((ROOT/'engine/content_pipeline/production_baseline.json').read_text())
 protected=dict(baseline['protectedFiles'])
 for path in [package/'production/protected_inputs.json',extra]:
  if path and path.exists():
   for name,digest in json.loads(path.read_text()).items():
    if name in protected and protected[name]!=digest:raise SystemExit('Conflicting protected input: '+name)
    protected[name]=digest
 for name,digest in protected.items():
  path=ROOT/name
  if not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest()!=digest:
   raise SystemExit('Frozen production input changed: '+name)
 return protected
def main():
 p=argparse.ArgumentParser();p.add_argument('--package',type=Path,required=True);p.add_argument('--protected-hashes',type=Path);a=p.parse_args()
 if not(os.environ.get('FFMPEG_BINARY') or shutil.which('ffmpeg')):raise SystemExit('Set FFMPEG_BINARY or put your existing FFmpeg on PATH')
 a.package=a.package.resolve()
 require_approved(a.package)
 protected=protected_inputs(a.package,a.protected_hashes)
 cache=ROOT/'tmp/render-cache/production-quality';cache.mkdir(parents=True,exist_ok=True)
 protected_path=cache/'active_protected_inputs.json';protected_path.write_text(json.dumps(protected,indent=2)+'\n')
 run('node','engine/content_pipeline/build_production_layers.js',a.package)
 binary=cache/'render_final'
 run('swiftc','-O','-module-cache-path',cache/'swift-cache','-framework','AppKit','-framework','AVFoundation','engine/content_pipeline/render_final_episode.swift','-o',binary)
 run(binary,a.package)
 args=['python3','engine/content_pipeline/production_quality_gate.py','--package',a.package]
 args+=['--protected-hashes',protected_path]
 run(*args)
 run('python3','engine/content_pipeline/production_contact_sheet.py','--package',a.package)
 print('Automated checks passed. Review decoded frames and record final subjective listening/publishing approval.')
if __name__=='__main__':main()
