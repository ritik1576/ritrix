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
    static let gridLine = CGColor(red: 0.471, green: 0.471, blue: 0.447, alpha: 0.10)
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

// MARK: - Math & Easing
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

// Color tint helper
func shadeColor(_ base: CGColor, factor: CGFloat) -> CGColor {
    guard let comps = base.components, comps.count >= 3 else { return base }
    let r = max(0, min(1, comps[0] * factor))
    let g = max(0, min(1, comps[1] * factor))
    let b = max(0, min(1, comps[2] * factor))
    let a = comps.count >= 4 ? comps[3] : 1.0
    return CGColor(red: r, green: g, blue: b, alpha: a)
}

// MARK: - Typography & Drawing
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

// Organic Card Container
func drawOrganicCard(_ ctx: CGContext, rect: CGRect, fill: CGColor, stroke: CGColor, radius: CGFloat = 20, lineWidth: CGFloat = 2.8, progress: CGFloat = 1.0) {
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
    if p > 0.3 {
        let fillAlpha = (p - 0.3) / 0.7 * 0.94
        ctx.setFillColor(fill.copy(alpha: fillAlpha)!)
        ctx.addPath(path)
        ctx.fillPath()
    }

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

// MARK: - Isometric Geometry Helpers
// 28-degree orthographic projection
let cosIso: CGFloat = 0.8829 // cos(28 deg)
let sinIso: CGFloat = 0.4695 // sin(28 deg)

func isoPoint(origin: CGPoint, x: CGFloat, y: CGFloat, z: CGFloat = 0) -> CGPoint {
    let screenX = origin.x + (x - y) * cosIso
    let screenY = origin.y + (x + y) * sinIso - z
    return CGPoint(x: screenX, y: screenY)
}

// Subtle Isometric Grid in background
func drawIsoGrid(_ ctx: CGContext, origin: CGPoint, rangeX: ClosedRange<Int>, rangeY: ClosedRange<Int>, step: CGFloat) {
    ctx.saveGState()
    ctx.setStrokeColor(Brand.gridLine)
    ctx.setLineWidth(1.0)
    ctx.setLineCap(.round)

    for i in rangeX {
        let pStart = isoPoint(origin: origin, x: CGFloat(i) * step, y: CGFloat(rangeY.lowerBound) * step)
        let pEnd = isoPoint(origin: origin, x: CGFloat(i) * step, y: CGFloat(rangeY.upperBound) * step)
        let path = CGMutablePath()
        path.move(to: pStart)
        path.addLine(to: pEnd)
        ctx.addPath(path)
        ctx.strokePath()
    }
    for j in rangeY {
        let pStart = isoPoint(origin: origin, x: CGFloat(rangeX.lowerBound) * step, y: CGFloat(j) * step)
        let pEnd = isoPoint(origin: origin, x: CGFloat(rangeX.upperBound) * step, y: CGFloat(j) * step)
        let path = CGMutablePath()
        path.move(to: pStart)
        path.addLine(to: pEnd)
        ctx.addPath(path)
        ctx.strokePath()
    }
    ctx.restoreGState()
}

// 2.5D Isometric Platform Slab
func drawIsoPlatform(_ ctx: CGContext, origin: CGPoint, width: CGFloat, depth: CGFloat, height: CGFloat, fill: CGColor, stroke: CGColor = Brand.ink, progress: CGFloat = 1.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)

    // Vertices
    let t0 = isoPoint(origin: origin, x: 0, y: 0, z: height * p)
    let t1 = isoPoint(origin: origin, x: width, y: 0, z: height * p)
    let t2 = isoPoint(origin: origin, x: width, y: depth, z: height * p)
    let t3 = isoPoint(origin: origin, x: 0, y: depth, z: height * p)

    let b0 = isoPoint(origin: origin, x: 0, y: 0, z: 0)
    let b1 = isoPoint(origin: origin, x: width, y: 0, z: 0)
    let b2 = isoPoint(origin: origin, x: width, y: depth, z: 0)
    let b3 = isoPoint(origin: origin, x: 0, y: depth, z: 0)

    ctx.saveGState()
    ctx.setLineWidth(2.4)
    ctx.setStrokeColor(stroke)
    ctx.setLineJoin(.round)
    ctx.setLineCap(.round)

    // Left face (0 -> depth)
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

    // Right face (0 -> width)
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

// 2.5D Isometric Server Rack
func drawIsoServerRack(_ ctx: CGContext, origin: CGPoint, width: CGFloat, depth: CGFloat, height: CGFloat, fill: CGColor = Brand.pastelYellow, stroke: CGColor = Brand.ink, progress: CGFloat = 1.0, ledPulse: CGFloat = 0.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)
    let curH = height * p

    // Base cuboid
    drawIsoPlatform(ctx, origin: origin, width: width, depth: depth, height: curH, fill: fill, stroke: stroke, progress: 1.0)

    if p > 0.7 {
        // Draw server rack slots and LED indicators on the front-right face
        let slots = 4
        let slotSpacing = curH / CGFloat(slots + 1)

        ctx.saveGState()
        for i in 1...slots {
            let zSlot = slotSpacing * CGFloat(i)
            let s1 = isoPoint(origin: origin, x: width * 0.1, y: depth, z: zSlot)
            let s2 = isoPoint(origin: origin, x: width * 0.85, y: depth, z: zSlot)

            let slotPath = CGMutablePath()
            slotPath.move(to: s1)
            slotPath.addLine(to: s2)
            ctx.setStrokeColor(stroke.copy(alpha: 0.4)!)
            ctx.setLineWidth(2.0)
            ctx.addPath(slotPath)
            ctx.strokePath()

            // LED Activity lights
            let ledP = isoPoint(origin: origin, x: width * 0.90, y: depth, z: zSlot)
            let ledColor = (i % 2 == 0 ? Brand.pastelGreen : Brand.pastelBlue)
            let ledAlpha = 0.5 + 0.5 * sin(ledPulse * .pi * 2 + CGFloat(i) * 0.8)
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
func drawIsoDatabase(_ ctx: CGContext, center: CGPoint, radiusX: CGFloat, radiusY: CGFloat, height: CGFloat, fill: CGColor = Brand.pastelPink, stroke: CGColor = Brand.ink, progress: CGFloat = 1.0) {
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

    // Cylinder body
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

    // Internal disk strata lines
    if p > 0.6 {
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

// 2.5D Client Device (Laptop)
func drawIsoLaptop(_ ctx: CGContext, origin: CGPoint, scale: CGFloat = 1.0, stroke: CGColor = Brand.ink) {
    ctx.saveGState()
    // Base keyboard slab
    drawIsoPlatform(ctx, origin: origin, width: 90 * scale, depth: 75 * scale, height: 8 * scale, fill: Brand.pastelBlue, stroke: stroke)

    // Upright screen
    let s0 = isoPoint(origin: origin, x: 0, y: 75 * scale, z: 8 * scale)
    let s1 = isoPoint(origin: origin, x: 90 * scale, y: 75 * scale, z: 8 * scale)
    let s2 = isoPoint(origin: origin, x: 90 * scale, y: 80 * scale, z: 75 * scale)
    let s3 = isoPoint(origin: origin, x: 0, y: 80 * scale, z: 75 * scale)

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

    // Inner screen glow
    let is0 = isoPoint(origin: origin, x: 8 * scale, y: 76 * scale, z: 16 * scale)
    let is1 = isoPoint(origin: origin, x: 82 * scale, y: 76 * scale, z: 16 * scale)
    let is2 = isoPoint(origin: origin, x: 82 * scale, y: 80 * scale, z: 68 * scale)
    let is3 = isoPoint(origin: origin, x: 8 * scale, y: 80 * scale, z: 68 * scale)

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

// 2.5D Connector Path with Sketched Hand-Drawn Curve
func drawIsoConnector(_ ctx: CGContext, from p1: CGPoint, to p2: CGPoint, ctrl: CGPoint, stroke: CGColor = Brand.ink, lineWidth: CGFloat = 2.6, dashed: Bool = false, progress: CGFloat = 1.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)

    let t = p
    let curX = (1 - t) * (1 - t) * p1.x + 2 * (1 - t) * t * ctrl.x + t * t * p2.x
    let curY = (1 - t) * (1 - t) * p1.y + 2 * (1 - t) * t * ctrl.y + t * t * p2.y
    let curCtrlX = (1 - t) * p1.x + t * ctrl.x
    let curCtrlY = (1 - t) * p1.y + t * ctrl.y

    ctx.saveGState()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(lineWidth)
    ctx.setLineCap(.round)
    if dashed { ctx.setLineDash(phase: 0, lengths: [8, 5]) }

    let path = CGMutablePath()
    path.move(to: p1)
    path.addQuadCurve(to: CGPoint(x: curX, y: curY), control: CGPoint(x: curCtrlX, y: curCtrlY))
    ctx.addPath(path)
    ctx.strokePath()

    if p > 0.85 {
        let headScale = (p - 0.85) / 0.15
        let tangentX = 2 * (1 - t) * (ctrl.x - p1.x) + 2 * t * (p2.x - ctrl.x)
        let tangentY = 2 * (1 - t) * (ctrl.y - p1.y) + 2 * t * (p2.y - ctrl.y)
        let angle = atan2(tangentY, tangentX)
        let headLen: CGFloat = 16.0 * headScale
        let a1 = angle - .pi * 0.82
        let a2 = angle + .pi * 0.82

        let headPath = CGMutablePath()
        headPath.move(to: CGPoint(x: curX + cos(a1) * headLen, y: curY + sin(a1) * headLen))
        headPath.addLine(to: CGPoint(x: curX, y: curY))
        headPath.addLine(to: CGPoint(x: curX + cos(a2) * headLen, y: curY + sin(a2) * headLen))
        ctx.setLineDash(phase: 0, lengths: [])
        ctx.addPath(headPath)
        ctx.strokePath()
    }
    ctx.restoreGState()
}

// Animated 2.5D Data Packet Gliding Along a Quadratic Bezier Path
func drawDataPacket(_ ctx: CGContext, from p1: CGPoint, to p2: CGPoint, ctrl: CGPoint, progress: CGFloat, fill: CGColor, label: String = "") {
    if progress <= 0 || progress >= 1.0 { return }
    let t = progress
    let px = (1 - t) * (1 - t) * p1.x + 2 * (1 - t) * t * ctrl.x + t * t * p2.x
    let py = (1 - t) * (1 - t) * p1.y + 2 * (1 - t) * t * ctrl.y + t * t * p2.y

    ctx.saveGState()
    // Soft shadow
    ctx.setFillColor(Brand.ink.copy(alpha: 0.15)!)
    ctx.fillEllipse(in: CGRect(x: px - 11, y: py - 7, width: 22, height: 14))

    // Packet body
    ctx.setFillColor(fill)
    ctx.fillEllipse(in: CGRect(x: px - 10, y: py - 12, width: 20, height: 20))
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.0)
    ctx.strokeEllipse(in: CGRect(x: px - 10, y: py - 12, width: 20, height: 20))

    if !label.isEmpty {
        drawText(ctx, text: label, font: getMono(size: 14), color: Brand.ink, at: CGPoint(x: px, y: py - 26), align: .center)
    }
    ctx.restoreGState()
}

// MARK: - Frame Renderer for Preview 2 (Isometric Architecture & Packets)
func renderPacketsFrame(frame: Int) -> CGImage {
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

    // 2. Subtle Isometric Grid
    let gridOrigin = CGPoint(x: 540, y: 920)
    drawIsoGrid(ctx, origin: gridOrigin, rangeX: -6...6, rangeY: -6...6, step: 80)

    // ==================== PHASE 1: HEADER & TITLE (0.0 to 1.6s) ====================
    let badgeP = easeOutCubic(CGFloat(clamp(CGFloat((time - 0.2) / 0.5), 0, 1)))
    if badgeP > 0 {
        drawOrganicCard(ctx, rect: CGRect(x: 90, y: 120, width: 320, height: 48), fill: Brand.pastelYellow, stroke: Brand.ink, radius: 24, lineWidth: 2.4, progress: badgeP)
        if badgeP > 0.6 {
            drawText(ctx, text: "SYSTEM DESIGN / ISOMETRIC", font: getExcalifont(size: 22), color: Brand.ink, at: CGPoint(x: 250, y: 132), align: .center, clipProgress: (badgeP - 0.6) / 0.4)
        }
    }

    let headP = easeOutCubic(CGFloat(clamp(CGFloat((time - 0.6) / 0.7), 0, 1)))
    if headP > 0 {
        drawText(ctx, text: "Request-Response Flow", font: getExcalifont(size: 64), color: Brand.ink, at: CGPoint(x: 90, y: 200), align: .left, clipProgress: headP)
    }

    let ulP = easeOutCubic(CGFloat(clamp(CGFloat((time - 1.1) / 0.5), 0, 1)))
    if ulP > 0 {
        drawAccentUnderline(ctx, x1: 90, y1: 275, x2: 760, y2: 275, stroke: Brand.accent, lineWidth: 4.6, sag: 3.5, progress: ulP)
    }

    let subP = easeOutCubic(CGFloat(clamp(CGFloat((time - 1.3) / 0.5), 0, 1)))
    if subP > 0 {
        drawText(ctx, text: "Isometric 2.5D architecture with animated data packets", font: getExcalifont(size: 28), color: Brand.secondary, at: CGPoint(x: 92, y: 300), align: .left, clipProgress: subP)
    }

    // ==================== NODE POSITIONS (Spatial Layout) ====================
    // Left: Client Device Platform (x: -320, y: -40)
    let clientIsoOrigin = CGPoint(x: 230, y: 840)
    // Center: App Server Rack (x: 480, y: 740)
    let appServerIsoOrigin = CGPoint(x: 540, y: 680)
    // Right: Database Cylinder (x: 820, y: 980)
    let dbCenter = CGPoint(x: 840, y: 1040)

    // ==================== PHASE 2: CLIENT PLATFORM REVEAL (1.5 to 3.0s) ====================
    let clientAppear = easeOutCubic(CGFloat(clamp(CGFloat((time - 1.5) / 0.8), 0, 1)))
    if clientAppear > 0 {
        drawIsoPlatform(ctx, origin: clientIsoOrigin, width: 220, depth: 160, height: 28, fill: Brand.pastelBlue, stroke: Brand.ink, progress: clientAppear)
        drawIsoLaptop(ctx, origin: CGPoint(x: clientIsoOrigin.x + 40, y: clientIsoOrigin.y + 10), scale: 0.9, stroke: Brand.ink)

        if clientAppear > 0.6 {
            let txtP = (clientAppear - 0.6) / 0.4
            drawText(ctx, text: "Clients", font: getExcalifont(size: 32), color: Brand.ink, at: CGPoint(x: 200, y: 960), align: .center, clipProgress: txtP)
            drawText(ctx, text: "Web & Mobile Users", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 200, y: 1000), align: .center, clipProgress: txtP)
        }
    }

    // ==================== PHASE 3: APP SERVER REVEAL (2.5 to 4.2s) ====================
    let serverAppear = easeOutCubic(CGFloat(clamp(CGFloat((time - 2.5) / 0.8), 0, 1)))
    if serverAppear > 0 {
        let pulseVal = CGFloat(time * 3.0)
        drawIsoServerRack(ctx, origin: appServerIsoOrigin, width: 140, depth: 140, height: 180, fill: Brand.pastelYellow, stroke: Brand.ink, progress: serverAppear, ledPulse: pulseVal)

        if serverAppear > 0.6 {
            let txtP = (serverAppear - 0.6) / 0.4
            drawText(ctx, text: "App Server", font: getExcalifont(size: 32), color: Brand.ink, at: CGPoint(x: 540, y: 550), align: .center, clipProgress: txtP)
            drawText(ctx, text: "Node.js API Gateway", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 540, y: 590), align: .center, clipProgress: txtP)
        }
    }

    // ==================== PHASE 4: DATABASE REVEAL (3.5 to 5.2s) ====================
    let dbAppear = easeOutCubic(CGFloat(clamp(CGFloat((time - 3.5) / 0.8), 0, 1)))
    if dbAppear > 0 {
        drawIsoDatabase(ctx, center: dbCenter, radiusX: 110, radiusY: 48, height: 130, fill: Brand.pastelPink, stroke: Brand.ink, progress: dbAppear)

        if dbAppear > 0.6 {
            let txtP = (dbAppear - 0.6) / 0.4
            drawText(ctx, text: "PostgreSQL", font: getExcalifont(size: 32), color: Brand.ink, at: CGPoint(x: 840, y: 1140), align: .center, clipProgress: txtP)
            drawText(ctx, text: "Persistent Storage", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 840, y: 1180), align: .center, clipProgress: txtP)
        }
    }

    // ==================== PHASE 5: CONNECTORS (4.5 to 6.2s) ====================
    // Connection 1: Client -> App Server (Request path, upper curve)
    let pClientOut = CGPoint(x: 280, y: 830)
    let pServerIn1 = CGPoint(x: 470, y: 720)
    let ctrl1 = CGPoint(x: 350, y: 720)

    let conn1P = easeOutCubic(CGFloat(clamp(CGFloat((time - 4.5) / 0.6), 0, 1)))
    if conn1P > 0 {
        drawIsoConnector(ctx, from: pClientOut, to: pServerIn1, ctrl: ctrl1, stroke: Brand.ink, lineWidth: 2.8, progress: conn1P)
        if conn1P > 0.5 {
            drawText(ctx, text: "1. HTTP Request", font: getCaveat(size: 24), color: Brand.ink, at: CGPoint(x: 330, y: 710), align: .center, clipProgress: (conn1P - 0.5) / 0.5)
        }
    }

    // Connection 2: App Server -> Database (Query path, right curve)
    let pServerOut2 = CGPoint(x: 610, y: 790)
    let pDbIn = CGPoint(x: 770, y: 940)
    let ctrl2 = CGPoint(x: 710, y: 830)

    let conn2P = easeOutCubic(CGFloat(clamp(CGFloat((time - 5.0) / 0.6), 0, 1)))
    if conn2P > 0 {
        drawIsoConnector(ctx, from: pServerOut2, to: pDbIn, ctrl: ctrl2, stroke: Brand.ink, lineWidth: 2.8, progress: conn2P)
        if conn2P > 0.5 {
            drawText(ctx, text: "2. SQL Query", font: getCaveat(size: 24), color: Brand.ink, at: CGPoint(x: 740, y: 830), align: .left, clipProgress: (conn2P - 0.5) / 0.5)
        }
    }

    // Connection 3: Database -> App Server (Data return, dashed lower curve)
    let pDbOut = CGPoint(x: 750, y: 970)
    let pServerIn3 = CGPoint(x: 580, y: 830)
    let ctrl3 = CGPoint(x: 640, y: 940)

    let conn3P = easeOutCubic(CGFloat(clamp(CGFloat((time - 5.5) / 0.6), 0, 1)))
    if conn3P > 0 {
        drawIsoConnector(ctx, from: pDbOut, to: pServerIn3, ctrl: ctrl3, stroke: Brand.ink, lineWidth: 2.6, dashed: true, progress: conn3P)
        if conn3P > 0.5 {
            drawText(ctx, text: "3. Rows / Result", font: getCaveat(size: 24), color: Brand.secondary, at: CGPoint(x: 670, y: 970), align: .center, clipProgress: (conn3P - 0.5) / 0.5)
        }
    }

    // Connection 4: App Server -> Client (Response return, lower curve)
    let pServerOut4 = CGPoint(x: 460, y: 760)
    let pClientIn = CGPoint(x: 270, y: 880)
    let ctrl4 = CGPoint(x: 340, y: 860)

    let conn4P = easeOutCubic(CGFloat(clamp(CGFloat((time - 6.0) / 0.6), 0, 1)))
    if conn4P > 0 {
        drawIsoConnector(ctx, from: pServerOut4, to: pClientIn, ctrl: ctrl4, stroke: Brand.ink, lineWidth: 2.6, dashed: true, progress: conn4P)
        if conn4P > 0.5 {
            drawText(ctx, text: "4. JSON 200 OK", font: getCaveat(size: 24), color: Brand.accent, at: CGPoint(x: 350, y: 885), align: .center, clipProgress: (conn4P - 0.5) / 0.5)
        }
    }

    // ==================== PHASE 6: CONTINUOUS PACKET GLIDE (6.2 to 10.0s) ====================
    if time >= 6.2 {
        let cycleDuration = 3.2
        let cycleTime = (time - 6.2).truncatingRemainder(dividingBy: cycleDuration)

        // Packet 1: Request (Blue, 0.0 to 0.8 in cycle)
        let t1 = CGFloat(cycleTime / 0.8)
        if t1 >= 0 && t1 <= 1.0 {
            drawDataPacket(ctx, from: pClientOut, to: pServerIn1, ctrl: ctrl1, progress: t1, fill: Brand.pastelBlue, label: "GET")
        }

        // Packet 2: Query (Yellow, 0.7 to 1.5 in cycle)
        let t2 = CGFloat((cycleTime - 0.7) / 0.8)
        if t2 >= 0 && t2 <= 1.0 {
            drawDataPacket(ctx, from: pServerOut2, to: pDbIn, ctrl: ctrl2, progress: t2, fill: Brand.pastelYellow, label: "SQL")
        }

        // Packet 3: DB Result (Pink, 1.4 to 2.2 in cycle)
        let t3 = CGFloat((cycleTime - 1.4) / 0.8)
        if t3 >= 0 && t3 <= 1.0 {
            drawDataPacket(ctx, from: pDbOut, to: pServerIn3, ctrl: ctrl3, progress: t3, fill: Brand.pastelPink, label: "DATA")
        }

        // Packet 4: Response (Green, 2.1 to 2.9 in cycle)
        let t4 = CGFloat((cycleTime - 2.1) / 0.8)
        if t4 >= 0 && t4 <= 1.0 {
            drawDataPacket(ctx, from: pServerOut4, to: pClientIn, ctrl: ctrl4, progress: t4, fill: Brand.pastelGreen, label: "200")
        }
    }

    // ==================== PHASE 7: TAKEAWAY CONCLUSION (7.5 to 10.0s) ====================
    let cardP = easeOutCubic(CGFloat(clamp(CGFloat((time - 7.5) / 0.7), 0, 1)))
    let cardRect = CGRect(x: 90, y: 1380, width: 900, height: 260)
    if cardP > 0 {
        drawOrganicCard(ctx, rect: cardRect, fill: Brand.paper, stroke: Brand.ink, radius: 24, lineWidth: 2.8, progress: cardP)
        if cardP > 0.5 {
            let txtP = (cardP - 0.5) / 0.5
            drawText(ctx, text: "Decoupled 2.5D Architecture:", font: getExcalifont(size: 28), color: Brand.secondary, at: CGPoint(x: 130, y: 1420), align: .left, clipProgress: txtP)
            drawText(ctx, text: "Clients send async requests.", font: getExcalifont(size: 40), color: Brand.ink, at: CGPoint(x: 130, y: 1470), align: .left, clipProgress: txtP)
            drawText(ctx, text: "Servers orchestrate data persistence.", font: getExcalifont(size: 40), color: Brand.accent, at: CGPoint(x: 130, y: 1525), align: .left, clipProgress: txtP)
        }
    }

    let hlP = easeOutCubic(CGFloat(clamp(CGFloat((time - 8.2) / 0.6), 0, 1)))
    if hlP > 0 {
        drawMarkerHighlightWipe(ctx, rect: CGRect(x: 125, y: 1528, width: 720, height: 32), color: Brand.pastelYellow, opacity: 0.70, progress: hlP)
    }

    let footP = easeOutCubic(CGFloat(clamp(CGFloat((time - 8.8) / 0.5), 0, 1)))
    if footP > 0 {
        drawText(ctx, text: "@yourhandle", font: getExcalifont(size: 26), color: Brand.secondary, at: CGPoint(x: 540, y: 1700), align: .center, clipProgress: footP)
    }

    return ctx.makeImage()!
}

// MARK: - Video Exporter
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
        45: "preview2_frame_045_header.png",
        120: "preview2_frame_120_platforms.png",
        210: "preview2_frame_210_packets.png",
        290: "preview2_frame_290_final.png"
    ]

    for f in 0..<kTotalFrames {
        autoreleasepool {
            let image = renderPacketsFrame(frame: f)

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

    print("Preview 2 exported successfully to: \(outVideoURL.path)")
}

exportPreview2()
