import Foundation
import CoreGraphics
import CoreText
import AVFoundation
import ImageIO
import AppKit

// MARK: - Constants
let kWidth = 1080
let kHeight = 1920
let kFPS: Int32 = 30
let kDurationSec = 10.0
let kTotalFrames = Int(kDurationSec * Double(kFPS)) // 300 frames

// MARK: - Brand Palette
struct Brand {
    static let paper = CGColor(red: 0.957, green: 0.945, blue: 0.910, alpha: 1.0)       // #F4F1E8
    static let ink = CGColor(red: 0.090, green: 0.090, blue: 0.090, alpha: 1.0)         // #171717
    static let secondary = CGColor(red: 0.471, green: 0.471, blue: 0.447, alpha: 1.0)   // #787872
    static let accent = CGColor(red: 0.839, green: 0.294, blue: 0.196, alpha: 1.0)      // #D64B32

    static let pastelBlue = CGColor(red: 0.663, green: 0.843, blue: 0.961, alpha: 1.0)  // #A9D7F5
    static let pastelGreen = CGColor(red: 0.741, green: 0.922, blue: 0.690, alpha: 1.0) // #BDEBB0
    static let pastelYellow = CGColor(red: 0.988, green: 0.906, blue: 0.608, alpha: 1.0)// #FCE79B
    static let pastelPurple = CGColor(red: 0.843, green: 0.769, blue: 0.961, alpha: 1.0)// #D7C4F5
    static let pastelPink = CGColor(red: 0.969, green: 0.757, blue: 0.780, alpha: 1.0)  // #F7C1C7
}

// MARK: - Font Management
var excalifontName = "Helvetica-Bold"
var caveatName = "Helvetica"
var jetbrainsName = "Menlo"

func registerCustomFonts() {
    let fontDir = "/Users/mindshine/Desktop/ritworkspace/test/style-reference/fonts"
    let fonts = [
        ("Excalifont-Regular.ttf", { (n: String) in excalifontName = n }),
        ("Caveat-Medium.ttf", { (n: String) in caveatName = n }),
        ("JetBrainsMono-Regular.ttf", { (n: String) in jetbrainsName = n })
    ]
    for (filename, setter) in fonts {
        let url = URL(fileURLWithPath: "\(fontDir)/\(filename)")
        if let dp = CGDataProvider(url: url as CFURL), let font = CGFont(dp) {
            var err: Unmanaged<CFError>?
            CTFontManagerRegisterGraphicsFont(font, &err)
            if let psName = font.postScriptName as String? {
                setter(psName)
            }
        }
    }
}

func getExcalifont(size: CGFloat) -> CTFont {
    return CTFontCreateWithName(excalifontName as CFString, size, nil)
}
func getCaveat(size: CGFloat) -> CTFont {
    return CTFontCreateWithName(caveatName as CFString, size, nil)
}
func getMono(size: CGFloat) -> CTFont {
    return CTFontCreateWithName(jetbrainsName as CFString, size, nil)
}

// MARK: - Easing
func easeOutCubic(_ t: CGFloat) -> CGFloat {
    let clamped = max(0, min(1, t))
    return 1.0 - pow(1.0 - clamped, 3)
}
func clamp(_ val: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
    return max(low, min(high, val))
}

// MARK: - Drawing Helpers
func drawText(_ ctx: CGContext, text: String, font: CTFont, color: CGColor, at point: CGPoint, align: NSTextAlignment = .left, clipProgress: CGFloat = 1.0) {
    if clipProgress <= 0 { return }
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color
    ]
    let attrStr = NSAttributedString(string: text, attributes: attrs)
    let line = CTLineCreateWithAttributedString(attrStr)
    var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
    let width = CTLineGetTypographicBounds(line, &ascent, &descent, &leading)

    var originX = point.x
    if align == .center { originX -= CGFloat(width) / 2.0 }
    else if align == .right { originX -= CGFloat(width) }
    let originY = point.y + ascent

    ctx.saveGState()
    if clipProgress < 1.0 {
        let clipW = CGFloat(width) * clipProgress
        ctx.clip(to: CGRect(x: originX - 4, y: point.y - 4, width: clipW + 8, height: ascent + descent + 8))
    }
    ctx.translateBy(x: originX, y: originY)
    ctx.scaleBy(x: 1.0, y: -1.0)
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

// Organic hand-drawn rounded rectangle with Bezier perturbation and progressive stroke
func drawOrganicNode(_ ctx: CGContext, rect: CGRect, fill: CGColor, stroke: CGColor, radius: CGFloat = 20, lineWidth: CGFloat = 2.8, progress: CGFloat = 1.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)

    let x = rect.origin.x, y = rect.origin.y, w = rect.width, h = rect.height
    let r = min(radius, min(w, h) / 2)

    let path = CGMutablePath()
    path.move(to: CGPoint(x: x + r, y: y))
    path.addCurve(to: CGPoint(x: x + w - r, y: y + 1.2),
                  control1: CGPoint(x: x + w * 0.4, y: y - 1.5),
                  control2: CGPoint(x: x + w * 0.7, y: y + 2.0))
    path.addArc(tangent1End: CGPoint(x: x + w, y: y), tangent2End: CGPoint(x: x + w, y: y + r), radius: r)
    path.addCurve(to: CGPoint(x: x + w - 1.0, y: y + h - r),
                  control1: CGPoint(x: x + w + 1.8, y: y + h * 0.4),
                  control2: CGPoint(x: x + w - 1.2, y: y + h * 0.7))
    path.addArc(tangent1End: CGPoint(x: x + w, y: y + h), tangent2End: CGPoint(x: x + w - r, y: y + h), radius: r)
    path.addCurve(to: CGPoint(x: x + r, y: y + h - 1.0),
                  control1: CGPoint(x: x + w * 0.6, y: y + h + 1.5),
                  control2: CGPoint(x: x + w * 0.3, y: y + h - 1.8))
    path.addArc(tangent1End: CGPoint(x: x, y: y + h), tangent2End: CGPoint(x: x, y: y + h - r), radius: r)
    path.addCurve(to: CGPoint(x: x + 1.2, y: y + r),
                  control1: CGPoint(x: x - 1.5, y: y + h * 0.6),
                  control2: CGPoint(x: x + 1.5, y: y + h * 0.3))
    path.addArc(tangent1End: CGPoint(x: x, y: y), tangent2End: CGPoint(x: x + r, y: y), radius: r)
    path.closeSubpath()

    // Fill opacity fades in after stroke is 40% complete
    ctx.saveGState()
    if p > 0.4 {
        let fillAlpha = (p - 0.4) / 0.6 * 0.92
        ctx.setFillColor(fill.copy(alpha: fillAlpha)!)
        ctx.addPath(path)
        ctx.fillPath()
    }

    // Progressive stroke
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(lineWidth)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    // Clip outline stroke progress
    let perimeter = 2 * (w + h)
    let lengths: [CGFloat] = [perimeter * p, perimeter * (1 - p)]
    ctx.setLineDash(phase: 0, lengths: lengths)
    ctx.addPath(path)
    ctx.strokePath()
    ctx.restoreGState()
}

// Progressive curved hand-drawn arrow
func drawHandwrittenArrow(_ ctx: CGContext, from p1: CGPoint, to p2: CGPoint, curveOffset: CGFloat = 0, stroke: CGColor = Brand.ink, lineWidth: CGFloat = 2.6, dashed: Bool = false, progress: CGFloat = 1.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)

    let midX = (p1.x + p2.x) / 2
    let midY = (p1.y + p2.y) / 2
    let dx = p2.x - p1.x
    let dy = p2.y - p1.y
    let dist = hypot(dx, dy)
    let perpX = -dy / (dist > 0 ? dist : 1)
    let perpY = dx / (dist > 0 ? dist : 1)

    let ctrlX = midX + perpX * curveOffset
    let ctrlY = midY + perpY * curveOffset

    // Current end point
    let t = p
    let currX = (1 - t) * (1 - t) * p1.x + 2 * (1 - t) * t * ctrlX + t * t * p2.x
    let currY = (1 - t) * (1 - t) * p1.y + 2 * (1 - t) * t * ctrlY + t * t * p2.y
    let currCtrlX = (1 - t) * p1.x + t * ctrlX
    let currCtrlY = (1 - t) * p1.y + t * ctrlY

    ctx.saveGState()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(lineWidth)
    ctx.setLineCap(.round)
    if dashed { ctx.setLineDash(phase: 0, lengths: [8, 5]) }

    let path = CGMutablePath()
    path.move(to: p1)
    path.addQuadCurve(to: CGPoint(x: currX, y: currY), control: CGPoint(x: currCtrlX, y: currCtrlY))
    ctx.addPath(path)
    ctx.strokePath()

    // Arrowhead when mostly drawn
    if p > 0.85 {
        let headScale = (p - 0.85) / 0.15
        let tangentX = 2 * (1 - t) * (ctrlX - p1.x) + 2 * t * (p2.x - ctrlX)
        let tangentY = 2 * (1 - t) * (ctrlY - p1.y) + 2 * t * (p2.y - ctrlY)
        let angle = atan2(tangentY, tangentX)
        let headLen: CGFloat = 16.0 * headScale
        let a1 = angle - .pi * 0.82
        let a2 = angle + .pi * 0.82

        let hx1 = currX + cos(a1) * headLen
        let hy1 = currY + sin(a1) * headLen
        let hx2 = currX + cos(a2) * headLen
        let hy2 = currY + sin(a2) * headLen

        let headPath = CGMutablePath()
        headPath.move(to: CGPoint(x: hx1, y: hy1))
        headPath.addLine(to: CGPoint(x: currX, y: currY))
        headPath.addLine(to: CGPoint(x: hx2, y: hy2))
        ctx.setLineDash(phase: 0, lengths: [])
        ctx.addPath(headPath)
        ctx.strokePath()
    }
    ctx.restoreGState()
}

// Marker highlight wipe behind text
func drawMarkerHighlightWipe(_ ctx: CGContext, rect: CGRect, color: CGColor = Brand.pastelYellow, opacity: CGFloat = 0.72, progress: CGFloat = 1.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)
    let curW = rect.width * p

    let path = CGMutablePath()
    path.move(to: CGPoint(x: rect.minX, y: rect.minY + 4))
    path.addLine(to: CGPoint(x: rect.minX + curW - 3, y: rect.minY))
    path.addLine(to: CGPoint(x: rect.minX + curW, y: rect.maxY - 2))
    path.addLine(to: CGPoint(x: rect.minX + 2, y: rect.maxY))
    path.closeSubpath()

    ctx.saveGState()
    ctx.setFillColor(color.copy(alpha: opacity)!)
    ctx.addPath(path)
    ctx.fillPath()
    ctx.restoreGState()
}

// Accent underline
func drawAccentUnderline(_ ctx: CGContext, x1: CGFloat, y1: CGFloat, x2: CGFloat, y2: CGFloat, stroke: CGColor = Brand.accent, lineWidth: CGFloat = 4.4, sag: CGFloat = 3.5, progress: CGFloat = 1.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)
    let curX2 = x1 + (x2 - x1) * p
    let curY2 = y1 + (y2 - y1) * p
    let midX = (x1 + curX2) / 2
    let midY = (y1 + curY2) / 2 + sag * p

    ctx.saveGState()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(lineWidth)
    ctx.setLineCap(.round)

    let path = CGMutablePath()
    path.move(to: CGPoint(x: x1, y: y1))
    path.addQuadCurve(to: CGPoint(x: curX2, y: curY2), control: CGPoint(x: midX, y: midY))
    ctx.addPath(path)
    ctx.strokePath()
    ctx.restoreGState()
}

// MARK: - Frame Renderer for Preview 1 (Whiteboard Construction)
func renderConstructionFrame(frame: Int) -> CGImage {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: nil,
                        width: kWidth,
                        height: kHeight,
                        bitsPerComponent: 8,
                        bytesPerRow: kWidth * 4,
                        space: colorSpace,
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!

    let time = Double(frame) / Double(kFPS) // 0.0 to 10.0 sec

    // 1. Warm Paper Canvas
    ctx.setFillColor(Brand.paper)
    ctx.fill(CGRect(x: 0, y: 0, width: kWidth, height: kHeight))

    // ==================== PHASE 1: HEADER REVEAL (0.0 to 1.5s, f0..f45) ====================
    let badgeProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 0.2) / 0.5), 0, 1)))
    if badgeProg > 0 {
        drawOrganicNode(ctx, rect: CGRect(x: 90, y: 120, width: 230, height: 48), fill: Brand.pastelYellow, stroke: Brand.ink, radius: 24, lineWidth: 2.4, progress: badgeProg)
        if badgeProg > 0.6 {
            drawText(ctx, text: "SYSTEM DESIGN", font: getExcalifont(size: 24), color: Brand.ink, at: CGPoint(x: 205, y: 132), align: .center, clipProgress: (badgeProg - 0.6) / 0.4)
        }
    }

    let headProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 0.6) / 0.7), 0, 1)))
    if headProg > 0 {
        drawText(ctx, text: "Cache-Aside Pattern", font: getExcalifont(size: 64), color: Brand.ink, at: CGPoint(x: 90, y: 200), align: .left, clipProgress: headProg)
    }

    let ulProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 1.1) / 0.5), 0, 1)))
    if ulProg > 0 {
        drawAccentUnderline(ctx, x1: 90, y1: 275, x2: 670, y2: 275, stroke: Brand.accent, lineWidth: 4.6, sag: 3.5, progress: ulProg)
    }

    let subProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 1.3) / 0.5), 0, 1)))
    if subProg > 0 {
        drawText(ctx, text: "How applications query cache before database fallback", font: getExcalifont(size: 28), color: Brand.secondary, at: CGPoint(x: 92, y: 300), align: .left, clipProgress: subProg)
    }

    // ==================== PHASE 2: CLIENT NODE (1.5 to 3.0s, f45..f90) ====================
    let clientProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 1.6) / 0.7), 0, 1)))
    let clientRect = CGRect(x: 90, y: 440, width: 380, height: 110)
    if clientProg > 0 {
        drawOrganicNode(ctx, rect: clientRect, fill: Brand.pastelBlue, stroke: Brand.ink, radius: 20, lineWidth: 2.8, progress: clientProg)
        if clientProg > 0.6 {
            let txtP = (clientProg - 0.6) / 0.4
            drawText(ctx, text: "Client", font: getExcalifont(size: 32), color: Brand.ink, at: CGPoint(x: 280, y: 462), align: .center, clipProgress: txtP)
            drawText(ctx, text: "(Browser / Mobile App)", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 280, y: 504), align: .center, clipProgress: txtP)
        }
    }

    // ==================== PHASE 3: APP SERVER & ARROW 1 (3.0 to 5.0s, f90..f150) ====================
    let arrow1Prog = easeOutCubic(CGFloat(clamp(CGFloat((time - 2.8) / 0.6), 0, 1)))
    let appRect = CGRect(x: 90, y: 700, width: 380, height: 110)
    if arrow1Prog > 0 {
        drawHandwrittenArrow(ctx, from: CGPoint(x: 280, y: 554), to: CGPoint(x: 280, y: 694), stroke: Brand.ink, lineWidth: 2.8, progress: arrow1Prog)
        if arrow1Prog > 0.5 {
            drawText(ctx, text: "1. request", font: getExcalifont(size: 22), color: Brand.ink, at: CGPoint(x: 300, y: 620), align: .left, clipProgress: (arrow1Prog - 0.5) / 0.5)
        }
    }

    let appProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 3.4) / 0.7), 0, 1)))
    if appProg > 0 {
        drawOrganicNode(ctx, rect: appRect, fill: Brand.pastelYellow, stroke: Brand.ink, radius: 20, lineWidth: 2.8, progress: appProg)
        if appProg > 0.6 {
            let txtP = (appProg - 0.6) / 0.4
            drawText(ctx, text: "App Server", font: getExcalifont(size: 32), color: Brand.ink, at: CGPoint(x: 280, y: 722), align: .center, clipProgress: txtP)
            drawText(ctx, text: "handles cache-aside logic", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 280, y: 764), align: .center, clipProgress: txtP)
        }
    }

    // ==================== PHASE 4: REDIS CACHE (5.0 to 7.0s, f150..f210) ====================
    let arrow2Prog = easeOutCubic(CGFloat(clamp(CGFloat((time - 4.8) / 0.6), 0, 1)))
    let redisRect = CGRect(x: 600, y: 700, width: 390, height: 110)
    if arrow2Prog > 0 {
        drawHandwrittenArrow(ctx, from: CGPoint(x: 474, y: 755), to: CGPoint(x: 594, y: 755), stroke: Brand.ink, lineWidth: 2.8, progress: arrow2Prog)
        if arrow2Prog > 0.5 {
            drawText(ctx, text: "2a. check cache", font: getExcalifont(size: 21), color: Brand.ink, at: CGPoint(x: 535, y: 720), align: .center, clipProgress: (arrow2Prog - 0.5) / 0.5)
        }
    }

    let redisProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 5.4) / 0.7), 0, 1)))
    if redisProg > 0 {
        drawOrganicNode(ctx, rect: redisRect, fill: Brand.pastelGreen, stroke: Brand.ink, radius: 20, lineWidth: 2.8, progress: redisProg)
        if redisProg > 0.6 {
            let txtP = (redisProg - 0.6) / 0.4
            drawText(ctx, text: "Redis Cache (RAM)", font: getExcalifont(size: 30), color: Brand.ink, at: CGPoint(x: 795, y: 722), align: .center, clipProgress: txtP)
            drawText(ctx, text: "~sub-millisecond reads", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 795, y: 764), align: .center, clipProgress: txtP)
        }
    }

    // ==================== PHASE 5: POSTGRESQL & MISS WRITE-BACK (7.0 to 8.8s) ====================
    let arrow3Prog = easeOutCubic(CGFloat(clamp(CGFloat((time - 6.8) / 0.6), 0, 1)))
    let pgRect = CGRect(x: 600, y: 980, width: 390, height: 110)
    if arrow3Prog > 0 {
        drawHandwrittenArrow(ctx, from: CGPoint(x: 280, y: 814), to: CGPoint(x: 594, y: 1030), curveOffset: -20, stroke: Brand.ink, lineWidth: 2.8, progress: arrow3Prog)
        if arrow3Prog > 0.5 {
            drawText(ctx, text: "2b. MISS: query DB", font: getExcalifont(size: 21), color: Brand.ink, at: CGPoint(x: 390, y: 910), align: .center, clipProgress: (arrow3Prog - 0.5) / 0.5)
        }
    }

    let pgProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 7.3) / 0.7), 0, 1)))
    if pgProg > 0 {
        drawOrganicNode(ctx, rect: pgRect, fill: Brand.pastelPink, stroke: Brand.ink, radius: 20, lineWidth: 2.8, progress: pgProg)
        if pgProg > 0.6 {
            let txtP = (pgProg - 0.6) / 0.4
            drawText(ctx, text: "PostgreSQL Database", font: getExcalifont(size: 30), color: Brand.ink, at: CGPoint(x: 795, y: 1002), align: .center, clipProgress: txtP)
            drawText(ctx, text: "durable source of truth", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 795, y: 1044), align: .center, clipProgress: txtP)
        }
    }

    let writebackProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 8.0) / 0.6), 0, 1)))
    if writebackProg > 0 {
        drawHandwrittenArrow(ctx, from: CGPoint(x: 795, y: 974), to: CGPoint(x: 795, y: 814), stroke: Brand.ink, lineWidth: 2.6, dashed: true, progress: writebackProg)
        if writebackProg > 0.5 {
            drawText(ctx, text: "3. populate cache", font: getCaveat(size: 22), color: Brand.secondary, at: CGPoint(x: 815, y: 890), align: .left, clipProgress: (writebackProg - 0.5) / 0.5)
        }
    }

    // ==================== PHASE 6: TAKEAWAY & MARKER WIPE (8.8 to 10.0s) ====================
    let taCardProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 8.7) / 0.6), 0, 1)))
    let taCardRect = CGRect(x: 90, y: 1220, width: 900, height: 260)
    if taCardProg > 0 {
        drawOrganicNode(ctx, rect: taCardRect, fill: Brand.paper, stroke: Brand.ink, radius: 24, lineWidth: 2.8, progress: taCardProg)
        if taCardProg > 0.5 {
            let txtP = (taCardProg - 0.5) / 0.5
            drawText(ctx, text: "Cache-Aside Rule:", font: getExcalifont(size: 28), color: Brand.secondary, at: CGPoint(x: 130, y: 1260), align: .left, clipProgress: txtP)
            drawText(ctx, text: "Check cache first.", font: getExcalifont(size: 42), color: Brand.ink, at: CGPoint(x: 130, y: 1310), align: .left, clipProgress: txtP)
            drawText(ctx, text: "On miss, read DB and write back.", font: getExcalifont(size: 42), color: Brand.accent, at: CGPoint(x: 130, y: 1365), align: .left, clipProgress: txtP)
        }
    }

    let hlWipeProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 9.2) / 0.6), 0, 1)))
    if hlWipeProg > 0 {
        drawMarkerHighlightWipe(ctx, rect: CGRect(x: 125, y: 1368, width: 680, height: 32), color: Brand.pastelYellow, opacity: 0.70, progress: hlWipeProg)
    }

    let footProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 9.5) / 0.5), 0, 1)))
    if footProg > 0 {
        drawText(ctx, text: "@yourhandle", font: getExcalifont(size: 26), color: Brand.secondary, at: CGPoint(x: 540, y: 1560), align: .center, clipProgress: footProg)
    }

    return ctx.makeImage()!
}

// MARK: - Video Exporter
func exportPreview1() {
    registerCustomFonts()

    let exportDir = URL(fileURLWithPath: "/Users/mindshine/Desktop/ritworkspace/test/export")
    let outVideoURL = exportDir.appendingPathComponent("whiteboard_diagram_construction.mp4")
    try? FileManager.default.removeItem(at: outVideoURL)

    print("Rendering Preview 1: Whiteboard Diagram Construction (300 frames, 1080x1920 @ 30 FPS)...")

    guard let writer = try? AVAssetWriter(outputURL: outVideoURL, fileType: .mp4) else {
        fatalError("Failed to create AVAssetWriter")
    }

    let videoSettings: [String: Any] = [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: kWidth,
        AVVideoHeightKey: kHeight,
        AVVideoCompressionPropertiesKey: [
            AVVideoAverageBitRateKey: 8_000_000,
            AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
        ]
    ]

    let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
    writerInput.expectsMediaDataInRealTime = false

    let sourceBufferAttributes: [String: Any] = [
        kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32ARGB),
        kCVPixelBufferWidthKey as String: kWidth,
        kCVPixelBufferHeightKey as String: kHeight
    ]

    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: writerInput, sourcePixelBufferAttributes: sourceBufferAttributes)
    writer.add(writerInput)
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)

    var pixelBufferPool = adaptor.pixelBufferPool

    let milestones = [
        45: "preview1_frame_045_header.png",
        120: "preview1_frame_120_appserver.png",
        210: "preview1_frame_210_redis.png",
        290: "preview1_frame_290_final.png"
    ]

    for f in 0..<kTotalFrames {
        autoreleasepool {
            let image = renderConstructionFrame(frame: f)

            if let filename = milestones[f] {
                let imgURL = exportDir.appendingPathComponent(filename)
                if let dest = CGImageDestinationCreateWithURL(imgURL as CFURL, kUTTypePNG, 1, nil) {
                    CGImageDestinationAddImage(dest, image, nil)
                    CGImageDestinationFinalize(dest)
                }
            }

            var pixelBuffer: CVPixelBuffer?
            let status = CVPixelBufferPoolCreatePixelBuffer(nil, pixelBufferPool ?? adaptor.pixelBufferPool!, &pixelBuffer)

            if status == kCVReturnSuccess, let buffer = pixelBuffer {
                CVPixelBufferLockBaseAddress(buffer, [])
                let pxData = CVPixelBufferGetBaseAddress(buffer)
                let rgbColorSpace = CGColorSpaceCreateDeviceRGB()
                let bitmapContext = CGContext(data: pxData,
                                              width: kWidth,
                                              height: kHeight,
                                              bitsPerComponent: 8,
                                              bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
                                              space: rgbColorSpace,
                                              bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
                bitmapContext?.draw(image, in: CGRect(x: 0, y: 0, width: kWidth, height: kHeight))
                CVPixelBufferUnlockBaseAddress(buffer, [])

                let frameTime = CMTime(value: Int64(f), timescale: kFPS)
                while !writerInput.isReadyForMoreMediaData {
                    usleep(1000)
                }
                adaptor.append(buffer, withPresentationTime: frameTime)
            }
        }
        if f % 60 == 0 || f == kTotalFrames - 1 {
            print("  Frame \(f)/\(kTotalFrames) rendered (\(String(format: "%.1f", Double(f)/30.0))s)")
        }
    }

    writerInput.markAsFinished()
    let semaphore = DispatchSemaphore(value: 0)
    writer.finishWriting {
        semaphore.signal()
    }
    semaphore.wait()

    print("Preview 1 exported successfully to: \(outVideoURL.path)")
}

exportPreview1()
