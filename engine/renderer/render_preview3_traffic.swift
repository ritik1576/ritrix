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
let kDurationSec = 12.0
let kTotalFrames = Int(kDurationSec * Double(kFPS)) // 360 frames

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
    static let gridLine = CGColor(red: 120.0/255.0, green: 120.0/255.0, blue: 114.0/255.0, alpha: 0.12)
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

// MARK: - Easing & Shading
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

func shadeColor(_ base: CGColor, factor: CGFloat) -> CGColor {
    guard let comps = base.components, comps.count >= 3 else { return base }
    let r = max(0, min(1, comps[0] * factor))
    let g = max(0, min(1, comps[1] * factor))
    let b = max(0, min(1, comps[2] * factor))
    let a = comps.count >= 4 ? comps[3] : 1.0
    return CGColor(red: r, green: g, blue: b, alpha: a)
}

// MARK: - Typography & Drawing (Top-Left Coordinates)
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
    ctx.translateBy(x: originX, y: originY)
    ctx.scaleBy(x: 1.0, y: -1.0)
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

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

func drawOrganicCardTL(_ ctx: CGContext, rect: CGRect, fill: CGColor, stroke: CGColor, radius: CGFloat = 20, lineWidth: CGFloat = 2.8, progress: CGFloat = 1.0) {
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
    let fillAlpha = min(0.94, p * 0.94)
    ctx.setFillColor(fill.copy(alpha: fillAlpha)!)
    ctx.addPath(path)
    ctx.fillPath()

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

// MARK: - 28° Orthographic Isometric Projection
let cosIso: CGFloat = 0.8829
let sinIso: CGFloat = 0.4695

func isoPointTL(origin: CGPoint, x: CGFloat, y: CGFloat, z: CGFloat = 0) -> CGPoint {
    let screenX = origin.x + (x - y) * cosIso
    let screenY = origin.y + (x + y) * sinIso - z
    return CGPoint(x: screenX, y: screenY)
}

func drawIsoPlatformTL(_ ctx: CGContext, origin: CGPoint, width: CGFloat, depth: CGFloat, height: CGFloat, fill: CGColor, stroke: CGColor = Brand.ink, progress: CGFloat = 1.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)

    let t0 = isoPointTL(origin: origin, x: 0, y: 0, z: height * p)
    let t1 = isoPointTL(origin: origin, x: width, y: 0, z: height * p)
    let t2 = isoPointTL(origin: origin, x: width, y: depth, z: height * p)
    let t3 = isoPointTL(origin: origin, x: 0, y: depth, z: height * p)

    let b0 = isoPointTL(origin: origin, x: 0, y: 0, z: 0)
    let b1 = isoPointTL(origin: origin, x: width, y: 0, z: 0)
    let b2 = isoPointTL(origin: origin, x: width, y: depth, z: 0)
    let b3 = isoPointTL(origin: origin, x: 0, y: depth, z: 0)

    ctx.saveGState()
    ctx.setLineWidth(2.4)
    ctx.setStrokeColor(stroke)
    ctx.setLineJoin(.round)
    ctx.setLineCap(.round)

    let leftFace = CGMutablePath()
    leftFace.move(to: t0)
    leftFace.addLine(to: t3)
    leftFace.addLine(to: b3)
    leftFace.addLine(to: b0)
    leftFace.closeSubpath()
    ctx.setFillColor(shadeColor(fill, factor: 0.82))
    ctx.addPath(leftFace)
    ctx.fillPath()
    ctx.addPath(leftFace)
    ctx.strokePath()

    let rightFace = CGMutablePath()
    rightFace.move(to: t1)
    rightFace.addLine(to: t2)
    rightFace.addLine(to: b2)
    rightFace.addLine(to: b1)
    rightFace.closeSubpath()
    ctx.setFillColor(shadeColor(fill, factor: 0.72))
    ctx.addPath(rightFace)
    ctx.fillPath()
    ctx.addPath(rightFace)
    ctx.strokePath()

    let topFace = CGMutablePath()
    topFace.move(to: t0)
    topFace.addLine(to: t1)
    topFace.addLine(to: t2)
    topFace.addLine(to: t3)
    topFace.closeSubpath()
    ctx.setFillColor(fill)
    ctx.addPath(topFace)
    ctx.fillPath()
    ctx.addPath(topFace)
    ctx.strokePath()

    ctx.restoreGState()
}

// Server Rack with Dynamic State Colors
func drawDynamicServerRackTL(_ ctx: CGContext, origin: CGPoint, width: CGFloat, depth: CGFloat, height: CGFloat, stroke: CGColor = Brand.ink, progress: CGFloat = 1.0, utilization: CGFloat = 0.22, pulseTime: Double = 0.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)
    let curH = height * p

    // Color transitions smoothly based on utilization:
    // < 0.60: Pastel Green (#BDEBB0)
    // 0.60..0.85: Pastel Yellow (#FCE79B)
    // > 0.85: Pastel Pink/Red (#F7C1C7 / #D64B32)
    var rackFill = Brand.pastelGreen
    var ledColor = Brand.pastelGreen
    if utilization > 0.85 {
        rackFill = Brand.pastelPink
        ledColor = Brand.accent
    } else if utilization > 0.55 {
        rackFill = Brand.pastelYellow
        ledColor = Brand.pastelYellow
    }

    drawIsoPlatformTL(ctx, origin: origin, width: width, depth: depth, height: curH, fill: rackFill, stroke: stroke, progress: 1.0)

    if p > 0.6 {
        let slots = 4
        let slotSpacing = curH / CGFloat(slots + 1)

        ctx.saveGState()
        for i in 1...slots {
            let zSlot = slotSpacing * CGFloat(i)
            let s1 = isoPointTL(origin: origin, x: width * 0.12, y: depth, z: zSlot)
            let s2 = isoPointTL(origin: origin, x: width * 0.82, y: depth, z: zSlot)

            let slotPath = CGMutablePath()
            slotPath.move(to: s1)
            slotPath.addLine(to: s2)
            ctx.setStrokeColor(stroke.copy(alpha: 0.45)!)
            ctx.setLineWidth(2.2)
            ctx.addPath(slotPath)
            ctx.strokePath()

            let ledP = isoPointTL(origin: origin, x: width * 0.88, y: depth, z: zSlot)
            let blinkSpeed = utilization > 0.85 ? 8.0 : (utilization > 0.55 ? 4.0 : 2.0)
            let ledAlpha = 0.4 + 0.6 * sin(CGFloat(pulseTime * blinkSpeed * .pi * 2) + CGFloat(i) * 0.9)
            ctx.setFillColor(ledColor.copy(alpha: ledAlpha)!)
            ctx.fillEllipse(in: CGRect(x: ledP.x - 4, y: ledP.y - 4, width: 8, height: 8))
            ctx.setStrokeColor(Brand.ink)
            ctx.setLineWidth(1.0)
            ctx.strokeEllipse(in: CGRect(x: ledP.x - 4, y: ledP.y - 4, width: 8, height: 8))
        }
        ctx.restoreGState()
    }
}

// MARK: - Dynamic Latency vs Load Hockey-Stick Graph
func drawHockeyStickGraphTL(_ ctx: CGContext, rect: CGRect, currentLoad: CGFloat, curveProgress: CGFloat) {
    let p = clamp(curveProgress, 0, 1)
    if p <= 0 { return }

    drawOrganicCardTL(ctx, rect: rect, fill: Brand.paper, stroke: Brand.ink, radius: 18, lineWidth: 2.2, progress: p)

    let padL: CGFloat = 80
    let padR: CGFloat = 40
    let padT: CGFloat = 60
    let padB: CGFloat = 60

    let originX = rect.minX + padL
    let originY = rect.maxY - padB
    let plotW = rect.width - padL - padR
    let plotH = rect.height - padT - padB

    // Axes
    ctx.saveGState()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.2)
    ctx.setLineCap(.round)

    let axisPath = CGMutablePath()
    axisPath.move(to: CGPoint(x: originX, y: originY - plotH))
    axisPath.addLine(to: CGPoint(x: originX, y: originY))
    axisPath.addLine(to: CGPoint(x: originX + plotW, y: originY))
    ctx.addPath(axisPath)
    ctx.strokePath()

    // Axis Labels
    drawTextTL(ctx, text: "Latency (ms)", font: getExcalifont(size: 20), color: Brand.secondary, at: CGPoint(x: originX, y: originY - plotH - 24), align: .left)
    drawTextTL(ctx, text: "Server Load / Utilization", font: getExcalifont(size: 20), color: Brand.secondary, at: CGPoint(x: originX + plotW / 2, y: originY + 28), align: .center)

    // X-Ticks: 0%, 50%, 80%, 100%
    let ticks: [(CGFloat, String)] = [(0.0, "0%"), (0.5, "50%"), (0.8, "80%"), (1.0, "100%")]
    for (val, label) in ticks {
        let tx = originX + plotW * val
        let tickP = CGMutablePath()
        tickP.move(to: CGPoint(x: tx, y: originY))
        tickP.addLine(to: CGPoint(x: tx, y: originY + 6))
        ctx.addPath(tickP)
        ctx.strokePath()
        drawTextTL(ctx, text: label, font: getMono(size: 16), color: Brand.secondary, at: CGPoint(x: tx, y: originY + 8), align: .center)
    }

    // Y-Ticks: 0, 100, 300
    let yTicks: [(CGFloat, String)] = [(0.0, "0"), (0.33, "100"), (1.0, "300")]
    for (frac, label) in yTicks {
        let ty = originY - plotH * frac
        let tickP = CGMutablePath()
        tickP.move(to: CGPoint(x: originX - 6, y: ty))
        tickP.addLine(to: CGPoint(x: originX, y: ty))
        ctx.addPath(tickP)
        ctx.strokePath()
        drawTextTL(ctx, text: label, font: getMono(size: 16), color: Brand.secondary, at: CGPoint(x: originX - 12, y: ty - 8), align: .right)
    }

    // M/M/1 Latency curve: L(u) = baseLatency / (1 - u)
    let curvePath = CGMutablePath()
    let steps = 60
    var activeMarkerPoint = CGPoint(x: originX, y: originY)

    for i in 0...steps {
        let u = CGFloat(i) / CGFloat(steps) * 0.96 * p
        let x = originX + plotW * u

        let latVal = 12.0 / (1.0 - 0.958 * u)
        let latFrac = min(1.0, (latVal - 12.0) / 288.0)
        let y = originY - plotH * latFrac

        if i == 0 {
            curvePath.move(to: CGPoint(x: x, y: y))
        } else {
            curvePath.addLine(to: CGPoint(x: x, y: y))
        }

        if abs(u - currentLoad * p) < (1.0 / CGFloat(steps)) || u <= currentLoad * p {
            activeMarkerPoint = CGPoint(x: x, y: y)
        }
    }

    ctx.setStrokeColor(Brand.accent)
    ctx.setLineWidth(3.6)
    ctx.addPath(curvePath)
    ctx.strokePath()

    // Live Tracking Dot
    if p > 0.4 {
        ctx.setFillColor(Brand.accent)
        ctx.fillEllipse(in: CGRect(x: activeMarkerPoint.x - 8, y: activeMarkerPoint.y - 8, width: 16, height: 16))
        ctx.setStrokeColor(Brand.ink)
        ctx.setLineWidth(2.2)
        ctx.strokeEllipse(in: CGRect(x: activeMarkerPoint.x - 8, y: activeMarkerPoint.y - 8, width: 16, height: 16))

        let curLatMs = Int(12.0 / max(0.04, (1.0 - 0.958 * currentLoad)))
        let tagText = "\(curLatMs) ms"
        drawTextTL(ctx, text: tagText, font: getMono(size: 18), color: Brand.accent, at: CGPoint(x: activeMarkerPoint.x + 12, y: activeMarkerPoint.y - 20), align: .left)
    }

    ctx.restoreGState()
}

// MARK: - Frame Renderer for Preview 3 (Traffic, Utilization & Latency)
func renderTrafficFrame(frame: Int) -> CGImage {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: nil,
                        width: kWidth,
                        height: kHeight,
                        bitsPerComponent: 8,
                        bytesPerRow: kWidth * 4,
                        space: colorSpace,
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!

    // Top-Left Coordinates
    ctx.translateBy(x: 0, y: CGFloat(kHeight))
    ctx.scaleBy(x: 1.0, y: -1.0)

    let time = Double(frame) / Double(kFPS) // 0.0 to 12.0s

    // 1. Warm Paper Canvas
    ctx.setFillColor(Brand.paper)
    ctx.fill(CGRect(x: 0, y: 0, width: kWidth, height: kHeight))

    // ==================== HEADER (Established right from 0.0s) ====================
    let headProg = easeOutCubic(CGFloat(clamp(CGFloat(time / 0.4), 0, 1)))

    // Badge (y: 110)
    drawOrganicCardTL(ctx, rect: CGRect(x: 90, y: 110, width: 340, height: 46), fill: Brand.pastelYellow, stroke: Brand.ink, radius: 23, lineWidth: 2.2, progress: 1.0)
    drawTextTL(ctx, text: "SYSTEM DESIGN / PERFORMANCE", font: getExcalifont(size: 20), color: Brand.ink, at: CGPoint(x: 260, y: 122), align: .center)

    // Headline (y: 180)
    drawTextTL(ctx, text: "Traffic vs Server Latency", font: getExcalifont(size: 64), color: Brand.ink, at: CGPoint(x: 90, y: 180), align: .left)
    drawAccentUnderlineTL(ctx, x1: 90, y1: 255, x2: 800, y2: 255, stroke: Brand.accent, lineWidth: 4.6, sag: 3.5, progress: headProg)

    // Subtitle (y: 280)
    drawTextTL(ctx, text: "How surge traffic triggers exponential queueing delay", font: getExcalifont(size: 28), color: Brand.secondary, at: CGPoint(x: 92, y: 280), align: .left)

    // ==================== TRAFFIC SIMULATION TIMELINE ====================
    // 0.0s to 3.5s: Baseline (100 req/s, 22% CPU, 12ms)
    // 3.5s to 7.5s: Surge (850 req/s, 78% CPU, 38ms, small queue)
    // 7.5s to 9.8s: Overload (1,200 req/s, 96% CPU, 285ms, backing queue)
    // 9.8s to 12.0s: Takeaway Hold
    var trafficRPS = 100
    var utilFrac: CGFloat = 0.22
    var latencyMs = 12

    if time < 3.5 {
        trafficRPS = 100
        utilFrac = 0.22
        latencyMs = 12
    } else if time < 7.5 {
        let tSurge = CGFloat((time - 3.5) / 4.0)
        trafficRPS = Int(100.0 + 750.0 * easeInOutQuad(tSurge))
        utilFrac = 0.22 + 0.56 * easeInOutQuad(tSurge) // 0.22 -> 0.78
        latencyMs = Int(12.0 + 26.0 * easeInOutQuad(tSurge)) // 12 -> 38
    } else {
        let tOver = CGFloat(clamp(CGFloat((time - 7.5) / 2.3), 0, 1))
        trafficRPS = Int(850.0 + 350.0 * easeInOutQuad(tOver))
        utilFrac = 0.78 + 0.18 * easeInOutQuad(tOver) // 0.78 -> 0.96
        latencyMs = Int(38.0 + 247.0 * easeInOutQuad(tOver)) // 38 -> 285
    }

    // ==================== ARCHITECTURE VIEW (y: 380 to 660) ====================
    let clientPlatformOrigin = CGPoint(x: 200, y: 480)
    let serverRackOrigin     = CGPoint(x: 740, y: 420)

    // Client platform
    drawIsoPlatformTL(ctx, origin: clientPlatformOrigin, width: 170, depth: 130, height: 24, fill: Brand.pastelBlue, stroke: Brand.ink, progress: 1.0)
    drawTextTL(ctx, text: "Clients", font: getExcalifont(size: 26), color: Brand.ink, at: CGPoint(x: 200, y: 560), align: .center)
    drawTextTL(ctx, text: "\(trafficRPS) req/sec", font: getMono(size: 20), color: Brand.secondary, at: CGPoint(x: 200, y: 595), align: .center)

    // App Server Rack
    drawDynamicServerRackTL(ctx, origin: serverRackOrigin, width: 140, depth: 140, height: 160, stroke: Brand.ink, progress: 1.0, utilization: utilFrac, pulseTime: time)
    drawTextTL(ctx, text: "App Server", font: getExcalifont(size: 26), color: Brand.ink, at: CGPoint(x: 740, y: 320), align: .center)

    // Queue Visualizer Chips above server
    let qCount = utilFrac > 0.85 ? 5 : (utilFrac > 0.60 ? 2 : 0)
    if qCount > 0 {
        drawTextTL(ctx, text: "Queue: \(qCount) waiting", font: getCaveat(size: 22), color: Brand.accent, at: CGPoint(x: 740, y: 590), align: .center)
    }

    // Packet Streams between Client and Server
    let pStart = CGPoint(x: 250, y: 470)
    let pEnd   = CGPoint(x: 670, y: 440)
    let pCtrl  = CGPoint(x: 460, y: 390)

    ctx.saveGState()
    ctx.setStrokeColor(Brand.ink.copy(alpha: 0.35)!)
    ctx.setLineWidth(2.4)
    ctx.setLineCap(.round)
    let cPath = CGMutablePath()
    cPath.move(to: pStart)
    cPath.addQuadCurve(to: pEnd, control: pCtrl)
    ctx.addPath(cPath)
    ctx.strokePath()
    ctx.restoreGState()

    let packetStreams = utilFrac > 0.85 ? 5 : (utilFrac > 0.60 ? 3 : 1)
    let streamCycle = 1.0 / Double(packetStreams)
    for s in 0..<packetStreams {
        let offset = Double(s) * streamCycle
        let prog = CGFloat((time + offset).truncatingRemainder(dividingBy: 1.0))

        let px = (1 - prog) * (1 - prog) * pStart.x + 2 * (1 - prog) * prog * pCtrl.x + prog * prog * pEnd.x
        let py = (1 - prog) * (1 - prog) * pStart.y + 2 * (1 - prog) * prog * pCtrl.y + prog * prog * pEnd.y

        ctx.saveGState()
        ctx.setFillColor(Brand.pastelYellow)
        ctx.fillEllipse(in: CGRect(x: px - 8, y: py - 8, width: 16, height: 16))
        ctx.setStrokeColor(Brand.ink)
        ctx.setLineWidth(1.8)
        ctx.strokeEllipse(in: CGRect(x: px - 8, y: py - 8, width: 16, height: 16))
        ctx.restoreGState()
    }

    // ==================== DYNAMIC METRIC CARDS (y: 670 to 790) ====================
    let m1Rect = CGRect(x: 90, y: 670, width: 280, height: 110)
    drawOrganicCardTL(ctx, rect: m1Rect, fill: Brand.paper, stroke: Brand.ink, radius: 18, lineWidth: 2.2, progress: 1.0)
    drawTextTL(ctx, text: "TRAFFIC", font: getExcalifont(size: 20), color: Brand.secondary, at: CGPoint(x: 120, y: 690), align: .left)
    drawTextTL(ctx, text: "\(trafficRPS) req/s", font: getMono(size: 32), color: Brand.ink, at: CGPoint(x: 120, y: 730), align: .left)

    let m2Rect = CGRect(x: 400, y: 670, width: 280, height: 110)
    drawOrganicCardTL(ctx, rect: m2Rect, fill: Brand.paper, stroke: Brand.ink, radius: 18, lineWidth: 2.2, progress: 1.0)
    drawTextTL(ctx, text: "CPU UTILIZATION", font: getExcalifont(size: 20), color: Brand.secondary, at: CGPoint(x: 430, y: 690), align: .left)
    let utilColor = utilFrac > 0.85 ? Brand.accent : (utilFrac > 0.55 ? Brand.ink : Brand.ink)
    drawTextTL(ctx, text: "\(Int(utilFrac * 100))%", font: getMono(size: 32), color: utilColor, at: CGPoint(x: 430, y: 730), align: .left)

    let m3Rect = CGRect(x: 710, y: 670, width: 280, height: 110)
    drawOrganicCardTL(ctx, rect: m3Rect, fill: Brand.paper, stroke: Brand.ink, radius: 18, lineWidth: 2.2, progress: 1.0)
    drawTextTL(ctx, text: "AVG LATENCY", font: getExcalifont(size: 20), color: Brand.secondary, at: CGPoint(x: 740, y: 690), align: .left)
    let latColor = latencyMs > 100 ? Brand.accent : Brand.ink
    drawTextTL(ctx, text: "\(latencyMs) ms", font: getMono(size: 32), color: latColor, at: CGPoint(x: 740, y: 730), align: .left)

    // ==================== DYNAMIC HOCKEY-STICK GRAPH (y: 820 to 1280) ====================
    let graphRect = CGRect(x: 90, y: 820, width: 900, height: 420)
    drawHockeyStickGraphTL(ctx, rect: graphRect, currentLoad: utilFrac, curveProgress: 1.0)

    if time >= 7.5 {
        drawTextTL(ctx, text: "Exponential queueing spike!", font: getCaveat(size: 26), color: Brand.accent, at: CGPoint(x: 640, y: 850), align: .left)
    }

    // ==================== TAKEAWAY CONCLUSION (y: 1320 to 1580) ====================
    let cardP = easeOutCubic(CGFloat(clamp(CGFloat((time - 9.0) / 0.6), 0, 1)))
    let cardRect = CGRect(x: 90, y: 1320, width: 900, height: 260)
    if cardP > 0 {
        drawOrganicCardTL(ctx, rect: cardRect, fill: Brand.paper, stroke: Brand.ink, radius: 24, lineWidth: 2.8, progress: cardP)
        if cardP > 0.4 {
            let txtP = (cardP - 0.4) / 0.6
            drawTextTL(ctx, text: "Queueing Principle (M/M/1 Theory):", font: getExcalifont(size: 28), color: Brand.secondary, at: CGPoint(x: 130, y: 1360), align: .left, clipProgress: txtP)
            drawTextTL(ctx, text: "Latency stays flat until ~70% load.", font: getExcalifont(size: 40), color: Brand.ink, at: CGPoint(x: 130, y: 1410), align: .left, clipProgress: txtP)
            drawTextTL(ctx, text: "Above 85%, requests spend 90% in queue.", font: getExcalifont(size: 40), color: Brand.accent, at: CGPoint(x: 130, y: 1465), align: .left, clipProgress: txtP)
        }
    }

    let hlP = easeOutCubic(CGFloat(clamp(CGFloat((time - 9.6) / 0.6), 0, 1)))
    if hlP > 0 {
        drawMarkerHighlightWipeTL(ctx, rect: CGRect(x: 125, y: 1468, width: 780, height: 32), color: Brand.pastelYellow, opacity: 0.70, progress: hlP)
    }

    let footP = easeOutCubic(CGFloat(clamp(CGFloat((time - 10.0) / 0.5), 0, 1)))
    if footP > 0 {
        drawTextTL(ctx, text: "@yourhandle", font: getExcalifont(size: 26), color: Brand.secondary, at: CGPoint(x: 540, y: 1640), align: .center, clipProgress: footP)
    }

    return ctx.makeImage()!
}

// MARK: - Video Exporter with Verified 32BGRA Pipeline
func exportPreview3() {
    registerCustomFonts()

    let exportDir = URL(fileURLWithPath: "/Users/mindshine/Desktop/ritworkspace/test/export")
    let outVideoURL = exportDir.appendingPathComponent("traffic_utilization_latency.mp4")
    try? FileManager.default.removeItem(at: outVideoURL)

    print("Rendering Preview 3: Live Traffic, Server Utilization & Latency (360 frames, 1080x1920 @ 30 FPS)...")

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
        kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
        kCVPixelBufferWidthKey as String: kWidth,
        kCVPixelBufferHeightKey as String: kHeight
    ]

    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: writerInput, sourcePixelBufferAttributes: sourceBufferAttributes)
    writer.add(writerInput)
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)

    let milestones = [
        30: "preview3_frame_030_baseline.png",
        150: "preview3_frame_150_surge.png",
        250: "preview3_frame_250_overload.png",
        350: "preview3_frame_350_final_hold.png"
    ]

    for f in 0..<kTotalFrames {
        autoreleasepool {
            let image = renderTrafficFrame(frame: f)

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

    print("Preview 3 exported successfully to: \(outVideoURL.path)")
}

exportPreview3()
