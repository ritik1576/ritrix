#!/usr/bin/env node
// Composition adapter: existing motion components become complete, timed layers.
// No masking of finished objects. Text is measured by Chrome with embedded fonts.
const fs=require('fs'),path=require('path'),os=require('os');
const {spawnSync}=require('child_process');
const {pathToFileURL}=require('url');
const React=require('react');
const M=require('../motion');
const B=M.BrandTokens,e=React.createElement;
const pkg=path.resolve(process.argv[2]||'export/content/system-design-s01e01');
const out=path.join(pkg,'production/render_layers');fs.mkdirSync(out,{recursive:true});
const esc=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('"','&quot;');
function render(n){if(n==null||typeof n==='boolean')return '';if(Array.isArray(n))return n.map(render).join('');if(typeof n!=='object')return esc(n);if(typeof n.type==='function')return render(n.type(n.props));const a=Object.entries(n.props).filter(([k,v])=>!['children','key','ref'].includes(k)&&v!=null&&typeof v!=='object').map(([k,v])=>` ${k==='viewBox'?k:k.replace(/[A-Z]/g,m=>'-'+m.toLowerCase())}="${esc(v)}"`).join('');return `<${n.type}${a}>${render(n.props.children)}</${n.type}>`;}
const defs='<defs><style>'+[['Excalifont','Excalifont-Regular.ttf'],['Caveat','Caveat-Medium.ttf'],['JetBrainsMono','JetBrainsMono-Regular.ttf']].map(([n,f])=>`@font-face{font-family:${n};src:url(data:font/ttf;base64,${fs.readFileSync(path.resolve('style-reference/fonts',f)).toString('base64')})}`).join('')+'</style></defs>';
const encodeNode=n=>{if(n==null||typeof n==='boolean'||typeof n==='string'||typeof n==='number')return n;if(Array.isArray(n))return n.map(encodeNode);const {children,...props}=n.props;return {component:typeof n.type==='function'?Object.keys(M).find(k=>M[k]===n.type):n.type,props,children:encodeNode(children)};};
const decodeNode=n=>{if(n==null||typeof n!=='object')return n;if(Array.isArray(n))return n.map(decodeNode);return e(M[n.component]||n.component,n.props,decodeNode(n.children));};
const layers=[];const routes=[];
function layer(scene,id,nodes,startEvent=null,hideEvent=null,delayMs=0,role='illustration'){layers.push({sceneIndex:scene,id,startEvent,hideEvent,delayMs,role,file:`${id}.png`,nodes:encodeNode(nodes),svg:render(nodes)});}
const group=(...nodes)=>e('g',{},...nodes);
const line=(x1,y1,x2,y2,stroke=B.accent,width=4)=>e('line',{x1,y1,x2,y2,stroke,strokeWidth:width,strokeLinecap:'round'});
const rect=(x,y,w,h,fill=B.paper)=>e('rect',{x,y,width:w,height:h,rx:24,fill,stroke:B.ink,strokeWidth:2.4});
// Each text box wraps/shrinks to measured width; never truncates approved copy.
const text=(value,x,y,w,h,size=42,fill=B.ink,align='middle',font='Excalifont')=>e('text',{'data-box':JSON.stringify([x,y,w,h]),'data-size':size,'data-value':value,'data-align':align,fontFamily:font,fill});
function object(type,box,label){const [x,y,w,h]=box;return group(e('g',{'data-fit':JSON.stringify([x+8,y+8,w-16,h-72]),'data-component':type},e(M[type],{ox:0,oy:0,label:''})),text(label,x,y+h-58,w,54,34));}
function title(scene,copy){layer(scene,`s${scene}-heading`,[text(copy,72,140,936,165,66,B.ink,'start'),line(74,308,760,308)],null,null,0,'heading');}
function tag(copy,x,y,w,fill){return group(rect(x,y,w,76,fill),text(copy,x+18,y+12,w-36,52,35));}
function route(scene,id,a,b,c,color='blue',delayMs=0){routes.push({sceneIndex:scene,targetId:id,start:{x:a[0],y:a[1]},control:{x:b[0],y:b[1]},end:{x:c[0],y:c[1]},color,delayMs});}
// 01: use the central canvas; the question and options are phrase gated.
title(0,'Start with the user.');
layer(0,'opening-client',object('IsometricClient',[200,740,680,580],'Food delivery customer'),'food-delivery-context');
layer(0,'opening-context',text('Imagine a food delivery app.',100,1360,880,85,44),'food-delivery-context');
layer(0,'opening-question',text('Which one first?',140,380,800,95,54),'opening-question','customer-need');
[['Redis?',80,270,B.pastelPink,'choice-redis'],['Microservices?',370,340,B.pastelPurple,'choice-microservices'],['Database?',730,270,B.pastelBlue,'choice-database']].forEach(([t,x,w,c,id])=>layer(0,id,tag(t,x,535,w,c),id,'customer-need'));
layer(0,'not-yet',text('Not yet.',190,480,700,145,82,B.accent),'customer-need');
// 02: large journey arranged vertically, with clear receiver labels.
title(1,'Show the user journey.');
layer(1,'journey-customer',object('IsometricClient',[80,430,420,340],'Customer'));
layer(1,'journey-order',[object('IsometricServer',[570,760,420,380],'Order app'),tag('PLACE ORDER',580,460,390,B.pastelBlue)],'order-request');
layer(1,'journey-confirm',tag('CONFIRMED',90,960,365,B.pastelGreen),'order-confirmation');
layer(1,'journey-track',[object('IsometricDatabase',[110,1140,330,360],'Delivery tracking'),tag('TRACK DELIVERY',560,1390,430,B.pastelYellow)],'delivery-tracking');
route(1,'order-request',[450,695],[700,650],[765,760],'accent');
route(1,'order-confirmation',[620,900],[480,980],[310,780],'green');
route(1,'delivery-tracking',[960,1030],[1000,1320],[440,1300],'purple');
// 03: complete server layer; incoming paths end on its face, away from its label.
title(2,'Ask what can go wrong.');
layer(2,'traffic-server',object('IsometricServer',[300,1030,480,450],'Order service'));
layer(2,'peak-caption',tag('PEAK ORDERS',225,400,630,B.pastelYellow),'peak-orders','payment-failure-recovery');
for(let i=0;i<6;i++)route(2,'peak-orders',[120+i*166,700],[210+i*110,890],[435+i*42,1055],i%2?'blue':'accent',i*80);
layer(2,'response-graph',group(rect(100,400,880,265),text('How quickly should it respond?',125,423,830,60,36),e('path',{d:'M 145 610 Q 420 605 575 560 T 920 500',fill:'none',stroke:B.accent,strokeWidth:5}),text('Response time',560,590,350,50,28)), 'response-time','payment-failure-recovery');
// Peak pill leaves when response graph arrives (single primary explanation).
layers.find(l=>l.id==='peak-caption').hideEvent='response-time';
layer(2,'payment-question',[rect(100,405,880,260,B.pastelPink),text('What if a payment fails?',125,430,830,75,46),text('Retry?  Charge again?',140,540,800,70,40)],'payment-failure-recovery');
// 04: requirements are paired with the architecture they inform.
title(3,'Requirements guide the design.');
layer(3,'requirements-notes',[tag('PEAK DEMAND',95,410,410,B.pastelYellow),tag('RESPONSE TIME',575,410,410,B.pastelBlue),rect(95,540,890,170),text('Payment failed. What should a retry do?',120,565,840,120,42)]);
layer(3,'requirements-architecture',[object('IsometricClient',[80,1050,350,340],'Customer'),object('IsometricServer',[450,800,400,380],'Payment'),object('IsometricDatabase',[750,1210,250,300],'Order state')]);
route(3,'requirement-links',[400,1190],[470,1170],[515,1090],'blue');route(3,'requirement-links',[740,1150],[850,1165],[875,1210],'accent',200);
// 05: hide complete objects, then reveal whole decision rows.
title(4,'Choose components with a reason.');
[['ORDER STATE','What does “confirmed” mean?','IsometricDatabase','Data',B.pastelPink],['PEAK LOAD','How much work arrives at once?','IsometricServer','Capacity',B.pastelYellow],['PAYMENT FAILURE','What makes a retry safe?','IsometricServer','Retry logic',B.pastelBlue]].forEach(([t,desc,type,label,c],i)=>{const y=410+i*360;layer(4,`decision-note-${i}`,[tag(t,80,y,560,c),text(desc,95,y+95,535,120,38,B.ink,'start')]);layer(4,`decision-object-${i}`,object(type,[740,y,270,310],label),'component-choices',null,i*170);route(4,'component-choices',[650,y+148],[690,y+148],[735,y+148],'accent',i*170);});
// 06: retained architecture above three distinct, mutually exclusive copy stages.
layer(5,'ending-heading',text('Solve problems first.',72,140,936,150,66,B.ink,'start'),null,'series-brand',0,'heading');
layer(5,'series-heading',text('System Design',72,140,936,150,66,B.ink,'start'),'series-brand','part-02-teaser',0,'heading');
layer(5,'teaser-heading',text('In Part 02',72,140,936,150,66,B.ink,'start'),'part-02-teaser',null,0,'heading');
layer(5,'ending-rule',line(74,308,760,308),null,null,0,'heading');
layer(5,'ending-architecture',[object('IsometricClient',[80,610,360,320],'Customer'),object('IsometricServer',[440,390,400,370],'Order app'),object('IsometricDatabase',[770,830,230,320],'Order state')]);
route(5,'resolved-architecture',[410,760],[450,740],[505,695],'blue');route(5,'resolved-architecture',[730,735],[855,760],[870,830],'purple',200);
layer(5,'takeaway',[e(M.MarkerHighlightWipe,{x:115,y:1240,width:850,height:32,progress:1}),text('Solve problems.\nDon’t collect technologies.',110,1160,860,210,55)],'resolved-architecture','series-brand');
layer(5,'series-title',[text('From Zero to Scale',100,1150,880,130,58),text('SEASON 01 · PART 01',160,1320,760,85,34)],'series-brand','part-02-teaser');
layer(5,'teaser',[rect(80,1160,920,300,B.pastelYellow),text('Turn this food delivery app idea into actual system requirements.',115,1190,850,240,46)],'part-02-teaser');
layer(5,'creator',text('@ritik1842ba22a',180,1810,720,58,30),'series-brand',null,0,'branding');
let qualityProfile={visibilityProbes:['choice-redis','choice-microservices','choice-database','not-yet'],brandingLayerIds:['creator','teaser','ending-architecture'],requiredAssets:[
{path:'production/instagram_reel_cover.png',dimensions:[1080,1920]},
{path:'production/instagram_reel_cover.svg'}, {path:'production/instagram_caption.md'}, {path:'production/episode01_narration.txt'},
{path:'production/linkedin/episode01_text_post.md'},
{path:'production/linkedin/episode01_requirements_before_architecture.png',dimensions:[1080,1350]},
{path:'production/linkedin/episode01_requirements_before_architecture.svg'}]};
const planPath=path.join(pkg,'production/scene_layer_plan.json');
if(fs.existsSync(planPath)){
 const plan=JSON.parse(fs.readFileSync(planPath,'utf8'));
 qualityProfile=plan.qualityProfile;
 layers.splice(0,layers.length,...plan.layers.map(l=>({...l,svg:render(decodeNode(l.nodes))})));
 routes.splice(0,routes.length,...plan.routes);
}else{
 if(path.basename(pkg)!=='system-design-s01e01')throw Error('A new episode requires production/scene_layer_plan.json; do not reuse Episode 01 content.');
 fs.writeFileSync(planPath,JSON.stringify({version:1,qualityProfile,layers:layers.map(({svg,...l})=>l),routes},null,2)+'\n');
}
const svgFor=l=>`<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="1920" viewBox="0 0 1080 1920">${defs}<g id="content">${l.svg}</g></svg>`;
// Measure in a real browser, fit complete objects, wrap text, render transparency.
const script=`(async()=>{await document.fonts.ready;const reports=[];for(const svg of document.querySelectorAll('svg')){await document.fonts.load('40px Excalifont');
for(const g of svg.querySelectorAll('[data-fit]')){const [x,y,w,h]=JSON.parse(g.dataset.fit);const b=g.getBBox();const s=Math.min(w/b.width,h/b.height);g.setAttribute('transform','translate('+(x+(w-b.width*s)/2-b.x*s)+' '+(y+(h-b.height*s)/2-b.y*s)+') scale('+s+')');}
for(const t of svg.querySelectorAll('[data-box]')){const [x,y,w,h]=JSON.parse(t.dataset.box),value=t.dataset.value;let size=+t.dataset.size,lines=[];for(;size>=24;size--){t.setAttribute('font-size',size);lines=[];for(const para of value.split('\\n')){let current='';for(const word of para.split(/\\s+/)){t.textContent=current?current+' '+word:word;if(t.getComputedTextLength()>w&&current){lines.push(current);current=word}else current=t.textContent;}lines.push(current);}if(lines.length*size*1.24<=h)break;}if(size<24)throw Error('Text cannot fit: '+value);size=Math.min(size,(h-8)/(lines.length*1.3));t.setAttribute('font-size',size);t.textContent='';const mid=t.dataset.align!=='start';t.setAttribute('text-anchor',mid?'middle':'start');for(let i=0;i<lines.length;i++){const s=document.createElementNS('http://www.w3.org/2000/svg','tspan');s.setAttribute('x',mid?x+w/2:x);s.setAttribute('y',y+(h-lines.length*size*1.3)/2+size*0.88+i*size*1.3);s.textContent=lines[i];t.append(s);}}
const texts=[...svg.querySelectorAll('[data-box]')].map(t=>{const b=t.getBBox();return {text:t.dataset.value,fontSize:+t.getAttribute('font-size'),box:JSON.parse(t.dataset.box),bounds:[b.x,b.y,b.width,b.height]}});const b=svg.querySelector('#content').getBBox();const xml=new XMLSerializer().serializeToString(svg);const im=new Image();await new Promise((res,rej)=>{im.onload=res;im.onerror=rej;im.src='data:image/svg+xml;base64,'+btoa(unescape(encodeURIComponent(xml)))});const c=document.createElement('canvas');c.width=1080;c.height=1920;c.getContext('2d').drawImage(im,0,0);reports.push({id:svg.dataset.id,bounds:[b.x,b.y,b.width,b.height],texts,svg:xml,png:c.toDataURL('image/png').split(',')[1]});}
document.body.innerHTML='<pre id="result"></pre>';document.getElementById('result').textContent=JSON.stringify({fontLoaded:document.fonts.check('40px Excalifont'),layers:reports});})().catch(e=>{document.body.innerHTML='<pre id="error">'+e.stack+'</pre>'});`;
const temp=fs.mkdtempSync(path.join(os.tmpdir(),'production-layers-'));
const html=path.join(temp,'layers.html');fs.writeFileSync(html,'<html><head><meta charset="utf-8"></head><body>'+layers.map(l=>svgFor(l).replace('<svg ','<svg data-id="'+l.id+'" ')).join('')+'<script>'+script+'</script></body></html>');
const chrome=process.env.CHROME_BIN||'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const r=spawnSync(chrome,['--headless','--disable-gpu','--no-sandbox','--dump-dom','--virtual-time-budget=20000',`--user-data-dir=${temp}/profile`,pathToFileURL(html).href],{encoding:'utf8',timeout:120000,maxBuffer:150*1024*1024});
const match=r.stdout?.match(/<pre id="result">([\s\S]*?)<\/pre>/);if(!match)throw Error('Layer layout failed: '+r.stdout?.slice(-1200)+' '+r.stderr?.slice(-500));
const data=JSON.parse(match[1].replaceAll('&amp;','&').replaceAll('&lt;','<').replaceAll('&gt;','>'));
for(const l of data.layers){fs.writeFileSync(path.join(out,l.id+'.png'),Buffer.from(l.png,'base64'));fs.writeFileSync(path.join(out,l.id+'.svg'),l.svg);delete l.png;delete l.svg;}
const manifest={version:2,qualityProfile,width:1080,height:1920,paper:B.paper,fontLoaded:data.fontLoaded,regions:{heading:[60,120,960,210],illustration:[60,360,960,1160],subtitle:[72,1580,936,180],branding:[120,1800,840,80]},layers:layers.map(l=>{const {svg,nodes,...rest}=l;return {...rest,...data.layers.find(x=>x.id===l.id)}}),routes};
fs.writeFileSync(path.join(out,'layers.json'),JSON.stringify(manifest,null,2)+'\n');fs.rmSync(temp,{recursive:true,force:true});console.log('Built',layers.length,'complete production layers with measured text.');
