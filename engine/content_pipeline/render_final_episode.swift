#!/usr/bin/env swift
// Final Episode 01 adapter. It reuses the approved whiteboard keyframes and
// motion primitives, retimed to actual VoiceStudio word/event timestamps.
import AppKit
import AVFoundation
import CoreGraphics
import CoreText
import CryptoKit
import Foundation
import ImageIO

struct Cue: Decodable { let start: Double; let end: Double; let lines: [String]; let keywords: [String]; let sceneIndex: Int }
struct Event: Decodable { let sceneIndex: Int; let startSeconds: Double; let endSeconds: Double; let targetId: String; let transitionDurationMs: Int? }
struct SceneTime: Decodable { let sceneIndex: Int; let start: Double; let end: Double }
struct Timing: Decodable { let audioDuration: Double; let videoDuration: Double; let frameRate: Int; let sceneTimings: [SceneTime]; let subtitleCues: [Cue] }
struct Timeline: Decodable { let animationEvents: [Event] }
struct PointDef: Decodable { let x: CGFloat; let y: CGFloat; var point: CGPoint { CGPoint(x:x,y:y) } }
struct RectDef: Decodable { let x: CGFloat; let y: CGFloat; let width: CGFloat; let height: CGFloat; var rect: CGRect { CGRect(x:x,y:y,width:width,height:height) } }
struct RevealRegion: Decodable { let x: CGFloat; let y: CGFloat; let width: CGFloat; let height: CGFloat; let direction: String?; let durationMs: Int?; let delayMs: Int?; var rect: CGRect { CGRect(x:x,y:y,width:width,height:height) } }
struct RevealRule: Decodable { let sceneIndex: Int; let targetId: String; let hideWhenTargetId: String?; let regions: [RevealRegion] }
struct TransformRule: Decodable { let sceneIndex: Int; let scaleX: CGFloat; let scaleY: CGFloat; let translateX: CGFloat; let translateY: CGFloat; let restoreHeaderHeight: CGFloat? }
struct RouteRule: Decodable { let sceneIndex: Int; let targetId: String; let start: PointDef; let control: PointDef; let end: PointDef; let color: String; let receiver: PointDef; let staticNode: PointDef? }
struct BurstRoute: Decodable { let start: PointDef; let control: PointDef; let end: PointDef; let color: String }
struct BurstRule: Decodable { let sceneIndex: Int; let targetId: String; let routes: [BurstRoute] }
struct FinalStageConfig: Decodable { let maskRegion: RectDef; let takeaway: String; let series: String; let teaserTitle: String; let teaser: String; let creator: String }
struct CompositionConfig: Decodable { let subtitleSafeBand: RectDef; let sceneTransforms: [TransformRule]; let revealTargets: [RevealRule]; let journeyRoutes: [RouteRule]; let trafficBursts: [BurstRule]; let finalStage: FinalStageConfig }

struct ProductionLayer: Decodable { let sceneIndex:Int; let id:String; let file:String; let startEvent:String?; let hideEvent:String?; let delayMs:Int; let role:String; let bounds:[CGFloat] }
struct ProductionRoute: Decodable { let sceneIndex:Int; let targetId:String; let start:PointDef; let control:PointDef; let end:PointDef; let color:String; let delayMs:Int }
struct LayerManifest: Decodable { let version:Int; let layers:[ProductionLayer]; let routes:[ProductionRoute]; let fontLoaded:Bool }

func fail(_ text: String) -> Never { fputs("FINAL RENDER ERROR: \(text)\n", stderr); exit(2) }
func color(_ r: CGFloat,_ g: CGFloat,_ b: CGFloat,_ a: CGFloat = 1) -> CGColor { CGColor(red:r,green:g,blue:b,alpha:a) }
let paper = color(244/255,241/255,232/255), ink = color(0.090,0.090,0.090), accent = color(0.839,0.294,0.196)
let blue = color(0.663,0.843,0.961), yellow = color(0.988,0.906,0.608), green = color(0.741,0.922,0.690), pink = color(0.969,0.757,0.780)
var excalifont = "Helvetica-Bold"

func registerFont() {
    let url = URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("style-reference/fonts/Excalifont-Regular.ttf")
    if let provider = CGDataProvider(url:url as CFURL), let font = CGFont(provider) {
        var error: Unmanaged<CFError>?; CTFontManagerRegisterGraphicsFont(font,&error)
        if let name=font.postScriptName as String? { excalifont=name }
    }
    guard excalifont != "Helvetica-Bold" else { fail("Required Excalifont failed to load") }
}
func textWidth(_ value:String,_ font:CTFont) -> CGFloat {
    CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string:value,attributes:[.font:font])),nil,nil,nil).magnitude
}
func drawText(_ ctx:CGContext,_ value:String,x:CGFloat,baseline:CGFloat,font:CTFont,fill:CGColor) {
    let line=CTLineCreateWithAttributedString(NSAttributedString(string:value,attributes:[.font:font,.foregroundColor:fill]))
    ctx.saveGState();ctx.translateBy(x:x,y:baseline);ctx.scaleBy(x:1,y:-1);ctx.textPosition = .zero;CTLineDraw(line,ctx);ctx.restoreGState()
}
func drawSegmentLine(_ ctx:CGContext,_ words:[String],keywords:Set<String>,baseline:CGFloat,font:CTFont) {
    guard !words.isEmpty else{return}
    let gap:CGFloat=10
    let widths=words.map{textWidth($0,font)}
    let total=widths.reduce(0,+)+gap*CGFloat(max(0,words.count-1))
    var x=(1080-total)/2
    for (index,word) in words.enumerated() {
        let norm=word.lowercased().trimmingCharacters(in:CharacterSet.punctuationCharacters)
        let highlighted=keywords.contains(norm)
        if highlighted {
            let w=widths[index]
            ctx.saveGState();ctx.setStrokeColor(yellow);ctx.setLineWidth(5);ctx.setLineCap(.round)
            ctx.move(to:CGPoint(x:x,y:baseline+7));ctx.addLine(to:CGPoint(x:x+w,y:baseline+5));ctx.strokePath();ctx.restoreGState()
        }
        drawText(ctx,word,x:x,baseline:baseline,font:font,fill:highlighted ? accent : ink)
        x += widths[index]+gap
    }
}
var subtitleLayoutEvidence:[[String:Any]]=[]
func fittedSubtitle(_ cue:Cue)->(CTFont,[String]) {
    let words=cue.lines.joined(separator:" ").split(whereSeparator:\.isWhitespace).map(String.init)
    for size in stride(from:46,through:38,by:-1) {
        let font=CTFontCreateWithName(excalifont as CFString,CGFloat(size),nil)
        var lines:[String]=[],line:[String]=[]
        for word in words {
            let candidate=line+[word]
            let width=candidate.reduce(CGFloat(0)){$0+textWidth($1,font)}+CGFloat(max(0,candidate.count-1))*10
            if width>884 && !line.isEmpty { lines.append(line.joined(separator:" "));line=[word] } else { line=candidate }
        }
        if !line.isEmpty { lines.append(line.joined(separator:" ")) }
        if lines.count<=2 { return (font,lines) }
    }
    fail("Subtitle exceeds two lines at minimum size: \(words.joined(separator:" "))")
}
func drawSubtitle(_ ctx:CGContext,_ cue:Cue,_ config:CompositionConfig) {
    let (font,lines)=fittedSubtitle(cue)
    let keywords=Set(cue.keywords.map{$0.lowercased()})
    // Reserved paper band; natural subtitles have no decorative caption box.
    let lineHeight:CGFloat=58
    let first:CGFloat=lines.count==1 ? 1688 : 1658
    for (i,line) in lines.enumerated() {
        drawSegmentLine(ctx,line.split(whereSeparator:\.isWhitespace).map(String.init),keywords:keywords,baseline:first+CGFloat(i)*lineHeight,font:font)
    }
}
func clamp(_ x:Double)->CGFloat { CGFloat(max(0,min(1,x))) }
func bezier(_ a:CGPoint,_ b:CGPoint,_ c:CGPoint,_ t:CGFloat)->CGPoint {
    CGPoint(x:pow(1-t,2)*a.x+2*(1-t)*t*b.x+t*t*c.x,y:pow(1-t,2)*a.y+2*(1-t)*t*b.y+t*t*c.y)
}
func drawPacket(_ ctx:CGContext,_ p:CGPoint,_ color:CGColor,_ radius:CGFloat=12) {
    ctx.saveGState();ctx.setFillColor(color);ctx.fillEllipse(in:CGRect(x:p.x-radius,y:p.y-radius,width:radius*2,height:radius*2));ctx.setStrokeColor(ink);ctx.setLineWidth(2);ctx.strokeEllipse(in:CGRect(x:p.x-radius,y:p.y-radius,width:radius*2,height:radius*2));ctx.restoreGState()
}
func drawScenePacket(_ ctx:CGContext,index:Int,phase:CGFloat) {
    let p=clamp(Double(phase))
    switch index {
    case 0: drawPacket(ctx,bezier(CGPoint(x:245,y:1195),CGPoint(x:430,y:1110),CGPoint(x:540,y:1228),p),blue,13)
    case 1: drawPacket(ctx,bezier(CGPoint(x:340,y:1320),CGPoint(x:414,y:1270),CGPoint(x:490,y:1245),p),blue,13)
    case 2:
        for i in 0..<5 { let q=CGFloat((Double(p)+Double(i)*0.19).truncatingRemainder(dividingBy:1));drawPacket(ctx,bezier(CGPoint(x:CGFloat(150+i*180),y:CGFloat(830+(i%2)*34)),CGPoint(x:390,y:1015),CGPoint(x:540,y:1280),q),i%2==0 ? blue:yellow,10) }
    case 3: drawPacket(ctx,bezier(CGPoint(x:365,y:1370),CGPoint(x:430,y:1340),CGPoint(x:515,y:1320),p),blue,12)
    case 4: drawPacket(ctx,bezier(CGPoint(x:720,y:568),CGPoint(x:770,y:561),CGPoint(x:823,y:568),p),yellow,11)
    default:
        drawPacket(ctx,bezier(CGPoint(x:360,y:1280),CGPoint(x:422,y:1233),CGPoint(x:494,y:1190),p),blue,13)
        drawPacket(ctx,bezier(CGPoint(x:645,y:1190),CGPoint(x:730,y:1205),CGPoint(x:824,y:1250),CGFloat((Double(p)+0.45).truncatingRemainder(dividingBy:1))),green,12)
    }
}
func eventPoint(_ id:String)->CGPoint? {
    switch id {
    case "choice-redis": return CGPoint(x:200,y:360)
    case "choice-microservices": return CGPoint(x:540,y:360)
    case "choice-database": return CGPoint(x:880,y:360)
    case "customer-need": return CGPoint(x:540,y:1410)
    case "peak-orders": return CGPoint(x:540,y:1280)
    case "response-time": return CGPoint(x:380,y:550)
    case "payment-failure-recovery": return CGPoint(x:785,y:570)
    case "requirement-links": return CGPoint(x:720,y:900)
    case "component-choices": return CGPoint(x:930,y:990)
    case "resolved-architecture": return CGPoint(x:545,y:1200)
    case "series-brand": return CGPoint(x:540,y:1640)
    case "part-02-teaser": return CGPoint(x:540,y:1715)
    default: return nil
    }
}
func drawEvent(_ ctx:CGContext,_ event:Event,time:Double) {
    let duration=max(0.42,event.endSeconds-event.startSeconds)
    let p=clamp((time-event.startSeconds)/duration)
    guard time >= event.startSeconds && time <= event.startSeconds+duration+0.35 else{return}
    let point=eventPoint(event.targetId)
    if event.targetId == "order-request" { drawPacket(ctx,bezier(CGPoint(x:340,y:1320),CGPoint(x:414,y:1270),CGPoint(x:490,y:1245),p),accent,14);return }
    if event.targetId == "order-confirmation" { drawPacket(ctx,bezier(CGPoint(x:515,y:1320),CGPoint(x:430,y:1360),CGPoint(x:365,y:1405),p),green,14);return }
    if event.targetId == "delivery-tracking" { drawPacket(ctx,bezier(CGPoint(x:635,y:1260),CGPoint(x:730,y:1280),CGPoint(x:825,y:1325),p),blue,14);return }
    if event.targetId == "opening-question" || event.targetId == "food-delivery-context" {
        let y:CGFloat=event.targetId == "opening-question" ? 530 : 1450
        ctx.saveGState();ctx.setStrokeColor(yellow);ctx.setLineWidth(9);ctx.setLineCap(.round);ctx.move(to:CGPoint(x:270,y:y));ctx.addLine(to:CGPoint(x:270+CGFloat(520)*p,y:y-2));ctx.strokePath();ctx.restoreGState();return
    }
    if let point {
        if event.targetId == "peak-orders" {
            for i in 0..<4 { let q=CGFloat((Double(p)+Double(i)*0.23).truncatingRemainder(dividingBy:1));drawPacket(ctx,bezier(CGPoint(x:CGFloat(170+i*220),y:850),CGPoint(x:390,y:1030),CGPoint(x:540,y:1280),q),i%2==0 ? accent:blue,10) }
        } else {
            let alpha=CGFloat(0.34+0.66*(1-abs(Double(p)-0.5)*2))
            ctx.saveGState();ctx.setStrokeColor((event.targetId.contains("failure") ? pink:yellow).copy(alpha:alpha)!);ctx.setLineWidth(8);ctx.strokeEllipse(in:CGRect(x:point.x-38,y:point.y-25,width:76,height:50));ctx.restoreGState()
            if event.targetId.contains("failure") { drawText(ctx,"!",x:point.x-8,baseline:point.y+14,font:CTFontCreateWithName("JetBrainsMono-Regular" as CFString,38,nil),fill:accent) }
        }
    }
}
func drawRoundedCard(_ ctx:CGContext,_ rect:CGRect,_ fill:CGColor,_ stroke:CGColor=ink,_ radius:CGFloat=24) {
    let path=CGPath(roundedRect:rect,cornerWidth:radius,cornerHeight:radius,transform:nil)
    ctx.saveGState();ctx.setFillColor(fill);ctx.addPath(path);ctx.fillPath();ctx.setStrokeColor(stroke);ctx.setLineWidth(3);ctx.addPath(path);ctx.strokePath();ctx.restoreGState()
}
func drawFinalStages(_ ctx:CGContext,_ time:Double,_ events:[Event],_ config:CompositionConfig) {
    let stage=config.finalStage
    let takeaway=eventProgress("resolved-architecture",time,events,0.78)
    if takeaway>0 {
        ctx.saveGState();ctx.setAlpha(takeaway)
        ctx.setFillColor(yellow);ctx.fill(CGRect(x:122,y:1430,width:836,height:22))
        drawText(ctx,stage.takeaway,x:540-textWidth(stage.takeaway,CTFontCreateWithName(excalifont as CFString,39,nil))/2,baseline:1478,font:CTFontCreateWithName(excalifont as CFString,39,nil),fill:ink)
        ctx.restoreGState()
    }
    let brand=eventProgress("series-brand",time,events,0.56)
    if brand>0 {
        ctx.saveGState();ctx.setAlpha(brand)
        drawRoundedCard(ctx,CGRect(x:150,y:1500,width:780,height:58),color(0.957,0.945,0.910),color(0.09,0.09,0.09,0.6),18)
        let f=CTFontCreateWithName(excalifont as CFString,29,nil)
        drawText(ctx,stage.series,x:540-textWidth(stage.series,f)/2,baseline:1540,font:f,fill:color(0.471,0.471,0.447))
        let creator=CTFontCreateWithName("JetBrainsMono-Regular" as CFString,22,nil)
        drawText(ctx,stage.creator,x:540-textWidth(stage.creator,creator)/2,baseline:1852,font:creator,fill:ink)
        ctx.restoreGState()
    }
    let teaser=eventProgress("part-02-teaser",time,events,0.56)
    if teaser>0 {
        ctx.saveGState();ctx.setAlpha(teaser)
        drawRoundedCard(ctx,CGRect(x:112,y:1572,width:856,height:78),yellow,ink,18)
        let title=CTFontCreateWithName("JetBrainsMono-Regular" as CFString,18,nil)
        let body=CTFontCreateWithName(excalifont as CFString,26,nil)
        drawText(ctx,stage.teaserTitle,x:145,baseline:1604,font:title,fill:accent)
        let maxWidth:CGFloat=790
        if textWidth(stage.teaser,body)<=maxWidth {
            drawText(ctx,stage.teaser,x:145,baseline:1637,font:body,fill:ink)
        } else {
            let words=stage.teaser.split(separator:" ").map(String.init);var first:[String]=[],second:[String]=[]
            for word in words { let candidate=(first+[word]).joined(separator:" "); if textWidth(candidate,body)<maxWidth { first.append(word) } else { second.append(word) } }
            drawText(ctx,first.joined(separator:" "),x:145,baseline:1628,font:body,fill:ink)
            drawText(ctx,second.joined(separator:" "),x:145,baseline:1650,font:body,fill:ink)
        }
        ctx.restoreGState()
    }
}
func drawPaymentFailureBeat(_ ctx:CGContext,_ time:Double,_ events:[Event]) {
    let p=eventProgress("payment-failure-recovery",time,events,0.82)
    guard p>0 else{return}
    ctx.saveGState();ctx.setAlpha(p)
    let rect=CGRect(x:595,y:785,width:420,height:230)
    drawRoundedCard(ctx,rect,paper,ink,24)
    let title=CTFontCreateWithName(excalifont as CFString,27,nil)
    drawText(ctx,"PAYMENT FAILS",x:675,baseline:838,font:title,fill:ink)
    let small=CTFontCreateWithName(excalifont as CFString,22,nil)
    drawRoundedCard(ctx,CGRect(x:625,y:865,width:150,height:55),yellow,ink,18)
    drawText(ctx,"RETRY?",x:653,baseline:902,font:small,fill:ink)
    drawRoundedCard(ctx,CGRect(x:790,y:865,width:194,height:55),pink,ink,18)
    drawText(ctx,"CHARGE AGAIN?",x:804,baseline:902,font:CTFontCreateWithName(excalifont as CFString,18,nil),fill:ink)
    let warning=CTFontCreateWithName(excalifont as CFString,20,nil)
    drawText(ctx,"A retry must not create a second charge.",x:610,baseline:972,font:warning,fill:accent)
    ctx.restoreGState()
}
func drawImage(_ ctx:CGContext,_ image:CGImage) {
    ctx.saveGState();ctx.translateBy(x:0,y:1920);ctx.scaleBy(x:1,y:-1);ctx.draw(image,in:CGRect(x:0,y:0,width:1080,height:1920));ctx.restoreGState()
}
func event(_ id:String,_ events:[Event])->Event? { events.first(where:{$0.targetId==id}) }
func eventProgress(_ id:String,_ time:Double,_ events:[Event],_ fallback:Double=0.55)->CGFloat {
    guard let item=event(id,events),time>=item.startSeconds else{return 0}
    let duration=max(0.12,Double(item.transitionDurationMs ?? Int(fallback*1000))/1000)
    let raw=clamp((time-item.startSeconds)/duration)
    return 1-pow(1-raw,3)
}
func fillPaper(_ ctx:CGContext,_ rect:CGRect) {
    ctx.saveGState();ctx.setFillColor(paper);ctx.fill(rect);ctx.restoreGState()
}
func transformedRect(_ rect:CGRect,_ rule:TransformRule?)->CGRect {
    guard let rule else{return rect}
    return CGRect(x:rect.minX*rule.scaleX+rule.translateX,y:rect.minY*rule.scaleY+rule.translateY,width:rect.width*rule.scaleX,height:rect.height*rule.scaleY)
}
func drawRevealedSource(_ ctx:CGContext,_ image:CGImage,_ region:RevealRegion,_ progress:CGFloat,_ transform:TransformRule?) {
    let screenRect=transformedRect(region.rect,transform)
    fillPaper(ctx,screenRect)
    guard progress>0.001 else{return}
    // A restrained opacity reveal avoids clipping artifacts at raster/SVG
    // boundaries while the event remains the visibility gate.
    ctx.saveGState();ctx.clip(to:screenRect);applyTransform(ctx,transform);ctx.setAlpha(max(0,min(1,progress)));drawImage(ctx,image);ctx.restoreGState()
}
func quadPoint(_ a:CGPoint,_ b:CGPoint,_ c:CGPoint,_ t:CGFloat)->CGPoint { bezier(a,b,c,t) }
func routeColor(_ name:String)->CGColor { switch name { case "accent": return accent; case "green": return green; case "purple": return color(0.843,0.769,0.961); default:return blue } }
func strokeQuadratic(_ ctx:CGContext,_ a:CGPoint,_ b:CGPoint,_ c:CGPoint,_ progress:CGFloat,_ stroke:CGColor,_ width:CGFloat) {
    guard progress>0.001 else{return}
    let end=quadPoint(a,b,c,progress), control=CGPoint(x:a.x+(b.x-a.x)*progress,y:a.y+(b.y-a.y)*progress)
    ctx.saveGState();ctx.setStrokeColor(stroke);ctx.setLineWidth(width);ctx.setLineCap(.round);ctx.setLineJoin(.round);ctx.move(to:a);ctx.addQuadCurve(to:end,control:control);ctx.strokePath();ctx.restoreGState()
}
func drawArrowHead(_ ctx:CGContext,_ previous:CGPoint,_ end:CGPoint,_ stroke:CGColor,_ width:CGFloat=7) {
    let angle=atan2(end.y-previous.y,end.x-previous.x),len:CGFloat=18
    let p1=CGPoint(x:end.x-len*cos(angle-0.55),y:end.y-len*sin(angle-0.55))
    let p2=CGPoint(x:end.x-len*cos(angle+0.55),y:end.y-len*sin(angle+0.55))
    ctx.saveGState();ctx.setStrokeColor(stroke);ctx.setLineWidth(width);ctx.setLineCap(.round);ctx.setLineJoin(.round);ctx.move(to:p1);ctx.addLine(to:end);ctx.addLine(to:p2);ctx.strokePath();ctx.restoreGState()
}
func drawMovingRoute(_ ctx:CGContext,_ start:CGPoint,_ control:CGPoint,_ end:CGPoint,_ p:CGFloat,_ stroke:CGColor,_ receiver:CGPoint?=nil) {
    guard p>0.002 else{return}
    strokeQuadratic(ctx,start,control,end,p,stroke,7)
    if p>=0.99 { drawArrowHead(ctx,quadPoint(start,control,end,0.90),end,stroke,6) }
    let packetProgress:CGFloat
    if p<0.99 { packetProgress=p }
    else { packetProgress=CGFloat((ProcessInfo.processInfo.systemUptime.truncatingRemainder(dividingBy:2.2))/2.2) }
    let point=quadPoint(start,control,end,packetProgress)
    drawPacket(ctx,point,stroke,15)
    if let receiver,packetProgress>0.84 {
        let strength=CGFloat(0.35+0.65*((sin(CGFloat(ProcessInfo.processInfo.systemUptime*4))+1)/2))
        ctx.saveGState();ctx.setStrokeColor(yellow.copy(alpha:strength)!);ctx.setLineWidth(8);ctx.strokeEllipse(in:CGRect(x:receiver.x-31,y:receiver.y-24,width:62,height:48));ctx.restoreGState()
    }
}
func drawJourneyRoutes(_ ctx:CGContext,_ sceneIndex:Int,_ time:Double,_ events:[Event],_ config:CompositionConfig) {
    for route in config.journeyRoutes where route.sceneIndex==sceneIndex {
        let a=route.start.point,b=route.control.point,c=route.end.point
        // Erase the static raster connector and marker first; the timed event is
        // the only source of truth for when this connection becomes visible.
        strokeQuadratic(ctx,a,b,c,1,paper,18)
        let tangent=quadPoint(a,b,c,0.94);drawArrowHead(ctx,tangent,c,paper,24)
        if let n=route.staticNode { ctx.saveGState();ctx.setFillColor(paper);ctx.fillEllipse(in:CGRect(x:n.x-17,y:n.y-17,width:34,height:34));ctx.restoreGState() }
        guard let item=event(route.targetId,events),time>=item.startSeconds else{continue}
        let duration=max(0.18,Double(item.transitionDurationMs ?? 600)/1000)
        let raw=clamp((time-item.startSeconds)/duration)
        drawMovingRoute(ctx,a,b,c,raw,routeColor(route.color),route.receiver.point)
    }
}
func drawTrafficBurst(_ ctx:CGContext,_ sceneIndex:Int,_ time:Double,_ events:[Event],_ config:CompositionConfig) {
    for burst in config.trafficBursts where burst.sceneIndex==sceneIndex {
        let item=event(burst.targetId,events)
        for (index,route) in burst.routes.enumerated() {
            let a=route.start.point,b=route.control.point,c=route.end.point
            strokeQuadratic(ctx,a,b,c,1,paper,17)
            drawArrowHead(ctx,quadPoint(a,b,c,0.94),c,paper,22)
            guard let item,time>=item.startSeconds+Double(index)*0.08 else{continue}
            let duration=max(0.5,Double(item.transitionDurationMs ?? 620)/1000)
            let p=clamp((time-item.startSeconds-Double(index)*0.08)/duration)
            drawMovingRoute(ctx,a,b,c,p,routeColor(route.color),CGPoint(x:540,y:1280))
        }
    }
}
func drawRevealMasks(_ ctx:CGContext,_ image:CGImage,_ sceneIndex:Int,_ time:Double,_ events:[Event],_ config:CompositionConfig,_ transform:TransformRule?) {
    for rule in config.revealTargets where rule.sceneIndex==sceneIndex {
        guard let start=event(rule.targetId,events) else{continue}
        let hide=rule.hideWhenTargetId.flatMap{event($0,events)}
        for region in rule.regions {
            let startAt=start.startSeconds+Double(region.delayMs ?? 0)/1000
            var visible:CGFloat=0
            let visibleFrom=ceil(startAt*30-0.000001)/30
            if time>=visibleFrom {
                let span=max(0.1,Double(region.durationMs ?? start.transitionDurationMs ?? 500)/1000)
                visible=1-pow(1-clamp((time-startAt)/span),3)
            }
            if let hide,time>=ceil(hide.startSeconds*30-0.000001)/30 {
                let hideDuration=max(0.25,Double(hide.transitionDurationMs ?? 420)/1000)
                let hideProgress=clamp((time-hide.startSeconds)/hideDuration)
                visible *= 1-hideProgress
            }
            drawRevealedSource(ctx,image,region,visible,transform)
        }
    }
}
func applyTransform(_ ctx:CGContext,_ rule:TransformRule?) {
    guard let rule else{return}
    ctx.translateBy(x:rule.translateX,y:rule.translateY);ctx.scaleBy(x:rule.scaleX,y:rule.scaleY)
}
func drawSceneContent(_ ctx:CGContext,_ image:CGImage,_ sceneIndex:Int,_ time:Double,_ events:[Event],_ config:CompositionConfig) {
    let transform=config.sceneTransforms.first(where:{$0.sceneIndex==sceneIndex})
    ctx.saveGState();ctx.clip(to:CGRect(x:0,y:0,width:1080,height:1920));applyTransform(ctx,transform);drawImage(ctx,image);ctx.restoreGState()
    // Restore the approved scene heading at native scale after the diagram zoom.
    if let h=transform?.restoreHeaderHeight {
        ctx.saveGState();ctx.clip(to:CGRect(x:0,y:0,width:1080,height:h));drawImage(ctx,image);ctx.restoreGState()
    }
    ctx.saveGState();applyTransform(ctx,transform)
    if transform == nil {
        fillPaper(ctx,CGRect(x:60,y:50,width:520,height:42))
        fillPaper(ctx,CGRect(x:0,y:1820,width:1080,height:100))
    } else {
        // The same source-space masks follow the camera transform.
        fillPaper(ctx,CGRect(x:60,y:50,width:520,height:42))
        fillPaper(ctx,CGRect(x:0,y:1820,width:1080,height:100))
    }
    if sceneIndex==1 || sceneIndex==5 { drawJourneyRoutes(ctx,sceneIndex,time,events,config) }
    if sceneIndex==2 { drawTrafficBurst(ctx,sceneIndex,time,events,config) }
    ctx.restoreGState()
    drawRevealMasks(ctx,image,sceneIndex,time,events,config,transform)
    if sceneIndex==5 { fillPaper(ctx,transformedRect(config.finalStage.maskRegion.rect,transform)) }
}
func restoreGrid(_ ctx:CGContext,in rect:CGRect) {
    ctx.saveGState();ctx.clip(to:rect);ctx.setStrokeColor(color(0.471,0.471,0.447,0.14));ctx.setLineWidth(1.2)
    let origin=CGPoint(x:540,y:1160),spacing:CGFloat=72,co:CGFloat=0.8829,si:CGFloat=0.4695
    for i in -18...18 {
        let v=CGFloat(i)
        let p1=CGPoint(x:origin.x+(v*spacing-18*spacing)*co,y:origin.y+(v*spacing+18*spacing)*si)
        let p2=CGPoint(x:origin.x+(v*spacing+18*spacing)*co,y:origin.y+(v*spacing-18*spacing)*si)
        let q1=CGPoint(x:origin.x+(-18*spacing-v*spacing)*co,y:origin.y+(-18*spacing+v*spacing)*si)
        let q2=CGPoint(x:origin.x+(18*spacing-v*spacing)*co,y:origin.y+(18*spacing+v*spacing)*si)
        ctx.move(to:p1);ctx.addLine(to:p2);ctx.move(to:q1);ctx.addLine(to:q2)
    }
    ctx.strokePath();ctx.restoreGState()
}
func restorePaperTexture(_ ctx:CGContext,from image:CGImage,source:CGRect,to destination:CGRect) {
    guard let crop=image.cropping(to:source) else{return}
    ctx.saveGState();ctx.translateBy(x:0,y:destination.minY+destination.maxY);ctx.scaleBy(x:1,y:-1);ctx.draw(crop,in:destination);ctx.restoreGState()
}

func layerOpacity(_ layer:ProductionLayer,_ time:Double,_ events:[Event])->CGFloat {
    if let stop=layer.hideEvent,let e=event(stop,events),time>=e.startSeconds { return 0 }
    guard let id=layer.startEvent else{return 1}
    guard let e=event(id,events) else { fail("Missing aligned event for layer \(layer.id)") }
    let start=e.startSeconds+Double(layer.delayMs)/1000
    guard time>=start else {return 0}
    let duration=Double(e.transitionDurationMs ?? 420)/1000
    return 1-pow(1-clamp((time-start)/max(0.18,duration)),3)
}
func drawProductionScene(_ ctx:CGContext,_ index:Int,_ time:Double,_ sceneAlpha:CGFloat,_ manifest:LayerManifest,_ cache:[String:CGImage],_ events:[Event]) -> [String] {
    var visible:[String]=[]
    // Routes first, then complete objects: an incoming path never erases a label.
    for r in manifest.routes where r.sceneIndex==index {
        guard let e=event(r.targetId,events) else {fail("Missing route event \(r.targetId)")}
        let elapsed=time-e.startSeconds-Double(r.delayMs)/1000
        guard elapsed>=0 else{continue}
        let p=clamp(elapsed/0.65),a=r.start.point,b=r.control.point,c=r.end.point
        ctx.saveGState();ctx.setAlpha(sceneAlpha)
        strokeQuadratic(ctx,a,b,c,p,routeColor(r.color),5)
        if p>=0.99 {drawArrowHead(ctx,quadPoint(a,b,c,0.90),c,routeColor(r.color),5)}
        let packet=p<0.99 ? p : CGFloat((elapsed/1.6).truncatingRemainder(dividingBy:1))
        drawPacket(ctx,quadPoint(a,b,c,packet),routeColor(r.color),13)
        ctx.restoreGState()
    }
    for layer in manifest.layers where layer.sceneIndex==index {
        let opacity=layerOpacity(layer,time,events)*sceneAlpha
        guard opacity>0 else{continue}
        guard let image=cache[layer.id] else{fail("Layer image missing: \(layer.id)")}
        ctx.saveGState();ctx.setAlpha(opacity);drawImage(ctx,image);ctx.restoreGState()
        visible.append(layer.id)
    }
    return visible
}

let cliArgs=Array(CommandLine.arguments.dropFirst())
let openingTest=cliArgs.contains("--opening-test")
let rootArg=cliArgs.first(where:{ !$0.hasPrefix("--") }) ?? "export/content/system-design-s01e01"
let root=URL(fileURLWithPath:rootArg,isDirectory:true).standardizedFileURL
let sync=root.appendingPathComponent("production/audio_sync",isDirectory:true)
let compositionURL=root.appendingPathComponent("production/visual_preview/event_composition.json")
let timingFiles=try FileManager.default.contentsOfDirectory(at:sync,includingPropertiesForKeys:nil).filter{$0.lastPathComponent.hasSuffix("_scene_timing.json")}
guard timingFiles.count==1 else{fail("Expected exactly one scene timing JSON")}
let timingURL=timingFiles[0]
let timelineURL=sync.appendingPathComponent("animation_timeline.json")
let timing:Timing;let timeline:Timeline;let composition:CompositionConfig
do {
    timing=try JSONDecoder().decode(Timing.self,from:Data(contentsOf:timingURL))
    timeline=try JSONDecoder().decode(Timeline.self,from:Data(contentsOf:timelineURL))
    composition=try JSONDecoder().decode(CompositionConfig.self,from:Data(contentsOf:compositionURL))
} catch { fail("cannot load event timing or composition rules: \(String(reflecting: error))") }
guard timing.frameRate==30, timing.sceneTimings.count==6 else { fail("expected six scenes and 30 fps timing") }
let eventIDs=Set(timeline.animationEvents.map{$0.targetId})
for id in composition.revealTargets.map({$0.targetId})+composition.journeyRoutes.map({$0.targetId})+composition.trafficBursts.map({$0.targetId}) where !eventIDs.contains(id) { fail("composition target has no actual audio-aligned event: \(id)") }
let images:( [CGImage] ) = (1...6).map { index in
    let url=root.appendingPathComponent(String(format:"production/visual_preview/scene_%02d.png",index))
    guard let source=CGImageSourceCreateWithURL(url as CFURL,nil),let image=CGImageSourceCreateImageAtIndex(source,0,nil),image.width==1080,image.height==1920 else { fail("missing or invalid 1080x1920 keyframe: \(url.path)") }
    return image
}
let manifestURL=root.appendingPathComponent("production/render_layers/layers.json")
let productionManifest:LayerManifest?=FileManager.default.fileExists(atPath:manifestURL.path) ? try JSONDecoder().decode(LayerManifest.self,from:Data(contentsOf:manifestURL)) : nil
var layerCache:[String:CGImage]=[:]
var layerInputHashes:[String:String]=[:]
func sha256(_ url:URL)throws->String { SHA256.hash(data:try Data(contentsOf:url)).map{String(format:"%02x",$0)}.joined() }
if let manifest=productionManifest {
    guard manifest.fontLoaded else {fail("Production layer font check failed")}
    for layer in manifest.layers {
        let url=manifestURL.deletingLastPathComponent().appendingPathComponent(layer.file)
        guard let source=CGImageSourceCreateWithURL(url as CFURL,nil),let image=CGImageSourceCreateImageAtIndex(source,0,nil) else{fail("Invalid layer \(url.path)")}
        layerCache[layer.id]=image
        layerInputHashes[layer.file]=try sha256(url)
    }
}
var frameEvidence:[[String:Any]]=[]
registerFont()
let previewDir=root.appendingPathComponent("production/visual_preview",isDirectory:true)
let renderDuration=openingTest ? min(timing.videoDuration,timing.sceneTimings[0].end+0.55) : timing.videoDuration
let output=openingTest ? previewDir.appendingPathComponent("opening_reveal_test.mp4") : (productionManifest != nil ? root.appendingPathComponent("production/final/"+root.lastPathComponent.replacingOccurrences(of:"-",with:"_")+"_publishing.mp4") : sync.appendingPathComponent("episode01_visual_timed.mp4"))
let intermediate=output.deletingPathExtension().appendingPathExtension("mjpeg.mp4")
let width=1080,height=1920,fps=30,frameCount=Int(ceil(renderDuration*Double(fps)))
try? FileManager.default.removeItem(at:output);try? FileManager.default.removeItem(at:intermediate)
let writer=try AVAssetWriter(outputURL:intermediate,fileType:.mp4)
// This workstation has no H.264/HEVC encoder service. Encode JPEG frames with
// ImageIO and pass them through as MJPEG samples in the MP4 container.
var videoFormat:CMVideoFormatDescription?
guard CMVideoFormatDescriptionCreate(allocator:kCFAllocatorDefault,codecType:kCMVideoCodecType_JPEG,width:Int32(width),height:Int32(height),extensions:nil,formatDescriptionOut:&videoFormat)==noErr,let videoFormat else { fail("could not create Motion JPEG format description") }
let input=AVAssetWriterInput(mediaType:.video,outputSettings:nil,sourceFormatHint:videoFormat)
input.expectsMediaDataInRealTime=false;input.mediaTimeScale=30
writer.add(input);guard writer.startWriting() else { let e=writer.error as NSError?; fail("writer start: \(String(describing:e)) info=\(e?.userInfo ?? [:])") };writer.startSession(atSourceTime:.zero)
for frame in 0..<frameCount {
    while !input.isReadyForMoreMediaData { usleep(1_000) }
    let ctx=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.translateBy(x:0,y:CGFloat(height));ctx.scaleBy(x:1,y:-1);ctx.setFillColor(paper);ctx.fill(CGRect(x:0,y:0,width:width,height:height))
    let time=Double(frame)/Double(fps)
    let index=max(0,min(5,timing.sceneTimings.firstIndex(where:{time >= $0.start && time < $0.end}) ?? 5))
    let scene=timing.sceneTimings[index]
    if let manifest=productionManifest {
        // Sequential fade-through-paper: exactly one scene can be visible.
        let inAlpha=index==0 ? 1.0 : min(1,(time-scene.start)/0.16)
        let outAlpha=index==5 ? 1.0 : min(1,(scene.end-time)/0.16)
        let alpha=CGFloat(max(0,min(inAlpha,outAlpha)))
        let visible=drawProductionScene(ctx,index,time,alpha,manifest,layerCache,timeline.animationEvents)
        frameEvidence.append(["frame":frame,"time":time,"sceneIndex":index,"sceneAlpha":Double(alpha),"layers":visible])
    } else {

    let fade=0.48
    if index<5 && time>scene.end-fade {
        let p=CGFloat((time-(scene.end-fade))/fade)
        ctx.saveGState();ctx.setAlpha(1-p);drawSceneContent(ctx,images[index],index,time,timeline.animationEvents,composition);ctx.restoreGState()
        ctx.saveGState();ctx.setAlpha(p);drawSceneContent(ctx,images[index+1],index+1,time,timeline.animationEvents,composition);ctx.restoreGState()
    } else { drawSceneContent(ctx,images[index],index,time,timeline.animationEvents,composition) }
    let handled=Set(["food-delivery-context","opening-question","choice-redis","choice-microservices","choice-database","customer-need","order-request","order-confirmation","delivery-tracking","peak-orders","response-time","payment-failure-recovery","component-choices","resolved-architecture","series-brand","part-02-teaser"])
    for visualEvent in timeline.animationEvents where visualEvent.sceneIndex==index && !handled.contains(visualEvent.targetId) { drawEvent(ctx,visualEvent,time:time) }
    if index==2 { drawPaymentFailureBeat(ctx,time,timeline.animationEvents) }
    if index==5 { drawFinalStages(ctx,time,timeline.animationEvents,composition) }
    }
    if let cue=timing.subtitleCues.first(where:{time >= $0.start && time < $0.end}) { drawSubtitle(ctx,cue,composition) }
    guard let rendered=ctx.makeImage() else { fail("could not rasterize frame \(frame)") }
    let jpeg=NSMutableData();guard let destination=CGImageDestinationCreateWithData(jpeg,"public.jpeg" as CFString,1,nil) else { fail("could not create JPEG frame encoder") }
    CGImageDestinationAddImage(destination,rendered,[kCGImageDestinationLossyCompressionQuality:0.78] as CFDictionary)
    guard CGImageDestinationFinalize(destination) else { fail("could not encode JPEG frame \(frame)") }
    var block:CMBlockBuffer?
    guard CMBlockBufferCreateWithMemoryBlock(allocator:kCFAllocatorDefault,memoryBlock:nil,blockLength:jpeg.length,blockAllocator:kCFAllocatorDefault,customBlockSource:nil,offsetToData:0,dataLength:jpeg.length,flags:0,blockBufferOut:&block)==kCMBlockBufferNoErr,let block else { fail("could not allocate compressed frame buffer") }
    CMBlockBufferReplaceDataBytes(with:jpeg.bytes,blockBuffer:block,offsetIntoDestination:0,dataLength:jpeg.length)
    var sampleTiming=CMSampleTimingInfo(duration:CMTime(value:1,timescale:30),presentationTimeStamp:CMTime(value:Int64(frame),timescale:30),decodeTimeStamp:.invalid)
    var sampleSize=jpeg.length;var sample:CMSampleBuffer?
    guard CMSampleBufferCreateReady(allocator:kCFAllocatorDefault,dataBuffer:block,formatDescription:videoFormat,sampleCount:1,sampleTimingEntryCount:1,sampleTimingArray:&sampleTiming,sampleSizeEntryCount:1,sampleSizeArray:&sampleSize,sampleBufferOut:&sample)==noErr,let sample else { fail("could not create video sample for frame \(frame)") }
    guard input.append(sample) else { let e=writer.error as NSError?; fail("frame append failed: \(String(describing:e)) info=\(e?.userInfo ?? [:])") }
}
input.markAsFinished();let done=DispatchSemaphore(value:0);writer.finishWriting{done.signal()};done.wait()
guard writer.status == .completed else { let e=writer.error as NSError?; fail("video writer finish failed: \(String(describing:e)) info=\(e?.userInfo ?? [:]) status=\(writer.status.rawValue)") }
let ffmpegPath=ProcessInfo.processInfo.environment["FFMPEG_BINARY"] ?? ["/opt/homebrew/bin/ffmpeg","/usr/local/bin/ffmpeg","/private/tmp/ffmpeg-npm/package/ffmpeg"].first(where:{FileManager.default.isExecutableFile(atPath:$0)}) ?? ""
guard !ffmpegPath.isEmpty else { fail("FFMPEG_BINARY is required to transcode the local MJPEG intermediate to H.264 MP4") }
let encoder=Process();encoder.executableURL=URL(fileURLWithPath:ffmpegPath);encoder.arguments=["-hide_banner","-loglevel","error","-y","-i",intermediate.path,"-c:v","libx264","-preset","medium","-crf","18","-pix_fmt","yuv420p","-r","30","-movflags","+faststart",output.path]
if productionManifest != nil && !openingTest {
    encoder.arguments=["-hide_banner","-loglevel","error","-y","-i",intermediate.path,"-i",sync.appendingPathComponent("voiceover_normalized.wav").path,"-map","0:v:0","-map","1:a:0","-c:v","libx264","-preset","medium","-crf","18","-pix_fmt","yuv420p","-r","30","-c:a","aac","-b:a","192k","-movflags","+faststart",output.path]
}
let encoderDone=DispatchSemaphore(value:0);encoder.terminationHandler={_ in encoderDone.signal()}
do { try encoder.run() } catch { fail("cannot start H.264 encoder: \(error)") };encoderDone.wait()
guard encoder.terminationStatus==0 else { fail("H.264 transcode failed with exit code \(encoder.terminationStatus)") }
try? FileManager.default.removeItem(at:intermediate)
let asset=AVURLAsset(url:output);guard let track=asset.tracks(withMediaType:.video).first else { fail("rendered video track missing") }
func extractEncodedFrame(_ seconds:Double,to url:URL) throws {
    let frameIndex=max(0,Int((seconds*Double(fps)).rounded()))
    let select="select=eq(n\\,\(frameIndex))"
    let proc=Process();proc.executableURL=URL(fileURLWithPath:ffmpegPath);proc.arguments=["-hide_banner","-loglevel","error","-y","-i",output.path,"-vf",select,"-vsync","0","-frames:v","1",url.path]
    try proc.run();proc.waitUntilExit();guard proc.terminationStatus==0,FileManager.default.fileExists(atPath:url.path) else { throw NSError(domain:"FrameExtract",code:Int(proc.terminationStatus),userInfo:[NSLocalizedDescriptionKey:"ffmpeg failed to extract frame at \(seconds)s"]) }
}
var sampleRecords:[[String:Any]]=[]
let relevantEvents=productionManifest == nil || openingTest ? timeline.animationEvents.filter{!openingTest || $0.sceneIndex==0} : []
for e in relevantEvents {
    let firstFrame=max(0,Int(ceil(e.startSeconds*Double(fps))))
    let before=max(0,Double(max(0,firstFrame-1))/Double(fps))
    let after=Double(firstFrame)/Double(fps)
    for (label,t) in [("before",before),("after",after)] where t<renderDuration {
        let dir=openingTest ? previewDir.appendingPathComponent("opening_test_frames",isDirectory:true) : root.appendingPathComponent("production/final/event_frames",isDirectory:true)
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        let name=String(format:"%@_%06.3f.png",e.targetId,t).replacingOccurrences(of:"/",with:"_")
        let url=dir.appendingPathComponent(name);try extractEncodedFrame(t,to:url)
        sampleRecords.append(["targetId":e.targetId,"sample":label,"timeSeconds":t,"path":url.path])
    }
}
if openingTest {
    let dir=previewDir.appendingPathComponent("opening_test_frames",isDirectory:true);try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true);let url=dir.appendingPathComponent("frame_zero_0.000.png");try extractEncodedFrame(0,to:url);sampleRecords.append(["targetId":"frame-zero","sample":"initial-state","timeSeconds":0.0,"path":url.path])
}
let report:[String:Any]=["path":output.path,"width":Int(track.naturalSize.width),"height":Int(track.naturalSize.height),"fps":Double(track.nominalFrameRate),"durationSeconds":CMTimeGetSeconds(asset.duration),"frameCount":frameCount,"audioTrackCount":asset.tracks(withMediaType:.audio).count,"sceneTiming":"system-design-s01e01_scene_timing.json","eventTiming":"animation_timeline.json","compositionRules":compositionURL.path,"subtitleCueCount":timing.subtitleCues.count,"eventCount":timeline.animationEvents.count,"openingTest":openingTest,"eventSampleFrames":sampleRecords]
let reportPath=openingTest ? previewDir.appendingPathComponent("opening_reveal_test_report.json") : sync.appendingPathComponent("final_render_report.json")
let reportData=try JSONSerialization.data(withJSONObject:report,options:[.prettyPrinted,.sortedKeys]);try reportData.write(to:reportPath)
if productionManifest != nil {
    let subtitleEvidence=timing.subtitleCues.map { cue -> [String:Any] in
        let (font,lines)=fittedSubtitle(cue)
        return ["start":cue.start,"end":cue.end,"lines":lines,"fontSize":CTFontGetSize(font),"widths":lines.map { line in let w=line.split(separator:" ").map(String.init);return w.reduce(CGFloat(0)){$0+textWidth($1,font)}+CGFloat(max(0,w.count-1))*10 }]
    }
    let evidence:[String:Any]=["frames":frameEvidence,"subtitles":subtitleEvidence,"fontPostScriptName":excalifont,"manifestPath":manifestURL.path,"finalPath":output.path,"manifestSha256":try sha256(manifestURL),"audioSourceSha256":try sha256(sync.appendingPathComponent("voiceover_normalized.wav")),"layerInputHashes":layerInputHashes]
    try JSONSerialization.data(withJSONObject:evidence,options:[.sortedKeys]).write(to:root.appendingPathComponent("production/final/render_evidence.json"))
}
print("Rendered \(openingTest ? "opening event test" : "event-driven final visual") MP4: \(output.path) (\(renderDuration)s, 1080x1920, 30 fps)")
