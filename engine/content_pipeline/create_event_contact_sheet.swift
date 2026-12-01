#!/usr/bin/env swift
import AppKit
import CoreText
import Foundation
import ImageIO

func fail(_ message:String)->Never { fputs("CONTACT SHEET ERROR: \(message)\n",stderr);exit(2) }
guard CommandLine.arguments.count==3 else { fail("usage: create_event_contact_sheet.swift <frame-directory> <output.png>") }
let input=URL(fileURLWithPath:CommandLine.arguments[1],isDirectory:true)
let output=URL(fileURLWithPath:CommandLine.arguments[2])
let files=(try? FileManager.default.contentsOfDirectory(at:input,includingPropertiesForKeys:nil)) ?? []
let pattern=try! NSRegularExpression(pattern:"_(\\d+\\.\\d{3})(?:_(before|after|validation))?\\.png$")
struct Card { let url:URL;let time:Double;let stage:String }
let cards:[Card]=files.compactMap { url in
    let name=url.lastPathComponent,range=NSRange(name.startIndex...,in:name)
    guard let match=pattern.firstMatch(in:name,range:range),let timeRange=Range(match.range(at:1),in:name),let time=Double(name[timeRange]) else{return nil}
    let stageRange=match.range(at:2).location==NSNotFound ? nil:Range(match.range(at:2),in:name)
    let stage=stageRange.map{String(name[$0]).uppercased()} ?? "EVENT"
    return Card(url:url,time:time,stage:stage)
}.sorted { $0.time == $1.time ? $0.url.lastPathComponent < $1.url.lastPathComponent : $0.time < $1.time }
guard !cards.isEmpty else{fail("no timestamped frames found in \(input.path)")}
let columns=4,tileWidth:CGFloat=270,imageHeight:CGFloat=480,labelHeight:CGFloat=30,gap:CGFloat=4,header:CGFloat=56
let rows=Int(ceil(Double(cards.count)/Double(columns))),tileHeight=imageHeight+labelHeight+gap
let width=Int(tileWidth*CGFloat(columns)),height=Int(header+CGFloat(rows)*tileHeight)
let colorSpace=CGColorSpaceCreateDeviceRGB()
guard let ctx=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:0,space:colorSpace,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else{fail("cannot allocate sheet canvas")}
ctx.setFillColor(CGColor(red:0.949,green:0.922,blue:0.898,alpha:1));ctx.fill(CGRect(x:0,y:0,width:width,height:height))
func text(_ value:String,x:CGFloat,baseline:CGFloat,font:CTFont,color:CGColor) {
    let line=CTLineCreateWithAttributedString(NSAttributedString(string:value,attributes:[.font:font,.foregroundColor:color]))
    ctx.saveGState();ctx.textPosition=CGPoint(x:x,y:baseline);CTLineDraw(line,ctx);ctx.restoreGState()
}
let titleFont=CTFontCreateWithName("Helvetica-Bold" as CFString,20,nil),labelFont=CTFontCreateWithName("Menlo" as CFString,9,nil)
text("Episode 01 · decoded production review",x:14,baseline:CGFloat(height)-33,font:titleFont,color:CGColor(gray:0.08,alpha:1))
for (index,card) in cards.enumerated() {
    let col=index%columns,row=index/columns
    let x=CGFloat(col)*tileWidth
    let top=header+CGFloat(row)*tileHeight
    let imageRect=CGRect(x:x,y:CGFloat(height)-top-imageHeight,width:tileWidth,height:imageHeight)
    guard let source=CGImageSourceCreateWithURL(card.url as CFURL,nil),let image=CGImageSourceCreateImageAtIndex(source,0,nil) else{continue}
    ctx.draw(image,in:imageRect)
    let target=card.url.lastPathComponent.replacingOccurrences(of:"_\\d+\\.\\d{3}(_(before|after|validation))?\\.png$",with:"",options:.regularExpression)
    let label=String(format:"%05.2fs · %@ · %@",card.time,card.stage,target)
    let maxWidth=tileWidth-8
    let short=label.count>33 ? String(label.prefix(33))+"…" : label
    text(short,x:x+4,baseline:CGFloat(height)-top-imageHeight-20,font:labelFont,color:CGColor(gray:0.16,alpha:1))
    ctx.setStrokeColor(CGColor(gray:0.55,alpha:0.25));ctx.setLineWidth(0.5);ctx.stroke(imageRect)
    _=maxWidth
}
guard let image=ctx.makeImage() else{fail("cannot finalize contact sheet image")}
let data=NSMutableData();guard let destination=CGImageDestinationCreateWithData(data,"public.png" as CFString,1,nil) else{fail("cannot create PNG output")}
CGImageDestinationAddImage(destination,image,nil);guard CGImageDestinationFinalize(destination) else{fail("cannot write contact sheet")}
try (data as Data).write(to:output)
print("Created \(cards.count)-frame timestamped contact sheet: \(output.path) (\(width)x\(height))")
