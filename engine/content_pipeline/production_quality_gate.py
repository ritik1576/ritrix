#!/usr/bin/env python3
"""Fail-closed production gate. Stdlib + existing Swift/FFmpeg/Chrome pipeline.
Metrics are automated; aesthetic judgement and listening remain explicit reviews.
"""
import argparse,hashlib,json,math,os,re,shutil,struct,subprocess,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'engine/voice'))
from validate_audio_continuity import analyze, envelope, compare_envelopes
FORBIDDEN=re.compile(r'KEYFRAME|SILENT PREVIEW|ESTIMATED TIMING|VOICEOVER CAPTION|SCENE TIMING WILL',re.I)
def load(p):return json.loads(Path(p).read_text())
def sha(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def run(cmd):
 r=subprocess.run(list(map(str,cmd)),capture_output=True,text=True)
 if r.returncode:raise RuntimeError('Command failed: '+' '.join(map(str,cmd))+'\n'+r.stderr[-1800:])
 return r

def layout_errors(manifest):
 errors=[]
 if not manifest.get('fontLoaded'):errors.append('Required embedded font did not load')
 for l in manifest['layers']:
  x,y,w,h=l['bounds']
  if x<60 or y<120 or x+w>1020 or y+h>1880:errors.append('Unsafe layer bounds: '+l['id'])
  region=manifest['regions'][l['role'] if l['role']!='illustration' else 'illustration']
  a,b,c,d=region
  if x<a-1 or y<b-1 or x+w>a+c+1 or y+h>b+d+1:errors.append('Layer outside assigned region: '+l['id'])
  for t in l['texts']:
   if FORBIDDEN.search(t['text']):errors.append('Development label: '+t['text'])
   x,y,w,h=t['bounds'];a,b,c,d=t['box']
   if x<a-1 or y<b-1 or x+w>a+c+1 or y+h>b+d+1:errors.append('Text overflow: '+l['id']+' / '+t['text'])
   if t['fontSize']<28:errors.append('Text below mobile minimum: '+l['id'])
 return errors

def route_label_errors(manifest):
 errors=[]
 for route in manifest['routes']:
  for layer in manifest['layers']:
   if layer['sceneIndex']!=route['sceneIndex']:continue
   for label in layer['texts']:
    x,y,w,h=label['bounds']
    for j in range(101):
     t=j/100;a=route['start'];b=route['control'];c=route['end']
     px=(1-t)**2*a['x']+2*t*(1-t)*b['x']+t*t*c['x'];py=(1-t)**2*a['y']+2*t*(1-t)*b['y']+t*t*c['y']
     if x-8<px<x+w+8 and y-8<py<y+h+8:
      errors.append(route['targetId']+' crosses '+label['text']);break
 return errors

def state_errors(manifest,trace,events):
 errors=[];layers={l['id']:l for l in manifest['layers']};eventmap={e['targetId']:e for e in events}
 covered={l['startEvent'] for l in layers.values() if l['startEvent']}|{r['targetId'] for r in manifest['routes']}
 missing=set(eventmap)-covered
 if missing:errors.append('Unexecuted events: '+str(sorted(missing)))
 for f in trace:
  if len({layers[k]['sceneIndex'] for k in f['layers']})>1:errors.append('Scene crossfade overlaps at '+str(f['time']))
  for k in f['layers']:
   l=layers[k];eid=l['startEvent'];hide=l['hideEvent']
   if eid and f['time']<eventmap[eid]['startSeconds']+l['delayMs']/1000-1e-8:errors.append('Early visibility: '+k)
   if hide and f['time']>=eventmap[hide]['startSeconds']:errors.append('Hidden layer leak: '+k)
 for l in layers.values():
  if not any(l['id'] in f['layers'] for f in trace):errors.append('Layer never rendered: '+l['id'])
 return list(dict.fromkeys(errors))

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--package',type=Path,required=True);ap.add_argument('--video',type=Path);ap.add_argument('--protected-hashes',type=Path);args=ap.parse_args()
 pkg=args.package.resolve();final=pkg/'production/final';video=(args.video or final/(pkg.name.replace('-','_')+'_publishing.mp4')).resolve()
 work=ROOT/'tmp/render-cache/production-quality';work.mkdir(parents=True,exist_ok=True)
 frames=work/'decoded_frames';frames.mkdir(exist_ok=True)
 for f in frames.glob('*.png'):f.unlink()
 ff=os.environ.get('FFMPEG_BINARY') or shutil.which('ffmpeg')
 if not ff:raise SystemExit('Set FFMPEG_BINARY to your existing FFmpeg executable')
 manifest=load(pkg/'production/render_layers/layers.json');evidence=load(final/'render_evidence.json');timing=load(next((pkg/'production/audio_sync').glob('*_scene_timing.json')));events=load(pkg/'production/audio_sync/animation_timeline.json')['animationEvents'];checks=[]
 def check(name,ok,detail):checks.append({'name':name,'status':'pass' if ok else 'fail','evidence':detail})
 check('measured_text_and_component_bounds',not layout_errors(manifest),layout_errors(manifest) or f"{len(manifest['layers'])} complete layers within assigned safe regions; all measured text fits")
 se=state_errors(manifest,evidence['frames'],events);check('all_frame_event_and_transition_states',not se,se or f"{len(evidence['frames'])} frames; {len(events)} covered phrase events; one visible scene per frame")
 check('subtitle_layout',all(len(c['lines'])<=2 and max(c['widths'])<=884 and c['fontSize']>=38 for c in evidence['subtitles']),evidence['subtitles'])
 check('fresh_inputs',evidence['manifestSha256']==sha(pkg/'production/render_layers/layers.json') and evidence['audioSourceSha256']==sha(pkg/'production/audio_sync/voiceover_normalized.wav') and all(sha(pkg/'production/render_layers'/p)==h for p,h in evidence['layerInputHashes'].items()),'Renderer input hashes compared with current manifest, every layer PNG, and approved normalized audio')
 check('connector_label_clearance',not route_label_errors(manifest),route_label_errors(manifest) or 'All sampled quadratic routes clear measured label bounds with 8 px padding')
 check('renderer_font',evidence['fontPostScriptName'].lower().startswith('excalifont'),evidence['fontPostScriptName'])
 # Decoded sampling includes one-second coverage, exact event brackets, and transition windows.
 indexes=set(range(0,len(evidence['frames']),30))|{len(evidence['frames'])-1}
 for e in events:
  n=math.ceil(e['startSeconds']*30);indexes.update([max(0,n-1),n,min(n+15,len(evidence['frames'])-1)])
 for scene in timing['sceneTimings'][1:]:
  n=math.ceil(scene['start']*30);indexes.update(range(n-7,n+8,2))
 indexes=sorted(i for i in indexes if 0<=i<len(evidence['frames']))
 expr='+'.join(f'eq(n\\,{i})' for i in indexes)
 run([ff,'-hide_banner','-loglevel','error','-y','-i',video,'-vf','select='+expr,'-vsync','0',frames/'frame_%04d.png'])
 mapping=[]
 for j,i in enumerate(indexes,1):
  old=frames/f'frame_{j:04d}.png';new=frames/f'frame_{i/30:07.3f}.png';old.rename(new);mapping.append({'frame':i,'time':i/30,'file':str(new)})
 helper=work/'inspect_media'
 run(['swiftc','-O','-module-cache-path',work/'swift-cache','-framework','AppKit','-framework','AVFoundation','-framework','Vision',ROOT/'engine/content_pipeline/inspect_production_media.swift','-o',helper])
 mediafile=work/'encoded_media.json';run([helper,video,frames,mediafile]);media=load(mediafile)
 check('encoded_format',media['width']==1080 and media['height']==1920 and abs(media['fps']-30)<.01 and media['audioTracks']==1 and abs(media['duration']-timing['videoDuration'])<.05,{k:v for k,v in media.items() if k!='ocr'})
 r=run([ff,'-v','error','-i',video,'-f','null','-']);check('complete_audio_video_decode',not r.stderr.strip(),r.stderr or 'Entire MP4 decoded without errors')
 bad=[f for f in media['ocr'] if f.get('error') or any(FORBIDDEN.search(t) for t in f.get('text',[]))]
 check('decoded_frame_development_label_scan',not bad,{'frames':len(media['ocr']),'failures':bad,'method':'Apple Vision OCR; sampled, not proof for all frames. Source strings also checked.'})
 wav=work/'final_audio.wav';run([ff,'-v','error','-y','-i',video,'-map','0:a:0','-ac','1','-ar','24000','-c:a','pcm_s16le',wav])
 meter=run([ff,'-hide_banner','-i',video,'-vn','-af','loudnorm=I=-16:TP=-1:print_format=json','-f','null','-'])
 metrics=json.loads(re.search(r'\{\s*"input_i".*?\}',meter.stderr,re.S)[0]);lufs=float(metrics['input_i']);tp=float(metrics['input_tp'])
 check('audio_loudness_and_true_peak',-17<=lufs<=-15 and tp<=-1,{'integratedLUFS':lufs,'truePeakDBTP':tp,'method':'FFmpeg loudnorm input measurement; no output processing applied','toleranceLUFS':[-17,-15]})
 src,sa,sr=analyze(pkg/'production/audio_sync/voiceover_normalized.wav',.3);dst,da,dr=analyze(wav,.3)
 comp=compare_envelopes(envelope(sa,sr),envelope(da,dr),src['durationSeconds'],dst['durationSeconds'])
 check('audio_continuity_vs_approved_source',comp['rmsEnvelopeCorrelation']>.999 and abs(comp['durationDifferenceSeconds'])<.05 and dst['clippedSampleCount']==0,{'comparison':comp,'sourceSilences':src['exactSilenceRunsOverThreshold'],'finalClippedSamples':dst['clippedSampleCount'],'limitation':'Waveform comparisons do not assess pronunciation, robotic timbre or perceived tone; final listening approval remains human.'})
 # Test actual decoded visibility for isolated opening targets, using each layer's alpha mask.
 pixels=[]
 for target in manifest['qualityProfile']['visibilityProbes']:
  l=next(x for x in manifest['layers'] if x['id']==target);ev=next(x for x in events if x['targetId']==l['startEvent']);n=math.ceil(ev['startSeconds']*30)
  mask=subprocess.check_output([ff,'-v','error','-i',pkg/'production/render_layers'/l['file'],'-f','rawvideo','-pix_fmt','rgba','-'])
  maskpix=[i//4 for i in range(3,len(mask),4) if mask[i]>230 and min(mask[i-3:i])<160]
  counts=[]
  for frame in [n-1,n+15]:
   raw=subprocess.check_output([ff,'-v','error','-i',video,'-vf',f'select=eq(n\\,{frame})','-vsync','0','-frames:v','1','-f','rawvideo','-pix_fmt','rgb24','-'])
   if frame==n-1:
    # Reconstruct the preceding state at target-mask pixels, including cards
    # legitimately underneath the next target. This prevents false leak claims.
    state=evidence['frames'][frame];expected=[[244.,241.,232.] for _ in maskpix]
    evmap={e['targetId']:e for e in events}
    for other in manifest['layers']:
     if other['id'] not in state['layers']:continue
     rgba=subprocess.check_output([ff,'-v','error','-i',pkg/'production/render_layers'/other['file'],'-f','rawvideo','-pix_fmt','rgba','-'])
     alpha=state['sceneAlpha']
     if other['startEvent']:
      e=evmap[other['startEvent']];elapsed=state['time']-e['startSeconds']-other['delayMs']/1000
      alpha*=1-(1-min(1,max(0,elapsed/max(.18,e.get('transitionDurationMs',420)/1000))))**3
     for j,i in enumerate(maskpix):
      a=rgba[i*4+3]/255*alpha
      if a:
       for c in range(3):expected[j][c]=expected[j][c]*(1-a)+rgba[i*4+c]*a
    count=sum(max(abs(raw[i*3+c]-expected[j][c]) for c in range(3))>35 for j,i in enumerate(maskpix))
   else:
    count=sum(max(abs(raw[i*3+c]-[244,241,232][c]) for c in range(3))>35 for i in maskpix)
   counts.append(count/max(1,len(maskpix)))
  pixels.append({'target':target,'beforeFrame':n-1,'afterSettledFrame':n+15,'beforeInkFraction':counts[0],'afterInkFraction':counts[1]})
 check('decoded_opening_phrase_visibility',all(p['beforeInkFraction']<.01 and p['afterInkFraction']>.5 for p in pixels),pixels)
 # Actual timestamps remain linked to approved words, with documented ASR limitations.
 words=timing['wordTimings'];word_starts=[w['start'] for w in words]
 check('audio_word_event_alignment',all(min(abs(e['startSeconds']-t) for t in word_starts)<.002 for e in events),{'wordAlignment':timing['wordAlignment'],'events':[{k:e[k] for k in ['targetId','anchorPhrase','startSeconds']} for e in events]})
 check('final_branding_hold',all(all(k in f['layers'] for k in manifest['qualityProfile']['brandingLayerIds']) for f in evidence['frames'][-2:]) and timing['finalHoldSeconds']>=2,{'holdSeconds':timing['finalHoldSeconds'],'lastFrame':evidence['frames'][-1]})
 assets=[]
 for spec in manifest['qualityProfile']['requiredAssets']:
  rel=spec['path'];p=pkg/rel;item={'path':rel,'exists':p.exists()}
  if p.exists():item['sha256']=sha(p)
  if p.suffix=='.png' and p.exists():item['dimensions']=list(struct.unpack('>II',p.read_bytes()[16:24]))
  item['validDimensions']=not spec.get('dimensions') or spec['dimensions']==item.get('dimensions')
  assets.append(item)
 check('required_platform_assets',all(a['exists'] and a['validDimensions'] for a in assets),assets)
 package=load(pkg/'content_package.json');check('approval_and_episode_identity',package['approval']['status']=='approved' and bool(re.search(r'-s[0-9]{2}e[0-9]{2}(?:p[0-9]{2})?$',package['episodeId'])),{'episodeId':package['episodeId'],'approval':package['approval']['status']})
 if args.protected_hashes:
  protected=load(args.protected_hashes);changed=[p for p,h in protected.items() if sha(ROOT/p)!=h];check('approved_work_unchanged',not changed,changed or f'{len(protected)} protected file hashes unchanged')
 report={'video':str(video),'sha256':sha(video),'automatedStatus':'pass' if all(c['status']=='pass' for c in checks) else 'fail','checks':checks,'sampledFrames':mapping,'humanReview':{'visual':'pending decoded-frame review','listening':'pending final subjective listening approval','publishing':'manual approval required'}}
 (final/'production_quality_report.json').write_text(json.dumps(report,indent=2)+'\n')
 print(json.dumps({'status':report['automatedStatus'],'checks':[{k:c[k] for k in ['name','status']} for c in checks]},indent=2))
 if report['automatedStatus']!='pass':sys.exit(1)
if __name__=='__main__':main()
