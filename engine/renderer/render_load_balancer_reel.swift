import Foundation
import CoreGraphics
import CoreText
import AVFoundation
import ImageIO
import AppKit

struct SubtitleCue: Decodable {
    let start: Double
    var end: Double
    let lines: [String]
    let keywords: [String]
    let sceneIndex: Int
}

struct SceneTimingRecord: Decodable {
    let sceneIndex: Int
    let start: Double
    let end: Double
    let baselineStart: Double
    let baselineEnd: Double
}

struct SubtitleStyle: Decodable {
    let fontSize: Double
    let maxLines: Int
    let fadeSeconds: Double
}

struct ReelVoiceTiming: Decodable {
    let audioDuration: Double
    let videoDuration: Double
    let sceneTimings: [SceneTimingRecord]
    let subtitleCues: [SubtitleCue]
    let subtitleStyle: SubtitleStyle?
}

func loadReelVoiceTiming() -> ReelVoiceTiming? {
    guard let path = ProcessInfo.processInfo.environment["LOAD_BALANCER_TIMING_JSON"], !path.isEmpty else {
        return nil
    }
    do {
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        return try JSONDecoder().decode(ReelVoiceTiming.self, from: data)
    } catch {
        fatalError("Could not load narration timing JSON at \(path): \(error)")
    }
}

let reelVoiceTiming = loadReelVoiceTiming()
let activeSubtitleStyle = reelVoiceTiming?.subtitleStyle ?? SubtitleStyle(fontSize: 32, maxLines: 2, fadeSeconds: 0.12)

// MARK: - Constants
let kWidth = 1080
let kHeight = 1920
let kFPS: Int32 = 30
let kDurationSec = reelVoiceTiming?.videoDuration ?? 36.0
let kTotalFrames = Int((kDurationSec * Double(kFPS)).rounded())

func compositionTime(for narrationTime: Double) -> Double {
    guard let timing = reelVoiceTiming, let first = timing.sceneTimings.first,
          let last = timing.sceneTimings.last else { return narrationTime }
    if narrationTime <= first.start { return first.baselineStart }
    for scene in timing.sceneTimings {
        if narrationTime <= scene.end {
            let duration = max(0.001, scene.end - scene.start)
            let progress = max(0, min(1, (narrationTime - scene.start) / duration))
            return scene.baselineStart + progress * (scene.baselineEnd - scene.baselineStart)
        }
    }
    return last.baselineEnd
}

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


// MARK: - Load Balancer Reel Composition

func phaseProgress(_ time: Double, _ start: Double, _ duration: Double) -> CGFloat {
    easeOutCubic(CGFloat(clamp(CGFloat((time - start) / duration), 0, 1)))
}

func activeProgress(_ time: Double, _ start: Double, _ end: Double) -> CGFloat {
    guard time >= start && time <= end else { return -1 }
    return easeInOutQuad(CGFloat((time - start) / (end - start)))
}

let subtitleCues: [SubtitleCue] = reelVoiceTiming?.subtitleCues ?? [
    SubtitleCue(start: 0.0, end: 4.2, lines: ["A traffic spike can pin every request to one server."], keywords: [], sceneIndex: 0),
    SubtitleCue(start: 4.2, end: 8.5, lines: ["A load balancer sits in front of", "a healthy server pool."], keywords: [], sceneIndex: 1),
    SubtitleCue(start: 8.5, end: 12.0, lines: ["It directs each request to a healthy server."], keywords: [], sceneIndex: 2),
    SubtitleCue(start: 12.0, end: 16.4, lines: ["For this demo, round robin takes turns", "choosing a healthy server."], keywords: [], sceneIndex: 3),
    SubtitleCue(start: 16.4, end: 21.0, lines: ["Requests spread out evenly, so no one", "server gets buried."], keywords: [], sceneIndex: 4),
    SubtitleCue(start: 21.0, end: 26.0, lines: ["A health check catches a failure and", "removes that server from rotation."], keywords: [], sceneIndex: 5),
    SubtitleCue(start: 26.0, end: 31.5, lines: ["Healthy servers keep carrying", "the incoming traffic."], keywords: [], sceneIndex: 6),
    SubtitleCue(start: 31.5, end: 36.0, lines: ["One entry point. Shared load.", "Follow Ritik for more."], keywords: [], sceneIndex: 7)
]

struct SceneTemplate {
    let start: Double
    let end: Double
    let heading: String
    let annotation: String
    let zoom: CGFloat
    let focusSubjects: Set<String>
    let cameraTransition: Double
}

let sceneTemplates: [SceneTemplate] = [
    SceneTemplate(start: 0, end: 4.2, heading: "One server gets every hit", annotation: "The queue is already growing.", zoom: 1.075, focusSubjects: ["client", "server-01", "direct-path", "opening-notes"], cameraTransition: 0.85),
    SceneTemplate(start: 4.2, end: 8.5, heading: "Meet the load balancer", annotation: "One front door. Four healthy servers.", zoom: 1.045, focusSubjects: ["client", "load-balancer", "server-pool", "client-intake"], cameraTransition: 0.85),
    SceneTemplate(start: 8.5, end: 12.0, heading: "One entry point. Four targets.", annotation: "Every request gets a destination.", zoom: 1.05, focusSubjects: ["client", "load-balancer", "server-pool", "fan-paths"], cameraTransition: 0.70),
    SceneTemplate(start: 12.0, end: 16.4, heading: "Requests take turns", annotation: "Round robin: 1 → 2 → 3 → 4", zoom: 1.075, focusSubjects: ["load-balancer", "server-pool", "fan-paths"], cameraTransition: 0.75),
    SceneTemplate(start: 16.4, end: 21.0, heading: "No machine gets buried", annotation: "Traffic is shared across the pool.", zoom: 1.055, focusSubjects: ["load-balancer", "server-pool", "fan-paths"], cameraTransition: 0.75),
    SceneTemplate(start: 21.0, end: 26.0, heading: "Health checks catch failures", annotation: "APP-03 fails. New requests skip it.", zoom: 1.075, focusSubjects: ["load-balancer", "server-pool", "fan-paths", "health-note"], cameraTransition: 0.75),
    SceneTemplate(start: 26.0, end: 31.5, heading: "Traffic keeps moving", annotation: "Healthy servers still receive requests.", zoom: 1.055, focusSubjects: ["load-balancer", "server-pool", "fan-paths", "health-note"], cameraTransition: 0.90),
    SceneTemplate(start: 31.5, end: 36.0, heading: "The bottleneck is gone", annotation: "One entry point. Shared load.", zoom: 1.045, focusSubjects: ["client", "load-balancer", "server-pool", "fan-paths", "health-note"], cameraTransition: 0.90)
]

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

func drawPremiumPacket(_ ctx: CGContext, from p1: CGPoint, to p2: CGPoint, ctrl: CGPoint,
                       progress: CGFloat, label: String, color: CGColor) {
    let t = clamp(progress, 0, 1)
    let px = (1 - t) * (1 - t) * p1.x + 2 * (1 - t) * t * ctrl.x + t * t * p2.x
    let py = (1 - t) * (1 - t) * p1.y + 2 * (1 - t) * t * ctrl.y + t * t * p2.y
    let w = max(88, CGFloat(label.count) * 11 + 50)
    let rect = CGRect(x: px - w / 2, y: py - 21, width: w, height: 42)

    ctx.saveGState()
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
    ctx.setFillColor(Brand.ink.copy(alpha: 0.11)!)
    ctx.fillEllipse(in: CGRect(x: rect.minX + 4, y: rect.maxY - 1, width: rect.width - 8, height: 8))
    ctx.setFillColor(color.copy(alpha: 0.32)!)
    ctx.fillEllipse(in: CGRect(x: px - 28, y: py - 28, width: 56, height: 56))
    drawOrganicCard(ctx, rect: rect, fill: Brand.cardBg, stroke: Brand.ink, radius: 20, lineWidth: 2.1, progress: 1)
    ctx.setFillColor(color)
    ctx.fillEllipse(in: CGRect(x: rect.minX + 9, y: py - 7, width: 14, height: 14))
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(1.2)
    ctx.strokeEllipse(in: CGRect(x: rect.minX + 9, y: py - 7, width: 14, height: 14))
    drawText(ctx, text: label, font: getMono(size: 15), color: Brand.ink,
             at: CGPoint(x: rect.minX + 32, y: py - 9), align: .left)
    ctx.restoreGState()
}

func drawMetricChip(_ ctx: CGContext, center: CGPoint, text: String, fill: CGColor,
                    textColor: CGColor = Brand.ink, width: CGFloat = 90, progress: CGFloat = 1) {
    guard progress > 0 else { return }
    let rect = CGRect(x: center.x - width / 2, y: center.y, width: width, height: 34)
    ctx.saveGState()
    ctx.setAlpha(clamp(progress, 0, 1))
    drawOrganicCard(ctx, rect: rect, fill: fill, stroke: Brand.ink, radius: 16, lineWidth: 1.5, progress: 1)
    drawText(ctx, text: text, font: getMono(size: 12), color: textColor,
             at: CGPoint(x: center.x, y: center.y + 8), align: .center)
    ctx.restoreGState()
}

func drawIsoLoadBalancer(_ ctx: CGContext, origin: CGPoint, width: CGFloat, depth: CGFloat,
                         height: CGFloat, progress: CGFloat, ledPulse: CGFloat) {
    let p = clamp(progress, 0, 1)
    guard p > 0 else { return }
    let currentHeight = height * p
    drawRoundedIsoCuboid(ctx, origin: origin, x: 0, y: 0, width: width, depth: depth,
                         height: currentHeight, topFill: Brand.pastelYellow,
                         leftFill: shadeColor(Brand.pastelYellow, factor: 0.86),
                         rightFill: shadeColor(Brand.pastelYellow, factor: 0.77),
                         stroke: Brand.ink, strokeWidth: 2.25, cornerRadius: 15)
    guard p > 0.68 else { return }

    ctx.saveGState()
    ctx.setAlpha(clamp((p - 0.68) / 0.32, 0, 1))
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.2)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    let center = isoPoint(origin: origin, x: width * 0.50, y: depth * 0.50, z: currentHeight + 1)
    let nodeCoords: [(CGFloat, CGFloat)] = [
        (width * 0.25, depth * 0.28),
        (width * 0.75, depth * 0.28),
        (width * 0.25, depth * 0.74),
        (width * 0.75, depth * 0.74)
    ]
    for (nx, ny) in nodeCoords {
        let node = isoPoint(origin: origin, x: nx, y: ny, z: currentHeight + 1)
        ctx.move(to: center)
        ctx.addLine(to: node)
    }
    ctx.strokePath()

    let hubRect = CGRect(x: center.x - 10, y: center.y - 9, width: 20, height: 18)
    let hub = CGPath(roundedRect: hubRect, cornerWidth: 4, cornerHeight: 4, transform: nil)
    ctx.setFillColor(Brand.paper)
    ctx.addPath(hub)
    ctx.fillPath()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(1.8)
    ctx.addPath(hub)
    ctx.strokePath()

    for (index, (nx, ny)) in nodeCoords.enumerated() {
        let node = isoPoint(origin: origin, x: nx, y: ny, z: currentHeight + 1)
        let radius: CGFloat = 5.0
        let r = CGRect(x: node.x - radius, y: node.y - radius, width: radius * 2, height: radius * 2)
        ctx.setFillColor(index == 0 ? Brand.pastelBlue : Brand.paper)
        ctx.fillEllipse(in: r)
        ctx.setStrokeColor(Brand.ink)
        ctx.setLineWidth(1.5)
        ctx.strokeEllipse(in: r)
    }
    let pulse = 0.68 + 0.25 * sin(ledPulse * .pi * 2)
    let led = isoPoint(origin: origin, x: width * 0.80, y: depth, z: currentHeight * 0.20)
    ctx.setFillColor(Brand.pastelGreen.copy(alpha: pulse)!)
    ctx.fillEllipse(in: CGRect(x: led.x - 4, y: led.y - 4, width: 8, height: 8))
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(1.1)
    ctx.strokeEllipse(in: CGRect(x: led.x - 4, y: led.y - 4, width: 8, height: 8))
    ctx.restoreGState()
}

func serverOrigin(_ index: Int) -> CGPoint {
    return CGPoint(x: CGFloat(112 + index * 220), y: 1030)
}

func serverTop(_ index: Int) -> CGPoint {
    let origin = serverOrigin(index)
    return isoPoint(origin: origin, x: 59, y: 47, z: 116)
}

func serverRouteControl(_ index: Int) -> CGPoint {
    let start = CGPoint(x: 450, y: 850)
    let target = serverTop(index)
    return CGPoint(x: (start.x + target.x) / 2,
                   y: 858 + abs(start.x - target.x) * 0.075)
}

func serverPacketLanding(_ index: Int) -> CGPoint {
    let top = serverTop(index)
    return CGPoint(x: top.x, y: top.y - 58)
}

func serverPacketControl(_ index: Int) -> CGPoint {
    let control = serverRouteControl(index)
    return CGPoint(x: control.x, y: control.y - 29)
}

func serverTint(_ index: Int) -> CGColor {
    return [Brand.pastelPurple, Brand.pastelBlue, Brand.pastelMint, Brand.pastelGreen][index]
}

// Reusable mobile composition rules. Subject extents are derived from projected
// component envelopes and motion-path envelopes, then shared by every scene.
struct CompositionSubject {
    let id: String
    let bounds: CGRect
}

struct CompositionRuleSet {
    let safeViewport: CGRect
    let subjects: [CompositionSubject]

    func bounds(for ids: Set<String>) -> CGRect {
        subjects.filter { ids.contains($0.id) }
            .reduce(CGRect.null) { $0.union($1.bounds) }
    }

    var safetyEnvelope: CGRect {
        subjects.reduce(CGRect.null) { $0.union($1.bounds) }
    }
}

struct CameraPose {
    let zoom: CGFloat
    let focus: CGPoint
}

struct CameraTransform {
    let zoom: CGFloat
    let dx: CGFloat
    let dy: CGFloat
    let transformedEnvelope: CGRect
}

func projectedIsoBounds(origin: CGPoint, width: CGFloat, depth: CGFloat,
                        height: CGFloat, padding: CGFloat = 0) -> CGRect {
    var points: [CGPoint] = []
    for x in [CGFloat(0), width] {
        for y in [CGFloat(0), depth] {
            for z in [CGFloat(0), height] {
                points.append(isoPoint(origin: origin, x: x, y: y, z: z))
            }
        }
    }
    let minX = points.map(\.x).min() ?? origin.x
    let maxX = points.map(\.x).max() ?? origin.x
    let minY = points.map(\.y).min() ?? origin.y
    let maxY = points.map(\.y).max() ?? origin.y
    return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        .insetBy(dx: -padding, dy: -padding)
}

func quadraticPathBounds(from start: CGPoint, to end: CGPoint, control: CGPoint,
                         padding: CGFloat) -> CGRect {
    var points: [CGPoint] = []
    for step in 0...48 {
        let t = CGFloat(step) / 48
        let u = 1 - t
        points.append(CGPoint(x: u * u * start.x + 2 * u * t * control.x + t * t * end.x,
                              y: u * u * start.y + 2 * u * t * control.y + t * t * end.y))
    }
    let minX = points.map(\.x).min() ?? start.x
    let maxX = points.map(\.x).max() ?? end.x
    let minY = points.map(\.y).min() ?? start.y
    let maxY = points.map(\.y).max() ?? end.y
    return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        .insetBy(dx: -padding, dy: -padding)
}

func unionBounds(_ bounds: [CGRect]) -> CGRect {
    bounds.reduce(CGRect.null) { $0.union($1) }
}

let clientLayoutOrigin = CGPoint(x: 438, y: 390)
let balancerLayoutOrigin = CGPoint(x: 428, y: 700)
let compositionRules = CompositionRuleSet(
    safeViewport: CGRect(x: CGFloat(kWidth) * 0.045,
                         y: CGFloat(kHeight) * 0.16,
                         width: CGFloat(kWidth) * 0.91,
                         height: CGFloat(kHeight) * 0.56),
    subjects: {
        var subjects: [CompositionSubject] = []
        let clientObject = projectedIsoBounds(origin: clientLayoutOrigin,
                                              width: 165, depth: 118, height: 86, padding: 12)
        subjects.append(CompositionSubject(id: "client",
            bounds: clientObject.union(CGRect(x: 596, y: 425, width: 180, height: 62))))

        var serverBounds: [CGRect] = []
        for index in 0..<4 {
            let origin = serverOrigin(index)
            let object = projectedIsoBounds(origin: origin, width: 118, depth: 94,
                                            height: 116, padding: 10)
            let label = CGRect(x: serverTop(index).x - 66, y: 1128,
                               width: 132, height: 48)
            let bounds = object.union(label)
            serverBounds.append(bounds)
            subjects.append(CompositionSubject(id: "server-0\(index + 1)", bounds: bounds))
        }
        subjects.append(CompositionSubject(id: "server-pool", bounds: unionBounds(serverBounds)))

        let routerObject = projectedIsoBounds(origin: balancerLayoutOrigin,
                                              width: 190, depth: 145, height: 112, padding: 12)
        let routerLabel = CGRect(x: 640, y: 612, width: 276, height: 76)
        subjects.append(CompositionSubject(id: "load-balancer",
                                           bounds: routerObject.union(routerLabel)))

        let directPath = quadraticPathBounds(from: CGPoint(x: 497, y: 545),
                                             to: serverTop(0),
                                             control: CGPoint(x: 306, y: 660), padding: 58)
        subjects.append(CompositionSubject(id: "direct-path", bounds: directPath))
        subjects.append(CompositionSubject(id: "client-intake",
            bounds: quadraticPathBounds(from: CGPoint(x: 500, y: 548),
                                        to: CGPoint(x: 451, y: 665),
                                        control: CGPoint(x: 525, y: 592), padding: 58)))

        let fanBounds = (0..<4).map { index in
            quadraticPathBounds(from: CGPoint(x: 450, y: 850), to: serverTop(index),
                                control: serverRouteControl(index), padding: 58)
        }
        subjects.append(CompositionSubject(id: "fan-paths", bounds: unionBounds(fanBounds)))
        subjects.append(CompositionSubject(id: "opening-notes",
            bounds: CGRect(x: 78, y: 690, width: 382, height: 504)))
        subjects.append(CompositionSubject(id: "health-note",
            bounds: CGRect(x: 728, y: 766, width: 224, height: 116)))
        return subjects
    }())

func drawSubtitleLine(_ ctx: CGContext, line: String, keywords: [String], y: CGFloat, fontSize: CGFloat) {
    let font = getExcalifont(size: fontSize)
    let terms = line.split(whereSeparator: \.isWhitespace).map(String.init)
    guard !terms.isEmpty else { return }
    func width(_ text: String) -> CGFloat {
        let attributed = NSAttributedString(string: text, attributes: [.font: font])
        let ctLine = CTLineCreateWithAttributedString(attributed)
        return CGFloat(CTLineGetTypographicBounds(ctLine, nil, nil, nil))
    }
    let space = width(" ")
    let widths = terms.map(width)
    let total = widths.reduce(0, +) + space * CGFloat(max(0, terms.count - 1))
    var x = (CGFloat(kWidth) - total) / 2
    for (index, term) in terms.enumerated() {
        let keyword = term.trimmingCharacters(in: .punctuationCharacters).lowercased()
        let color = keywords.contains(keyword) ? Brand.accent : Brand.ink
        drawText(ctx, text: term, font: font, color: color,
                 at: CGPoint(x: x, y: y), align: .left)
        x += widths[index] + space
    }
}

func drawSubtitle(_ ctx: CGContext, cue: SubtitleCue?, time: Double) {
    guard let cue else { return }
    let fadeDuration = max(0.06, activeSubtitleStyle.fadeSeconds)
    let fadeIn = clamp(CGFloat((time - cue.start) / fadeDuration), 0, 1)
    let fadeOut = clamp(CGFloat((cue.end - time) / fadeDuration), 0, 1)
    let alpha = min(fadeIn, fadeOut)
    if alpha <= 0 { return }

    ctx.saveGState()
    ctx.setAlpha(alpha)
    // Clean, unboxed subtitles leave the architecture as the visual anchor.
    let isClosingCue = cue.sceneIndex >= 7
    let firstLineY: CGFloat = isClosingCue ? 1490 : 1454
    let secondLineY: CGFloat = isClosingCue ? 1530 : 1494
    let lines = Array(cue.lines.prefix(max(1, activeSubtitleStyle.maxLines)))
    let fontSize = CGFloat(activeSubtitleStyle.fontSize)
    if lines.count == 1 {
        drawSubtitleLine(ctx, line: lines[0], keywords: cue.keywords, y: firstLineY + 18, fontSize: fontSize)
    } else {
        drawSubtitleLine(ctx, line: lines[0], keywords: cue.keywords, y: firstLineY, fontSize: fontSize)
        drawSubtitleLine(ctx, line: lines[1], keywords: cue.keywords, y: secondLineY, fontSize: fontSize)
    }
    ctx.restoreGState()
}

func drawCallout(_ ctx: CGContext, rect: CGRect, title: String, fill: CGColor,
                 progress: CGFloat, textSize: CGFloat = 20) {
    guard progress > 0 else { return }
    ctx.saveGState()
    ctx.setAlpha(clamp(progress, 0, 1))
    let opaqueShape = CGPath(roundedRect: rect, cornerWidth: 20, cornerHeight: 20, transform: nil)
    ctx.setFillColor(fill)
    ctx.addPath(opaqueShape)
    ctx.fillPath()
    drawOrganicCard(ctx, rect: rect, fill: fill, stroke: Brand.ink, radius: 20, lineWidth: 1.8, progress: 1)
    drawText(ctx, text: title, font: getExcalifont(size: textSize), color: Brand.ink,
             at: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.36), align: .center)
    ctx.restoreGState()
}

func activeSceneIndex(_ time: Double) -> Int {
    return sceneTemplates.firstIndex(where: { time >= $0.start && time < $0.end }) ?? sceneTemplates.count - 1
}

func interpolatedCamera(_ time: Double) -> CameraPose {
    let currentIndex = activeSceneIndex(time)
    let current = sceneTemplates[currentIndex]
    let currentFocusBounds = compositionRules.bounds(for: current.focusSubjects)
    let currentFocus = CGPoint(x: currentFocusBounds.midX, y: currentFocusBounds.midY)
    let transitionStart = current.end - current.cameraTransition
    guard currentIndex + 1 < sceneTemplates.count, time > transitionStart else {
        return CameraPose(zoom: current.zoom, focus: currentFocus)
    }
    let next = sceneTemplates[currentIndex + 1]
    let nextFocusBounds = compositionRules.bounds(for: next.focusSubjects)
    let nextFocus = CGPoint(x: nextFocusBounds.midX, y: nextFocusBounds.midY)
    let u = easeInOutQuad(clamp(CGFloat((time - transitionStart) / current.cameraTransition), 0, 1))
    return CameraPose(zoom: current.zoom + (next.zoom - current.zoom) * u,
                      focus: CGPoint(x: currentFocus.x + (nextFocus.x - currentFocus.x) * u,
                                     y: currentFocus.y + (nextFocus.y - currentFocus.y) * u))
}

func safeCameraTransform(_ camera: CameraPose) -> CameraTransform {
    let safe = compositionRules.safeViewport
    let envelope = compositionRules.safetyEnvelope
    let fit = min(safe.width / envelope.width, safe.height / envelope.height)
    let zoom = min(camera.zoom, fit)
    let targetDX = safe.midX - camera.focus.x * zoom
    let targetDY = safe.midY - camera.focus.y * zoom
    let minDX = safe.minX - envelope.minX * zoom
    let maxDX = safe.maxX - envelope.maxX * zoom
    let minDY = safe.minY - envelope.minY * zoom
    let maxDY = safe.maxY - envelope.maxY * zoom
    let dx = min(max(targetDX, minDX), maxDX)
    let dy = min(max(targetDY, minDY), maxDY)
    let transformedEnvelope = CGRect(x: envelope.minX * zoom + dx,
                                     y: envelope.minY * zoom + dy,
                                     width: envelope.width * zoom,
                                     height: envelope.height * zoom)
    return CameraTransform(zoom: zoom, dx: dx, dy: dy,
                           transformedEnvelope: transformedEnvelope)
}

struct CameraBoundsAudit {
    let checkedFrames: Int
    let maximumOverflow: CGFloat
    let worstFrame: Int
    let minimumClearance: CGFloat
}

func verifyCameraBoundsAcrossAnimation() -> CameraBoundsAudit {
    let safe = compositionRules.safeViewport
    var maximumOverflow: CGFloat = 0
    var worstFrame = 0
    var minimumClearance = CGFloat.greatestFiniteMagnitude
    for frame in 0..<kTotalFrames {
        let time = compositionTime(for: Double(frame) / Double(kFPS))
        let transformed = safeCameraTransform(interpolatedCamera(time)).transformedEnvelope
        let clearances = [transformed.minX - safe.minX,
                          safe.maxX - transformed.maxX,
                          transformed.minY - safe.minY,
                          safe.maxY - transformed.maxY]
        let clearance = clearances.min() ?? 0
        if clearance < minimumClearance { minimumClearance = clearance }
        let overflow = max(0, -clearance)
        if overflow > maximumOverflow {
            maximumOverflow = overflow
            worstFrame = frame
        }
    }
    return CameraBoundsAudit(checkedFrames: kTotalFrames,
                             maximumOverflow: maximumOverflow,
                             worstFrame: worstFrame,
                             minimumClearance: minimumClearance)
}

func drawHookQueue(_ ctx: CGContext, time: Double) {
    let count = time < 1.6 ? 0 : (time < 2.35 ? 1 : (time < 3.1 ? 2 : (time < 3.85 ? 3 : 4)))
    let queueFade = 1 - phaseProgress(time, 4.0, 0.42)
    drawMetricChip(ctx, center: CGPoint(x: 388, y: 1150), text: "QUEUE \(count)",
                   fill: Brand.pastelPink, textColor: Brand.accent, width: 124,
                   progress: phaseProgress(time, 1.0, 0.45) * queueFade)
    guard time > 1.05 else { return }
    let pulse = 0.72 + 0.20 * sin(time * .pi * 2.1)
    ctx.saveGState()
    ctx.setStrokeColor(Brand.accent.copy(alpha: pulse)!)
    ctx.setAlpha(queueFade)
    ctx.setLineWidth(2.2)
    ctx.strokeEllipse(in: CGRect(x: 462, y: 1138, width: 18, height: 18))
    ctx.restoreGState()
}

func drawHealthFailure(_ ctx: CGContext, time: Double) {
    let top = serverTop(2)
    let appear = phaseProgress(time, 21.65, 0.48)
    guard appear > 0 else { return }
    ctx.saveGState()
    ctx.setAlpha(appear)
    let halo = CGRect(x: top.x - 25, y: top.y - 24, width: 50, height: 50)
    ctx.setFillColor(Brand.pastelPink.copy(alpha: 0.84)!)
    ctx.fillEllipse(in: halo)
    ctx.setStrokeColor(Brand.accent)
    ctx.setLineWidth(3.4)
    ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: top.x - 10, y: top.y - 10))
    ctx.addLine(to: CGPoint(x: top.x + 10, y: top.y + 10))
    ctx.move(to: CGPoint(x: top.x + 10, y: top.y - 10))
    ctx.addLine(to: CGPoint(x: top.x - 10, y: top.y + 10))
    ctx.strokePath()
    ctx.restoreGState()
}

func renderLoadBalancerFrame(frame: Int) -> CGImage {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: nil,
                        width: kWidth,
                        height: kHeight,
                        bitsPerComponent: 8,
                        bytesPerRow: kWidth * 4,
                        space: colorSpace,
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
    ctx.translateBy(x: 0, y: CGFloat(kHeight))
    ctx.scaleBy(x: 1, y: -1)
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    let narrationTime = Double(frame) / Double(kFPS)
    let time = compositionTime(for: narrationTime)
    ctx.setFillColor(Brand.paper)
    ctx.fill(CGRect(x: 0, y: 0, width: kWidth, height: kHeight))
    drawPaperDetails(ctx)

    drawText(ctx, text: "ENGINEERING WHITEBOARD  /  SYSTEM DESIGN",
             font: getMono(size: 15), color: Brand.secondary,
             at: CGPoint(x: 82, y: 76), align: .left)
    let scene = sceneTemplates[activeSceneIndex(time)]
    let titleAlpha = min(clamp(CGFloat((time - scene.start + 0.12) / 0.20), 0, 1),
                         clamp(CGFloat((scene.end - time) / 0.16), 0, 1))
    if titleAlpha > 0 {
        ctx.saveGState()
        ctx.setAlpha(titleAlpha)
        drawText(ctx, text: scene.heading, font: getExcalifont(size: 58), color: Brand.ink,
                 at: CGPoint(x: 82, y: 143), align: .left)
        drawAccentUnderline(ctx, x1: 84, y1: 204, x2: 410, y2: 204,
                            stroke: Brand.accent, lineWidth: 3.2, sag: 2.4, progress: 1)
        drawText(ctx, text: scene.annotation, font: getCaveat(size: 25), color: Brand.secondary,
                 at: CGPoint(x: 86, y: 228), align: .left)
        ctx.restoreGState()
    }

    let camera = safeCameraTransform(interpolatedCamera(time))
    ctx.saveGState()
    ctx.translateBy(x: camera.dx, y: camera.dy)
    ctx.scaleBy(x: camera.zoom, y: camera.zoom)
    drawIsoGrid(ctx, origin: CGPoint(x: 540, y: 865), rangeX: -6...6,
                rangeY: -6...6, step: 72)

    ctx.saveGState()
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)

    // Opening act: show the bottleneck directly, with every packet forced into one node.
    let directStart = CGPoint(x: 497, y: 545)
    let directEnd = serverTop(0)
    let directPacketEnd = CGPoint(x: directEnd.x, y: directEnd.y - 58)
    let directCtrl = CGPoint(x: 306, y: 660)
    let directPacketCtrl = CGPoint(x: directCtrl.x, y: directCtrl.y - 29)
    let directLineP = phaseProgress(time, 0.48, 0.54) * (1 - phaseProgress(time, 4.02, 0.45))
    drawIsoConnector(ctx, from: directStart, to: directEnd, ctrl: directCtrl,
                     stroke: Brand.accent, lineWidth: 3.2, progress: directLineP)
    if time > 2.15 && time < 5.05 {
        let hookCalloutP = phaseProgress(time, 2.08, 0.40) *
            (1 - phaseProgress(time, 4.02, 0.45))
        drawCallout(ctx, rect: CGRect(x: 88, y: 704, width: 240, height: 64),
                    title: "ALL → APP-01", fill: Brand.pastelPink,
                    progress: hookCalloutP, textSize: 19)
        ctx.saveGState()
        ctx.setAlpha(hookCalloutP)
        drawText(ctx, text: "one hot node", font: getCaveat(size: 23),
                 color: Brand.accent, at: CGPoint(x: 224, y: 782), align: .center)
        ctx.restoreGState()
    }

    // The load balancer appears, then reveals its clean one-to-many routing fan.
    let balancerP = phaseProgress(time, 3.58, 0.72)
    let clientOrigin = clientLayoutOrigin
    let balancerOrigin = balancerLayoutOrigin
    drawIsoClient(ctx, origin: clientOrigin, scale: 0.82,
                  stroke: Brand.ink, progress: phaseProgress(time, 0.58, 0.72))
    let clientLabelP = phaseProgress(time, 1.05, 0.40)
    drawAccentUnderline(ctx, x1: 588, y1: 462, x2: 632, y2: 462,
                        stroke: Brand.secondary.copy(alpha: 0.65)!, lineWidth: 1.5,
                        sag: 0, progress: clientLabelP)
    drawText(ctx, text: "CLIENT", font: getExcalifont(size: 21), color: Brand.ink,
             at: CGPoint(x: 682, y: 445), align: .center,
             clipProgress: clientLabelP)
    drawIsoLoadBalancer(ctx, origin: balancerOrigin, width: 190, depth: 145,
                        height: 112, progress: balancerP, ledPulse: CGFloat(time * 0.55))
    if balancerP > 0.7 {
        drawCallout(ctx, rect: CGRect(x: 650, y: 624, width: 254, height: 52),
                    title: "LOAD BALANCER", fill: Brand.pastelYellow,
                    progress: (balancerP - 0.7) / 0.3, textSize: 19)
    }

    // Request path from the client into the router.
    let clientOut = CGPoint(x: 500, y: 548)
    let lbIn = CGPoint(x: 451, y: 665)
    let clientCtrl = CGPoint(x: 525, y: 592)
    let intakeP = phaseProgress(time, 5.35, 0.54)
    drawIsoConnector(ctx, from: clientOut, to: lbIn, ctrl: clientCtrl,
                     stroke: Brand.ink, lineWidth: 2.5, progress: intakeP)

    // Healthy pool is drawn progressively, one reusable enclosed server object at a time.
    let requestEvents: [(Double, Double, Int)] = [
        (11.25, 12.10, 0), (11.80, 12.65, 1), (12.35, 13.20, 2), (12.90, 13.75, 3),
        (13.45, 14.30, 0), (14.00, 14.85, 1), (14.55, 15.40, 2), (15.10, 15.95, 3),
        (15.65, 16.50, 0), (16.15, 17.00, 1), (16.65, 17.50, 2), (17.15, 18.00, 3),
        (17.65, 18.50, 0), (18.15, 19.00, 1), (18.65, 19.50, 2), (19.15, 20.00, 3),
        (19.65, 20.50, 0), (20.15, 21.00, 1),
        (21.95, 22.80, 0), (22.50, 23.35, 1), (23.05, 23.90, 3),
        (23.60, 24.45, 0), (24.15, 25.00, 1), (24.70, 25.55, 3),
        (25.25, 26.10, 0), (25.80, 26.65, 1), (26.35, 27.20, 3),
        (26.90, 27.75, 0), (27.45, 28.30, 1), (28.00, 28.85, 3),
        (28.55, 29.40, 0), (29.10, 29.95, 1), (29.65, 30.50, 3),
        (30.60, 31.35, 0), (31.15, 31.90, 1), (31.70, 32.45, 3),
        (32.25, 33.00, 0), (32.80, 33.55, 1), (33.35, 34.10, 3)
    ]
    for index in 0..<4 {
        let revealStart = index == 0 ? 0.55 : 3.55 + Double(index - 1) * 0.20
        let serverP = phaseProgress(time, revealStart, index == 0 ? 0.72 : 0.55)
        guard serverP > 0 else { continue }
        let origin = serverOrigin(index)
        let pulse = CGFloat(time * (0.40 + Double(index) * 0.08))
        drawIsoServer(ctx, origin: origin, width: 118, depth: 94, height: 116,
                      fill: serverTint(index), stroke: Brand.ink,
                      progress: serverP, ledPulse: pulse)
        if serverP > 0.98 {
            let centerX = serverTop(index).x
            drawText(ctx, text: String(format: "APP-%02d", index + 1),
                     font: getExcalifont(size: 20), color: Brand.ink,
                     at: CGPoint(x: centerX, y: 1140), align: .center,
                     clipProgress: 1)
            if time < 5.2 && index == 0 {
                drawHookQueue(ctx, time: time)
            }
        }
    }

    // Hand-drawn one-to-many connectors stay visible behind the packets.
    for index in 0..<4 {
        let fanP = phaseProgress(time, 7.05 + Double(index) * 0.16, 0.64)
        let stroke: CGColor = (time > 21.85 && index == 2) ? Brand.secondary.copy(alpha: 0.56)! : Brand.ink
        let p = (time > 21.85 && index == 2) ? fanP * 0.75 : fanP
        drawIsoConnector(ctx, from: CGPoint(x: 450, y: 850), to: serverTop(index),
                         ctrl: serverRouteControl(index), stroke: stroke,
                         lineWidth: 2.25, dashed: time > 21.85 && index == 2, progress: p)
    }
    // Animated traffic: the first act piles requests on APP-01, then the router fans them out.
    for (start, end) in [(0.62, 1.44), (0.88, 1.70), (1.14, 1.96), (1.40, 2.22),
                         (1.66, 2.48), (2.08, 2.90), (2.50, 3.32), (2.92, 3.74),
                         (3.34, 4.16)] {
        let p = activeProgress(time, start, end)
        if p >= 0 {
            drawPremiumPacket(ctx, from: directStart, to: directPacketEnd, ctrl: directPacketCtrl,
                              progress: p, label: "REQ", color: Brand.pastelPink)
        }
    }
    for (start, end) in [(5.45, 6.21), (6.10, 6.86), (6.75, 7.51), (7.40, 8.16),
                         (8.05, 8.81), (8.70, 9.46), (9.35, 10.11), (10.00, 10.76),
                         (10.65, 11.41)] {
        let p = activeProgress(time, start, end)
        if p >= 0 {
            drawPremiumPacket(ctx, from: clientOut, to: lbIn, ctrl: clientCtrl,
                              progress: p * 0.92, label: "GET", color: Brand.pastelBlue)
        }
    }

    // Light up each route before its packet reaches the receiving server.
    for (start, end, index) in requestEvents where time >= start && time <= end {
        let progress = CGFloat((time - start) / (end - start))
        let alpha = 0.38 + 0.50 * sin(progress * .pi)
        ctx.saveGState()
        ctx.setAlpha(alpha)
        drawIsoConnector(ctx, from: CGPoint(x: 450, y: 850), to: serverTop(index),
                         ctrl: serverRouteControl(index), stroke: serverTint(index),
                         lineWidth: 6.2, progress: 1)
        let top = serverTop(index)
        ctx.setFillColor(serverTint(index).copy(alpha: 0.36)!)
        ctx.fillEllipse(in: CGRect(x: top.x - 33, y: top.y - 32, width: 66, height: 66))
        ctx.setStrokeColor(serverTint(index).copy(alpha: 0.92)!)
        ctx.setLineWidth(4.2)
        ctx.strokeEllipse(in: CGRect(x: top.x - 33, y: top.y - 32, width: 66, height: 66))
        ctx.restoreGState()
    }

    for (start, end, index) in requestEvents {
        let p = activeProgress(time, start, end)
        if p >= 0 {
            drawPremiumPacket(ctx, from: CGPoint(x: 450, y: 850), to: serverPacketLanding(index),
                              ctrl: serverPacketControl(index), progress: p,
                              label: "REQ", color: serverTint(index))
        }
    }

    // A red marker X and the dashed route make failed-node exclusion immediately legible.
    drawHealthFailure(ctx, time: time)
    if time >= 21.6 && time < 26.3 {
        drawCallout(ctx, rect: CGRect(x: 738, y: 777, width: 198, height: 58),
                    title: "SKIP APP-03", fill: Brand.pastelPink,
                    progress: phaseProgress(time, 21.82, 0.38), textSize: 18)
        drawText(ctx, text: "health check failed", font: getCaveat(size: 20),
                 color: Brand.accent, at: CGPoint(x: 837, y: 846), align: .center)
        let pingP = activeProgress(time, 20.75, 21.85)
        if pingP >= 0 {
            drawPremiumPacket(ctx, from: serverTop(2), to: CGPoint(x: 450, y: 850),
                              ctrl: serverRouteControl(2), progress: pingP,
                              label: "PING", color: Brand.pastelYellow)
        }
    }

    // Subtle arrival rings reinforce which server accepted each request.
    for (start, end, index) in requestEvents {
        if time >= start + 0.70 && time <= end + 0.45 {
            let pulse = 1 - clamp(CGFloat((time - start - 0.70) / 0.45), 0, 1)
            let center = serverTop(index)
            ctx.saveGState()
            ctx.setFillColor(serverTint(index).copy(alpha: 0.28 * pulse)!)
            ctx.fillEllipse(in: CGRect(x: center.x - 34, y: center.y - 33, width: 68, height: 68))
            ctx.setStrokeColor(serverTint(index).copy(alpha: 0.98 * pulse)!)
            ctx.setLineWidth(4.0)
            ctx.strokeEllipse(in: CGRect(x: center.x - 34, y: center.y - 33, width: 68, height: 68))
            ctx.restoreGState()
        }
    }

    ctx.endTransparencyLayer()
    ctx.restoreGState() // infrastructure alpha
    ctx.restoreGState() // camera

    let activeCue = subtitleCues.first(where: { narrationTime >= $0.start && narrationTime < $0.end })
    drawSubtitle(ctx, cue: activeCue, time: narrationTime)

    // Final scene: resolve the diagram into three clear takeaways and personal branding.
    let finale = phaseProgress(time, 31.5, 1.05)
    if finale > 0 {
        ctx.saveGState()
        ctx.setAlpha(finale)
        let card = CGRect(x: 72, y: 1316, width: 936, height: 148)
        let cardPath = CGPath(roundedRect: card, cornerWidth: 22, cornerHeight: 22, transform: nil)
        ctx.setFillColor(Brand.paper)
        ctx.addPath(cardPath)
        ctx.fillPath()
        drawOrganicCard(ctx, rect: card, fill: Brand.paper, stroke: Brand.ink,
                        radius: 22, lineWidth: 1.8, progress: finale)
        drawText(ctx, text: "THE TAKEAWAY", font: getCaveat(size: 25), color: Brand.secondary,
                 at: CGPoint(x: 98, y: 1322), align: .left,
                 clipProgress: clamp((finale - 0.16) / 0.54, 0, 1))
        drawMarkerHighlightWipe(ctx, rect: CGRect(x: 96, y: 1350, width: 194, height: 13),
                                 color: Brand.pastelYellow, opacity: 0.72,
                                 progress: phaseProgress(time, 31.78, 0.34))
        let points = [
            ("01", "Requests are shared across a healthy pool."),
            ("02", "Failed nodes leave rotation automatically."),
            ("03", "No single server takes every hit.")
        ]
        for (i, item) in points.enumerated() {
            let y = CGFloat(1363 + i * 30)
            drawText(ctx, text: item.0, font: getMono(size: 13), color: Brand.accent,
                     at: CGPoint(x: 100, y: y), align: .left,
                     clipProgress: phaseProgress(time, 31.86 + Double(i) * 0.18, 0.32))
            drawText(ctx, text: item.1, font: getExcalifont(size: 21), color: Brand.ink,
                     at: CGPoint(x: 140, y: y - 2), align: .left,
                     clipProgress: phaseProgress(time, 31.86 + Double(i) * 0.18, 0.32))
        }
        let brandP = phaseProgress(time, 32.32, 0.36)
        drawOrganicCard(ctx, rect: CGRect(x: 792, y: 1321, width: 192, height: 34),
                        fill: Brand.pastelGreen, stroke: Brand.ink, radius: 19,
                        lineWidth: 1.4, progress: brandP)
        drawText(ctx, text: "@ritik1842ba22a", font: getMono(size: 11), color: Brand.ink,
                 at: CGPoint(x: 888, y: 1328), align: .center, clipProgress: brandP)
        ctx.restoreGState()
    }

    return ctx.makeImage()!
}

// MARK: - H.264 Export

func exportLoadBalancerReel() {
    registerCustomFonts()
    let cameraAudit = verifyCameraBoundsAcrossAnimation()
    guard cameraAudit.maximumOverflow <= 0.5 else {
        fatalError("Camera safety envelope overflowed by \(cameraAudit.maximumOverflow) px at frame \(cameraAudit.worstFrame)")
    }
    print("Camera bounds verified: \(cameraAudit.checkedFrames) frames, max overflow \(cameraAudit.maximumOverflow) px, min clearance \(String(format: "%.2f", cameraAudit.minimumClearance)) px")
    let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let exportDir = root.appendingPathComponent("export")
    let outputPath = ProcessInfo.processInfo.environment["LOAD_BALANCER_OUTPUT_PATH"] ?? "export/how_load_balancer_works_reel_v3.mp4"
    let outURL = URL(fileURLWithPath: outputPath, relativeTo: root).standardizedFileURL
    try? FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? FileManager.default.removeItem(at: outURL)

    print("Rendering How a Load Balancer Works Reel: \(kTotalFrames) frames, \(kWidth)x\(kHeight) @ \(kFPS) FPS, \(kDurationSec)s")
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

    var milestones: [Int: String] = [
        30: "load_balancer_reel_01_hook.png",
        60: "load_balancer_reel_02_burst.png",
        150: "load_balancer_reel_05_balancer.png",
        300: "load_balancer_reel_10_routing.png",
        420: "load_balancer_reel_14_round_robin.png",
        600: "load_balancer_reel_20_pool.png",
        720: "load_balancer_reel_24_health.png",
        870: "load_balancer_reel_29_failover.png",
        990: "load_balancer_reel_33_takeaway.png",
        1050: "load_balancer_reel_35_branding.png"
    ]
    if let timing = reelVoiceTiming {
        milestones.removeAll()
        for scene in timing.sceneTimings {
            let midpoint = (scene.start + scene.end) / 2
            let frame = min(kTotalFrames - 1, max(0, Int(midpoint * Double(kFPS))))
            milestones[frame] = String(format: "load_balancer_voice_scene_%02d.png", scene.sceneIndex + 1)
        }
    }

    for frame in 0..<kTotalFrames {
        autoreleasepool {
            let image = renderLoadBalancerFrame(frame: frame)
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

exportLoadBalancerReel()
