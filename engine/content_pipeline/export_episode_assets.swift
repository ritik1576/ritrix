#!/usr/bin/env swift
// Local, offline exports for editable SVG production assets and storyboard review.
// It deliberately creates a silent, watermarked preview only. Final narration
// video rendering stays behind the approved manual-audio import workflow.
import AppKit
import AVFoundation
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import WebKit

struct Scene: Decodable { let start: Double; let end: Double; let heading: String }
struct VideoContent: Decodable { let duration_seconds: Double; let scenes: [Scene] }
struct PlatformAssets: Decodable {
    struct LinkedIn: Decodable {
        struct Selection: Decodable { let selectedFormats: [String] }
        let productionSelection: Selection?
    }
    let linkedin: LinkedIn?
}

func fail(_ message: String) -> Never { fputs("EXPORT ERROR: \(message)\n", stderr); exit(2) }
func read(_ url: URL) throws -> Data { try Data(contentsOf: url) }
func json<T: Decodable>(_ type: T.Type, _ url: URL) throws -> T { try JSONDecoder().decode(type, from: read(url)) }
func writeJSON(_ object: Any, _ url: URL) throws {
    let data = try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
    try data.write(to: url)
}
func pngData(_ image: CGImage) throws -> Data {
    let output = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(output, "public.png" as CFString, 1, nil) else { throw NSError(domain: "PNG", code: 1) }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { throw NSError(domain: "PNG", code: 2) }
    return output as Data
}
func writePNG(_ image: CGImage, _ url: URL) throws { try pngData(image).write(to: url) }
func writePDF(images: [CGImage], output: URL, width: Int, height: Int) throws {
    var mediaBox=CGRect(x:0,y:0,width:width,height:height)
    guard let consumer=CGDataConsumer(url:output as CFURL),let context=CGContext(consumer:consumer,mediaBox:&mediaBox,nil) else { throw NSError(domain:"PDF",code:1) }
    for image in images {
        context.beginPage(mediaBox:&mediaBox)
        context.saveGState();context.translateBy(x:0,y:CGFloat(height));context.scaleBy(x:1,y:-1)
        context.draw(image,in:CGRect(x:0,y:0,width:width,height:height));context.restoreGState();context.endPage()
    }
    context.closePDF()
}
func loadPNG(_ url: URL) throws -> CGImage {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { throw NSError(domain: "PNG", code: 3) }
    return image
}
func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor { CGColor(red: r, green: g, blue: b, alpha: a) }
func registerBrandFonts() {
    let fonts=URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("style-reference/fonts",isDirectory:true)
    for name in ["Excalifont-Regular.ttf","Caveat-Medium.ttf","JetBrainsMono-Regular.ttf"] {
        let url=fonts.appendingPathComponent(name)
        if FileManager.default.fileExists(atPath:url.path) { _=CTFontManagerRegisterFontsForURL(url as CFURL,.process,nil) }
    }
}
let paper = rgba(0.957, 0.945, 0.910)
let ink = rgba(0.090, 0.090, 0.090)
let blue = rgba(0.663, 0.843, 0.961)
let yellow = rgba(0.988, 0.906, 0.608)
let pink = rgba(0.969, 0.757, 0.780)
let green = rgba(0.741, 0.922, 0.690)

final class SVGSnapshotter: NSObject, WKNavigationDelegate {
    private let web: WKWebView
    private let window: NSWindow
    private var finished = false
    private var loaded = false
    private var image: NSImage?
    private var errorText: String?
    private var validation: [String: Any] = [:]

    override init() {
        let frame = NSRect(x: 0, y: 0, width: 1080, height: 1920)
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = WKWebsiteDataStore.nonPersistent()
        web = WKWebView(frame: frame, configuration: configuration)
        window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        super.init()
        window.contentView = web
        web.navigationDelegate = self
        window.orderFrontRegardless()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loaded = true
        let probe = #"""
        JSON.stringify((() => {
          const svg = document.querySelector('svg');
          if (!svg) return { error: 'inline SVG not found' };
          const vb = svg.viewBox.baseVal;
          const text = [...svg.querySelectorAll('text')].map(node => {
            const b = node.getBBox(); return {text: node.textContent || '', x:b.x,y:b.y,width:b.width,height:b.height};
          });
          const safe = svg.querySelector('#profile-crop-safe');
          const sb = safe ? safe.getBBox() : null;
          return { width: vb.width, height: vb.height, fontExcalifont: document.fonts.check('30px Excalifont'),
            fontCaveat: document.fonts.check('30px Caveat'), fontJetBrainsMono: document.fonts.check('20px JetBrainsMono'),
            text, profileSafe: sb ? {x:sb.x,y:sb.y,width:sb.width,height:sb.height} : null };
        })())
        """#
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            webView.evaluateJavaScript(probe) { result, probeError in
                if let probeError { self.errorText = "SVG probe failed: \(probeError)"; self.finished = true; return }
                if let result = result as? String, let data = result.data(using: .utf8), let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    self.validation = object
                }
                let config = WKSnapshotConfiguration()
                config.rect = CGRect(x: 0, y: 0, width: webView.bounds.width, height: webView.bounds.height)
                webView.takeSnapshot(with: config) { snap, snapError in
                    self.image = snap
                    self.errorText = snapError.map { "WebKit snapshot failed: \($0)" }
                    self.finished = true
                }
            }
        }
    }

    func snapshot(svgURL: URL, width: Int, height: Int) throws -> (CGImage, [String: Any]) {
        let svg = try String(contentsOf: svgURL, encoding: .utf8)
        guard svg.contains("viewBox=\"0 0 \(width) \(height)\"") else { throw NSError(domain: "SVG", code: 10, userInfo: [NSLocalizedDescriptionKey: "Unexpected SVG viewBox: \(svgURL.path)"]) }
        guard svg.contains("@font-face"), svg.contains("data:font/ttf;base64,") else { throw NSError(domain: "SVG", code: 11, userInfo: [NSLocalizedDescriptionKey: "Fonts are not embedded: \(svgURL.path)"]) }
        if svg.range(of: #"(?:href|src)=["']https?://"#, options: .regularExpression) != nil { throw NSError(domain: "SVG", code: 12, userInfo: [NSLocalizedDescriptionKey: "External SVG dependency found: \(svgURL.path)"]) }
        let html = "<!doctype html><html><head><meta charset='utf-8'><style>html,body{margin:0;padding:0;width:\(width)px;height:\(height)px;overflow:hidden;background:#F4F1E8}svg{display:block;width:\(width)px;height:\(height)px}</style></head><body>\(svg)</body></html>"
        finished = false; loaded = false; image = nil; errorText = nil; validation = [:]
        web.setFrameSize(NSSize(width: width, height: height))
        // Every font is data-embedded, so no file base URL or external access is needed.
        web.loadHTMLString(html, baseURL: nil)
        let limit = Date().addingTimeInterval(60)
        while !finished && Date() < limit { RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.04)) }
        guard finished, let image, let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw NSError(domain: "WebKitSnapshot", code: 1, userInfo: [NSLocalizedDescriptionKey: errorText ?? "Timed out rasterizing \(svgURL.lastPathComponent)"])
        }
        let normalized = resize(cg, width: width, height: height)
        if let actualWidth = validation["width"] as? Int, let actualHeight = validation["height"] as? Int, actualWidth != width || actualHeight != height {
            throw NSError(domain: "SVGValidation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Wrong SVG canvas for \(svgURL.lastPathComponent)"])
        }
        for fontKey in ["fontExcalifont", "fontCaveat", "fontJetBrainsMono"] {
            if let loaded = validation[fontKey] as? Bool, !loaded { throw NSError(domain: "FontValidation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Font failed to load (\(fontKey)) in \(svgURL.lastPathComponent)"]) }
        }
        if let boxes = validation["text"] as? [[String: Any]] {
            for b in boxes {
                guard let x = b["x"] as? Double, let y = b["y"] as? Double, let w = b["width"] as? Double, let h = b["height"] as? Double else { continue }
                if x < -1 || y < -1 || x + w > Double(width) + 1 || y + h > Double(height) + 1 {
                    let label = (b["text"] as? String) ?? "<text>"
                    throw NSError(domain: "TextBounds", code: 1, userInfo: [NSLocalizedDescriptionKey: "Text is outside the SVG canvas in \(svgURL.lastPathComponent): \(label)"])
                }
            }
        }
        return (normalized, validation)
    }
}

func resize(_ image: CGImage, width: Int, height: Int) -> CGImage {
    if image.width == width && image.height == height { return image }
    let info = CGBitmapInfo.byteOrder32Little.union(CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue))
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: info.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    return ctx.makeImage()!
}

func drawTopText(_ ctx: CGContext, _ string: String, x: CGFloat, baselineY: CGFloat, font: CTFont, color: CGColor) {
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: attrs))
    ctx.saveGState(); ctx.translateBy(x: x, y: baselineY); ctx.scaleBy(x: 1, y: -1); ctx.textPosition = .zero; CTLineDraw(line, ctx); ctx.restoreGState()
}
func widthOf(_ string:String,font:CTFont)->CGFloat {
    let line=CTLineCreateWithAttributedString(NSAttributedString(string:string,attributes:[.font:font]))
    return CGFloat(CTLineGetTypographicBounds(line,nil,nil,nil))
}

// CGContext composition uses a top-left coordinate system for vector paths and
// CoreText. Counter-flip raster frames inside their bounds so the scene artwork
// itself stays upright in the contact sheet and encoded preview.
func drawSceneImage(_ ctx: CGContext, _ image: CGImage, in rect: CGRect) {
    ctx.saveGState()
    ctx.translateBy(x: 0, y: rect.minY + rect.maxY)
    ctx.scaleBy(x: 1, y: -1)
    ctx.draw(image, in: rect)
    ctx.restoreGState()
}

func makeContactSheet(images: [CGImage], scenes: [Scene], output: URL) throws -> CGImage {
    let w = 1328, h = 3545, margin: CGFloat = 40, header: CGFloat = 92, gap: CGFloat = 28, cellW: CGFloat = 600, cellH: CGFloat = 1067
    let info = CGBitmapInfo.byteOrder32Little.union(CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue))
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: info.rawValue)!
    ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: 1, y: -1)
    ctx.setFillColor(paper); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
    let font = CTFontCreateWithName("Excalifont-Regular" as CFString, 30, nil)
    let small = CTFontCreateWithName("JetBrainsMono-Regular" as CFString, 20, nil)
    let title="SYSTEM DESIGN  ·  EPISODE 01  ·  VISUAL STORYBOARD REVIEW"
    guard widthOf(title,font:font)<=CGFloat(w)-2*margin,widthOf("Six distinct compositions · timing shown below is estimated",font:small)<=CGFloat(w)-2*margin else { throw NSError(domain:"ContactSheet",code:2,userInfo:[NSLocalizedDescriptionKey:"Contact sheet heading overflows its canvas"]) }
    drawTopText(ctx,title,x:margin,baselineY:55,font:font,color:ink)
    drawTopText(ctx,"Six distinct compositions · timing shown below is estimated",x:margin,baselineY:82,font:small,color:rgba(0.47,0.47,0.45))
    for i in images.indices {
        let col = i % 2, row = i / 2
        let x = margin + CGFloat(col) * (cellW + gap)
        let y = header + CGFloat(row) * (cellH + 78)
        ctx.setStrokeColor(ink); ctx.setLineWidth(1.5); ctx.stroke(CGRect(x:x-2,y:y-2,width:cellW+4,height:cellH+4))
        drawSceneImage(ctx, images[i], in: CGRect(x:x,y:y,width:cellW,height:cellH))
        let sceneTitle="\(String(format:"%02d", i+1))  \(scenes[i].heading)"
        let sceneFont=CTFontCreateWithName("Excalifont-Regular" as CFString,24,nil)
        let timing=String(format:"ESTIMATED  %.1f–%.1fs",scenes[i].start,scenes[i].end)
        guard widthOf(sceneTitle,font:sceneFont)<=cellW,widthOf(timing,font:small)<=cellW else { throw NSError(domain:"ContactSheet",code:3,userInfo:[NSLocalizedDescriptionKey:"Contact sheet scene heading overflows its cell: \(sceneTitle)"]) }
        drawTopText(ctx,sceneTitle,x:x,baselineY:y+cellH+30,font:sceneFont,color:ink)
        drawTopText(ctx,timing,x:x,baselineY:y+cellH+56,font:small,color:rgba(0.47,0.47,0.45))
    }
    guard let result=ctx.makeImage() else { throw NSError(domain:"ContactSheet",code:1) }
    try writePNG(result,output)
    return result
}

func bezier(_ a: CGPoint,_ b: CGPoint,_ c: CGPoint,_ t: CGFloat)->CGPoint {
    CGPoint(x:pow(1-t,2)*a.x+2*(1-t)*t*b.x+t*t*c.x,y:pow(1-t,2)*a.y+2*(1-t)*t*b.y+t*t*c.y)
}
func packet(_ ctx: CGContext, at p: CGPoint, color: CGColor, radius: CGFloat=12) {
    ctx.saveGState();ctx.setFillColor(color.copy(alpha:0.34)!);ctx.fillEllipse(in:CGRect(x:p.x-radius*1.9,y:p.y-radius*1.9,width:radius*3.8,height:radius*3.8));ctx.setFillColor(color);ctx.fillEllipse(in:CGRect(x:p.x-radius,y:p.y-radius,width:radius*2,height:radius*2));ctx.setStrokeColor(ink);ctx.setLineWidth(2.2);ctx.strokeEllipse(in:CGRect(x:p.x-radius,y:p.y-radius,width:radius*2,height:radius*2));ctx.restoreGState()
}
func drawMotionPacket(_ ctx: CGContext, scene: Int, local: Double) {
    let phase = (local * 0.72).truncatingRemainder(dividingBy: 1)
    switch scene {
    case 0:
        packet(ctx,at:bezier(CGPoint(x:245,y:1195),CGPoint(x:430,y:1110),CGPoint(x:540,y:1228),CGFloat(phase)),color:blue,radius:13)
    case 1:
        packet(ctx,at:bezier(CGPoint(x:340,y:1320),CGPoint(x:414,y:1270),CGPoint(x:490,y:1245),CGFloat(phase)),color:blue,radius:13)
    case 2:
        for i in 0..<6 {
            let p=(CGFloat(phase)+CGFloat(i)*0.17).truncatingRemainder(dividingBy:1)
            packet(ctx,at:bezier(CGPoint(x:CGFloat(160+i*145),y:CGFloat(840+(i%2)*34)),CGPoint(x:CGFloat(390+i*18),y:1015),CGPoint(x:CGFloat(540+(i%3-1)*56),y:1280),p),color:i%2==0 ? blue:yellow,radius:11)
        }
    case 3:
        packet(ctx,at:bezier(CGPoint(x:365,y:1370),CGPoint(x:430,y:1340),CGPoint(x:515,y:1320),CGFloat(phase)),color:blue,radius:12)
        if phase > 0.78 { packet(ctx,at:CGPoint(x:650+CGFloat(phase)*24,y:1325),color:pink,radius:12) }
    case 4:
        for i in 0..<3 {
            let y=CGFloat(568+i*330), p=(CGFloat(phase)+CGFloat(i)*0.24).truncatingRemainder(dividingBy:1)
            packet(ctx,at:bezier(CGPoint(x:720,y:y),CGPoint(x:770,y:y-7),CGPoint(x:823,y:y),p),color:i==1 ? yellow:blue,radius:10)
        }
    default:
        packet(ctx,at:bezier(CGPoint(x:360,y:1280),CGPoint(x:422,y:1233),CGPoint(x:494,y:1190),CGFloat(phase)),color:blue,radius:13)
        packet(ctx,at:bezier(CGPoint(x:645,y:1190),CGPoint(x:730,y:1205),CGPoint(x:824,y:1250),CGFloat((phase+0.45).truncatingRemainder(dividingBy:1))),color:green,radius:12)
    }
}

func drawPreviewVideo(images: [CGImage], scenes: [Scene], duration: Double, fps: Int, output: URL) throws -> [String: Any] {
    let width=1080,height=1920,frameCount=Int(ceil(duration*Double(fps)))
    try? FileManager.default.removeItem(at:output)
    let writer=try AVAssetWriter(outputURL:output,fileType:.mp4)
    let input=AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:width,AVVideoHeightKey:height,AVVideoCompressionPropertiesKey:[AVVideoAverageBitRateKey:7_000_000,AVVideoProfileLevelKey:AVVideoProfileLevelH264HighAutoLevel]])
    input.expectsMediaDataInRealTime=false;input.mediaTimeScale=CMTimeScale(fps)
    let attrs:[String:Any]=[kCVPixelBufferPixelFormatTypeKey as String:Int(kCVPixelFormatType_32BGRA),kCVPixelBufferWidthKey as String:width,kCVPixelBufferHeightKey as String:height]
    let adaptor=AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:input,sourcePixelBufferAttributes:attrs)
    writer.add(input);guard writer.startWriting() else{throw writer.error ?? NSError(domain:"AVAssetWriter",code:1)};writer.startSession(atSourceTime:.zero)
    for frame in 0..<frameCount {
        while !input.isReadyForMoreMediaData { usleep(1_000) }
        var buffer:CVPixelBuffer?;guard let pool=adaptor.pixelBufferPool,CVPixelBufferPoolCreatePixelBuffer(nil,pool,&buffer)==kCVReturnSuccess,let pb=buffer else{throw NSError(domain:"PixelBuffer",code:1)}
        CVPixelBufferLockBaseAddress(pb,[])
        let ctx=CGContext(data:CVPixelBufferGetBaseAddress(pb),width:width,height:height,bitsPerComponent:8,bytesPerRow:CVPixelBufferGetBytesPerRow(pb),space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedFirst.rawValue|CGBitmapInfo.byteOrder32Little.rawValue)!
        ctx.translateBy(x:0,y:CGFloat(height));ctx.scaleBy(x:1,y:-1);ctx.setFillColor(paper);ctx.fill(CGRect(x:0,y:0,width:width,height:height))
        let time=Double(frame)/Double(fps)
        let index=max(0,min(scenes.count-1,scenes.firstIndex(where:{time >= $0.start && time < $0.end}) ?? scenes.count-1))
        let scene=scenes[index];let local=(time-scene.start)/max(0.001,scene.end-scene.start)
        let fade=0.48
        if index+1<scenes.count && time>scene.end-fade {
            let p=CGFloat((time-(scene.end-fade))/fade)
            ctx.saveGState();ctx.setAlpha(1-p);drawSceneImage(ctx,images[index],in:CGRect(x:0,y:0,width:width,height:height));ctx.restoreGState()
            ctx.saveGState();ctx.setAlpha(p);drawSceneImage(ctx,images[index+1],in:CGRect(x:0,y:0,width:width,height:height));ctx.restoreGState()
        } else { drawSceneImage(ctx,images[index],in:CGRect(x:0,y:0,width:width,height:height)) }
        drawMotionPacket(ctx,scene:index,local:local)
        ctx.setFillColor(paper.copy(alpha:0.92)!);ctx.fill(CGRect(x:620,y:20,width:430,height:38))
        drawTopText(ctx,"SILENT PREVIEW · ESTIMATED TIMING",x:636,baselineY:46,font:CTFontCreateWithName("JetBrainsMono-Regular" as CFString,15,nil),color:ink)
        ctx.setFillColor(paper.copy(alpha:0.86)!);ctx.fill(CGRect(x:0,y:1871,width:1080,height:49))
        drawTopText(ctx,"NO AUDIO  ·  TIMINGS WILL BE REPLACED AFTER AUDIO IMPORT",x:80,baselineY:1904,font:CTFontCreateWithName("JetBrainsMono-Regular" as CFString,15,nil),color:ink)
        CVPixelBufferUnlockBaseAddress(pb,[])
        let pts=CMTime(value:Int64(frame),timescale:CMTimeScale(fps))
        guard adaptor.append(pb,withPresentationTime:pts) else{throw writer.error ?? NSError(domain:"AVAssetWriter",code:2)}
    }
    input.markAsFinished();let sem=DispatchSemaphore(value:0);writer.finishWriting{sem.signal()};sem.wait()
    guard writer.status == .completed else{throw writer.error ?? NSError(domain:"AVAssetWriter",code:3)}
    let asset=AVURLAsset(url:output);let track=asset.tracks(withMediaType:.video).first
    let generator=AVAssetImageGenerator(asset:asset);generator.appliesPreferredTrackTransform=true;generator.maximumSize=CGSize(width:540,height:960)
    let sampleTimes=[4.3,13.1,23.3,30.6,34.6,44.6].filter{$0<duration}
    var sampled:[String]=[]
    for (index,time) in sampleTimes.enumerated() {
        let frame=try generator.copyCGImage(at:CMTime(seconds:time,preferredTimescale:600),actualTime:nil)
        let path=output.deletingLastPathComponent().appendingPathComponent(String(format:"validation_frame_%02d.png",index+1))
        try writePNG(frame,path);sampled.append(path.path)
    }
    return ["path":output.path,"width":Int(track?.naturalSize.width ?? 0),"height":Int(track?.naturalSize.height ?? 0),"fps":Double(track?.nominalFrameRate ?? 0),"durationSeconds":CMTimeGetSeconds(asset.duration),"frameCount":frameCount,"audioTrackCount":asset.tracks(withMediaType:.audio).count,"label":"SILENT PREVIEW · ESTIMATED TIMING","sampledFramePaths":sampled]
}

let package=URL(fileURLWithPath:CommandLine.arguments.count>1 ? CommandLine.arguments[1] : "export/content/system-design-s01e01",isDirectory:true).standardizedFileURL
let previewDir=package.appendingPathComponent("production/visual_preview",isDirectory:true)
let videoData:VideoContent
do { videoData=try json(VideoContent.self,package.appendingPathComponent("video_content.json")) } catch { fail("cannot read video_content.json: \(error)") }
let app=NSApplication.shared;app.setActivationPolicy(.accessory)
let snapshotter=SVGSnapshotter()
let preRasterized=ProcessInfo.processInfo.environment["EPISODE_SVGS_PRE_RASTERIZED"] == "1"
let inputs:[(String,Int,Int,String)]=[
    ("assets/reel_cover.svg",1080,1920,"assets/reel_cover.png"),
    ("production/linkedin/episode01_requirements_before_architecture.svg",1080,1350,"production/linkedin/episode01_requirements_before_architecture.png")
]
var rasterReport:[[String:Any]]=[]
do {
    for (source,w,h,dest) in inputs {
        let sourceURL=package.appendingPathComponent(source),destURL=package.appendingPathComponent(dest)
        let image:CGImage, probe:[String:Any]
        if preRasterized {
            let svg=try String(contentsOf:sourceURL,encoding:.utf8)
            guard svg.contains("viewBox=\"0 0 \(w) \(h)\""),svg.contains("@font-face"),svg.contains("data:font/ttf;base64,") else { throw NSError(domain:"SVGValidation",code:2,userInfo:[NSLocalizedDescriptionKey:"Invalid or non-self-contained SVG: \(source)"]) }
            image=try loadPNG(destURL);probe=["fontsEmbedded":true,"renderer":"Chrome headless"]
            guard image.width==w && image.height==h else { throw NSError(domain:"PNGValidation",code:1,userInfo:[NSLocalizedDescriptionKey:"Unexpected PNG dimensions at \(dest)"]) }
        } else {
            let result=try snapshotter.snapshot(svgURL:sourceURL,width:w,height:h);image=result.0;probe=result.1
            try writePNG(image,destURL)
        }
        rasterReport.append(["source":source,"png":dest,"width":image.width,"height":image.height,"fonts":probe])
    }
} catch { fail("SVG raster export or font/bounds validation failed: \(error)") }

var sceneImages:[CGImage]=[]
do {
    for i in 0..<videoData.scenes.count {
        let name=String(format:"scene_%02d.svg",i+1)
        let pngName=name.replacingOccurrences(of:".svg",with:".png")
        let image:CGImage
        if preRasterized {
            image=try loadPNG(previewDir.appendingPathComponent(pngName))
            guard image.width==1080 && image.height==1920 else { throw NSError(domain:"PNGValidation",code:2,userInfo:[NSLocalizedDescriptionKey:"Unexpected storyboard frame dimensions: \(pngName)"]) }
        } else {
            let result=try snapshotter.snapshot(svgURL:previewDir.appendingPathComponent(name),width:1080,height:1920);image=result.0
            try writePNG(image,previewDir.appendingPathComponent(pngName))
        }
        sceneImages.append(image)
    }
} catch { fail("storyboard frame raster export failed: \(error)") }

do {
    registerBrandFonts()
    let contact=previewDir.appendingPathComponent("storyboard_contact_sheet.png")
    _=try makeContactSheet(images:sceneImages,scenes:videoData.scenes,output:contact)
    let silent=previewDir.appendingPathComponent("episode01_silent_preview.mp4")
    var silentReport=try drawPreviewVideo(images:sceneImages,scenes:videoData.scenes,duration:videoData.duration_seconds,fps:30,output:silent)
    silentReport["path"]="production/visual_preview/episode01_silent_preview.mp4"
    silentReport["sampledFramePaths"]=(1...6).map{String(format:"production/visual_preview/validation_frame_%02d.png",$0)}
    let platform=try json(PlatformAssets.self,package.appendingPathComponent("platform_assets.json"))
    let selected=platform.linkedin?.productionSelection?.selectedFormats ?? []
    var carouselPDF="not_selected"
    if selected.contains("pdf_carousel") {
        let raw=(try JSONSerialization.jsonObject(with:read(package.appendingPathComponent("platform_assets.json")))) as? [String:Any]
        let linkedin=raw?["linkedin"] as? [String:Any]
        let formats=linkedin?["formats"] as? [String:Any]
        let carousel=formats?["pdf_carousel"] as? [String:Any]
        let slides=carousel?["slides"] as? [[String:Any]] ?? []
        guard !slides.isEmpty else { fail("LinkedIn carousel is selected but has no slides") }
        var slideImages:[CGImage]=[]
        for (index,slide) in slides.enumerated() {
            guard let source=slide["sourceSvg"] as? String else { fail("LinkedIn carousel slide \(index+1) must specify sourceSvg") }
            let slideSVG=package.appendingPathComponent(source)
            let slidePNG=package.appendingPathComponent(String(format:"production/linkedin/carousel_page_%02d.png",index+1))
            let image:CGImage
            if preRasterized { image=try loadPNG(slidePNG) }
            else { let rendered=try snapshotter.snapshot(svgURL:slideSVG,width:1080,height:1350);image=rendered.0;try writePNG(image,slidePNG) }
            guard image.width==1080 && image.height==1350 else { fail("LinkedIn carousel slide \(index+1) must be 1080x1350") }
            slideImages.append(image)
        }
        let pdfURL=package.appendingPathComponent("production/linkedin/carousel.pdf")
        try writePDF(images:slideImages,output:pdfURL,width:1080,height:1350);carouselPDF=pdfURL.path
    }
    let finalStatus="waiting_for_manual_approved_voiceover_audio_and_storyboard_approval"
    var report:[String:Any]=[
        "packageId":"system-design-s01e01","exports":rasterReport,
        "storyboardContactSheet":["path":"production/visual_preview/storyboard_contact_sheet.png","width":1328,"height":3545,"sceneCount":videoData.scenes.count],
        "silentVisualPreview":silentReport,
        "linkedinSelectedFormats":selected,
        "linkedinCarouselPdf":carouselPDF,
        "finalReel":["status":finalStatus,"resolution":"1080x1920","fps":30,"audioGenerated":false,"rendered":false],
        "estimatedDurationSeconds":videoData.duration_seconds
    ]
    try writeJSON(report,package.appendingPathComponent("production/production_export_report.json"))
    print("PNG assets exported; storyboard contact sheet and silent 1080x1920 30fps preview rendered.")
    print("Final Reel not rendered: awaiting approved storyboard and manually generated approved-voice audio.")
} catch { fail("output creation failed: \(error.localizedDescription)") }

RunLoop.main.run(until:Date().addingTimeInterval(0.2))
