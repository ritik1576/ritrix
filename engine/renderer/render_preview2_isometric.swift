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
let cosIso: CGFloat = 0.8829 // cos(28 deg)
let sinIso: CGFloat = 0.4695 // sin(28 deg)

func isoPointTL(origin: CGPoint, x: CGFloat, y: CGFloat, z: CGFloat = 0) -> CGPoint {
    let screenX = origin.x + (x - y) * cosIso
    let screenY = origin.y + (x + y) * sinIso - z
    return CGPoint(x: screenX, y: screenY)
}

func drawIsoGridTL(_ ctx: CGContext, origin: CGPoint, rangeX: ClosedRange<Int>, rangeY: ClosedRange<Int>, step: CGFloat) {
    ctx.saveGState()
    ctx.setStrokeColor(Brand.gridLine)
    ctx.setLineWidth(1.2)
    ctx.setLineCap(.round)

    for i in rangeX {
        let pStart = isoPointTL(origin: origin, x: CGFloat(i) * step, y: CGFloat(rangeY.lowerBound) * step)
        let pEnd   = isoPointTL(origin: origin, x: CGFloat(i) * step, y: CGFloat(rangeY.upperBound) * step)
        let path = CGMutablePath()
        path.move(to: pStart)
        path.addLine(to: pEnd)
        ctx.addPath(path)
        ctx.strokePath()
    }
    for j in rangeY {
        let pStart = isoPointTL(origin: origin, x: CGFloat(rangeX.lowerBound) * step, y: CGFloat(j) * step)
        let pEnd   = isoPointTL(origin: origin, x: CGFloat(rangeX.upperBound) * step, y: CGFloat(j) * step)
        let path = CGMutablePath()
        path.move(to: pStart)
        path.addLine(to: pEnd)
        ctx.addPath(path)
        ctx.strokePath()
    }
    ctx.restoreGState()
}

// 2.5D Isometric Platform Slab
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

    // Left face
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

    // Right face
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

    // Top face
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

// 2.5D Client Laptop Device
func drawIsoLaptopTL(_ ctx: CGContext, origin: CGPoint, scale: CGFloat = 1.0, stroke: CGColor = Brand.ink) {
    ctx.saveGState()
    drawIsoPlatformTL(ctx, origin: origin, width: 85 * scale, depth: 70 * scale, height: 8 * scale, fill: Brand.pastelBlue, stroke: stroke)

    let s0 = isoPointTL(origin: origin, x: 0, y: 70 * scale, z: 8 * scale)
    let s1 = isoPointTL(origin: origin, x: 85 * scale, y: 70 * scale, z: 8 * scale)
    let s2 = isoPointTL(origin: origin, x: 85 * scale, y: 75 * scale, z: 75 * scale)
    let s3 = isoPointTL(origin: origin, x: 0, y: 75 * scale, z: 75 * scale)

    let screenPath = CGMutablePath()
    screenPath.move(to: s0)
    screenPath.addLine(to: s1)
    screenPath.addLine(to: s2)
    screenPath.addLine(to: s3)
    screenPath.closeSubpath()

    ctx.setFillColor(Brand.pastelBlue)
    ctx.addPath(screenPath)
    ctx.fillPath()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(2.2)
    ctx.addPath(screenPath)
    ctx.strokePath()

    // Screen display glow
    let is0 = isoPointTL(origin: origin, x: 8 * scale, y: 71 * scale, z: 16 * scale)
    let is1 = isoPointTL(origin: origin, x: 77 * scale, y: 71 * scale, z: 16 * scale)
    let is2 = isoPointTL(origin: origin, x: 77 * scale, y: 75 * scale, z: 68 * scale)
    let is3 = isoPointTL(origin: origin, x: 8 * scale, y: 75 * scale, z: 68 * scale)

    let innerPath = CGMutablePath()
    innerPath.move(to: is0)
    innerPath.addLine(to: is1)
    innerPath.addLine(to: is2)
    innerPath.addLine(to: is3)
    innerPath.closeSubpath()

    ctx.setFillColor(Brand.paper)
    ctx.addPath(innerPath)
    ctx.fillPath()
    ctx.setStrokeColor(stroke.copy(alpha: 0.3)!)
    ctx.setLineWidth(1.2)
    ctx.addPath(innerPath)
    ctx.strokePath()

    ctx.restoreGState()
}

// 2.5D Isometric Server Rack
func drawIsoServerRackTL(_ ctx: CGContext, origin: CGPoint, width: CGFloat, depth: CGFloat, height: CGFloat, fill: CGColor = Brand.pastelYellow, stroke: CGColor = Brand.ink, progress: CGFloat = 1.0, ledPulse: CGFloat = 0.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)
    let curH = height * p

    drawIsoPlatformTL(ctx, origin: origin, width: width, depth: depth, height: curH, fill: fill, stroke: stroke, progress: 1.0)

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

            // Blinking Activity LEDs
            let ledP = isoPointTL(origin: origin, x: width * 0.88, y: depth, z: zSlot)
            let ledColor = (i % 2 == 0 ? Brand.pastelGreen : Brand.pastelBlue)
            let ledAlpha = 0.4 + 0.6 * sin(ledPulse * .pi * 2 + CGFloat(i) * 0.9)
            ctx.setFillColor(ledColor.copy(alpha: ledAlpha)!)
            ctx.fillEllipse(in: CGRect(x: ledP.x - 4, y: ledP.y - 4, width: 8, height: 8))
            ctx.setStrokeColor(Brand.ink)
            ctx.setLineWidth(1.0)
            ctx.strokeEllipse(in: CGRect(x: ledP.x - 4, y: ledP.y - 4, width: 8, height: 8))
        }
        ctx.restoreGState()
    }
}

// 2.5D Isometric Database Cylinder
func drawIsoDatabaseTL(_ ctx: CGContext, center: CGPoint, radiusX: CGFloat, radiusY: CGFloat, height: CGFloat, fill: CGColor = Brand.pastelPink, stroke: CGColor = Brand.ink, progress: CGFloat = 1.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)
    let curH = height * p

    let bCenter = center
    let tCenter = CGPoint(x: center.x, y: center.y - curH)

    ctx.saveGState()
    ctx.setLineWidth(2.4)
    ctx.setStrokeColor(stroke)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    // Cylinder Body
    let body = CGMutablePath()
    body.move(to: CGPoint(x: bCenter.x - radiusX, y: bCenter.y))
    body.addLine(to: CGPoint(x: tCenter.x - radiusX, y: tCenter.y))
    body.addCurve(to: CGPoint(x: tCenter.x + radiusX, y: tCenter.y),
                  control1: CGPoint(x: tCenter.x - radiusX, y: tCenter.y + radiusY * 1.3),
                  control2: CGPoint(x: tCenter.x + radiusX, y: tCenter.y + radiusY * 1.3))
    body.addLine(to: CGPoint(x: bCenter.x + radiusX, y: bCenter.y))
    body.addCurve(to: CGPoint(x: bCenter.x - radiusX, y: bCenter.y),
                  control1: CGPoint(x: bCenter.x + radiusX, y: bCenter.y + radiusY * 1.3),
                  control2: CGPoint(x: bCenter.x - radiusX, y: bCenter.y + radiusY * 1.3))
    body.closeSubpath()

    ctx.setFillColor(shadeColor(fill, factor: 0.80))
    ctx.addPath(body)
    ctx.fillPath()
    ctx.addPath(body)
    ctx.strokePath()

    // Internal disc layers
    if p > 0.5 {
        let disks = 3
        for i in 1..<disks {
            let diskY = bCenter.y - curH * (CGFloat(i) / CGFloat(disks))
            let diskArc = CGMutablePath()
            diskArc.move(to: CGPoint(x: bCenter.x - radiusX, y: diskY))
            diskArc.addCurve(to: CGPoint(x: bCenter.x + radiusX, y: diskY),
                             control1: CGPoint(x: bCenter.x - radiusX, y: diskY + radiusY * 1.3),
                             control2: CGPoint(x: bCenter.x + radiusX, y: diskY + radiusY * 1.3))
            ctx.setStrokeColor(stroke.copy(alpha: 0.5)!)
            ctx.setLineWidth(1.8)
            ctx.addPath(diskArc)
            ctx.strokePath()
        }
    }

    // Top Ellipse Face
    let topFace = CGMutablePath()
    topFace.addEllipse(in: CGRect(x: tCenter.x - radiusX, y: tCenter.y - radiusY, width: radiusX * 2, height: radiusY * 2))
    ctx.setFillColor(fill)
    ctx.addPath(topFace)
    ctx.fillPath()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(2.4)
    ctx.addPath(topFace)
    ctx.strokePath()

    ctx.restoreGState()
}

// 2.5D Data Packet Gliding Along a Trajectory
func drawIsoPacketTL(_ ctx: CGContext, from p1: CGPoint, to p2: CGPoint, ctrl: CGPoint, progress: CGFloat, fill: CGColor, label: String = "") {
    if progress <= 0 || progress >= 1.0 { return }
    let t = progress
    let px = (1 - t) * (1 - t) * p1.x + 2 * (1 - t) * t * ctrl.x + t * t * p2.x
    let py = (1 - t) * (1 - t) * p1.y + 2 * (1 - t) * t * ctrl.y + t * t * p2.y

    ctx.saveGState()
    // Soft shadow
    ctx.setFillColor(Brand.ink.copy(alpha: 0.15)!)
    ctx.fillEllipse(in: CGRect(x: px - 11, y: py + 2, width: 22, height: 12))

    // Packet body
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

// MARK: - Frame Renderer for Preview 2 (Isometric Architecture & Packets)
func renderIsometricFrame(frame: Int) -> CGImage {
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

    let time = Double(frame) / Double(kFPS) // 0.0 to 10.0s

    // 1. Warm Paper Canvas
    ctx.setFillColor(Brand.paper)
    ctx.fill(CGRect(x: 0, y: 0, width: kWidth, height: kHeight))

    // 2. Subtle Isometric Grid
    let gridOrigin = CGPoint(x: 540, y: 880)
    drawIsoGridTL(ctx, origin: gridOrigin, rangeX: -6...6, rangeY: -6...6, step: 80)

    // ==================== HEADER (Established at 0.0s) ====================
    let headProg = easeOutCubic(CGFloat(clamp(CGFloat(time / 0.4), 0, 1)))

    // Badge (y: 130)
    drawOrganicCardTL(ctx, rect: CGRect(x: 90, y: 130, width: 330, height: 46), fill: Brand.pastelYellow, stroke: Brand.ink, radius: 23, lineWidth: 2.2, progress: 1.0)
    drawTextTL(ctx, text: "SYSTEM DESIGN / ISOMETRIC", font: getExcalifont(size: 21), color: Brand.ink, at: CGPoint(x: 255, y: 142), align: .center)

    // Headline (y: 200)
    drawTextTL(ctx, text: "Request-Response Flow", font: getExcalifont(size: 64), color: Brand.ink, at: CGPoint(x: 90, y: 200), align: .left)
    drawAccentUnderlineTL(ctx, x1: 90, y1: 275, x2: 760, y2: 275, stroke: Brand.accent, lineWidth: 4.6, sag: 3.5, progress: headProg)

    // Subtitle (y: 300)
    drawTextTL(ctx, text: "Isometric 2.5D architecture with animated data packets", font: getExcalifont(size: 28), color: Brand.secondary, at: CGPoint(x: 92, y: 300), align: .left)

    // ==================== 2.5D OBJECTS (Fully established by 0.8s) ====================
    let clientIsoOrigin = CGPoint(x: 220, y: 780)
    let appServerIsoOrigin = CGPoint(x: 540, y: 640)
    let dbCenter = CGPoint(x: 840, y: 980)

    let sceneAppear = easeOutCubic(CGFloat(clamp(CGFloat(time / 0.7), 0, 1)))

    // 1. Client Platform & Laptop
    drawIsoPlatformTL(ctx, origin: clientIsoOrigin, width: 220, depth: 160, height: 28, fill: Brand.pastelBlue, stroke: Brand.ink, progress: sceneAppear)
    drawIsoLaptopTL(ctx, origin: CGPoint(x: clientIsoOrigin.x + 35, y: clientIsoOrigin.y + 10), scale: 0.95, stroke: Brand.ink)
    drawTextTL(ctx, text: "Clients", font: getExcalifont(size: 32), color: Brand.ink, at: CGPoint(x: 210, y: 880), align: .center)
    drawTextTL(ctx, text: "Web & Mobile Users", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 210, y: 920), align: .center)

    // 2. App Server Rack
    let pulseVal = CGFloat(time * 3.0)
    drawIsoServerRackTL(ctx, origin: appServerIsoOrigin, width: 140, depth: 140, height: 180, fill: Brand.pastelYellow, stroke: Brand.ink, progress: sceneAppear, ledPulse: pulseVal)
    drawTextTL(ctx, text: "App Server", font: getExcalifont(size: 32), color: Brand.ink, at: CGPoint(x: 540, y: 520), align: .center)
    drawTextTL(ctx, text: "Node.js API Gateway", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 540, y: 560), align: .center)

    // 3. Database Cylinder
    drawIsoDatabaseTL(ctx, center: dbCenter, radiusX: 110, radiusY: 48, height: 130, fill: Brand.pastelPink, stroke: Brand.ink, progress: sceneAppear)
    drawTextTL(ctx, text: "PostgreSQL", font: getExcalifont(size: 32), color: Brand.ink, at: CGPoint(x: 840, y: 1070), align: .center)
    drawTextTL(ctx, text: "Persistent Storage", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 840, y: 1110), align: .center)

    // ==================== CONNECTORS & PATHWAYS ====================
    let pClientOut = CGPoint(x: 290, y: 770)
    let pServerIn1 = CGPoint(x: 470, y: 670)
    let ctrl1      = CGPoint(x: 360, y: 670)

    let pServerOut2 = CGPoint(x: 620, y: 740)
    let pDbIn       = CGPoint(x: 770, y: 890)
    let ctrl2       = CGPoint(x: 720, y: 780)

    let pDbOut      = CGPoint(x: 750, y: 920)
    let pServerIn3  = CGPoint(x: 590, y: 780)
    let ctrl3       = CGPoint(x: 650, y: 890)

    let pServerOut4 = CGPoint(x: 460, y: 710)
    let pClientIn   = CGPoint(x: 280, y: 820)
    let ctrl4       = CGPoint(x: 350, y: 810)

    // Draw static connection tracks
    ctx.saveGState()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.6)
    ctx.setLineCap(.round)

    // Path 1
    let path1 = CGMutablePath()
    path1.move(to: pClientOut)
    path1.addQuadCurve(to: pServerIn1, control: ctrl1)
    ctx.addPath(path1)
    ctx.strokePath()
    drawTextTL(ctx, text: "1. HTTP GET", font: getCaveat(size: 22), color: Brand.ink, at: CGPoint(x: 330, y: 660), align: .center)

    // Path 2
    let path2 = CGMutablePath()
    path2.move(to: pServerOut2)
    path2.addQuadCurve(to: pDbIn, control: ctrl2)
    ctx.addPath(path2)
    ctx.strokePath()
    drawTextTL(ctx, text: "2. SQL Query", font: getCaveat(size: 22), color: Brand.ink, at: CGPoint(x: 740, y: 780), align: .left)

    // Path 3 (dashed)
    ctx.setLineDash(phase: 0, lengths: [8, 5])
    let path3 = CGMutablePath()
    path3.move(to: pDbOut)
    path3.addQuadCurve(to: pServerIn3, control: ctrl3)
    ctx.addPath(path3)
    ctx.strokePath()
    drawTextTL(ctx, text: "3. Rows", font: getCaveat(size: 22), color: Brand.secondary, at: CGPoint(x: 670, y: 910), align: .center)

    // Path 4 (dashed)
    let path4 = CGMutablePath()
    path4.move(to: pServerOut4)
    path4.addQuadCurve(to: pClientIn, control: ctrl4)
    ctx.addPath(path4)
    ctx.strokePath()
    drawTextTL(ctx, text: "4. JSON 200", font: getCaveat(size: 22), color: Brand.accent, at: CGPoint(x: 350, y: 830), align: .center)
    ctx.restoreGState()

    // ==================== CONTINUOUS FLOWING PACKETS (1.0s to 10.0s) ====================
    if time >= 1.0 {
        let cycleDuration = 2.8
        let cycleTime = (time - 1.0).truncatingRemainder(dividingBy: cycleDuration)

        // Packet 1: Client -> App Server (Blue)
        let t1 = CGFloat(cycleTime / 0.7)
        if t1 >= 0 && t1 <= 1.0 {
            drawIsoPacketTL(ctx, from: pClientOut, to: pServerIn1, ctrl: ctrl1, progress: t1, fill: Brand.pastelBlue, label: "REQ")
        }

        // Packet 2: App Server -> DB (Yellow)
        let t2 = CGFloat((cycleTime - 0.6) / 0.7)
        if t2 >= 0 && t2 <= 1.0 {
            drawIsoPacketTL(ctx, from: pServerOut2, to: pDbIn, ctrl: ctrl2, progress: t2, fill: Brand.pastelYellow, label: "SQL")
        }

        // Packet 3: DB -> App Server (Pink)
        let t3 = CGFloat((cycleTime - 1.3) / 0.7)
        if t3 >= 0 && t3 <= 1.0 {
            drawIsoPacketTL(ctx, from: pDbOut, to: pServerIn3, ctrl: ctrl3, progress: t3, fill: Brand.pastelPink, label: "DATA")
        }

        // Packet 4: App Server -> Client (Green)
        let t4 = CGFloat((cycleTime - 2.0) / 0.7)
        if t4 >= 0 && t4 <= 1.0 {
            drawIsoPacketTL(ctx, from: pServerOut4, to: pClientIn, ctrl: ctrl4, progress: t4, fill: Brand.pastelGreen, label: "200")
        }
    }

    // ==================== TAKEAWAY CONCLUSION (7.5s to 10.0s) ====================
    let cardP = easeOutCubic(CGFloat(clamp(CGFloat((time - 7.5) / 0.6), 0, 1)))
    let cardRect = CGRect(x: 90, y: 1360, width: 900, height: 260)
    if cardP > 0 {
        drawOrganicCardTL(ctx, rect: cardRect, fill: Brand.paper, stroke: Brand.ink, radius: 24, lineWidth: 2.8, progress: cardP)
        if cardP > 0.4 {
            let txtP = (cardP - 0.4) / 0.6
            drawTextTL(ctx, text: "Decoupled 2.5D Architecture:", font: getExcalifont(size: 28), color: Brand.secondary, at: CGPoint(x: 130, y: 1400), align: .left, clipProgress: txtP)
            drawTextTL(ctx, text: "Clients send async requests.", font: getExcalifont(size: 40), color: Brand.ink, at: CGPoint(x: 130, y: 1450), align: .left, clipProgress: txtP)
            drawTextTL(ctx, text: "Servers orchestrate data persistence.", font: getExcalifont(size: 40), color: Brand.accent, at: CGPoint(x: 130, y: 1505), align: .left, clipProgress: txtP)
        }
    }

    let hlP = easeOutCubic(CGFloat(clamp(CGFloat((time - 8.1) / 0.6), 0, 1)))
    if hlP > 0 {
        drawMarkerHighlightWipeTL(ctx, rect: CGRect(x: 125, y: 1508, width: 720, height: 32), color: Brand.pastelYellow, opacity: 0.70, progress: hlP)
    }

    let footP = easeOutCubic(CGFloat(clamp(CGFloat((time - 8.6) / 0.5), 0, 1)))
    if footP > 0 {
        drawTextTL(ctx, text: "@yourhandle", font: getExcalifont(size: 26), color: Brand.secondary, at: CGPoint(x: 540, y: 1680), align: .center, clipProgress: footP)
    }

    return ctx.makeImage()!
}

// MARK: - Video Exporter with Verified 32BGRA Pipeline
func exportPreview2() {
    registerCustomFonts()

    let exportDir = URL(fileURLWithPath: "/Users/mindshine/Desktop/ritworkspace/test/export")
    let outVideoURL = exportDir.appendingPathComponent("isometric_architecture_packets.mp4")
    try? FileManager.default.removeItem(at: outVideoURL)

    print("Rendering Preview 2: Isometric Architecture & Packets (300 frames, 1080x1920 @ 30 FPS)...")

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
        30: "preview2_frame_030_established.png",
        90: "preview2_frame_090_active_packets.png",
        180: "preview2_frame_180_db_response.png",
        280: "preview2_frame_280_final_hold.png"
    ]

    for f in 0..<kTotalFrames {
        autoreleasepool {
            let image = renderIsometricFrame(frame: f)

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

    print("Preview 2 exported successfully to: \(outVideoURL.path)")
}

exportPreview2()
