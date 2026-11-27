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
    static let pastelMint = CGColor(red: 183.0/255.0, green: 240.0/255.0, blue: 225.0/255.0, alpha: 1.0) // #B7F0E1
    static let cardBg = paper
    static let gridLine = CGColor(red: 0.471, green: 0.471, blue: 0.447, alpha: 0.14)
}

// MARK: - Font Management
var excalifontName = "Helvetica-Bold"
var caveatName = "Helvetica"
var jetbrainsName = "Menlo"

func registerCustomFonts() {
    let fontDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("style-reference/fonts").path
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

// Reference-matched enclosed isometric server appliance.
func isoPolygonPath(_ points: [CGPoint]) -> CGPath {
    let path = CGMutablePath()
    guard let first = points.first else { return path }
    path.move(to: first)
    for point in points.dropFirst() { path.addLine(to: point) }
    path.closeSubpath()
    return path
}

func roundedIsoPath(_ points: [CGPoint], radius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    guard points.count >= 3 else { return isoPolygonPath(points) }
    let corners = points.indices.map { i -> (entry: CGPoint, control: CGPoint, exit: CGPoint) in
        let p = points[i]
        let prev = points[(i - 1 + points.count) % points.count]
        let next = points[(i + 1) % points.count]
        let prevLength = max(1, hypot(prev.x - p.x, prev.y - p.y))
        let nextLength = max(1, hypot(next.x - p.x, next.y - p.y))
        let r = min(radius, prevLength * 0.22, nextLength * 0.22)
        let entry = CGPoint(x: p.x + (prev.x - p.x) * r / prevLength,
                            y: p.y + (prev.y - p.y) * r / prevLength)
        let exit = CGPoint(x: p.x + (next.x - p.x) * r / nextLength,
                           y: p.y + (next.y - p.y) * r / nextLength)
        return (entry, p, exit)
    }
    path.move(to: corners[0].entry)
    for i in corners.indices {
        path.addQuadCurve(to: corners[i].exit, control: corners[i].control)
        path.addLine(to: corners[(i + 1) % corners.count].entry)
    }
    path.closeSubpath()
    return path
}

func drawRoundedIsoCuboid(_ ctx: CGContext,
                          origin: CGPoint,
                          x: CGFloat,
                          y: CGFloat,
                          width: CGFloat,
                          depth: CGFloat,
                          height: CGFloat,
                          baseZ: CGFloat = 0,
                          topFill: CGColor,
                          leftFill: CGColor,
                          rightFill: CGColor,
                          stroke: CGColor = Brand.ink,
                          strokeWidth: CGFloat = 2.1,
                          cornerRadius: CGFloat = 12) {
    let p0 = isoPoint(origin: origin, x: x, y: y, z: baseZ + height)
    let p1 = isoPoint(origin: origin, x: x + width, y: y, z: baseZ + height)
    let p2 = isoPoint(origin: origin, x: x + width, y: y + depth, z: baseZ + height)
    let p3 = isoPoint(origin: origin, x: x, y: y + depth, z: baseZ + height)
    let b1 = isoPoint(origin: origin, x: x + width, y: y, z: baseZ)
    let b2 = isoPoint(origin: origin, x: x + width, y: y + depth, z: baseZ)
    let b3 = isoPoint(origin: origin, x: x, y: y + depth, z: baseZ)

    let sideSilhouette = roundedIsoPath([p1, b1, b2, b3, p3, p2], radius: cornerRadius)
    let leftFace = isoPolygonPath([p3, p2, b2, b3])
    let rightFace = isoPolygonPath([p1, p2, b2, b1])
    let topFace = roundedIsoPath([p0, p1, p2, p3], radius: cornerRadius)

    ctx.saveGState()
    ctx.setLineJoin(.round)
    ctx.setLineCap(.round)
    ctx.setFillColor(leftFill)
    ctx.addPath(sideSilhouette)
    ctx.fillPath()
    ctx.setFillColor(leftFill)
    ctx.addPath(leftFace)
    ctx.fillPath()
    ctx.setFillColor(rightFill)
    ctx.addPath(rightFace)
    ctx.fillPath()

    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(strokeWidth)
    ctx.addPath(sideSilhouette)
    ctx.strokePath()

    // One quiet edge marks the two closed side planes.
    ctx.setStrokeColor(stroke.copy(alpha: 0.82)!)
    ctx.setLineWidth(strokeWidth * 0.82)
    let frontEdge = CGMutablePath()
    frontEdge.move(to: p2)
    frontEdge.addLine(to: b2)
    ctx.addPath(frontEdge)
    ctx.strokePath()

    ctx.setFillColor(topFill)
    ctx.addPath(topFace)
    ctx.fillPath()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(strokeWidth)
    ctx.addPath(topFace)
    ctx.strokePath()
    ctx.restoreGState()
}

func drawServerGlyph(_ ctx: CGContext, center: CGPoint, scale: CGFloat = 1, stroke: CGColor = Brand.ink) {
    ctx.saveGState()
    ctx.setLineWidth(1.6 * scale)
    ctx.setLineJoin(.round)
    for row in 0..<2 {
        let y = center.y + CGFloat(row) * 14 * scale - 7 * scale
        let rect = CGRect(x: center.x - 16 * scale, y: y - 5 * scale,
                          width: 32 * scale, height: 10 * scale)
        let tray = CGPath(roundedRect: rect, cornerWidth: 3 * scale, cornerHeight: 3 * scale, transform: nil)
        ctx.setFillColor(Brand.paper)
        ctx.addPath(tray)
        ctx.fillPath()
        ctx.setStrokeColor(stroke)
        ctx.addPath(tray)
        ctx.strokePath()

        let slot = CGMutablePath()
        slot.move(to: CGPoint(x: center.x - 7 * scale, y: y))
        slot.addLine(to: CGPoint(x: center.x + 6 * scale, y: y))
        ctx.setLineWidth(1.2 * scale)
        ctx.addPath(slot)
        ctx.strokePath()

        ctx.setFillColor(Brand.pastelGreen)
        ctx.fillEllipse(in: CGRect(x: center.x + 10 * scale, y: y - 1.7 * scale,
                                   width: 3.4 * scale, height: 3.4 * scale))
    }
    ctx.restoreGState()
}

func drawIsoServer(_ ctx: CGContext, origin: CGPoint, width: CGFloat, depth: CGFloat,
                   height: CGFloat, fill: CGColor = Brand.pastelPurple,
                   stroke: CGColor = Brand.ink, progress: CGFloat = 1.0,
                   ledPulse: CGFloat = 0.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)
    let curHeight = height * p
    let top = isoPoint(origin: origin, x: width / 2, y: depth / 2, z: curHeight)

    drawRoundedIsoCuboid(ctx, origin: origin, x: 0, y: 0,
                         width: width, depth: depth, height: curHeight,
                         topFill: fill,
                         leftFill: shadeColor(fill, factor: 0.86),
                         rightFill: shadeColor(fill, factor: 0.78),
                         stroke: stroke, strokeWidth: 2.2,
                         cornerRadius: min(13, min(width, depth) * 0.08))

    if p > 0.68 {
        ctx.saveGState()
        ctx.setAlpha(clamp((p - 0.68) / 0.32, 0, 1))
        drawServerGlyph(ctx, center: top, scale: min(1, width / 150), stroke: stroke)

        let led = isoPoint(origin: origin, x: width * 0.76, y: depth, z: curHeight * 0.22)
        let pulse = 0.62 + 0.32 * sin(ledPulse * .pi * 2)
        ctx.setFillColor(Brand.pastelGreen.copy(alpha: pulse)!)
        ctx.fillEllipse(in: CGRect(x: led.x - 4, y: led.y - 4, width: 8, height: 8))
        ctx.setStrokeColor(stroke)
        ctx.setLineWidth(1.15)
        ctx.strokeEllipse(in: CGRect(x: led.x - 4, y: led.y - 4, width: 8, height: 8))
        ctx.restoreGState()
    }
}

// Soft-sided database cylinder with a simple front-facing data-stack glyph.
func drawDatabaseGlyph(_ ctx: CGContext, center: CGPoint, scale: CGFloat = 1,
                       stroke: CGColor = Brand.ink) {
    let rx: CGFloat = 14 * scale
    let ry: CGFloat = 4.4 * scale
    let topY = center.y - 8 * scale
    let bottomY = center.y + 10 * scale

    ctx.saveGState()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(1.7 * scale)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    let top = CGMutablePath()
    top.addEllipse(in: CGRect(x: center.x - rx, y: topY - ry, width: rx * 2, height: ry * 2))
    ctx.addPath(top)
    ctx.strokePath()

    let sides = CGMutablePath()
    sides.move(to: CGPoint(x: center.x - rx, y: topY))
    sides.addLine(to: CGPoint(x: center.x - rx, y: bottomY))
    sides.move(to: CGPoint(x: center.x + rx, y: topY))
    sides.addLine(to: CGPoint(x: center.x + rx, y: bottomY))
    ctx.addPath(sides)
    ctx.strokePath()

    let middle = CGMutablePath()
    middle.move(to: CGPoint(x: center.x - rx, y: center.y + 1 * scale))
    middle.addCurve(to: CGPoint(x: center.x + rx, y: center.y + 1 * scale),
                    control1: CGPoint(x: center.x - rx, y: center.y + 8 * scale),
                    control2: CGPoint(x: center.x + rx, y: center.y + 8 * scale))
    ctx.addPath(middle)
    ctx.strokePath()

    let bottom = CGMutablePath()
    bottom.move(to: CGPoint(x: center.x - rx, y: bottomY))
    bottom.addCurve(to: CGPoint(x: center.x + rx, y: bottomY),
                    control1: CGPoint(x: center.x - rx, y: center.y + 18 * scale),
                    control2: CGPoint(x: center.x + rx, y: center.y + 18 * scale))
    ctx.addPath(bottom)
    ctx.strokePath()
    ctx.restoreGState()
}

func drawIsoDatabase(_ ctx: CGContext, center: CGPoint, radiusX: CGFloat,
                     radiusY: CGFloat, height: CGFloat,
                     fill: CGColor = Brand.pastelPink, stroke: CGColor = Brand.ink,
                     progress: CGFloat = 1.0) {
    if progress <= 0 { return }
    let p = clamp(progress, 0, 1)
    let curHeight = height * p
    let bottom = center
    let top = CGPoint(x: center.x, y: center.y - curHeight)

    ctx.saveGState()
    ctx.setLineWidth(2.15)
    ctx.setStrokeColor(stroke)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    // The rear lower ellipse supplies a closed base; the body covers its upper half.
    ctx.setFillColor(shadeColor(fill, factor: 0.78))
    ctx.fillEllipse(in: CGRect(x: bottom.x - radiusX, y: bottom.y - radiusY,
                               width: radiusX * 2, height: radiusY * 2))

    let body = CGMutablePath()
    body.move(to: CGPoint(x: bottom.x - radiusX, y: bottom.y))
    body.addLine(to: CGPoint(x: top.x - radiusX, y: top.y))
    body.addCurve(to: CGPoint(x: top.x + radiusX, y: top.y),
                  control1: CGPoint(x: top.x - radiusX, y: top.y + radiusY * 1.3),
                  control2: CGPoint(x: top.x + radiusX, y: top.y + radiusY * 1.3))
    body.addLine(to: CGPoint(x: bottom.x + radiusX, y: bottom.y))
    body.addCurve(to: CGPoint(x: bottom.x - radiusX, y: bottom.y),
                  control1: CGPoint(x: bottom.x + radiusX, y: bottom.y + radiusY * 1.2),
                  control2: CGPoint(x: bottom.x - radiusX, y: bottom.y + radiusY * 1.2))
    body.closeSubpath()

    ctx.setFillColor(shadeColor(fill, factor: 0.91))
    ctx.addPath(body)
    ctx.fillPath()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(2.15)
    ctx.addPath(body)
    ctx.strokePath()

    // A single low-contrast curve keeps the cylinder soft without suggesting stacked hardware.
    let highlight = CGMutablePath()
    highlight.move(to: CGPoint(x: bottom.x - radiusX * 0.62, y: bottom.y - 5))
    highlight.addLine(to: CGPoint(x: top.x - radiusX * 0.62, y: top.y + 5))
    ctx.setStrokeColor(Brand.paper.copy(alpha: 0.55)!)
    ctx.setLineWidth(2)
    ctx.addPath(highlight)
    ctx.strokePath()

    let iconCenter = CGPoint(x: center.x, y: top.y + curHeight * 0.57)
    ctx.setAlpha(clamp((p - 0.58) / 0.42, 0, 1))
    drawDatabaseGlyph(ctx, center: iconCenter, scale: min(1, radiusX / 82), stroke: stroke)

    // Top ellipse seals the volume and keeps the same 28° isometric projection.
    let topFace = CGMutablePath()
    topFace.addEllipse(in: CGRect(x: top.x - radiusX, y: top.y - radiusY,
                                  width: radiusX * 2, height: radiusY * 2))
    ctx.setAlpha(1)
    ctx.setFillColor(fill)
    ctx.addPath(topFace)
    ctx.fillPath()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(2.15)
    ctx.addPath(topFace)
    ctx.strokePath()
    ctx.restoreGState()
}

// Rounded paper platform and browser laptop, following the reference client object.
func drawIsoQuad(_ ctx: CGContext, points: [CGPoint], fill: CGColor?,
                 stroke: CGColor? = nil, lineWidth: CGFloat = 1) {
    let path = isoPolygonPath(points)
    if let fill {
        ctx.setFillColor(fill)
        ctx.addPath(path)
        ctx.fillPath()
    }
    if let stroke {
        ctx.setStrokeColor(stroke)
        ctx.setLineWidth(lineWidth)
        ctx.addPath(path)
        ctx.strokePath()
    }
}

func drawIsoClient(_ ctx: CGContext, origin: CGPoint, scale: CGFloat = 1.0,
                   stroke: CGColor = Brand.ink, progress: CGFloat = 1.0) {
    let p = clamp(progress, 0, 1)
    if p <= 0 { return }

    let platformWidth: CGFloat = 165
    let platformDepth: CGFloat = 118
    let platformHeight: CGFloat = 24 * p
    drawRoundedIsoCuboid(ctx, origin: origin, x: 0, y: 0,
                         width: platformWidth, depth: platformDepth,
                         height: platformHeight,
                         topFill: CGColor(red: 0.957, green: 0.945, blue: 0.910, alpha: 1),
                         leftFill: CGColor(red: 0.847, green: 0.827, blue: 0.776, alpha: 1),
                         rightFill: CGColor(red: 0.795, green: 0.776, blue: 0.725, alpha: 1),
                         stroke: stroke, strokeWidth: 2.15, cornerRadius: 17)

    if p < 0.35 { return }
    ctx.saveGState()
    ctx.setAlpha(clamp((p - 0.35) / 0.65, 0, 1))

    let lx: CGFloat = 42 * scale
    let ly: CGFloat = 8 * scale
    let laptopWidth: CGFloat = 100 * scale
    let laptopDepth: CGFloat = 72 * scale
    let baseZ: CGFloat = platformHeight + 2
    let baseHeight: CGFloat = 7 * scale
    let screenBaseZ = baseZ + baseHeight
    let screenTopZ = screenBaseZ + 64 * scale
    let screenY = ly + laptopDepth * 0.88

    let screen = [
        isoPoint(origin: origin, x: lx, y: screenY, z: screenBaseZ),
        isoPoint(origin: origin, x: lx + laptopWidth, y: screenY, z: screenBaseZ),
        isoPoint(origin: origin, x: lx + laptopWidth, y: screenY, z: screenTopZ),
        isoPoint(origin: origin, x: lx, y: screenY, z: screenTopZ)
    ]
    let innerScreen = [
        isoPoint(origin: origin, x: lx + 6 * scale, y: screenY - 0.8, z: screenBaseZ + 6 * scale),
        isoPoint(origin: origin, x: lx + laptopWidth - 6 * scale, y: screenY - 0.8, z: screenBaseZ + 6 * scale),
        isoPoint(origin: origin, x: lx + laptopWidth - 6 * scale, y: screenY - 0.8, z: screenTopZ - 6 * scale),
        isoPoint(origin: origin, x: lx + 6 * scale, y: screenY - 0.8, z: screenTopZ - 6 * scale)
    ]

    // Display shell and a tiny browser page: chrome, content panel, and two text rules.
    let screenShell = roundedIsoPath(screen, radius: 4.5 * scale)
    ctx.setFillColor(Brand.pastelBlue)
    ctx.addPath(screenShell)
    ctx.fillPath()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(2.0)
    ctx.addPath(screenShell)
    ctx.strokePath()
    drawIsoQuad(ctx, points: innerScreen, fill: Brand.paper,
                stroke: Brand.secondary.copy(alpha: 0.46)!, lineWidth: 0.85)

    func screenRect(_ u1: CGFloat, _ u2: CGFloat, _ v1: CGFloat, _ v2: CGFloat) -> [CGPoint] {
        [
            isoPoint(origin: origin, x: lx + laptopWidth * u1, y: screenY - 1.2, z: screenBaseZ + 64 * scale * v1),
            isoPoint(origin: origin, x: lx + laptopWidth * u2, y: screenY - 1.2, z: screenBaseZ + 64 * scale * v1),
            isoPoint(origin: origin, x: lx + laptopWidth * u2, y: screenY - 1.2, z: screenBaseZ + 64 * scale * v2),
            isoPoint(origin: origin, x: lx + laptopWidth * u1, y: screenY - 1.2, z: screenBaseZ + 64 * scale * v2)
        ]
    }
    drawIsoQuad(ctx, points: screenRect(0.08, 0.92, 0.83, 0.95), fill: Brand.paper)
    for (index, u) in [0.13, 0.19, 0.25].enumerated() {
        let dot = isoPoint(origin: origin, x: lx + laptopWidth * CGFloat(u), y: screenY - 1.8,
                           z: screenBaseZ + 64 * scale * 0.89)
        let color = [Brand.accent, Brand.pastelYellow, Brand.pastelGreen][index]
        ctx.setFillColor(color)
        ctx.fillEllipse(in: CGRect(x: dot.x - 1.8 * scale, y: dot.y - 1.8 * scale,
                                   width: 3.6 * scale, height: 3.6 * scale))
    }
    drawIsoQuad(ctx, points: screenRect(0.12, 0.88, 0.38, 0.74), fill: Brand.pastelPurple)
    drawIsoQuad(ctx, points: screenRect(0.12, 0.66, 0.25, 0.30), fill: shadeColor(Brand.paper, factor: 0.88))
    drawIsoQuad(ctx, points: screenRect(0.12, 0.49, 0.15, 0.20), fill: shadeColor(Brand.paper, factor: 0.88))

    // The keyboard body is a closed low slab with quiet key marks and a trackpad.
    drawRoundedIsoCuboid(ctx, origin: origin, x: lx, y: ly,
                         width: laptopWidth, depth: laptopDepth,
                         height: baseHeight, baseZ: baseZ,
                         topFill: Brand.paper,
                         leftFill: shadeColor(Brand.paper, factor: 0.88),
                         rightFill: shadeColor(Brand.paper, factor: 0.88),
                         stroke: stroke, strokeWidth: 1.9, cornerRadius: 5 * scale)
    for row in 0..<3 {
        for col in 0..<6 {
            let kx = lx + laptopWidth * 0.12 + CGFloat(col) * laptopWidth * 0.12
            let ky = ly + laptopDepth * (0.18 + CGFloat(row) * 0.12)
            let z = baseZ + baseHeight + 0.7
            let key = [
                isoPoint(origin: origin, x: kx, y: ky, z: z),
                isoPoint(origin: origin, x: kx + 8 * scale, y: ky, z: z),
                isoPoint(origin: origin, x: kx + 8 * scale, y: ky + 5 * scale, z: z),
                isoPoint(origin: origin, x: kx, y: ky + 5 * scale, z: z)
            ]
            drawIsoQuad(ctx, points: key, fill: nil, stroke: Brand.secondary.copy(alpha: 0.50)!, lineWidth: 0.65)
        }
    }
    let trackpad = roundedIsoPath([
        isoPoint(origin: origin, x: lx + laptopWidth * 0.37, y: ly + laptopDepth * 0.68, z: baseZ + baseHeight + 0.8),
        isoPoint(origin: origin, x: lx + laptopWidth * 0.64, y: ly + laptopDepth * 0.68, z: baseZ + baseHeight + 0.8),
        isoPoint(origin: origin, x: lx + laptopWidth * 0.64, y: ly + laptopDepth * 0.83, z: baseZ + baseHeight + 0.8),
        isoPoint(origin: origin, x: lx + laptopWidth * 0.37, y: ly + laptopDepth * 0.83, z: baseZ + baseHeight + 0.8)
    ], radius: 2.5 * scale)
    ctx.setStrokeColor(Brand.secondary.copy(alpha: 0.70)!)
    ctx.setLineWidth(0.9)
    ctx.addPath(trackpad)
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


// MARK: - Premium Engineering Whiteboard Isometric POC

func phaseProgress(_ time: Double, _ start: Double, _ duration: Double) -> CGFloat {
    easeOutCubic(CGFloat(clamp(CGFloat((time - start) / duration), 0, 1)))
}

func activeProgress(_ time: Double, _ start: Double, _ end: Double) -> CGFloat {
    guard time >= start && time <= end else { return -1 }
    return easeInOutQuad(CGFloat((time - start) / (end - start)))
}

func drawPaperDetails(_ ctx: CGContext) {
    ctx.saveGState()
    ctx.setFillColor(Brand.secondary.copy(alpha: 0.075)!)
    for i in 0..<92 {
        let x = CGFloat((i * 197 + 53) % kWidth)
        let y = CGFloat((i * 313 + 89) % kHeight)
        let w: CGFloat = i % 4 == 0 ? 2.4 : 1.2
        ctx.fillEllipse(in: CGRect(x: x, y: y, width: w, height: w))
    }
    ctx.setStrokeColor(Brand.secondary.copy(alpha: 0.045)!)
    ctx.setLineWidth(0.7)
    for i in 0..<16 {
        let x = CGFloat((i * 227 + 101) % kWidth)
        let y = CGFloat((i * 331 + 211) % kHeight)
        let path = CGMutablePath()
        path.move(to: CGPoint(x: x, y: y))
        path.addLine(to: CGPoint(x: x + 18 + CGFloat(i % 5) * 3, y: y + 1.2))
        ctx.addPath(path)
    }
    ctx.strokePath()
    ctx.restoreGState()
}

func drawPremiumPacket(_ ctx: CGContext, from p1: CGPoint, to p2: CGPoint, ctrl: CGPoint, progress: CGFloat, label: String, color: CGColor) {
    let t = clamp(progress, 0, 1)
    let px = (1 - t) * (1 - t) * p1.x + 2 * (1 - t) * t * ctrl.x + t * t * p2.x
    let py = (1 - t) * (1 - t) * p1.y + 2 * (1 - t) * t * ctrl.y + t * t * p2.y
    let w = max(76, CGFloat(label.count) * 10 + 44)
    let rect = CGRect(x: px - w / 2, y: py - 19, width: w, height: 38)

    ctx.saveGState()
    // Three soft trail dots make the packet's direction legible at a glance.
    for (idx, lag) in [CGFloat(0.11), 0.21, 0.30].enumerated() {
        let tt = max(0, t - lag)
        if t > lag {
            let tx = (1 - tt) * (1 - tt) * p1.x + 2 * (1 - tt) * tt * ctrl.x + tt * tt * p2.x
            let ty = (1 - tt) * (1 - tt) * p1.y + 2 * (1 - tt) * tt * ctrl.y + tt * tt * p2.y
            let radius = CGFloat(6 - idx)
            ctx.setFillColor(color.copy(alpha: CGFloat(0.32 - Double(idx) * 0.07))!)
            ctx.fillEllipse(in: CGRect(x: tx - radius, y: ty - radius, width: radius * 2, height: radius * 2))
        }
    }
    ctx.setFillColor(Brand.ink.copy(alpha: 0.12)!)
    ctx.fillEllipse(in: CGRect(x: rect.minX + 3, y: rect.maxY - 1, width: rect.width - 2, height: 9))
    ctx.setFillColor(color.copy(alpha: 0.25)!)
    ctx.fillEllipse(in: CGRect(x: px - 25, y: py - 25, width: 50, height: 50))
    drawOrganicCard(ctx, rect: rect, fill: Brand.cardBg, stroke: Brand.ink, radius: 19, lineWidth: 2.0, progress: 1)
    ctx.setFillColor(color)
    ctx.fillEllipse(in: CGRect(x: rect.minX + 9, y: py - 7, width: 14, height: 14))
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(1.3)
    ctx.strokeEllipse(in: CGRect(x: rect.minX + 9, y: py - 7, width: 14, height: 14))
    drawText(ctx, text: label, font: getMono(size: 14), color: Brand.ink, at: CGPoint(x: rect.minX + 31, y: py - 8), align: .left)
    ctx.restoreGState()
}

func drawRouteLabel(_ ctx: CGContext, text: String, at point: CGPoint, tint: CGColor = Brand.ink) {
    drawText(ctx, text: text, font: getCaveat(size: 22), color: tint, at: point, align: .center)
}

func drawStepCard(_ ctx: CGContext, x: CGFloat, text: String, active: Bool, number: String) {
    let rect = CGRect(x: x, y: 1300, width: 215, height: 58)
    drawOrganicCard(ctx, rect: rect, fill: active ? Brand.pastelYellow : Brand.cardBg, stroke: Brand.ink, radius: 18, lineWidth: 2.0, progress: 1)
    drawText(ctx, text: number, font: getMono(size: 15), color: Brand.accent, at: CGPoint(x: x + 17, y: 1318), align: .left)
    drawText(ctx, text: text, font: getExcalifont(size: 20), color: Brand.ink, at: CGPoint(x: x + 48, y: 1315), align: .left)
}

func renderPremiumFrame(frame: Int) -> CGImage {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: nil,
                        width: kWidth,
                        height: kHeight,
                        bitsPerComponent: 8,
                        bytesPerRow: kWidth * 4,
                        space: colorSpace,
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!

    // Match the design system's top-left canvas coordinates in Core Graphics.
    ctx.translateBy(x: 0, y: CGFloat(kHeight))
    ctx.scaleBy(x: 1, y: -1)
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    let time = Double(frame) / Double(kFPS)
    ctx.setFillColor(Brand.paper)
    ctx.fill(CGRect(x: 0, y: 0, width: kWidth, height: kHeight))
    drawPaperDetails(ctx)

    // Header: Excalifont, warm paper, terracotta marker stroke.
    let badgeP = phaseProgress(time, 0.18, 0.58)
    if badgeP > 0 {
        drawOrganicCard(ctx, rect: CGRect(x: 82, y: 80, width: 248, height: 48), fill: Brand.pastelYellow, stroke: Brand.ink, radius: 23, lineWidth: 2.2, progress: badgeP)
        if badgeP > 0.55 {
            drawText(ctx, text: "SYSTEM DESIGN  /  01", font: getExcalifont(size: 20), color: Brand.ink, at: CGPoint(x: 206, y: 92), align: .center, clipProgress: (badgeP - 0.55) / 0.45)
        }
    }

    let titleP = phaseProgress(time, 0.48, 0.88)
    if titleP > 0 {
        drawText(ctx, text: "A request's journey", font: getExcalifont(size: 68), color: Brand.ink, at: CGPoint(x: 82, y: 166), align: .left, clipProgress: titleP)
    }
    let underlineP = phaseProgress(time, 0.96, 0.48)
    if underlineP > 0 {
        drawAccentUnderline(ctx, x1: 84, y1: 247, x2: 604, y2: 247, stroke: Brand.accent, lineWidth: 4.2, sag: 3.0, progress: underlineP)
    }
    let subtitleP = phaseProgress(time, 1.08, 0.62)
    if subtitleP > 0 {
        drawText(ctx, text: "Browser  →  API  →  cache  →  database  →  back", font: getExcalifont(size: 27), color: Brand.secondary, at: CGPoint(x: 86, y: 273), align: .left, clipProgress: subtitleP)
    }
    if time > 1.4 {
        drawText(ctx, text: "12s", font: getMono(size: 18), color: Brand.secondary, at: CGPoint(x: 984, y: 94), align: .right)
        ctx.setStrokeColor(Brand.secondary.copy(alpha: 0.22)!)
        ctx.setLineWidth(1.0)
        ctx.move(to: CGPoint(x: 82, y: 332))
        ctx.addLine(to: CGPoint(x: 998, y: 332))
        ctx.strokePath()
    }

    // A gentle camera push keeps the central architecture alive without disturbing the type.
    ctx.saveGState()
    let zoom = 1.0 + 0.024 * Double(clamp(CGFloat((time - 2.0) / 7.5), 0, 1))
    ctx.translateBy(x: 540 * (1 - zoom), y: 850 * (1 - zoom))
    ctx.scaleBy(x: zoom, y: zoom)

    let gridP = phaseProgress(time, 0.9, 1.0)
    if gridP > 0 {
        ctx.setAlpha(gridP)
        drawIsoGrid(ctx, origin: CGPoint(x: 540, y: 900), rangeX: -6...6, rangeY: -6...6, step: 72)
        ctx.setAlpha(1)
    }

    let clientOrigin = CGPoint(x: 215, y: 845)
    let apiOrigin = CGPoint(x: 505, y: 695)
    let cacheOrigin = CGPoint(x: 790, y: 735)
    let dbCenter = CGPoint(x: 820, y: 1090)

    let clientP = phaseProgress(time, 1.42, 0.82)
    if clientP > 0 {
        ctx.saveGState()
        ctx.setAlpha(clientP)
        drawIsoClient(ctx, origin: clientOrigin, scale: 0.88, stroke: Brand.ink, progress: clientP)
        ctx.restoreGState()
        if clientP > 0.75 {
            drawText(ctx, text: "CLIENT", font: getExcalifont(size: 26), color: Brand.ink, at: CGPoint(x: 254, y: 1006), align: .center, clipProgress: (clientP - 0.75) / 0.25)
            drawText(ctx, text: "browser / app", font: getCaveat(size: 22), color: Brand.secondary, at: CGPoint(x: 254, y: 1038), align: .center, clipProgress: (clientP - 0.75) / 0.25)
        }
    }

    let apiP = phaseProgress(time, 1.72, 0.92)
    if apiP > 0 {
        ctx.saveGState()
        ctx.setAlpha(apiP)
        drawIsoServer(ctx, origin: apiOrigin, width: 138, depth: 124, height: 134, fill: Brand.pastelPurple, stroke: Brand.ink, progress: apiP, ledPulse: CGFloat(time * 0.7))
        ctx.restoreGState()
        if apiP > 0.76 {
            drawText(ctx, text: "API SERVER", font: getExcalifont(size: 27), color: Brand.ink, at: CGPoint(x: 558, y: 456), align: .center, clipProgress: (apiP - 0.76) / 0.24)
            drawText(ctx, text: "routes the request", font: getCaveat(size: 22), color: Brand.secondary, at: CGPoint(x: 558, y: 488), align: .center, clipProgress: (apiP - 0.76) / 0.24)
        }
    }

    let cacheP = phaseProgress(time, 2.02, 0.86)
    if cacheP > 0 {
        ctx.saveGState()
        ctx.setAlpha(cacheP)
        drawIsoServer(ctx, origin: cacheOrigin, width: 116, depth: 104, height: 108, fill: Brand.pastelMint, stroke: Brand.ink, progress: cacheP, ledPulse: CGFloat(time * 1.2))
        ctx.restoreGState()
        if cacheP > 0.76 {
            drawText(ctx, text: "REDIS CACHE", font: getExcalifont(size: 25), color: Brand.ink, at: CGPoint(x: 842, y: 552), align: .center, clipProgress: (cacheP - 0.76) / 0.24)
            drawText(ctx, text: "warm key lives here", font: getCaveat(size: 21), color: Brand.secondary, at: CGPoint(x: 842, y: 582), align: .center, clipProgress: (cacheP - 0.76) / 0.24)
        }
    }

    let dbP = phaseProgress(time, 2.3, 0.9)
    if dbP > 0 {
        ctx.saveGState()
        ctx.setAlpha(dbP)
        drawIsoDatabase(ctx, center: dbCenter, radiusX: 96, radiusY: 42, height: 132, fill: Brand.pastelPink, stroke: Brand.ink, progress: dbP)
        ctx.restoreGState()
        if dbP > 0.76 {
            drawText(ctx, text: "POSTGRES", font: getExcalifont(size: 25), color: Brand.ink, at: CGPoint(x: 820, y: 1144), align: .center, clipProgress: (dbP - 0.76) / 0.24)
            drawText(ctx, text: "persistent store", font: getCaveat(size: 21), color: Brand.secondary, at: CGPoint(x: 820, y: 1176), align: .center, clipProgress: (dbP - 0.76) / 0.24)
        }
    }

    // Hand-drawn connections. The same quadratic routes carry packets in the second act.
    let clientOut = CGPoint(x: 342, y: 880)
    let apiIn = CGPoint(x: 482, y: 768)
    let reqCtrl = CGPoint(x: 390, y: 748)
    let apiCacheOut = CGPoint(x: 632, y: 756)
    let cacheIn = CGPoint(x: 770, y: 794)
    let cacheCtrl = CGPoint(x: 712, y: 704)
    let cacheOut = CGPoint(x: 770, y: 838)
    let apiCacheIn = CGPoint(x: 625, y: 806)
    let missCtrl = CGPoint(x: 713, y: 920)
    let apiDbOut = CGPoint(x: 612, y: 835)
    let dbIn = CGPoint(x: 748, y: 1012)
    let dbCtrl = CGPoint(x: 718, y: 875)
    let dbOut = CGPoint(x: 754, y: 1037)
    let apiDbIn = CGPoint(x: 585, y: 844)
    let rowsCtrl = CGPoint(x: 650, y: 1010)
    let apiClientOut = CGPoint(x: 468, y: 805)
    let clientIn = CGPoint(x: 344, y: 921)
    let responseCtrl = CGPoint(x: 375, y: 860)

    let routes = [
        phaseProgress(time, 2.15, 0.5),
        phaseProgress(time, 2.36, 0.5),
        phaseProgress(time, 2.58, 0.5),
        phaseProgress(time, 2.80, 0.5),
        phaseProgress(time, 3.02, 0.5),
        phaseProgress(time, 3.24, 0.5)
    ]
    drawIsoConnector(ctx, from: clientOut, to: apiIn, ctrl: reqCtrl, stroke: Brand.ink, lineWidth: 2.5, progress: routes[0])
    drawIsoConnector(ctx, from: apiCacheOut, to: cacheIn, ctrl: cacheCtrl, stroke: Brand.ink, lineWidth: 2.5, progress: routes[1])
    drawIsoConnector(ctx, from: cacheOut, to: apiCacheIn, ctrl: missCtrl, stroke: Brand.secondary, lineWidth: 2.4, dashed: true, progress: routes[2])
    drawIsoConnector(ctx, from: apiDbOut, to: dbIn, ctrl: dbCtrl, stroke: Brand.ink, lineWidth: 2.5, progress: routes[3])
    drawIsoConnector(ctx, from: dbOut, to: apiDbIn, ctrl: rowsCtrl, stroke: Brand.secondary, lineWidth: 2.4, dashed: true, progress: routes[4])
    drawIsoConnector(ctx, from: apiClientOut, to: clientIn, ctrl: responseCtrl, stroke: Brand.accent, lineWidth: 2.5, dashed: true, progress: routes[5])

    // The single label follows the active hop; packet pills carry the exact payload.
    if time >= 2.52 && time < 3.34 { drawRouteLabel(ctx, text: "request", at: CGPoint(x: 398, y: 708)) }
    if time >= 3.52 && time < 4.20 { drawRouteLabel(ctx, text: "cache lookup", at: CGPoint(x: 718, y: 670)) }
    if time >= 4.34 && time < 4.98 { drawRouteLabel(ctx, text: "MISS", at: CGPoint(x: 706, y: 944), tint: Brand.accent) }
    if time >= 5.14 && time < 5.98 { drawRouteLabel(ctx, text: "SQL read", at: CGPoint(x: 774, y: 878)) }
    if time >= 6.16 && time < 6.96 { drawRouteLabel(ctx, text: "rows", at: CGPoint(x: 654, y: 1027)) }
    if time >= 7.16 && time < 8.02 { drawRouteLabel(ctx, text: "response", at: CGPoint(x: 370, y: 956), tint: Brand.accent) }
    if time >= 8.02 && time < 9.10 { drawRouteLabel(ctx, text: "cache fill", at: CGPoint(x: 720, y: 673), tint: Brand.secondary) }

    // Seven packet beats trace one complete cache-miss round trip, including cache fill.
    let requestP = activeProgress(time, 2.55, 3.30)
    if requestP >= 0 { drawPremiumPacket(ctx, from: clientOut, to: apiIn, ctrl: reqCtrl, progress: requestP, label: "GET", color: Brand.pastelBlue) }
    let lookupP = activeProgress(time, 3.55, 4.15)
    if lookupP >= 0 { drawPremiumPacket(ctx, from: apiCacheOut, to: cacheIn, ctrl: cacheCtrl, progress: lookupP, label: "LOOKUP", color: Brand.pastelYellow) }
    let missPacketP = activeProgress(time, 4.38, 4.92)
    if missPacketP >= 0 { drawPremiumPacket(ctx, from: cacheOut, to: apiCacheIn, ctrl: missCtrl, progress: missPacketP, label: "MISS", color: Brand.pastelPink) }
    let queryP = activeProgress(time, 5.18, 5.93)
    if queryP >= 0 { drawPremiumPacket(ctx, from: apiDbOut, to: dbIn, ctrl: dbCtrl, progress: queryP, label: "SELECT", color: Brand.pastelPurple) }
    let rowsP = activeProgress(time, 6.20, 6.90)
    if rowsP >= 0 { drawPremiumPacket(ctx, from: dbOut, to: apiDbIn, ctrl: rowsCtrl, progress: rowsP, label: "ROW", color: Brand.pastelPink) }
    let responseP = activeProgress(time, 7.20, 7.98)
    if responseP >= 0 { drawPremiumPacket(ctx, from: apiClientOut, to: clientIn, ctrl: responseCtrl, progress: responseP, label: "200 OK", color: Brand.pastelGreen) }
    let cacheFillP = activeProgress(time, 8.02, 8.78)
    if cacheFillP >= 0 { drawPremiumPacket(ctx, from: apiCacheOut, to: cacheIn, ctrl: cacheCtrl, progress: cacheFillP, label: "SET", color: Brand.pastelMint) }

    // Small status chips make the packet sequence meaningful without crowding the drawing.
    if time > 3.25 {
        let chipProgress = phaseProgress(time, 3.15, 0.48)
        ctx.saveGState()
        ctx.setAlpha(chipProgress)
        drawOrganicCard(ctx, rect: CGRect(x: 80, y: 1164, width: 236, height: 50), fill: Brand.pastelBlue, stroke: Brand.ink, radius: 24, lineWidth: 2.0, progress: 1)
        drawText(ctx, text: "GET  /products/42", font: getMono(size: 14), color: Brand.ink, at: CGPoint(x: 198, y: 1178), align: .center)
        ctx.restoreGState()
    }
    if time > 7.5 {
        let hitP = phaseProgress(time, 7.4, 0.42)
        ctx.saveGState()
        ctx.setAlpha(hitP)
        drawOrganicCard(ctx, rect: CGRect(x: 736, y: 1220, width: 170, height: 46), fill: Brand.pastelGreen, stroke: Brand.ink, radius: 23, lineWidth: 1.8, progress: 1)
        drawText(ctx, text: "200 OK", font: getMono(size: 14), color: Brand.ink, at: CGPoint(x: 821, y: 1231), align: .center)
        ctx.restoreGState()
    }

    ctx.restoreGState() // camera push

    // Persistent step rail: each stop brightens as the request advances.
    drawStepCard(ctx, x: 78, text: "REQUEST", active: time >= 2.4 && time < 3.4, number: "01")
    drawStepCard(ctx, x: 309, text: "CACHE MISS", active: time >= 4.2 && time < 5.0, number: "02")
    drawStepCard(ctx, x: 540, text: "SQL READ", active: time >= 5.0 && time < 7.0, number: "03")
    drawStepCard(ctx, x: 771, text: "RETURN + SET", active: time >= 7.0 && time < 9.2, number: "04")

    let takeawayP = phaseProgress(time, 9.05, 0.66)
    if takeawayP > 0 {
        let card = CGRect(x: 78, y: 1456, width: 924, height: 238)
        drawOrganicCard(ctx, rect: card, fill: Brand.cardBg, stroke: Brand.ink, radius: 26, lineWidth: 2.5, progress: takeawayP)
        if takeawayP > 0.46 {
            let textP = (takeawayP - 0.46) / 0.54
            drawText(ctx, text: "THE FAST PATH", font: getCaveat(size: 25), color: Brand.secondary, at: CGPoint(x: 118, y: 1484), align: .left, clipProgress: textP)
            drawText(ctx, text: "Cache hit → no database round trip", font: getExcalifont(size: 39), color: Brand.ink, at: CGPoint(x: 118, y: 1530), align: .left, clipProgress: textP)
            drawText(ctx, text: "One miss warms the key for the next request.", font: getCaveat(size: 27), color: Brand.secondary, at: CGPoint(x: 120, y: 1592), align: .left, clipProgress: textP)
            drawMarkerHighlightWipe(ctx, rect: CGRect(x: 116, y: 1634, width: 438, height: 22), color: Brand.pastelYellow, opacity: 0.72, progress: phaseProgress(time, 9.7, 0.52))
            drawText(ctx, text: "THEN SERVE THE FAST PATH", font: getExcalifont(size: 22), color: Brand.ink, at: CGPoint(x: 126, y: 1632), align: .left, clipProgress: textP)
        }
        let badgeP2 = phaseProgress(time, 9.75, 0.4)
        if badgeP2 > 0 {
            drawOrganicCard(ctx, rect: CGRect(x: 808, y: 1480, width: 146, height: 52), fill: Brand.pastelGreen, stroke: Brand.ink, radius: 25, lineWidth: 2.0, progress: badgeP2)
            drawText(ctx, text: "CACHE HIT", font: getMono(size: 15), color: Brand.ink, at: CGPoint(x: 881, y: 1495), align: .center, clipProgress: badgeP2)
        }
    }

    // Quiet folio mark at the foot of the paper, consistent with the whiteboard title system.
    drawText(ctx, text: "ENGINEERING WHITEBOARD   ·   ISOMETRIC STUDY", font: getMono(size: 13), color: Brand.secondary.copy(alpha: 0.7)!, at: CGPoint(x: 540, y: 1804), align: .center)
    return ctx.makeImage()!
}

// MARK: - H.264 Export

func exportPremiumPOC() {
    registerCustomFonts()
    let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let exportDir = root.appendingPathComponent("export")
    let outURL = exportDir.appendingPathComponent("engineering_whiteboard_isometric_poc.mp4")
    try? FileManager.default.removeItem(at: outURL)

    print("Rendering Engineering Whiteboard isometric POC: \(kTotalFrames) frames, \(kWidth)x\(kHeight) @ \(kFPS) FPS, \(kDurationSec)s")
    guard let writer = try? AVAssetWriter(outputURL: outURL, fileType: .mp4) else {
        fatalError("Could not create MP4 writer at \(outURL.path)")
    }

    let videoSettings: [String: Any] = [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: kWidth,
        AVVideoHeightKey: kHeight,
        AVVideoCompressionPropertiesKey: [
            AVVideoAverageBitRateKey: 10_000_000,
            AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
        ]
    ]
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
    input.expectsMediaDataInRealTime = false
    input.mediaTimeScale = kFPS
    // Core Graphics writes premultiplied-first little-endian pixels as BGRA on Apple silicon;
    // the Core Video pixel type must match or the encoded MP4 gets a blue channel shift.
    let bufferAttributes: [String: Any] = [
        kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
        kCVPixelBufferWidthKey as String: kWidth,
        kCVPixelBufferHeightKey as String: kHeight
    ]
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: bufferAttributes)
    writer.add(input)
    guard writer.startWriting() else {
        fatalError("AVAssetWriter startWriting failed: \(writer.error?.localizedDescription ?? "unknown error")")
    }
    writer.startSession(atSourceTime: .zero)

    let milestones: [Int: String] = [
        42: "engineering_whiteboard_poc_1_4s.png",
        105: "engineering_whiteboard_poc_3_5s.png",
        168: "engineering_whiteboard_poc_5_6s.png",
        246: "engineering_whiteboard_poc_8_2s.png",
        345: "engineering_whiteboard_poc_11_5s.png"
    ]

    for frame in 0..<kTotalFrames {
        autoreleasepool {
            let image = renderPremiumFrame(frame: frame)
            if let filename = milestones[frame] {
                let imageURL = exportDir.appendingPathComponent(filename)
                if let destination = CGImageDestinationCreateWithURL(imageURL as CFURL, kUTTypePNG, 1, nil) {
                    CGImageDestinationAddImage(destination, image, nil)
                    CGImageDestinationFinalize(destination)
                }
            }

            var pixelBuffer: CVPixelBuffer?
            guard let pool = adaptor.pixelBufferPool,
                  CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pixelBuffer) == kCVReturnSuccess,
                  let buffer = pixelBuffer else {
                fatalError("Could not allocate video frame \(frame)")
            }
            CVPixelBufferLockBaseAddress(buffer, [])
            let bitmap = CGContext(data: CVPixelBufferGetBaseAddress(buffer),
                                   width: kWidth,
                                   height: kHeight,
                                   bitsPerComponent: 8,
                                   bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
                                   space: CGColorSpaceCreateDeviceRGB(),
                                   bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
            bitmap?.draw(image, in: CGRect(x: 0, y: 0, width: kWidth, height: kHeight))
            CVPixelBufferUnlockBaseAddress(buffer, [])

            let pts = CMTime(value: Int64(frame), timescale: kFPS)
            while !input.isReadyForMoreMediaData { usleep(1_000) }
            guard adaptor.append(buffer, withPresentationTime: pts) else {
                fatalError("Could not append frame \(frame): \(writer.error?.localizedDescription ?? "unknown error")")
            }
        }
        if frame % 60 == 0 || frame == kTotalFrames - 1 {
            print("  rendered \(frame + 1)/\(kTotalFrames) frames")
        }
    }

    input.markAsFinished()
    let done = DispatchSemaphore(value: 0)
    writer.finishWriting { done.signal() }
    done.wait()
    guard writer.status == .completed else {
        fatalError("MP4 export failed: \(writer.error?.localizedDescription ?? "unknown error")")
    }
    print("MP4 exported: \(outURL.path)")
}

exportPremiumPOC()
