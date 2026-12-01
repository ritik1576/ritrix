#!/usr/bin/env node
/* Episode 01 Engineering Whiteboard infographic, using shared poster primitives. */
const fs=require('fs');
const path=require('path');
const {textEngine,createOrganicShape,createHandLine,createHandUnderline,escapeXml}=require('../renderer/whiteboard_components');
const root=path.resolve(__dirname,'../..');
const out=path.resolve(process.argv[2]||'export/content/system-design-s01e01/production/linkedin/episode01_requirements_before_architecture.svg');
const b64=name=>fs.readFileSync(path.join(root,'style-reference/fonts',name)).toString('base64');
const fonts={excali:b64('Excalifont-Regular.ttf'),caveat:b64('Caveat-Medium.ttf'),mono:b64('JetBrainsMono-Regular.ttf')};
const C={paper:'#F4F1E8',ink:'#171717',secondary:'#787872',accent:'#D64B32',blue:'#A9D7F5',green:'#BDEBB0',yellow:'#FCE79B',pink:'#F7C1C7',purple:'#D7C4F5'};
const parts=[];const bounds=[];
function tx(s,x,y,size,color=C.ink,font='Excalifont',anchor='start',maxWidth=980){
  const width=textEngine.measureText(s,{fontSize:size,fontFamily:font}).width;
  const left=anchor==='middle'?x-width/2:anchor==='end'?x-width:x;
  if(width>maxWidth+0.5)throw new Error(`Text overflow (${width.toFixed(1)}>${maxWidth}): ${s}`);
  if(left<54||left+width>1026||y-size*1.25<50||y>1320)throw new Error(`Canvas overflow at text: ${s}`);
  bounds.push({text:s,x:left,y:y-size,width,height:size*1.25});
  parts.push(`<text x="${x}" y="${y}" font-size="${size}" fill="${color}" font-family="${font}" text-anchor="${anchor}">${escapeXml(s)}</text>`);
}
function organic(x,y,w,h,fill,seed,r=18){parts.push(createOrganicShape(x,y,w,h,r,{seed,fill,fillOpacity:.52,stroke:C.ink,strokeWidth:2.5,irregularity:1.15}));}
function line(x1,y1,x2,y2,color=C.ink,width=2.8,dash=null){parts.push(createHandLine(x1,y1,x2,y2,{seed:Math.round(x1+x2+y1+y2),stroke:color,strokeWidth:width,wobble:1.0})+(dash?`<path d="M ${x1} ${y1} L ${x2} ${y2}" fill="none" stroke="${color}" stroke-width="${width}" stroke-dasharray="${dash}"/>`:''));}
function arrow(x1,y1,x2,y2,color=C.ink,width=3){line(x1,y1,x2,y2,color,width);const a=Math.atan2(y2-y1,x2-x1),len=13;parts.push(`<path d="M ${x2-len*Math.cos(a-.55)} ${y2-len*Math.sin(a-.55)} L ${x2} ${y2} L ${x2-len*Math.cos(a+.55)} ${y2-len*Math.sin(a+.55)}" fill="none" stroke="${color}" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round"/>`);}
function sectionLabel(label,x,y,color=C.ink){tx(label,x,y,23,color,'JetBrainsMono','start',390);}

// Crop-safe header. The section label has measured text inside its hand-drawn pill.
organic(64,62,364,54,C.yellow,11,18);
tx('SYSTEM DESIGN  /  PART 01',246,97,20,C.ink,'JetBrainsMono','middle',340);
tx('Requirements before',64,178,54,C.ink,'Excalifont','start',900);
tx('architecture.',64,237,54,C.ink,'Excalifont','start',900);
parts.push(createHandUnderline(66,254,468,254,{seed:14,strokeWidth:4.2}));
tx('A food delivery app makes the design questions concrete.',66,300,31,C.secondary,'Caveat','start',930);

// 1 — user journey: a single flowing line with recognisable order actions.
sectionLabel('USER JOURNEY',66,338);
line(126,472,953,472,C.secondary,2.8,'5 10');
// Order bag and handles.
organic(115,402,132,116,C.blue,21,17);
parts.push(`<path d="M 148 412 C 150 380 211 380 214 412 M 153 449 L 153 492 M 162 449 L 162 461 M 171 449 L 171 461" fill="none" stroke="${C.ink}" stroke-width="3" stroke-linecap="round"/><path d="M 194 449 C 211 458 201 471 194 478 L 194 492" fill="none" stroke="${C.accent}" stroke-width="3.4" stroke-linecap="round"/>`);
tx('Place an order',180,554,27,C.ink,'Excalifont','middle',250);
// Confirm icon.
parts.push(`<circle cx="535" cy="472" r="48" fill="${C.green}" stroke="${C.ink}" stroke-width="2.8"/><path d="M 514 472 L 530 488 L 558 455" fill="none" stroke="${C.ink}" stroke-width="4.4" stroke-linecap="round" stroke-linejoin="round"/>`);
tx('Confirm it',535,554,27,C.ink,'Excalifont','middle',230);
// Location pin and route.
parts.push(`<path d="M 861 436 C 861 411 878 395 902 395 C 926 395 943 411 943 436 C 943 466 902 506 902 506 C 902 506 861 466 861 436 Z" fill="${C.purple}" stroke="${C.ink}" stroke-width="2.8"/><circle cx="902" cy="436" r="12" fill="${C.paper}" stroke="${C.ink}" stroke-width="2.5"/>`);
tx('Track delivery',902,554,27,C.ink,'Excalifont','middle',260);
arrow(263,472,463,472,C.accent,3.4);arrow(587,472,834,472,C.accent,3.4);

// 2 — peak demand: packets converge on capacity; the curve uses a traffic axis.
parts.push(createHandLine(66,604,1012,604,{seed:32,stroke:C.secondary,strokeWidth:1.5}));
sectionLabel('PEAK DEMAND',66,650);
tx('How many orders arrive at once?',66,704,31,C.ink,'Excalifont','start',570);
tx('Set a workload target. Plan for the surge.',66,749,28,C.secondary,'Caveat','start',600);
// Demand curve and axes.
line(124,839,648,839,C.secondary,1.8);line(124,780,124,839,C.secondary,1.8);
parts.push(`<path d="M 145 826 C 280 824 342 819 401 809 C 467 797 511 778 554 750 C 580 733 605 711 633 682" fill="none" stroke="${C.accent}" stroke-width="4.2" stroke-linecap="round"/>`);
parts.push(`<path d="M 618 689 L 635 679 L 632 699" fill="none" stroke="${C.accent}" stroke-width="3.3" stroke-linecap="round" stroke-linejoin="round"/>`);
// Packet burst converges on an application node; visible packets share the line.
organic(760,696,236,146,C.purple,36,22);
parts.push(`<rect x="838" y="733" width="84" height="66" rx="15" fill="${C.paper}" stroke="${C.ink}" stroke-width="2.6"/><path d="M 856 751 L 903 751 M 856 766 L 903 766 M 856 781 L 903 781" stroke="${C.accent}" stroke-width="3" stroke-linecap="round"/>`);
for(let i=0;i<5;i++){const yy=714+i*25;line(668,yy,808,yy,C.secondary,1.7,'3 8');parts.push(`<circle cx="${692+i*23}" cy="${yy}" r="7" fill="${i%2?C.blue:C.yellow}" stroke="${C.ink}" stroke-width="1.5"/>`);}
tx('orders',878,824,19,C.ink,'JetBrainsMono','middle',140);
tx('Traffic shapes capacity and response time.',540,887,26,C.ink,'Caveat','middle',800);

// 3 — payment failure: failed path splits from a safe retry path.
parts.push(createHandLine(66,914,1012,914,{seed:49,stroke:C.secondary,strokeWidth:1.5}));
sectionLabel('PAYMENT FAILURE',66,961);
tx('Can a retry charge twice?',66,1017,32,C.ink,'Excalifont','start',500);
tx('Protect order state. Design safe recovery.',66,1062,28,C.secondary,'Caveat','start',520);
organic(630,952,154,112,C.blue,54,19);
parts.push(`<rect x="655" y="986" width="105" height="56" rx="10" fill="${C.paper}" stroke="${C.ink}" stroke-width="2.5"/><path d="M 656 1001 L 759 1001 M 672 1023 L 700 1023" stroke="${C.ink}" stroke-width="3" stroke-linecap="round"/><circle cx="738" cy="1025" r="4" fill="${C.accent}"/>`);
tx('PAYMENT',707,1088,20,C.ink,'JetBrainsMono','middle',170);
arrow(794,1008,862,1008,C.accent,3.1);
parts.push(`<circle cx="891" cy="1008" r="25" fill="${C.pink}" stroke="${C.ink}" stroke-width="2.5"/><path d="M 880 997 L 902 1019 M 902 997 L 880 1019" stroke="${C.accent}" stroke-width="3.5" stroke-linecap="round"/>`);
// A returning retry path marked with the same operation key.
parts.push(`<path d="M 891 1042 C 891 1120 792 1120 755 1068" fill="none" stroke="${C.ink}" stroke-width="2.8" stroke-dasharray="6 8" stroke-linecap="round"/><path d="M 748 1084 L 753 1064 L 772 1068" fill="none" stroke="${C.ink}" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/>`);
organic(801,1082,200,50,C.yellow,58,17);
tx('same request key',901,1114,19,C.ink,'JetBrainsMono','middle',188);

// Decision takeaway connects all three visual sections to component choice.
parts.push(createHandUnderline(245,1183,835,1183,{seed:61,strokeWidth:4.1}));
tx('These answers constrain the architecture.',540,1220,34,C.ink,'Excalifont','middle',850);
tx('Then choose components that fit.',540,1262,30,C.accent,'Excalifont','middle',780);
tx('Engineering Whiteboard  ·  @ritik1842ba22a',540,1308,22,C.secondary,'JetBrainsMono','middle',800);

const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="1350" viewBox="0 0 1080 1350" role="img" aria-labelledby="title desc">
<title id="title">Requirements before architecture</title><desc id="desc">A hand-drawn food delivery journey, peak demand curve, and payment failure retry path.</desc>
<defs><style>${fontCss(fonts)}</style><filter id="paper-texture" x="0%" y="0%" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.75" numOctaves="3" result="noise"/><feColorMatrix type="matrix" values="0.33 0.33 0.33 0 0 0.33 0.33 0.33 0 0 0.33 0.33 0.33 0 0 0 0 0 0.018 0" in="noise" result="grain"/><feBlend mode="multiply" in="SourceGraphic" in2="grain"/></filter></defs>
<rect width="1080" height="1350" fill="${C.paper}" filter="url(#paper-texture)"/>${parts.join('\n')}
</svg>`;
function fontCss(f){return `@font-face{font-family:Excalifont;src:url(data:font/ttf;base64,${f.excali}) format('truetype')}@font-face{font-family:Caveat;src:url(data:font/ttf;base64,${f.caveat}) format('truetype')}@font-face{font-family:JetBrainsMono;src:url(data:font/ttf;base64,${f.mono}) format('truetype')}.paper{fill:${C.paper}}`;}
fs.mkdirSync(path.dirname(out),{recursive:true});fs.writeFileSync(out,svg);
const report={source:out,width:1080,height:1350,fontMetricsMeasured:true,textElements:bounds.length,textBounds:bounds};
fs.writeFileSync(out.replace(/\.svg$/,'_layout_report.json'),JSON.stringify(report,null,2)+'\n');
console.log(`Saved infographic source ${out} (1080x1350); validated ${bounds.length} text bounds.`);
