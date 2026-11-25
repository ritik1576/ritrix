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

// MARK: - Brand Palette (Verified Exact Colors)
struct Brand {
    static let paper = CGColor(red: 244.0/255.0, green: 241.0/255.0, blue: 232.0/255.0, alpha: 1.0)       // #F4F1E8
    static let ink = CGColor(red: 23.0/255.0, green: 23.0/255.0, blue: 23.0/255.0, alpha: 1.0)           // #171717
    static let secondary = CGColor(red: 120.0/255.0, green: 120.0/255.0, blue: 114.0/255.0, alpha: 1.0)  // #787872
    static let accent = CGColor(red: 214.0/255.0, green: 75.0/255.0, blue: 50.0/255.0, alpha: 1.0)       // #D64B32

    static let pastelBlue = CGColor(red: 169.0/255.0, green: 215.0/255.0, blue: 245.0/255.0, alpha: 1.0) // #A9D7F5
    static let pastelGreen = CGColor(red: 189.0/255.0, green: 235.0/255.0, blue: 176.0/255.0, alpha: 1.0)// #BDEBB0
    static let pastelYellow = CGColor(red: 252.0/255.0, green: 231.0/255.0, blue: 155.0/255.0, alpha: 1.0)// #FCE79B
    static let pastelPurple = CGColor(red: 215.0/255.0, green: 196.0/255.0, blue: 245.0/255.0, alpha: 1.0)// #D7C4F5
    static let pastelPink = CGColor(red: 247.0/255.0, green: 193.0/255.0, blue: 199.0/255.0, alpha: 1.0) // #F7C1C7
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

// MARK: - Easing & Utilities
func easeOutCubic(_ t: CGFloat) -> CGFloat {
    let clamped = max(0, min(1, t))
    return 1.0 - pow(1.0 - clamped, 3)
}
func easeInOutQuad(_ t: CGFloat) -> CGFloat {
    let c = max(0, min(1, t))
    return c < 0.5 ? 2 * c * c : 1 - pow(-2 * c + 2, 2) / 2
}
func clamp(_ val: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
    return max(low, min(high, val))
}

// MARK: - Top-Left Typography & Drawing Helpers
// In top-left coordinates: X goes right, Y goes DOWN (0 is top, 1920 is bottom).
func drawTextTL(_ ctx: CGContext, text: String, font: CTFont, color: CGColor, at point: CGPoint, align: NSTextAlignment = .left, clipProgress: CGFloat = 1.0) {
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
    // Flip locally so text glyphs draw upright in top-left context
    ctx.translateBy(x: originX, y: originY)
    ctx.scaleBy(x: 1.0, y: -1.0)
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

// Organic hand-drawn rounded rectangle
func drawOrganicNodeTL(_ ctx: CGContext, rect: CGRect, fill: CGColor, stroke: CGColor, radius: CGFloat = 20, lineWidth: CGFloat = 2.8, progress: CGFloat = 1.0, glowAlpha: CGFloat = 0.0) {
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

    ctx.saveGState()
    // Soft active glow if requested
    if glowAlpha > 0 {
        ctx.setShadow(offset: .zero, blur: 16.0 * glowAlpha, color: stroke.copy(alpha: 0.5 * glowAlpha)!)
    }

    // Fill opacity
    let fillAlpha = min(0.92, p * 0.92)
    ctx.setFillColor(fill.copy(alpha: fillAlpha)!)
    ctx.addPath(path)
    ctx.fillPath()

    // Stroke
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(lineWidth)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    let perimeter = 2 * (w + h)
    ctx.setLineDash(phase: 0, lengths: [perimeter * p, perimeter * (1 - p)])
    ctx.addPath(path)
    ctx.strokePath()
    ctx.restoreGState()
}

// Curved hand-drawn arrow
func drawHandwrittenArrowTL(_ ctx: CGContext, from p1: CGPoint, to p2: CGPoint, curveOffset: CGFloat = 0, stroke: CGColor = Brand.ink, lineWidth: CGFloat = 2.8, dashed: Bool = false, progress: CGFloat = 1.0) {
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

// Red accent underline
func drawAccentUnderlineTL(_ ctx: CGContext, x1: CGFloat, y1: CGFloat, x2: CGFloat, y2: CGFloat, stroke: CGColor = Brand.accent, lineWidth: CGFloat = 4.4, sag: CGFloat = 3.5, progress: CGFloat = 1.0) {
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

// Marker highlight wipe behind text
func drawMarkerHighlightWipeTL(_ ctx: CGContext, rect: CGRect, color: CGColor = Brand.pastelYellow, opacity: CGFloat = 0.72, progress: CGFloat = 1.0) {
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

// Traveling data packet
func drawWhiteboardPacket(_ ctx: CGContext, from p1: CGPoint, to p2: CGPoint, ctrl: CGPoint, progress: CGFloat, fill: CGColor, label: String = "") {
    if progress <= 0 || progress >= 1.0 { return }
    let t = progress
    let px = (1 - t) * (1 - t) * p1.x + 2 * (1 - t) * t * ctrl.x + t * t * p2.x
    let py = (1 - t) * (1 - t) * p1.y + 2 * (1 - t) * t * ctrl.y + t * t * p2.y

    ctx.saveGState()
    // Soft shadow
    ctx.setFillColor(Brand.ink.copy(alpha: 0.15)!)
    ctx.fillEllipse(in: CGRect(x: px - 10, y: py + 2, width: 20, height: 10))

    // Packet
    ctx.setFillColor(fill)
    ctx.fillEllipse(in: CGRect(x: px - 11, y: py - 11, width: 22, height: 22))
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.2)
    ctx.strokeEllipse(in: CGRect(x: px - 11, y: py - 11, width: 22, height: 22))

    if !label.isEmpty {
        drawTextTL(ctx, text: label, font: getMono(size: 14), color: Brand.ink, at: CGPoint(x: px, y: py - 26), align: .center)
    }
    ctx.restoreGState()
}

// MARK: - Frame Renderer for Preview 1 (Organic Whiteboard Construction & Flow)
func renderWhiteboardFrame(frame: Int) -> CGImage {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: nil,
                        width: kWidth,
                        height: kHeight,
                        bitsPerComponent: 8,
                        bytesPerRow: kWidth * 4,
                        space: colorSpace,
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!

    // Top-Left Coordinate Transform: (0,0) is top-left, Y increases downward!
    ctx.translateBy(x: 0, y: CGFloat(kHeight))
    ctx.scaleBy(x: 1.0, y: -1.0)

    let time = Double(frame) / Double(kFPS) // 0.0 to 10.0s

    // 1. Warm Paper Canvas (#F4F1E8)
    ctx.setFillColor(Brand.paper)
    ctx.fill(CGRect(x: 0, y: 0, width: kWidth, height: kHeight))

    // ==================== FAST PACING: BASELINE ESTABLISHED WITHIN 0.8s ====================
    // Header & Badge are already visible right from 0.0s, with a fast 0.4s organic polish
    let headProg = easeOutCubic(CGFloat(clamp(CGFloat(time / 0.4), 0, 1)))

    // Badge (y: 130)
    drawOrganicNodeTL(ctx, rect: CGRect(x: 90, y: 130, width: 260, height: 46), fill: Brand.pastelYellow, stroke: Brand.ink, radius: 23, lineWidth: 2.2, progress: 1.0)
    drawTextTL(ctx, text: "SYSTEM DESIGN", font: getExcalifont(size: 22), color: Brand.ink, at: CGPoint(x: 220, y: 142), align: .center)

    // Headline (y: 200)
    drawTextTL(ctx, text: "Cache-Aside Pattern", font: getExcalifont(size: 64), color: Brand.ink, at: CGPoint(x: 90, y: 200), align: .left)
    drawAccentUnderlineTL(ctx, x1: 90, y1: 275, x2: 670, y2: 275, stroke: Brand.accent, lineWidth: 4.6, sag: 3.5, progress: headProg)

    // Subtitle (y: 300)
    drawTextTL(ctx, text: "How apps query cache before database fallback", font: getExcalifont(size: 28), color: Brand.secondary, at: CGPoint(x: 92, y: 300), align: .left)

    // ==================== ARCHITECTURAL NODES (Established by 1.0s) ====================
    let nodeAppear = easeOutCubic(CGFloat(clamp(CGFloat(time / 0.8), 0, 1)))

    let clientRect = CGRect(x: 90, y: 440, width: 380, height: 110)
    let appRect    = CGRect(x: 90, y: 700, width: 380, height: 110)
    let redisRect  = CGRect(x: 600, y: 700, width: 390, height: 110)
    let pgRect     = CGRect(x: 600, y: 990, width: 390, height: 110)

    // Dynamic glow states based on active step
    let clientGlow: CGFloat = (time >= 1.0 && time < 2.5) || (time >= 7.8 && time < 9.0) ? 1.0 : 0.0
    let appGlow: CGFloat    = (time >= 2.2 && time < 7.8) ? 1.0 : 0.0
    let redisGlow: CGFloat  = (time >= 3.2 && time < 4.8) || (time >= 6.8 && time < 8.0) ? 1.0 : 0.0
    let pgGlow: CGFloat     = (time >= 5.0 && time < 7.0) ? 1.0 : 0.0

    // 1. Client Node
    drawOrganicNodeTL(ctx, rect: clientRect, fill: Brand.pastelBlue, stroke: Brand.ink, radius: 20, lineWidth: 2.8, progress: nodeAppear, glowAlpha: clientGlow)
    drawTextTL(ctx, text: "Client", font: getExcalifont(size: 32), color: Brand.ink, at: CGPoint(x: 280, y: 462), align: .center)
    drawTextTL(ctx, text: "Browser / Mobile App", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 280, y: 504), align: .center)

    // 2. App Server Node
    drawOrganicNodeTL(ctx, rect: appRect, fill: Brand.pastelYellow, stroke: Brand.ink, radius: 20, lineWidth: 2.8, progress: nodeAppear, glowAlpha: appGlow)
    drawTextTL(ctx, text: "App Server", font: getExcalifont(size: 32), color: Brand.ink, at: CGPoint(x: 280, y: 722), align: .center)
    drawTextTL(ctx, text: "Node.js / Go Backend", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 280, y: 764), align: .center)

    // 3. Redis Cache Node
    drawOrganicNodeTL(ctx, rect: redisRect, fill: Brand.pastelGreen, stroke: Brand.ink, radius: 20, lineWidth: 2.8, progress: nodeAppear, glowAlpha: redisGlow)
    drawTextTL(ctx, text: "Redis Cache (RAM)", font: getExcalifont(size: 30), color: Brand.ink, at: CGPoint(x: 795, y: 722), align: .center)
    drawTextTL(ctx, text: "~sub-millisecond reads", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 795, y: 764), align: .center)

    // 4. PostgreSQL DB Node
    drawOrganicNodeTL(ctx, rect: pgRect, fill: Brand.pastelPink, stroke: Brand.ink, radius: 20, lineWidth: 2.8, progress: nodeAppear, glowAlpha: pgGlow)
    drawTextTL(ctx, text: "PostgreSQL Database", font: getExcalifont(size: 30), color: Brand.ink, at: CGPoint(x: 795, y: 1012), align: .center)
    drawTextTL(ctx, text: "Durable Source of Truth", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 795, y: 1054), align: .center)

    // ==================== DYNAMIC WORKFLOW & MOVING PACKETS (1.0s to 8.5s) ====================
    // Step 1: Client -> App Server (Arrow 1)
    let arrow1Prog = easeOutCubic(CGFloat(clamp(CGFloat((time - 1.0) / 0.6), 0, 1)))
    let p1Start = CGPoint(x: 280, y: 554)
    let p1End   = CGPoint(x: 280, y: 694)
    let p1Ctrl  = CGPoint(x: 280, y: 624)

    if arrow1Prog > 0 {
        drawHandwrittenArrowTL(ctx, from: p1Start, to: p1End, stroke: Brand.ink, lineWidth: 2.8, progress: arrow1Prog)
        drawTextTL(ctx, text: "1. GET /profile", font: getMono(size: 18), color: Brand.ink, at: CGPoint(x: 295, y: 620), align: .left, clipProgress: arrow1Prog)
    }

    // Packet 1 moving from Client to App Server (1.2s to 2.2s)
    let pkt1Prog = CGFloat(clamp(CGFloat((time - 1.2) / 0.9), 0, 1))
    if pkt1Prog > 0 && pkt1Prog < 1.0 {
        drawWhiteboardPacket(ctx, from: p1Start, to: p1End, ctrl: p1Ctrl, progress: pkt1Prog, fill: Brand.pastelBlue, label: "REQ")
    }

    // Step 2a: App Server -> Redis (Arrow 2)
    let arrow2Prog = easeOutCubic(CGFloat(clamp(CGFloat((time - 2.4) / 0.6), 0, 1)))
    let p2Start = CGPoint(x: 474, y: 755)
    let p2End   = CGPoint(x: 594, y: 755)
    let p2Ctrl  = CGPoint(x: 534, y: 755)

    if arrow2Prog > 0 {
        drawHandwrittenArrowTL(ctx, from: p2Start, to: p2End, stroke: Brand.ink, lineWidth: 2.8, progress: arrow2Prog)
        drawTextTL(ctx, text: "2a. check cache", font: getExcalifont(size: 20), color: Brand.ink, at: CGPoint(x: 535, y: 720), align: .center, clipProgress: arrow2Prog)
    }

    // Packet 2 moving to Redis (2.6s to 3.6s)
    let pkt2Prog = CGFloat(clamp(CGFloat((time - 2.6) / 0.9), 0, 1))
    if pkt2Prog > 0 && pkt2Prog < 1.0 {
        drawWhiteboardPacket(ctx, from: p2Start, to: p2End, ctrl: p2Ctrl, progress: pkt2Prog, fill: Brand.pastelYellow, label: "KEY")
    }

    // Step 2b: Cache Miss -> App Server queries DB (Arrow 3)
    let arrow3Prog = easeOutCubic(CGFloat(clamp(CGFloat((time - 4.2) / 0.6), 0, 1)))
    let p3Start = CGPoint(x: 280, y: 814)
    let p3End   = CGPoint(x: 594, y: 1045)
    let p3Ctrl  = CGPoint(x: 340, y: 1000)

    if arrow3Prog > 0 {
        drawHandwrittenArrowTL(ctx, from: p3Start, to: p3End, curveOffset: -24, stroke: Brand.ink, lineWidth: 2.8, progress: arrow3Prog)
        drawTextTL(ctx, text: "2b. MISS: query DB", font: getExcalifont(size: 20), color: Brand.accent, at: CGPoint(x: 390, y: 920), align: .center, clipProgress: arrow3Prog)
    }

    // Packet 3 moving to DB (4.4s to 5.4s)
    let pkt3Prog = CGFloat(clamp(CGFloat((time - 4.4) / 0.9), 0, 1))
    if pkt3Prog > 0 && pkt3Prog < 1.0 {
        drawWhiteboardPacket(ctx, from: p3Start, to: p3End, ctrl: p3Ctrl, progress: pkt3Prog, fill: Brand.pastelPink, label: "SQL")
    }

    // Step 3: DB writes back to Redis cache (Arrow 4, dashed write-back)
    let arrow4Prog = easeOutCubic(CGFloat(clamp(CGFloat((time - 5.8) / 0.6), 0, 1)))
    let p4Start = CGPoint(x: 795, y: 984)
    let p4End   = CGPoint(x: 795, y: 814)
    let p4Ctrl  = CGPoint(x: 795, y: 900)

    if arrow4Prog > 0 {
        drawHandwrittenArrowTL(ctx, from: p4Start, to: p4End, stroke: Brand.ink, lineWidth: 2.6, dashed: true, progress: arrow4Prog)
        drawTextTL(ctx, text: "3. populate cache", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 820, y: 900), align: .left, clipProgress: arrow4Prog)
    }

    // Packet 4: Write back to cache (6.0s to 7.0s)
    let pkt4Prog = CGFloat(clamp(CGFloat((time - 6.0) / 0.9), 0, 1))
    if pkt4Prog > 0 && pkt4Prog < 1.0 {
        drawWhiteboardPacket(ctx, from: p4Start, to: p4End, ctrl: p4Ctrl, progress: pkt4Prog, fill: Brand.pastelGreen, label: "SET")
    }

    // Step 4: Return response to client (Arrow 5)
    let arrow5Prog = easeOutCubic(CGFloat(clamp(CGFloat((time - 7.0) / 0.6), 0, 1)))
    let p5Start = CGPoint(x: 230, y: 694)
    let p5End   = CGPoint(x: 230, y: 554)
    let p5Ctrl  = CGPoint(x: 200, y: 624)

    if arrow5Prog > 0 {
        drawHandwrittenArrowTL(ctx, from: p5Start, to: p5End, curveOffset: -20, stroke: Brand.ink, lineWidth: 2.8, progress: arrow5Prog)
        drawTextTL(ctx, text: "4. 200 OK", font: getMono(size: 18), color: Brand.accent, at: CGPoint(x: 160, y: 620), align: .right, clipProgress: arrow5Prog)
    }

    // Packet 5: Response packet to client (7.2s to 8.2s)
    let pkt5Prog = CGFloat(clamp(CGFloat((time - 7.2) / 0.9), 0, 1))
    if pkt5Prog > 0 && pkt5Prog < 1.0 {
        drawWhiteboardPacket(ctx, from: p5Start, to: p5End, ctrl: p5Ctrl, progress: pkt5Prog, fill: Brand.pastelGreen, label: "DATA")
    }

    // ==================== PHASE 6: TAKEAWAY CARD & HOLD (7.8s to 10.0s) ====================
    let cardP = easeOutCubic(CGFloat(clamp(CGFloat((time - 7.8) / 0.6), 0, 1)))
    let cardRect = CGRect(x: 90, y: 1240, width: 900, height: 260)
    if cardP > 0 {
        drawOrganicNodeTL(ctx, rect: cardRect, fill: Brand.paper, stroke: Brand.ink, radius: 24, lineWidth: 2.8, progress: cardP)
        if cardP > 0.4 {
            let txtP = (cardP - 0.4) / 0.6
            drawTextTL(ctx, text: "Cache-Aside Rule:", font: getExcalifont(size: 28), color: Brand.secondary, at: CGPoint(x: 130, y: 1280), align: .left, clipProgress: txtP)
            drawTextTL(ctx, text: "Check cache first.", font: getExcalifont(size: 42), color: Brand.ink, at: CGPoint(x: 130, y: 1330), align: .left, clipProgress: txtP)
            drawTextTL(ctx, text: "On miss, read DB and write back.", font: getExcalifont(size: 42), color: Brand.accent, at: CGPoint(x: 130, y: 1385), align: .left, clipProgress: txtP)
        }
    }

    let hlWipeProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 8.3) / 0.6), 0, 1)))
    if hlWipeProg > 0 {
        drawMarkerHighlightWipeTL(ctx, rect: CGRect(x: 125, y: 1388, width: 680, height: 32), color: Brand.pastelYellow, opacity: 0.70, progress: hlWipeProg)
    }

    let footProg = easeOutCubic(CGFloat(clamp(CGFloat((time - 8.6) / 0.5), 0, 1)))
    if footProg > 0 {
        drawTextTL(ctx, text: "@yourhandle", font: getExcalifont(size: 26), color: Brand.secondary, at: CGPoint(x: 540, y: 1580), align: .center, clipProgress: footProg)
    }

    return ctx.makeImage()!
}

// MARK: - Video Exporter with Verified 32BGRA Pipeline
func exportPreview1() {
    registerCustomFonts()

    let exportDir = URL(fileURLWithPath: "/Users/mindshine/Desktop/ritworkspace/test/export")
    let outVideoURL = exportDir.appendingPathComponent("whiteboard_diagram_construction.mp4")
    try? FileManager.default.removeItem(at: outVideoURL)

    print("Rendering Preview 1: Organic Whiteboard Construction & Flow (300 frames, 1080x1920 @ 30 FPS)...")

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

    // Hardware format for macOS AVAssetWriter: 32BGRA
    let sourceBufferAttributes: [String: Any] = [
        kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
        kCVPixelBufferWidthKey as String: kWidth,
        kCVPixelBufferHeightKey as String: kHeight
    ]

    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: writerInput, sourcePixelBufferAttributes: sourceBufferAttributes)
    writer.add(writerInput)
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)

    let milestones = [
        30: "preview1_frame_030_established.png",
        90: "preview1_frame_090_request.png",
        180: "preview1_frame_180_cache_miss.png",
        280: "preview1_frame_280_final_hold.png"
    ]

    for f in 0..<kTotalFrames {
        autoreleasepool {
            let image = renderWhiteboardFrame(frame: f)

            if let filename = milestones[f] {
                let imgURL = exportDir.appendingPathComponent(filename)
                if let dest = CGImageDestinationCreateWithURL(imgURL as CFURL, "public.png" as CFString, 1, nil) {
                    CGImageDestinationAddImage(dest, image, nil)
                    CGImageDestinationFinalize(dest)
                }
            }

            var pixelBuffer: CVPixelBuffer?
            let status = CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pixelBuffer)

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
