import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers

// MARK: - Constants
let WIDTH = 1080
let HEIGHT = 1350
let OUTPUT_PATH = "/Users/mindshine/Desktop/ritworkspace/test/export/why_redis_feels_so_fast_sample.png"
let FONT_PATH = "/Users/mindshine/Desktop/ritworkspace/test/style-reference/fonts/Caveat.ttf"
let CREATOR_HANDLE = "@ritik1842ba22a"

// MARK: - Color Palette (Strictly from Design System)
struct RGB {
    let r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat
    init(_ hex: UInt32, _ a: CGFloat = 1.0) {
        self.r = CGFloat((hex >> 16) & 0xFF) / 255.0
        self.g = CGFloat((hex >> 8) & 0xFF) / 255.0
        self.b = CGFloat(hex & 0xFF) / 255.0
        self.a = a
    }
    init(r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat = 1.0) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }
    func withAlpha(_ alpha: CGFloat) -> RGB { RGB(r: r, g: g, b: b, a: alpha) }
    var cgColor: CGColor {
        CGColor(colorSpace: CGColorSpaceCreateDeviceRGB(), components: [r, g, b, a])!
    }
}

let cPaper       = RGB(0xF4F1E8) // Main warm paper background
let cInk         = RGB(0x171717) // Main black marker ink
let cSecondary   = RGB(0x787872) // Annotations & subtitles
let cAccent      = RGB(0xD64B32) // Underlines & emphasis
let cPastelBlue  = RGB(0xA9D7F5) // Client
let cPastelGreen = RGB(0xBDEBB0) // Cache (Redis)
let cPastelYell  = RGB(0xFCE79B) // App Server / notes
let cPastelPurp  = RGB(0xD7C4F5) // Response
let cPastelPink  = RGB(0xF7C1C7) // Persistent DB (PostgreSQL)

// MARK: - Pseudo-Random Deterministic Jitter
var seed: UInt64 = 42
func randomFloat() -> CGFloat {
    seed = (seed &* 6364136223846793005) &+ 1442695040888963407
    return CGFloat(Double(seed >> 32) / Double(UInt32.max))
}
func jitter(_ amount: CGFloat) -> CGFloat {
    (randomFloat() - 0.5) * 2.0 * amount
}

// MARK: - Fonts
var handFontName: String = "ChalkboardSE-Bold"

func setupFonts() {
    let fontURL = URL(fileURLWithPath: FONT_PATH)
    var error: Unmanaged<CFError>?
    if CTFontManagerRegisterFontsForURL(fontURL as CFURL, .process, &error) {
        print("Successfully registered Caveat font.")
        handFontName = "Caveat-Bold"
    } else {
        print("Using system fallback ChalkboardSE.")
        handFontName = "ChalkboardSE-Bold"
    }
}

func getHandFont(size: CGFloat, bold: Bool = true) -> CTFont {
    let name = bold ? "CaveatRoman-Bold" : "Caveat-Regular"
    if let f = CTFontCreateWithName(name as CFString, size, nil) as CTFont? {
        return f
    }
    return CTFontCreateWithName("ChalkboardSE-Bold" as CFString, size, nil)
}

func drawHandText(_ ctx: CGContext, _ text: String, x: CGFloat, y: CGFloat, size: CGFloat,
                  color: RGB, bold: Bool = true, align: TextAlign = .center) {
    let font = getHandFont(size: size, bold: bold)
    let attrs: [CFString: Any] = [
        kCTFontAttributeName: font,
        kCTForegroundColorAttributeName: color.cgColor
    ]
    let attrStr = CFAttributedStringCreate(kCFAllocatorDefault, text as CFString, attrs as CFDictionary)!
    let line = CTLineCreateWithAttributedString(attrStr)
    var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
    let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))

    let drawX: CGFloat
    switch align {
    case .left: drawX = x
    case .center: drawX = x - width / 2.0
    case .right: drawX = x - width
    }

    ctx.saveGState()
    ctx.translateBy(x: drawX, y: y + ascent * 0.35)
    ctx.scaleBy(x: 1, y: -1)
    ctx.textMatrix = .identity
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

func measureTextW(_ text: String, size: CGFloat, bold: Bool = true) -> CGFloat {
    let font = getHandFont(size: size, bold: bold)
    let attrs: [CFString: Any] = [kCTFontAttributeName: font]
    let attrStr = CFAttributedStringCreate(kCFAllocatorDefault, text as CFString, attrs as CFDictionary)!
    let line = CTLineCreateWithAttributedString(attrStr)
    return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
}

enum TextAlign { case left, center, right }

// MARK: - Excalidraw-Inspired Hand-Drawn Sketch Primitives

func drawSketchLine(_ ctx: CGContext, from p1: CGPoint, to p2: CGPoint, color: RGB, width: CGFloat = 3.0, roughness: CGFloat = 1.2) {
    ctx.saveGState()
    ctx.setStrokeColor(color.cgColor)
    ctx.setLineWidth(width)
    ctx.setLineCap(.round)

    // Pass 1
    let mid1 = CGPoint(x: (p1.x + p2.x)/2 + jitter(roughness * 1.5), y: (p1.y + p2.y)/2 + jitter(roughness * 1.5))
    ctx.beginPath()
    ctx.move(to: CGPoint(x: p1.x + jitter(roughness), y: p1.y + jitter(roughness)))
    ctx.addQuadCurve(to: CGPoint(x: p2.x + jitter(roughness), y: p2.y + jitter(roughness)), control: mid1)
    ctx.strokePath()

    // Pass 2 (slight offset for authentic marker double-stroke)
    let mid2 = CGPoint(x: (p1.x + p2.x)/2 + jitter(roughness * 1.2), y: (p1.y + p2.y)/2 + jitter(roughness * 1.2))
    ctx.setLineWidth(width * 0.75)
    ctx.beginPath()
    ctx.move(to: CGPoint(x: p1.x + jitter(roughness * 0.8), y: p1.y + jitter(roughness * 0.8)))
    ctx.addQuadCurve(to: CGPoint(x: p2.x + jitter(roughness * 0.8), y: p2.y + jitter(roughness * 0.8)), control: mid2)
    ctx.strokePath()

    ctx.restoreGState()
}

func drawSketchRect(_ ctx: CGContext, rect: CGRect, radius: CGFloat, fill: RGB?, stroke: RGB = cInk, lineWidth: CGFloat = 3.5, dashed: Bool = false) {
    ctx.saveGState()

    // Fill
    if let f = fill {
        let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        ctx.setFillColor(f.cgColor)
        ctx.addPath(path)
        ctx.fillPath()
    }

    // Hand-drawn sketch border (multiple passes with organic curvature)
    ctx.setStrokeColor(stroke.cgColor)
    ctx.setLineWidth(lineWidth)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    if dashed {
        let dashes: [CGFloat] = [10, 8]
        ctx.setLineDash(phase: 0, lengths: dashes)
        let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
        return
    }

    // 4 sketch borders with rounded corners
    let r = radius
    let minX = rect.minX, maxX = rect.maxX, minY = rect.minY, maxY = rect.maxY

    for pass in 0..<2 {
        let jit: CGFloat = pass == 0 ? 1.0 : 0.6
        ctx.setLineWidth(pass == 0 ? lineWidth : lineWidth * 0.75)

        // Top line
        drawSketchLine(ctx, from: CGPoint(x: minX + r, y: minY), to: CGPoint(x: maxX - r, y: minY), color: stroke, width: lineWidth * (pass == 0 ? 1.0 : 0.75), roughness: jit)
        // Right line
        drawSketchLine(ctx, from: CGPoint(x: maxX, y: minY + r), to: CGPoint(x: maxX, y: maxY - r), color: stroke, width: lineWidth * (pass == 0 ? 1.0 : 0.75), roughness: jit)
        // Bottom line
        drawSketchLine(ctx, from: CGPoint(x: maxX - r, y: maxY), to: CGPoint(x: minX + r, y: maxY), color: stroke, width: lineWidth * (pass == 0 ? 1.0 : 0.75), roughness: jit)
        // Left line
        drawSketchLine(ctx, from: CGPoint(x: minX, y: maxY - r), to: CGPoint(x: minX, y: minY + r), color: stroke, width: lineWidth * (pass == 0 ? 1.0 : 0.75), roughness: jit)

        // Corners (curves)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: minX + r + jitter(jit), y: minY + jitter(jit)))
        ctx.addQuadCurve(to: CGPoint(x: minX + jitter(jit), y: minY + r + jitter(jit)), control: CGPoint(x: minX + jitter(jit), y: minY + jitter(jit)))
        ctx.strokePath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: maxX - r + jitter(jit), y: minY + jitter(jit)))
        ctx.addQuadCurve(to: CGPoint(x: maxX + jitter(jit), y: minY + r + jitter(jit)), control: CGPoint(x: maxX + jitter(jit), y: minY + jitter(jit)))
        ctx.strokePath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: maxX + jitter(jit), y: maxY - r + jitter(jit)))
        ctx.addQuadCurve(to: CGPoint(x: maxX - r + jitter(jit), y: maxY + jitter(jit)), control: CGPoint(x: maxX + jitter(jit), y: maxY + jitter(jit)))
        ctx.strokePath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: minX + jitter(jit), y: maxY - r + jitter(jit)))
        ctx.addQuadCurve(to: CGPoint(x: minX + r + jitter(jit), y: maxY + jitter(jit)), control: CGPoint(x: minX + jitter(jit), y: maxY + jitter(jit)))
        ctx.strokePath()
    }

    ctx.restoreGState()
}

func drawSketchArrowDown(_ ctx: CGContext, from p1: CGPoint, to p2: CGPoint, color: RGB = cInk, width: CGFloat = 3.0) {
    drawSketchLine(ctx, from: p1, to: p2, color: color, width: width, roughness: 1.0)

    // Hand-drawn arrowhead wings
    let wingLen: CGFloat = 14
    let leftWing = CGPoint(x: p2.x - wingLen + jitter(1.0), y: p2.y - wingLen + jitter(1.0))
    let rightWing = CGPoint(x: p2.x + wingLen + jitter(1.0), y: p2.y - wingLen + jitter(1.0))

    drawSketchLine(ctx, from: p2, to: leftWing, color: color, width: width, roughness: 0.8)
    drawSketchLine(ctx, from: p2, to: rightWing, color: color, width: width, roughness: 0.8)
}

func drawCurvedPointer(_ ctx: CGContext, from start: CGPoint, control: CGPoint, to end: CGPoint, color: RGB = cSecondary) {
    ctx.saveGState()
    ctx.setStrokeColor(color.cgColor)
    ctx.setLineWidth(2.5)
    ctx.setLineCap(.round)

    ctx.beginPath()
    ctx.move(to: start)
    ctx.addQuadCurve(to: end, control: control)
    ctx.strokePath()

    // Small arrowhead at end
    let dx = end.x - control.x
    let dy = end.y - control.y
    let angle = atan2(dy, dx)
    let arrowLen: CGFloat = 12

    let pA = CGPoint(x: end.x - arrowLen * cos(angle - 0.5), y: end.y - arrowLen * sin(angle - 0.5))
    let pB = CGPoint(x: end.x - arrowLen * cos(angle + 0.5), y: end.y - arrowLen * sin(angle + 0.5))

    ctx.beginPath()
    ctx.move(to: end)
    ctx.addLine(to: pA)
    ctx.move(to: end)
    ctx.addLine(to: pB)
    ctx.strokePath()
    ctx.restoreGState()
}

func drawSunburstMarks(_ ctx: CGContext, center: CGPoint, color: RGB = cAccent, length: CGFloat = 16) {
    ctx.saveGState()
    ctx.setStrokeColor(color.cgColor)
    ctx.setLineWidth(3.0)
    ctx.setLineCap(.round)

    // Left tick (\)
    ctx.beginPath()
    ctx.move(to: CGPoint(x: center.x - 18, y: center.y - 6))
    ctx.addLine(to: CGPoint(x: center.x - 28, y: center.y - 18))
    ctx.strokePath()

    // Center tick (|)
    ctx.beginPath()
    ctx.move(to: CGPoint(x: center.x, y: center.y - 8))
    ctx.addLine(to: CGPoint(x: center.x, y: center.y - 24))
    ctx.strokePath()

    // Right tick (/)
    ctx.beginPath()
    ctx.move(to: CGPoint(x: center.x + 18, y: center.y - 6))
    ctx.addLine(to: CGPoint(x: center.x + 28, y: center.y - 18))
    ctx.strokePath()

    ctx.restoreGState()
}

func drawSketchPill(_ ctx: CGContext, text: String, cx: CGFloat, cy: CGFloat, bg: RGB, stroke: RGB = cInk, fontSize: CGFloat = 26) {
    let tw = measureTextW(text, size: fontSize)
    let pw = tw + 44
    let ph = fontSize + 20
    let rect = CGRect(x: cx - pw/2, y: cy - ph/2, width: pw, height: ph)
    drawSketchRect(ctx, rect: rect, radius: ph/2, fill: bg, stroke: stroke, lineWidth: 2.5)
    drawHandText(ctx, text, x: cx, y: cy, size: fontSize, color: stroke)
}

// MARK: - Main Canvas Composition
func main() {
    setupFonts()

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
    guard let ctx = CGContext(data: nil, width: WIDTH, height: HEIGHT, bitsPerComponent: 8,
                              bytesPerRow: WIDTH * 4, space: colorSpace, bitmapInfo: bitmapInfo) else {
        fatalError("Failed to create CGContext")
    }

    // Set origin to Top-Left
    ctx.translateBy(x: 0, y: CGFloat(HEIGHT))
    ctx.scaleBy(x: 1, y: -1)

    // 1. Warm Paper Canvas Background
    ctx.setFillColor(cPaper.cgColor)
    ctx.fill(CGRect(x: 0, y: 0, width: WIDTH, height: HEIGHT))

    // 2. Top Episode Badge (SYSTEM DESIGN / 02)
    let badgeX: CGFloat = 240
    let badgeY: CGFloat = 52
    drawSketchPill(ctx, text: "SYSTEM DESIGN / 02", cx: badgeX, cy: badgeY, bg: cPastelYell.withAlpha(0.7), stroke: cInk, fontSize: 26)
    drawSunburstMarks(ctx, center: CGPoint(x: badgeX + 160, y: badgeY - 5), color: cAccent, length: 12)

    // 3. Headline & Red Marker Underline
    let titleY: CGFloat = 135
    drawHandText(ctx, "Why Redis Feels So Fast", x: 80, y: titleY, size: 74, color: cInk, bold: true, align: .left)

    // Red marker underline under "Feels So Fast"
    let underlineStartX: CGFloat = 485
    let underlineEndX: CGFloat = 875
    drawSketchLine(ctx, from: CGPoint(x: underlineStartX, y: titleY + 44),
                   to: CGPoint(x: underlineEndX, y: titleY + 42), color: cAccent, width: 4.5, roughness: 1.0)

    // Subtitle
    let subtitleY: CGFloat = 205
    drawHandText(ctx, "A whiteboard view of cache vs database access", x: 80, y: subtitleY, size: 34, color: cSecondary, bold: false, align: .left)


    // 4. Main Architecture Diagram (Two Columns)
    // Left Column: Redis Cache Flow (cx = 280)
    // Right Column: PostgreSQL Flow (cx = 740)
    let leftCX: CGFloat = 280
    let rightCX: CGFloat = 740
    let nodeW: CGFloat = 260
    let nodeH: CGFloat = 56
    let nodeR: CGFloat = 20

    let commonRespY: CGFloat = 535

    // --- Left Flow ---
    // Node 1: Client
    let lClientY: CGFloat = 265
    drawSketchRect(ctx, rect: CGRect(x: leftCX - nodeW/2, y: lClientY, width: nodeW, height: nodeH),
                   radius: nodeR, fill: cPastelBlue, stroke: cInk, lineWidth: 3.0)
    drawHandText(ctx, "Client", x: leftCX, y: lClientY + nodeH/2, size: 36, color: cInk)

    // Arrow to Redis
    drawSketchArrowDown(ctx, from: CGPoint(x: leftCX, y: lClientY + nodeH), to: CGPoint(x: leftCX, y: lClientY + nodeH + 46))

    // Node 2: Redis Cache
    let lRedisY: CGFloat = lClientY + nodeH + 46
    drawSketchRect(ctx, rect: CGRect(x: leftCX - nodeW/2, y: lRedisY, width: nodeW, height: nodeH + 10),
                   radius: nodeR, fill: cPastelGreen, stroke: cInk, lineWidth: 3.5)
    drawHandText(ctx, "Redis Cache", x: leftCX, y: lRedisY + (nodeH + 10)/2, size: 36, color: cInk)

    // Side accent lines on Redis box
    drawSunburstMarks(ctx, center: CGPoint(x: leftCX - nodeW/2 - 14, y: lRedisY + 34), color: cAccent, length: 14)

    // Pointer annotation: in-memory (RAM)
    drawHandText(ctx, "in-memory", x: leftCX + nodeW/2 + 75, y: lRedisY + 6, size: 26, color: cSecondary, align: .center)
    drawHandText(ctx, "(RAM)", x: leftCX + nodeW/2 + 75, y: lRedisY + 32, size: 26, color: cSecondary, align: .center)
    drawCurvedPointer(ctx, from: CGPoint(x: leftCX + nodeW/2 + 70, y: lRedisY + 45),
                      control: CGPoint(x: leftCX + nodeW/2 + 45, y: lRedisY + 70),
                      to: CGPoint(x: leftCX + nodeW/2 + 6, y: lRedisY + 45), color: cSecondary)

    // Highlight oval: ~ sub-ms
    let submsX = leftCX + nodeW/2 + 30
    let submsY = lRedisY + nodeH + 40
    drawSketchPill(ctx, text: "~ sub-ms", cx: submsX + 45, cy: submsY, bg: cPastelYell, stroke: cInk, fontSize: 26)
    drawSketchLine(ctx, from: CGPoint(x: submsX + 10, y: submsY + 16), to: CGPoint(x: submsX + 80, y: submsY + 16), color: cAccent, width: 2.5)

    // Arrow to Response
    drawSketchArrowDown(ctx, from: CGPoint(x: leftCX, y: lRedisY + nodeH + 10), to: CGPoint(x: leftCX, y: commonRespY))

    // Node 3: Response (Purple)
    drawSketchRect(ctx, rect: CGRect(x: leftCX - nodeW/2, y: commonRespY, width: nodeW, height: nodeH),
                   radius: nodeR, fill: cPastelPurp, stroke: cInk, lineWidth: 3.0)
    drawHandText(ctx, "Response", x: leftCX, y: commonRespY + nodeH/2, size: 36, color: cInk)


    // --- Right Flow ---
    // Node 1: Client
    let rClientY: CGFloat = 265
    drawSketchRect(ctx, rect: CGRect(x: rightCX - nodeW/2, y: rClientY, width: nodeW, height: nodeH),
                   radius: nodeR, fill: cPastelBlue, stroke: cInk, lineWidth: 3.0)
    drawHandText(ctx, "Client", x: rightCX, y: rClientY + nodeH/2, size: 36, color: cInk)

    // Arrow to App Server
    drawSketchArrowDown(ctx, from: CGPoint(x: rightCX, y: rClientY + nodeH), to: CGPoint(x: rightCX, y: rClientY + nodeH + 28))

    // Node 2: App Server
    let rAppY: CGFloat = rClientY + nodeH + 28
    drawSketchRect(ctx, rect: CGRect(x: rightCX - nodeW/2, y: rAppY, width: nodeW, height: nodeH),
                   radius: nodeR, fill: cPastelYell, stroke: cInk, lineWidth: 3.0)
    drawHandText(ctx, "App Server", x: rightCX, y: rAppY + nodeH/2, size: 36, color: cInk)

    // Arrow to PostgreSQL
    drawSketchArrowDown(ctx, from: CGPoint(x: rightCX, y: rAppY + nodeH), to: CGPoint(x: rightCX, y: rAppY + nodeH + 28))

    // Node 3: PostgreSQL (Pink)
    let rPgY: CGFloat = rAppY + nodeH + 28
    drawSketchRect(ctx, rect: CGRect(x: rightCX - nodeW/2 - 12, y: rPgY, width: nodeW + 24, height: nodeH + 8),
                   radius: nodeR, fill: cPastelPink, stroke: cInk, lineWidth: 3.5)
    drawHandText(ctx, "PostgreSQL", x: rightCX, y: rPgY + (nodeH + 8)/2, size: 36, color: cInk)

    // Pointer annotation: disk + indexes (e.g. B-Tree)
    drawHandText(ctx, "disk +", x: rightCX + nodeW/2 + 85, y: rPgY - 14, size: 24, color: cSecondary, align: .center)
    drawHandText(ctx, "indexes", x: rightCX + nodeW/2 + 85, y: rPgY + 10, size: 24, color: cSecondary, align: .center)
    drawHandText(ctx, "(e.g. B-Tree)", x: rightCX + nodeW/2 + 85, y: rPgY + 34, size: 21, color: cSecondary, align: .center)
    drawCurvedPointer(ctx, from: CGPoint(x: rightCX + nodeW/2 + 40, y: rPgY + 14),
                      control: CGPoint(x: rightCX + nodeW/2 + 25, y: rPgY + 22),
                      to: CGPoint(x: rightCX + nodeW/2 + 14, y: rPgY + 25), color: cSecondary)

    // Highlight oval: usually slower than cache
    let slowX = rightCX + nodeW/2 + 85
    let slowY = commonRespY + 6
    drawSketchPill(ctx, text: "usually slower", cx: slowX, cy: slowY - 14, bg: cPastelYell, stroke: cInk, fontSize: 23)
    drawHandText(ctx, "than cache", x: slowX, y: slowY + 12, size: 23, color: cInk)

    // Arrow to Response
    drawSketchArrowDown(ctx, from: CGPoint(x: rightCX, y: rPgY + nodeH + 8), to: CGPoint(x: rightCX, y: commonRespY))

    // Node 4: Response (Purple)
    drawSketchRect(ctx, rect: CGRect(x: rightCX - nodeW/2, y: commonRespY, width: nodeW, height: nodeH),
                   radius: nodeR, fill: cPastelPurp, stroke: cInk, lineWidth: 3.0)
    drawHandText(ctx, "Response", x: rightCX, y: commonRespY + nodeH/2, size: 36, color: cInk)


    // 5. Dashed Note Boxes (Below Flow)
    let dashW: CGFloat = 390
    let dashH: CGFloat = 108
    let dashY: CGFloat = 635

    // Left dashed box
    let lDashRect = CGRect(x: leftCX - dashW/2, y: dashY, width: dashW, height: dashH)
    drawSketchRect(ctx, rect: lDashRect, radius: 18, fill: nil, stroke: cInk, lineWidth: 2.2, dashed: true)
    drawHandText(ctx, "Use Redis for", x: leftCX, y: dashY + 26, size: 28, color: cInk)
    drawHandText(ctx, "sessions, caching,", x: leftCX, y: dashY + 54, size: 28, color: cInk)
    drawHandText(ctx, "and rate limits.", x: leftCX, y: dashY + 82, size: 28, color: cInk)
    drawSunburstMarks(ctx, center: CGPoint(x: lDashRect.minX - 10, y: dashY + 20), color: cAccent, length: 12)

    // Right dashed box
    let rDashRect = CGRect(x: rightCX - dashW/2, y: dashY, width: dashW, height: dashH)
    drawSketchRect(ctx, rect: rDashRect, radius: 18, fill: nil, stroke: cInk, lineWidth: 2.2, dashed: true)
    drawHandText(ctx, "Use Postgres for", x: rightCX, y: dashY + 26, size: 28, color: cInk)
    drawHandText(ctx, "durable relational", x: rightCX, y: dashY + 54, size: 28, color: cInk)
    drawHandText(ctx, "data.", x: rightCX, y: dashY + 82, size: 28, color: cInk)
    drawSunburstMarks(ctx, center: CGPoint(x: rDashRect.maxX + 18, y: dashY + 20), color: cAccent, length: 12)


    // 6. Summary Comparison Box (Large Sketched Table)
    let compX: CGFloat = 70
    let compY: CGFloat = 785
    let compW: CGFloat = CGFloat(WIDTH) - 140
    let compH: CGFloat = 300
    let compRect = CGRect(x: compX, y: compY, width: compW, height: compH)

    drawSketchRect(ctx, rect: compRect, radius: 30, fill: nil, stroke: cInk, lineWidth: 3.5)

    // Vertical Divider Line in the middle
    drawSketchLine(ctx, from: CGPoint(x: compRect.midX, y: compY + 20),
                   to: CGPoint(x: compRect.midX, y: compY + compH - 20), color: cInk, width: 2.5)

    // Left Column Header: Redis Pill
    drawSketchPill(ctx, text: "Redis", cx: compX + compW/4, cy: compY + 45, bg: cPastelGreen, stroke: cInk, fontSize: 32)
    // Left Bullet Points
    let bLX = compX + 50
    let bY1 = compY + 105
    drawHandText(ctx, "•  RAM (in-memory)", x: bLX, y: bY1, size: 30, color: cInk, align: .left)
    drawHandText(ctx, "•  fast lookup", x: bLX, y: bY1 + 45, size: 30, color: cInk, align: .left)
    drawHandText(ctx, "•  great for cache", x: bLX, y: bY1 + 90, size: 30, color: cInk, align: .left)

    // Right Column Header: PostgreSQL Pill
    drawSketchPill(ctx, text: "PostgreSQL", cx: compX + (compW * 3)/4, cy: compY + 45, bg: cPastelPink, stroke: cInk, fontSize: 32)
    // Right Bullet Points
    let bRX = compRect.midX + 45
    drawHandText(ctx, "•  durable storage", x: bRX, y: bY1, size: 30, color: cInk, align: .left)
    drawHandText(ctx, "•  rich queries (joins, filters, etc.)", x: bRX, y: bY1 + 45, size: 30, color: cInk, align: .left)
    drawHandText(ctx, "•  source of truth", x: bRX, y: bY1 + 90, size: 30, color: cInk, align: .left)


    // 7. Bottom Practical Takeaway in Accent
    let takeY: CGFloat = 1145
    let takeText = "Right tool, right workload."
    let takeW = measureTextW(takeText, size: 52)
    drawSunburstMarks(ctx, center: CGPoint(x: CGFloat(WIDTH)/2 - takeW/2 - 35, y: takeY + 14), color: cAccent, length: 16)
    drawHandText(ctx, takeText, x: CGFloat(WIDTH)/2, y: takeY, size: 52, color: cAccent, bold: true)
    drawSunburstMarks(ctx, center: CGPoint(x: CGFloat(WIDTH)/2 + takeW/2 + 35, y: takeY + 14), color: cAccent, length: 16)

    // Takeaway underline
    drawSketchLine(ctx, from: CGPoint(x: CGFloat(WIDTH)/2 - takeW/2 - 10, y: takeY + 38),
                   to: CGPoint(x: CGFloat(WIDTH)/2 + takeW/2 + 10, y: takeY + 36), color: cAccent, width: 4.5)

    // 8. Creator Signature / Handle
    let footerY: CGFloat = 1245
    let handleW = measureTextW(CREATOR_HANDLE, size: 34)
    drawSketchLine(ctx, from: CGPoint(x: CGFloat(WIDTH)/2 - handleW/2 - 60, y: footerY + 14),
                   to: CGPoint(x: CGFloat(WIDTH)/2 - handleW/2 - 15, y: footerY + 14), color: cSecondary, width: 2.0)
    drawHandText(ctx, CREATOR_HANDLE, x: CGFloat(WIDTH)/2, y: footerY, size: 34, color: cSecondary, bold: false)
    drawSketchLine(ctx, from: CGPoint(x: CGFloat(WIDTH)/2 + handleW/2 + 15, y: footerY + 14),
                   to: CGPoint(x: CGFloat(WIDTH)/2 + handleW/2 + 60, y: footerY + 14), color: cSecondary, width: 2.0)


    // Save PNG
    guard let cgImg = ctx.makeImage() else { fatalError("Could not make image") }
    let url = URL(fileURLWithPath: OUTPUT_PATH)
    if let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) {
        CGImageDestinationAddImage(dest, cgImg, nil)
        CGImageDestinationFinalize(dest)
        print("✅ SUCCESS! Generated whiteboard sample at: \(OUTPUT_PATH)")
    }
}

main()
