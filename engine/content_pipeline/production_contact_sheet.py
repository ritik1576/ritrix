#!/usr/bin/env python3
"""Create an overview from frames decoded by the production gate; no rerender."""
import argparse,os,subprocess
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
def create(package):
 cache=ROOT/'tmp/render-cache/production-quality';frames=sorted((cache/'decoded_frames').glob('*.png'))
 if not frames:raise SystemExit('Run the production gate before creating the contact sheet')
 dest=cache/'overview';dest.mkdir(exist_ok=True)
 for p in dest.glob('*.png'):p.unlink()
 # Even coverage plus known transition/event inspections remain in detailed QA frames.
 chosen={round(i*(len(frames)-1)/19) for i in range(20)}
 for i in sorted(chosen):os.link(frames[i],dest/frames[i].name)
 helper=cache/'create_sheet'
 subprocess.run(['swiftc','-O','-module-cache-path',str(cache/'swift-cache'),'-framework','AppKit','-framework','CoreText','-framework','Foundation','-framework','ImageIO',str(ROOT/'engine/content_pipeline/create_event_contact_sheet.swift'),'-o',str(helper)],check=True)
 output=Path(package)/'production/final/production_contact_sheet.png'
 subprocess.run([str(helper),str(dest),str(output)],check=True)
 return output
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--package',required=True);args=p.parse_args();create(args.package)
