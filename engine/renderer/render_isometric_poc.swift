import Foundation
import CoreGraphics
import CoreText
import AVFoundation
import ImageIO
import AppKit

// MARK: - Constants & Tokens
let kWidth = 1080
let kHeight = 1920
let kFPS: Int32 = 30
let kDurationSec = 10.0
let kTotalFrames = Int(kDurationSec * Double(kFPS)) // 300 frames

// Brand Palette Tokens
struct Brand {
    static let paper = CGColor(red: 0.957, green: 0.945, blue: 0.910, alpha: 1.0)       // #F4F1E8
    static let ink = CGColor(red: 0.090, green: 0.090, blue: 0.090, alpha: 1.0)         // #171717
    static let secondary = CGColor(red: 0.471, green: 0.471, blue: 0.447, alpha: 1.0)   // #787872
    static let accent = CGColor(red: 0.839, green: 0.294, blue: 0.196, alpha: 1.0)      // #D64B32
    
    static let pastelBlue = CGColor(red: 0.663, green: 0.843, blue: 0.961, alpha: 1.0)  // #A9D7F5
    static let pastelBlueSide1 = CGColor(red: 0.541, green: 0.745, blue: 0.890, alpha: 1.0) // #8ABEE3
    static let pastelBlueSide2 = CGColor(red: 0.447, green: 0.655, blue: 0.800, alpha: 1.0) // #72A7CC
    
    static let pastelGreen = CGColor(red: 0.741, green: 0.922, blue: 0.690, alpha: 1.0) // #BDEBB0
    static let pastelGreenDark = CGColor(red: 0.25, green: 0.62, blue: 0.28, alpha: 1.0)
    static let pastelYellow = CGColor(red: 0.988, green: 0.906, blue: 0.608, alpha: 1.0)// #FCE79B
    static let pastelPurple = CGColor(red: 0.843, green: 0.769, blue: 0.961, alpha: 1.0)// #D7C4F5
    static let pastelPink = CGColor(red: 0.969, green: 0.757, blue: 0.780, alpha: 1.0)  // #F7C1C7
    static let pastelOrange = CGColor(red: 0.961, green: 0.690, blue: 0.255, alpha: 1.0)// #F5B041
    
    static let gridLine = CGColor(red: 0.88, green: 0.86, blue: 0.82, alpha: 0.55)
    static let cardBg = CGColor(red: 0.988, green: 0.980, blue: 0.960, alpha: 1.0)
}

// Number Formatter
let numFormatter: NumberFormatter = {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    return f
}()

func formatNumber(_ val: Int) -> String {
    return numFormatter.string(from: NSNumber(value: val)) ?? "\(val)"
}

// MARK: - Font Management
var caveatFontName: String = "Helvetica-Bold"
func registerFonts() {
    let fontPath = "/Users/mindshine/Desktop/ritworkspace/test/style-reference/fonts/Caveat.ttf"
    let url = URL(fileURLWithPath: fontPath)
    if let dataProvider = CGDataProvider(url: url as CFURL),
       let font = CGFont(dataProvider) {
        var error: Unmanaged<CFError>?
        if CTFontManagerRegisterGraphicsFont(font, &error) {
            if let postScriptName = font.postScriptName as String? {
                caveatFontName = postScriptName
            }
        } else if let postScriptName = font.postScriptName as String? {
            caveatFontName = postScriptName
        }
    }
}

func getHandwrittenFont(size: CGFloat) -> CTFont {
    return CTFontCreateWithName(caveatFontName as CFString, size, nil)
}

func getMonoFont(size: CGFloat, bold: Bool = false) -> CTFont {
    let name = bold ? "Menlo-Bold" : "Menlo"
    return CTFontCreateWithName(name as CFString, size, nil)
}

// MARK: - Isometric Math
let cosIso: CGFloat = 0.8829 // cos(28°)
let sinIso: CGFloat = 0.4695 // sin(28°)
let isoOriginX: CGFloat = 540.0
let isoOriginY: CGFloat = 830.0

// In top-down coordinates: elevation Z points UP (which is -Z in screen Y)
func projectIso(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CGPoint {
    let sx = isoOriginX + (x - y) * cosIso
    let sy = isoOriginY + (x + y) * sinIso - z
    return CGPoint(x: sx, y: sy)
}

// MARK: - Core Graphics Helpers (Top-Down Coordinate System)
func drawText(_ ctx: CGContext, text: String, font: CTFont, color: CGColor, at point: CGPoint, align: NSTextAlignment = .left) {
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color
    ]
    let attrStr = NSAttributedString(string: text, attributes: attrs)
    let line = CTLineCreateWithAttributedString(attrStr)
    var ascent: CGFloat = 0
    var descent: CGFloat = 0
    var leading: CGFloat = 0
    let width = CTLineGetTypographicBounds(line, &ascent, &descent, &leading)
    
    var originX = point.x
    if align == .center {
        originX -= CGFloat(width) / 2.0
    } else if align == .right {
        originX -= CGFloat(width)
    }
    let originY = point.y + ascent
    
    // CoreText renders upside down in a flipped coordinate system, so we invert Y locally
    ctx.saveGState()
    ctx.translateBy(x: originX, y: originY)
    ctx.scaleBy(x: 1.0, y: -1.0)
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

func drawPill(_ ctx: CGContext, rect: CGRect, fill: CGColor, stroke: CGColor, lineWidth: CGFloat = 2.5) {
    let radius = rect.height / 2.0
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.saveGState()
    ctx.setFillColor(fill)
    ctx.addPath(path)
    ctx.fillPath()
    
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(lineWidth)
    ctx.addPath(path)
    ctx.strokePath()
    ctx.restoreGState()
}

func drawRoundedCard(_ ctx: CGContext, rect: CGRect, fill: CGColor, stroke: CGColor, radius: CGFloat = 16, lineWidth: CGFloat = 2.5, dashed: Bool = false) {
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.saveGState()
    ctx.setFillColor(fill)
    ctx.addPath(path)
    ctx.fillPath()
    
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(lineWidth)
    if dashed {
        let dashes: [CGFloat] = [8, 5]
        ctx.setLineDash(phase: 0, lengths: dashes)
    }
    ctx.addPath(path)
    ctx.strokePath()
    ctx.restoreGState()
}

// MARK: - Scene Components Rendering

// 1. Isometric Grid Floor
func drawIsoGrid(_ ctx: CGContext) {
    ctx.saveGState()
    ctx.setStrokeColor(Brand.gridLine)
    ctx.setLineWidth(1.0)
    
    let range: CGFloat = 400.0
    let step: CGFloat = 50.0
    
    var x = -range
    while x <= range {
        let p1 = projectIso(x, -range, 0)
        let p2 = projectIso(x, range, 0)
        ctx.move(to: p1)
        ctx.addLine(to: p2)
        x += step
    }
    
    var y = -range
    while y <= range {
        let p1 = projectIso(-range, y, 0)
        let p2 = projectIso(range, y, 0)
        ctx.move(to: p1)
        ctx.addLine(to: p2)
        y += step
    }
    ctx.strokePath()
    ctx.restoreGState()
}

// 2. User Peg (Wooden pawn avatar)
func drawUserPeg(_ ctx: CGContext, at worldPos: (x: CGFloat, y: CGFloat, z: CGFloat), color: CGColor, scale: CGFloat = 1.0) {
    let basePt = projectIso(worldPos.x, worldPos.y, worldPos.z)
    
    ctx.saveGState()
    // Shadow on platform
    let shadowRect = CGRect(x: basePt.x - 11 * scale, y: basePt.y - 4 * scale, width: 22 * scale, height: 8 * scale)
    ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 0.15))
    ctx.fillEllipse(in: shadowRect)
    
    // Body (cylinder / cone pointing up in -Y)
    let h: CGFloat = 36.0 * scale
    let w: CGFloat = 17.0 * scale
    let headR: CGFloat = 8.5 * scale
    
    let bodyPath = CGMutablePath()
    bodyPath.move(to: CGPoint(x: basePt.x - w/2, y: basePt.y))
    bodyPath.addQuadCurve(to: CGPoint(x: basePt.x - w/3, y: basePt.y - h + headR), control: CGPoint(x: basePt.x - w/2, y: basePt.y - h/2))
    bodyPath.addLine(to: CGPoint(x: basePt.x + w/3, y: basePt.y - h + headR))
    bodyPath.addQuadCurve(to: CGPoint(x: basePt.x + w/2, y: basePt.y), control: CGPoint(x: basePt.x + w/2, y: basePt.y - h/2))
    bodyPath.closeSubpath()
    
    ctx.setFillColor(color)
    ctx.addPath(bodyPath)
    ctx.fillPath()
    
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.0 * scale)
    ctx.addPath(bodyPath)
    ctx.strokePath()
    
    // Head (Sphere)
    let headCenter = CGPoint(x: basePt.x, y: basePt.y - h)
    let headRect = CGRect(x: headCenter.x - headR, y: headCenter.y - headR, width: headR * 2, height: headR * 2)
    ctx.setFillColor(color)
    ctx.fillEllipse(in: headRect)
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.0 * scale)
    ctx.strokeEllipse(in: headRect)
    
    ctx.restoreGState()
}

// 3. Isometric User Platform
func drawUserPlatform(_ ctx: CGContext, center: (x: CGFloat, y: CGFloat), size: (w: CGFloat, l: CGFloat), height: CGFloat, userCount: Int, visiblePegs: Int) {
    let halfW = size.w / 2.0
    let halfL = size.l / 2.0
    let z0: CGFloat = 0.0
    let z1 = height
    
    // 4 Top corners (at elevation z1)
    let c1 = projectIso(center.x - halfL, center.y - halfW, z1) // back
    let c2 = projectIso(center.x + halfL, center.y - halfW, z1) // right
    let c3 = projectIso(center.x + halfL, center.y + halfW, z1) // front
    let c4 = projectIso(center.x - halfL, center.y + halfW, z1) // left
    
    // 4 Bottom corners (at floor z0)
    let b2 = projectIso(center.x + halfL, center.y - halfW, z0)
    let b3 = projectIso(center.x + halfL, center.y + halfW, z0)
    let b4 = projectIso(center.x - halfL, center.y + halfW, z0)
    
    ctx.saveGState()
    
    // Drop shadow below platform
    let shadowPath = CGMutablePath()
    shadowPath.move(to: projectIso(center.x - halfL + 12, center.y - halfW + 12, 0))
    shadowPath.addLine(to: projectIso(center.x + halfL + 20, center.y - halfW + 12, 0))
    shadowPath.addLine(to: projectIso(center.x + halfL + 20, center.y + halfW + 20, 0))
    shadowPath.addLine(to: projectIso(center.x - halfL + 12, center.y + halfW + 20, 0))
    shadowPath.closeSubpath()
    ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 0.12))
    ctx.addPath(shadowPath)
    ctx.fillPath()
    
    // Left Face (c4 to c3 down to b3 and b4)
    let leftFace = CGMutablePath()
    leftFace.move(to: c4)
    leftFace.addLine(to: c3)
    leftFace.addLine(to: b3)
    leftFace.addLine(to: b4)
    leftFace.closeSubpath()
    ctx.setFillColor(CGColor(red: 0.82, green: 0.80, blue: 0.74, alpha: 1.0))
    ctx.addPath(leftFace)
    ctx.fillPath()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.5)
    ctx.addPath(leftFace)
    ctx.strokePath()
    
    // Right Face (c3 to c2 down to b2 and b3)
    let rightFace = CGMutablePath()
    rightFace.move(to: c3)
    rightFace.addLine(to: c2)
    rightFace.addLine(to: b2)
    rightFace.addLine(to: b3)
    rightFace.closeSubpath()
    ctx.setFillColor(CGColor(red: 0.76, green: 0.74, blue: 0.68, alpha: 1.0))
    ctx.addPath(rightFace)
    ctx.fillPath()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.5)
    ctx.addPath(rightFace)
    ctx.strokePath()
    
    // Top Face (c1 -> c2 -> c3 -> c4)
    let topFace = CGMutablePath()
    topFace.move(to: c1)
    topFace.addLine(to: c2)
    topFace.addLine(to: c3)
    topFace.addLine(to: c4)
    topFace.closeSubpath()
    ctx.setFillColor(CGColor(red: 0.94, green: 0.92, blue: 0.88, alpha: 1.0))
    ctx.addPath(topFace)
    ctx.fillPath()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(3.0)
    ctx.addPath(topFace)
    ctx.strokePath()
    
    // User Pegs on top of platform
    let pegColors: [CGColor] = [
        Brand.pastelPurple, Brand.pastelBlue, Brand.pastelGreen, Brand.pastelYellow,
        Brand.pastelPink, Brand.pastelOrange, Brand.pastelBlue, Brand.pastelPurple,
        Brand.pastelGreen, Brand.pastelYellow, Brand.pastelPink, Brand.pastelBlue,
        Brand.pastelPurple, Brand.pastelGreen, Brand.pastelOrange, Brand.pastelPink
    ]
    
    let pegPositions: [(dx: CGFloat, dy: CGFloat)] = [
        (-45, -35), (-5, -40), (35, -35),
        (-55, -5), (-20, -10), (15, -5), (50, 0),
        (-40, 25), (-5, 20), (30, 25),
        (-28, -25), (22, -25), (-25, 8), (15, 10), (-60, 15), (45, -15)
    ]
    
    let count = min(visiblePegs, pegPositions.count)
    // Sort pegs back-to-front (by screen Y: smaller Y is further back, drawn first)
    var sortedPegs: [(pos: (x: CGFloat, y: CGFloat, z: CGFloat), color: CGColor, sy: CGFloat)] = []
    for i in 0..<count {
        let p = pegPositions[i]
        let wx = center.x + p.dx
        let wy = center.y + p.dy
        let spt = projectIso(wx, wy, z1)
        sortedPegs.append((pos: (wx, wy, z1), color: pegColors[i % pegColors.count], sy: spt.y))
    }
    sortedPegs.sort { $0.sy < $1.sy }
    
    for item in sortedPegs {
        drawUserPeg(ctx, at: item.pos, color: item.color, scale: 0.95)
    }
    
    // Platform User Count Pill Badge at front corner (c3)
    let badgeText = "👤 \(formatNumber(userCount)) users"
    let font = getMonoFont(size: 20, bold: true)
    let pillW: CGFloat = 210
    let pillH: CGFloat = 44
    let pillRect = CGRect(x: c3.x - pillW/2, y: c3.y + 16, width: pillW, height: pillH)
    drawPill(ctx, rect: pillRect, fill: Brand.cardBg, stroke: Brand.ink, lineWidth: 2.5)
    drawText(ctx, text: badgeText, font: font, color: Brand.ink, at: CGPoint(x: pillRect.midX, y: pillRect.minY + 11), align: .center)
    
    ctx.restoreGState()
}

// 4. Isometric Application Server
func drawAppServer(_ ctx: CGContext, center: (x: CGFloat, y: CGFloat), size: (w: CGFloat, l: CGFloat), height: CGFloat, utilization: Double) {
    let halfW = size.w / 2.0
    let halfL = size.l / 2.0
    let z0: CGFloat = 0.0
    let z1 = height
    
    let c1 = projectIso(center.x - halfL, center.y - halfW, z1) // back
    let c2 = projectIso(center.x + halfL, center.y - halfW, z1) // right
    let c3 = projectIso(center.x + halfL, center.y + halfW, z1) // front
    let c4 = projectIso(center.x - halfL, center.y + halfW, z1) // left
    
    let b2 = projectIso(center.x + halfL, center.y - halfW, z0)
    let b3 = projectIso(center.x + halfL, center.y + halfW, z0)
    let b4 = projectIso(center.x - halfL, center.y + halfW, z0)
    
    ctx.saveGState()
    
    // Shadow
    let shadowPath = CGMutablePath()
    shadowPath.move(to: projectIso(center.x - halfL + 15, center.y - halfW + 15, 0))
    shadowPath.addLine(to: projectIso(center.x + halfL + 25, center.y - halfW + 15, 0))
    shadowPath.addLine(to: projectIso(center.x + halfL + 25, center.y + halfW + 25, 0))
    shadowPath.addLine(to: projectIso(center.x - halfL + 15, center.y + halfW + 25, 0))
    shadowPath.closeSubpath()
    ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 0.14))
    ctx.addPath(shadowPath)
    ctx.fillPath()
    
    // Left Face
    let leftFace = CGMutablePath()
    leftFace.move(to: c4)
    leftFace.addLine(to: c3)
    leftFace.addLine(to: b3)
    leftFace.addLine(to: b4)
    leftFace.closeSubpath()
    ctx.setFillColor(Brand.pastelBlueSide1)
    ctx.addPath(leftFace)
    ctx.fillPath()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.5)
    ctx.addPath(leftFace)
    ctx.strokePath()
    
    // Right Face
    let rightFace = CGMutablePath()
    rightFace.move(to: c3)
    rightFace.addLine(to: c2)
    rightFace.addLine(to: b2)
    rightFace.addLine(to: b3)
    rightFace.closeSubpath()
    ctx.setFillColor(Brand.pastelBlueSide2)
    ctx.addPath(rightFace)
    ctx.fillPath()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.5)
    ctx.addPath(rightFace)
    ctx.strokePath()
    
    // Top Face
    let topFace = CGMutablePath()
    topFace.move(to: c1)
    topFace.addLine(to: c2)
    topFace.addLine(to: c3)
    topFace.addLine(to: c4)
    topFace.closeSubpath()
    
    let topColor: CGColor
    if utilization >= 0.85 {
        topColor = CGColor(red: 0.94, green: 0.80, blue: 0.82, alpha: 1.0)
    } else {
        topColor = Brand.pastelBlue
    }
    ctx.setFillColor(topColor)
    ctx.addPath(topFace)
    ctx.fillPath()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(3.0)
    ctx.addPath(topFace)
    ctx.strokePath()
    
    // Rack Slots & LEDs on Top Face
    // Rack slot 1
    let rack1_p1 = projectIso(center.x - 35, center.y - 25, z1)
    let rack1_p2 = projectIso(center.x + 35, center.y - 25, z1)
    let rack1_p3 = projectIso(center.x + 35, center.y - 8, z1)
    let rack1_p4 = projectIso(center.x - 35, center.y - 8, z1)
    let rack1 = CGMutablePath()
    rack1.move(to: rack1_p1); rack1.addLine(to: rack1_p2); rack1.addLine(to: rack1_p3); rack1.addLine(to: rack1_p4); rack1.closeSubpath()
    ctx.setFillColor(CGColor(red: 0.35, green: 0.50, blue: 0.65, alpha: 0.35))
    ctx.addPath(rack1)
    ctx.fillPath()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(1.5)
    ctx.addPath(rack1)
    ctx.strokePath()
    
    // Rack slot 2
    let rack2_p1 = projectIso(center.x - 35, center.y - 2, z1)
    let rack2_p2 = projectIso(center.x + 35, center.y - 2, z1)
    let rack2_p3 = projectIso(center.x + 35, center.y + 15, z1)
    let rack2_p4 = projectIso(center.x - 35, center.y + 15, z1)
    let rack2 = CGMutablePath()
    rack2.move(to: rack2_p1); rack2.addLine(to: rack2_p2); rack2.addLine(to: rack2_p3); rack2.addLine(to: rack2_p4); rack2.closeSubpath()
    ctx.setFillColor(CGColor(red: 0.35, green: 0.50, blue: 0.65, alpha: 0.35))
    ctx.addPath(rack2)
    ctx.fillPath()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(1.5)
    ctx.addPath(rack2)
    ctx.strokePath()
    
    // Green/Red status LEDs
    let ledColor = utilization >= 0.85 ? Brand.accent : Brand.pastelGreenDark
    let ledPt1 = projectIso(center.x + 24, center.y - 16, z1)
    ctx.setFillColor(ledColor)
    ctx.fillEllipse(in: CGRect(x: ledPt1.x - 4, y: ledPt1.y - 4, width: 8, height: 8))
    let ledPt2 = projectIso(center.x + 24, center.y + 7, z1)
    ctx.fillEllipse(in: CGRect(x: ledPt2.x - 4, y: ledPt2.y - 4, width: 8, height: 8))
    
    // Label: "App Server" on top face
    let serverLabelPt = projectIso(center.x, center.y + 36, z1)
    let handFont = getHandwrittenFont(size: 32)
    drawText(ctx, text: "App Server", font: handFont, color: Brand.ink, at: serverLabelPt, align: .center)
    
    // Floating Utilization HUD Pill ABOVE Server (in -Y direction)
    let serverCenterTop = projectIso(center.x, center.y, z1)
    let hudY = c1.y - 55.0
    let hudW: CGFloat = 210.0
    let hudH: CGFloat = 46.0
    let hudRect = CGRect(x: serverCenterTop.x - hudW/2, y: hudY, width: hudW, height: hudH)
    
    drawPill(ctx, rect: hudRect, fill: Brand.cardBg, stroke: Brand.ink, lineWidth: 2.5)
    
    // Mini progress bar inside HUD
    let barX = hudRect.minX + 44
    let barY = hudRect.minY + 16
    let barW: CGFloat = 82
    let barH: CGFloat = 14
    let barBg = CGRect(x: barX, y: barY, width: barW, height: barH)
    ctx.setFillColor(CGColor(red: 0.88, green: 0.86, blue: 0.82, alpha: 1.0))
    let barBgPath = CGPath(roundedRect: barBg, cornerWidth: 7, cornerHeight: 7, transform: nil)
    ctx.addPath(barBgPath)
    ctx.fillPath()
    
    let fillW = max(6, barW * CGFloat(utilization))
    let barFill = CGRect(x: barX, y: barY, width: fillW, height: barH)
    let fillColor: CGColor
    if utilization >= 0.80 {
        fillColor = Brand.accent
    } else if utilization >= 0.50 {
        fillColor = Brand.pastelOrange
    } else {
        fillColor = Brand.pastelGreenDark
    }
    ctx.setFillColor(fillColor)
    let fillPath = CGPath(roundedRect: barFill, cornerWidth: 7, cornerHeight: 7, transform: nil)
    ctx.addPath(fillPath)
    ctx.fillPath()
    
    // Icon
    let iconText = utilization >= 0.85 ? "⚠️" : "⚙️"
    let iconFont = getMonoFont(size: 18)
    drawText(ctx, text: iconText, font: iconFont, color: Brand.ink, at: CGPoint(x: hudRect.minX + 14, y: hudRect.minY + 12), align: .left)
    
    // Percentage text
    let pctText = String(format: "%.0f%%", utilization * 100)
    let pctFont = getMonoFont(size: 20, bold: true)
    drawText(ctx, text: pctText, font: pctFont, color: (utilization >= 0.85 ? Brand.accent : Brand.ink), at: CGPoint(x: hudRect.maxX - 14, y: hudRect.minY + 12), align: .right)
    
    ctx.restoreGState()
}

// 5. Connection Path & Request Packets with Queue Backlog
func drawConnectionAndPackets(_ ctx: CGContext, startPt: CGPoint, endPt: CGPoint, frame: Int, utilization: Double, queueCount: Int) {
    ctx.saveGState()
    
    // Solid marker connection wire
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(3.5)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    
    let path = CGMutablePath()
    path.move(to: startPt)
    let midPt = CGPoint(x: (startPt.x + endPt.x) / 2.0 + 35, y: (startPt.y + endPt.y) / 2.0 - 20)
    path.addQuadCurve(to: endPt, control: midPt)
    ctx.addPath(path)
    ctx.strokePath()
    
    // Arrowhead at inlet
    let arrowLen: CGFloat = 16
    let arrowAngle = atan2(endPt.y - midPt.y, endPt.x - midPt.x)
    let a1 = CGPoint(x: endPt.x - arrowLen * cos(arrowAngle - 0.42), y: endPt.y - arrowLen * sin(arrowAngle - 0.42))
    let a2 = CGPoint(x: endPt.x - arrowLen * cos(arrowAngle + 0.42), y: endPt.y - arrowLen * sin(arrowAngle + 0.42))
    ctx.setFillColor(Brand.ink)
    ctx.move(to: endPt)
    ctx.addLine(to: a1)
    ctx.addLine(to: a2)
    ctx.closePath()
    ctx.fillPath()
    
    // In-flight moving packets
    let numActivePackets = 4
    for i in 0..<numActivePackets {
        let offset = Double(i) / Double(numActivePackets)
        let speed = 0.015
        let t = (Double(frame) * speed + offset).truncatingRemainder(dividingBy: 1.0)
        
        // Stop before the queue front
        let maxTravel = 1.0 - (Double(queueCount) * 0.075)
        if t < maxTravel {
            let u = CGFloat(t)
            let qx = (1 - u) * (1 - u) * startPt.x + 2 * (1 - u) * u * midPt.x + u * u * endPt.x
            let qy = (1 - u) * (1 - u) * startPt.y + 2 * (1 - u) * u * midPt.y + u * u * endPt.y
            
            let r: CGFloat = 9.0
            ctx.setFillColor(Brand.pastelOrange)
            ctx.fillEllipse(in: CGRect(x: qx - r, y: qy - r, width: r * 2, height: r * 2))
            ctx.setStrokeColor(Brand.ink)
            ctx.setLineWidth(2.0)
            ctx.strokeEllipse(in: CGRect(x: qx - r, y: qy - r, width: r * 2, height: r * 2))
        }
    }
    
    // Queue Backlog in front of Server inlet (endPt)
    if queueCount > 0 {
        let queueLabelPt = CGPoint(x: endPt.x - 130, y: endPt.y - 75)
        let handFont = getHandwrittenFont(size: 32)
        drawText(ctx, text: "⚠️ Queue Backlog", font: handFont, color: Brand.accent, at: queueLabelPt, align: .center)
        
        // Queue pointer arrow
        ctx.setStrokeColor(Brand.accent)
        ctx.setLineWidth(2.0)
        ctx.move(to: CGPoint(x: queueLabelPt.x + 30, y: queueLabelPt.y + 35))
        ctx.addLine(to: CGPoint(x: endPt.x - 28, y: endPt.y - 12))
        ctx.strokePath()
        
        for q in 0..<queueCount {
            let frac = 1.0 - Double(q + 1) * 0.075
            let u = CGFloat(frac)
            let qx = (1 - u) * (1 - u) * startPt.x + 2 * (1 - u) * u * midPt.x + u * u * endPt.x
            let qy = (1 - u) * (1 - u) * startPt.y + 2 * (1 - u) * u * midPt.y + u * u * endPt.y
            
            let r: CGFloat = 9.5
            ctx.setFillColor(Brand.pastelYellow)
            ctx.fillEllipse(in: CGRect(x: qx - r, y: qy - r, width: r * 2, height: r * 2))
            ctx.setStrokeColor(Brand.accent)
            ctx.setLineWidth(2.2)
            ctx.strokeEllipse(in: CGRect(x: qx - r, y: qy - r, width: r * 2, height: r * 2))
        }
    }
    
    ctx.restoreGState()
}

// 6. Dynamic Latency vs Utilization Graph Card
func drawLatencyGraphCard(_ ctx: CGContext, rect: CGRect, currentU: Double, currentLatency: Double) {
    drawRoundedCard(ctx, rect: rect, fill: Brand.cardBg, stroke: Brand.ink, radius: 18, lineWidth: 2.8)
    
    // Card Header
    let titleFont = getHandwrittenFont(size: 40)
    drawText(ctx, text: "LATENCY VS. SERVER UTILIZATION", font: titleFont, color: Brand.ink, at: CGPoint(x: rect.minX + 30, y: rect.minY + 22), align: .left)
    
    let subFont = getMonoFont(size: 16)
    drawText(ctx, text: "Queueing Delay: W = 1 / (μ - λ)", font: subFont, color: Brand.secondary, at: CGPoint(x: rect.minX + 30, y: rect.minY + 62), align: .left)
    
    // Graph Plot Area
    let plotX = rect.minX + 90
    let plotY = rect.minY + 105
    let plotW = rect.width - 135
    let plotH = rect.height - 165
    
    ctx.saveGState()
    
    // Axes: Bottom horizontal axis at (plotY + plotH), Vertical axis at plotX
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.5)
    ctx.move(to: CGPoint(x: plotX, y: plotY))
    ctx.addLine(to: CGPoint(x: plotX, y: plotY + plotH))
    ctx.addLine(to: CGPoint(x: plotX + plotW, y: plotY + plotH))
    ctx.strokePath()
    
    // Axis Ticks
    let axisFont = getMonoFont(size: 15)
    drawText(ctx, text: "0%", font: axisFont, color: Brand.secondary, at: CGPoint(x: plotX, y: plotY + plotH + 12), align: .center)
    drawText(ctx, text: "50%", font: axisFont, color: Brand.secondary, at: CGPoint(x: plotX + plotW * 0.5, y: plotY + plotH + 12), align: .center)
    drawText(ctx, text: "80%", font: axisFont, color: Brand.secondary, at: CGPoint(x: plotX + plotW * 0.8, y: plotY + plotH + 12), align: .center)
    drawText(ctx, text: "100%", font: axisFont, color: Brand.accent, at: CGPoint(x: plotX + plotW, y: plotY + plotH + 12), align: .center)
    
    // X-axis Title (placed cleanly below ticks)
    drawText(ctx, text: "Utilization (%) →", font: axisFont, color: Brand.secondary, at: CGPoint(x: plotX + plotW, y: plotY + plotH + 34), align: .right)
    
    // Y-axis Title & Ticks
    drawText(ctx, text: "Latency (ms)", font: axisFont, color: Brand.secondary, at: CGPoint(x: plotX + 12, y: plotY - 22), align: .left)
    drawText(ctx, text: "800ms", font: axisFont, color: Brand.secondary, at: CGPoint(x: plotX - 12, y: plotY + 6), align: .right)
    drawText(ctx, text: "200ms", font: axisFont, color: Brand.secondary, at: CGPoint(x: plotX - 12, y: plotY + plotH * 0.70), align: .right)
    drawText(ctx, text: "25ms", font: axisFont, color: Brand.secondary, at: CGPoint(x: plotX - 12, y: plotY + plotH - 12), align: .right)
    
    // The Hockey Stick Curve: Latency(u) = base / (1 - u * 0.985)
    let curvePath = CGMutablePath()
    let samples = 100
    for s in 0...samples {
        let u = Double(s) / Double(samples) * 0.95
        let lat = 25.0 / (1.0 - u * 0.985)
        let normLat = min(1.0, (lat - 25.0) / 800.0)
        let cx = plotX + CGFloat(u) * plotW
        let cy = (plotY + plotH) - CGFloat(normLat) * plotH
        if s == 0 {
            curvePath.move(to: CGPoint(x: cx, y: cy))
        } else {
            curvePath.addLine(to: CGPoint(x: cx, y: cy))
        }
    }
    
    ctx.setStrokeColor(CGColor(red: 0.85, green: 0.82, blue: 0.76, alpha: 1.0))
    ctx.setLineWidth(3.0)
    ctx.addPath(curvePath)
    ctx.strokePath()
    
    // Active curve up to current utilization
    let activePath = CGMutablePath()
    let currentSamples = Int(currentU * Double(samples))
    for s in 0...max(1, currentSamples) {
        let u = Double(s) / Double(samples)
        let lat = 25.0 / (1.0 - u * 0.985)
        let normLat = min(1.0, (lat - 25.0) / 800.0)
        let cx = plotX + CGFloat(u) * plotW
        let cy = (plotY + plotH) - CGFloat(normLat) * plotH
        if s == 0 {
            activePath.move(to: CGPoint(x: cx, y: cy))
        } else {
            activePath.addLine(to: CGPoint(x: cx, y: cy))
        }
    }
    
    let activeColor = currentU >= 0.80 ? Brand.accent : Brand.ink
    ctx.setStrokeColor(activeColor)
    ctx.setLineWidth(4.2)
    ctx.addPath(activePath)
    ctx.strokePath()
    
    // Current point marker on curve
    let curNormLat = min(1.0, (currentLatency - 25.0) / 800.0)
    let dotX = plotX + CGFloat(currentU) * plotW
    let dotY = (plotY + plotH) - CGFloat(curNormLat) * plotH
    
    // Dashed guidelines to axes
    ctx.setStrokeColor(Brand.accent)
    ctx.setLineWidth(1.8)
    let dashes: [CGFloat] = [4, 4]
    ctx.setLineDash(phase: 0, lengths: dashes)
    ctx.move(to: CGPoint(x: dotX, y: plotY + plotH))
    ctx.addLine(to: CGPoint(x: dotX, y: dotY))
    ctx.addLine(to: CGPoint(x: plotX, y: dotY))
    ctx.strokePath()
    ctx.setLineDash(phase: 0, lengths: [])
    
    // Marker dot
    ctx.setFillColor(Brand.accent)
    ctx.fillEllipse(in: CGRect(x: dotX - 7, y: dotY - 7, width: 14, height: 14))
    ctx.setStrokeColor(Brand.cardBg)
    ctx.setLineWidth(3.0)
    ctx.strokeEllipse(in: CGRect(x: dotX - 7, y: dotY - 7, width: 14, height: 14))
    
    // Value callout pill next to dot
    let calloutText = String(format: "%.0f ms", currentLatency)
    let calloutFont = getMonoFont(size: 19, bold: true)
    let calloutW: CGFloat = 105
    let calloutH: CGFloat = 34
    let calloutRect = CGRect(x: max(plotX + 10, min(plotX + plotW - calloutW, dotX - calloutW/2)), y: dotY - 44, width: calloutW, height: calloutH)
    drawPill(ctx, rect: calloutRect, fill: (currentU >= 0.80 ? Brand.accent : Brand.ink), stroke: Brand.ink, lineWidth: 1.5)
    drawText(ctx, text: calloutText, font: calloutFont, color: Brand.cardBg, at: CGPoint(x: calloutRect.midX, y: calloutRect.minY + 7), align: .center)
    
    ctx.restoreGState()
}

// 7. Top Metric Cards Bar
func drawMetricCards(_ ctx: CGContext, y: CGFloat, users: Int, throughput: Int, utilization: Double, latency: Double) {
    let cardW: CGFloat = 216
    let cardH: CGFloat = 95
    let gap: CGFloat = 16
    let startX: CGFloat = (CGFloat(kWidth) - (cardW * 4 + gap * 3)) / 2.0
    
    let metrics: [(label: String, val: String, unit: String, highlight: Bool)] = [
        ("ACTIVE USERS", "\(formatNumber(users))", "concurrent", false),
        ("THROUGHPUT", "\(throughput)", "req / sec", false),
        ("UTILIZATION", String(format: "%.0f%%", utilization * 100), "server busy", utilization >= 0.80),
        ("P99 LATENCY", String(format: "%.0f", latency), "ms", latency >= 200)
    ]
    
    let labelFont = getMonoFont(size: 14)
    let valFont = getMonoFont(size: 30, bold: true)
    let unitFont = getMonoFont(size: 13)
    
    for (i, m) in metrics.enumerated() {
        let x = startX + CGFloat(i) * (cardW + gap)
        let rect = CGRect(x: x, y: y, width: cardW, height: cardH)
        let fill = m.highlight ? Brand.pastelPink : Brand.cardBg
        let stroke = m.highlight ? Brand.accent : Brand.ink
        drawRoundedCard(ctx, rect: rect, fill: fill, stroke: stroke, radius: 14, lineWidth: 2.2)
        
        drawText(ctx, text: m.label, font: labelFont, color: Brand.secondary, at: CGPoint(x: rect.midX, y: rect.minY + 12), align: .center)
        drawText(ctx, text: m.val, font: valFont, color: (m.highlight ? Brand.accent : Brand.ink), at: CGPoint(x: rect.midX, y: rect.minY + 40), align: .center)
        drawText(ctx, text: m.unit, font: unitFont, color: Brand.secondary, at: CGPoint(x: rect.midX, y: rect.minY + 72), align: .center)
    }
}

// 8. Top Header Banner
func drawHeaderBanner(_ ctx: CGContext) {
    // Category pill
    let pillRect = CGRect(x: 85, y: 80, width: 220, height: 40)
    drawPill(ctx, rect: pillRect, fill: Brand.pastelYellow, stroke: Brand.ink, lineWidth: 2.2)
    let catFont = getHandwrittenFont(size: 26)
    drawText(ctx, text: "SYSTEM DESIGN / 01", font: catFont, color: Brand.ink, at: CGPoint(x: pillRect.midX, y: pillRect.minY + 6), align: .center)
    
    // Main Title
    let titleFont = getHandwrittenFont(size: 68)
    drawText(ctx, text: "How Traffic Breaks Server Latency", font: titleFont, color: Brand.ink, at: CGPoint(x: 85, y: 135), align: .left)
    
    // Accent underline under "Breaks Server Latency"
    ctx.saveGState()
    ctx.setStrokeColor(Brand.accent)
    ctx.setLineWidth(4.5)
    ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: 350, y: 215))
    ctx.addQuadCurve(to: CGPoint(x: 880, y: 217), control: CGPoint(x: 615, y: 222))
    ctx.strokePath()
    ctx.restoreGState()
    
    // Subtitle
    let subFont = getHandwrittenFont(size: 34)
    drawText(ctx, text: "Why servers slow down dramatically long before reaching 100% capacity", font: subFont, color: Brand.secondary, at: CGPoint(x: 85, y: 232), align: .left)
}

// 9. Bottom Key Takeaway Callout Card
func drawTakeawayCard(_ ctx: CGContext, y: CGFloat, highlight: Bool) {
    let w = CGFloat(kWidth - 170)
    let h: CGFloat = 135
    let rect = CGRect(x: 85, y: y, width: w, height: h)
    
    let fill = highlight ? CGColor(red: 0.99, green: 0.95, blue: 0.88, alpha: 1.0) : Brand.cardBg
    let stroke = highlight ? Brand.accent : Brand.ink
    drawRoundedCard(ctx, rect: rect, fill: fill, stroke: stroke, radius: 16, lineWidth: 2.5, dashed: true)
    
    // Title inside card
    let titleFont = getHandwrittenFont(size: 34)
    drawText(ctx, text: "💡 The Queueing Trap", font: titleFont, color: (highlight ? Brand.accent : Brand.ink), at: CGPoint(x: rect.minX + 28, y: rect.minY + 18), align: .left)
    
    // Body explanation
    let bodyFont = getHandwrittenFont(size: 28)
    drawText(ctx, text: "Latency is non-linear! When utilization passes 75–80%, new requests", font: bodyFont, color: Brand.ink, at: CGPoint(x: rect.minX + 28, y: rect.minY + 56), align: .left)
    drawText(ctx, text: "spend 90% of their time waiting in line, not being computed.", font: bodyFont, color: Brand.accent, at: CGPoint(x: rect.minX + 28, y: rect.minY + 90), align: .left)
}

// MARK: - Frame Renderer
func renderFrame(index: Int, totalFrames: Int) -> CGImage {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
    let ctx = CGContext(data: nil, width: kWidth, height: kHeight, bitsPerComponent: 8, bytesPerRow: kWidth * 4, space: colorSpace, bitmapInfo: bitmapInfo)!
    
    // Top-down coordinate system: (0,0) is top-left, (1080, 1920) is bottom-right
    ctx.translateBy(x: 0, y: CGFloat(kHeight))
    ctx.scaleBy(x: 1.0, y: -1.0)
    
    // Background Canvas
    ctx.setFillColor(Brand.paper)
    ctx.fill(CGRect(x: 0, y: 0, width: kWidth, height: kHeight))
    
    // Progress t in [0.0, 1.0]
    let t = Double(index) / Double(totalFrames - 1)
    
    // State calculations according to 4-phase storyboard
    let users: Int
    let throughput: Int
    let utilization: Double
    let latency: Double
    let queueCount: Int
    let visiblePegs: Int
    let isTakeawayActive: Bool
    
    if t < 0.25 {
        // Phase 1: Baseline (0.0s - 2.5s)
        users = 1000
        throughput = 50
        utilization = 0.15
        latency = 25.0
        queueCount = 0
        visiblePegs = 4
        isTakeawayActive = false
    } else if t < 0.55 {
        // Phase 2: Traffic Ramping (2.5s - 5.5s)
        let p = (t - 0.25) / 0.30
        let easeP = p * p * (3.0 - 2.0 * p)
        users = 1000 + Int(easeP * 4000.0)
        throughput = 50 + Int(easeP * 200.0)
        utilization = 0.15 + easeP * 0.45
        latency = 25.0 + easeP * 65.0
        queueCount = Int(easeP * 1.8)
        visiblePegs = 4 + Int(easeP * 5.0)
        isTakeawayActive = false
    } else if t < 0.85 {
        // Phase 3: Saturation & Hockey Stick (5.5s - 8.5s)
        let p = (t - 0.55) / 0.30
        let easeP = p * p * (3.0 - 2.0 * p)
        users = 5000 + Int(easeP * 7000.0)
        throughput = 250 + Int(easeP * 230.0) // Caps at ~480
        utilization = 0.60 + easeP * 0.34    // Climbs to 94%
        latency = 25.0 / (1.0 - utilization * 0.985)
        queueCount = 2 + Int(easeP * 6.0)     // Backs up to 8 packets!
        visiblePegs = 9 + Int(easeP * 7.0)    // 16 pegs
        isTakeawayActive = p > 0.6
    } else {
        // Phase 4: Hold & Takeaway Emphasis (8.5s - 10.0s)
        users = 12000
        throughput = 480
        utilization = 0.94
        latency = 820.0
        queueCount = 8
        visiblePegs = 16
        isTakeawayActive = true
    }
    
    // 1. Draw Header Banner (y: 80-260)
    drawHeaderBanner(ctx)
    
    // 2. Draw Metrics Cards Bar (y: 295-390)
    drawMetricCards(ctx, y: 295, users: users, throughput: throughput, utilization: utilization, latency: latency)
    
    // 3. Draw Isometric Grid Floor
    drawIsoGrid(ctx)
    
    // 4. Draw User Platform (Left)
    let platCenter: (x: CGFloat, y: CGFloat) = (-140, 130)
    drawUserPlatform(ctx, center: platCenter, size: (w: 180, l: 155), height: 24, userCount: users, visiblePegs: visiblePegs)
    
    // 5. Draw App Server (Right)
    let serverCenter: (x: CGFloat, y: CGFloat) = (150, -130)
    drawAppServer(ctx, center: serverCenter, size: (w: 150, l: 150), height: 105, utilization: utilization)
    
    // 6. Draw Connection Path & Moving Packets / Queue
    let pOutlet = projectIso(platCenter.x + 70, platCenter.y - 45, 24)
    let pInlet = projectIso(serverCenter.x - 75, serverCenter.y + 45, 52)
    drawConnectionAndPackets(ctx, startPt: pOutlet, endPt: pInlet, frame: index, utilization: utilization, queueCount: queueCount)
    
    // 7. Draw Dynamic Latency Graph Card (y: 1220-1570)
    let graphRect = CGRect(x: 85, y: 1220, width: CGFloat(kWidth - 170), height: 350)
    drawLatencyGraphCard(ctx, rect: graphRect, currentU: utilization, currentLatency: latency)
    
    // 8. Draw Bottom Takeaway Card (y: 1600-1735)
    drawTakeawayCard(ctx, y: 1600, highlight: isTakeawayActive)
    
    // 9. Watermark / Footer (y: 1770)
    let footerFont = getHandwrittenFont(size: 28)
    drawText(ctx, text: "Engineering Whiteboard • Isometric Motion", font: footerFont, color: Brand.secondary, at: CGPoint(x: CGFloat(kWidth)/2, y: 1770), align: .center)
    
    return ctx.makeImage()!
}

// MARK: - Video Export & Milestone Previews
func exportPOC() {
    registerFonts()
    
    let exportDir = URL(fileURLWithPath: "/Users/mindshine/Desktop/ritworkspace/test/export")
    let previewDir = URL(fileURLWithPath: "/Users/mindshine/Desktop/ritworkspace/test/export/poc_previews")
    let outVideoURL = exportDir.appendingPathComponent("latency_vs_utilization_poc.mp4")
    
    try? FileManager.default.removeItem(at: outVideoURL)
    
    print("Initializing AVAssetWriter for \(outVideoURL.path)...")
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
    
    guard writer.canAdd(writerInput) else {
        fatalError("Cannot add writerInput")
    }
    writer.add(writerInput)
    
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)
    
    let milestoneFrames = [
        30: "frame_030_1.0s_baseline.png",
        120: "frame_120_4.0s_rising_load.png",
        220: "frame_220_7.3s_hockey_stick.png",
        285: "frame_285_9.5s_hold_takeaway.png"
    ]
    
    print("Rendering \(kTotalFrames) frames at 30 fps (1080x1920)...")
    let startTime = Date()
    
    for i in 0..<kTotalFrames {
        autoreleasepool {
            let cgImg = renderFrame(index: i, totalFrames: kTotalFrames)
            
            // Save milestone previews
            if let name = milestoneFrames[i] {
                let pngURL = previewDir.appendingPathComponent(name)
                if let dest = CGImageDestinationCreateWithURL(pngURL as CFURL, "public.png" as CFString, 1, nil) {
                    CGImageDestinationAddImage(dest, cgImg, nil)
                    CGImageDestinationFinalize(dest)
                    print("  Saved milestone preview: \(name)")
                }
            }
            
            // Convert CGImage to CVPixelBuffer
            var pixelBuffer: CVPixelBuffer?
            let status = CVPixelBufferCreate(kCFAllocatorDefault, kWidth, kHeight, kCVPixelFormatType_32ARGB, sourceBufferAttributes as CFDictionary, &pixelBuffer)
            if status == kCVReturnSuccess, let buf = pixelBuffer {
                CVPixelBufferLockBaseAddress(buf, [])
                let data = CVPixelBufferGetBaseAddress(buf)
                let colorSpace = CGColorSpaceCreateDeviceRGB()
                let ctx = CGContext(data: data, width: kWidth, height: kHeight, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buf), space: colorSpace, bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue)!
                ctx.draw(cgImg, in: CGRect(x: 0, y: 0, width: kWidth, height: kHeight))
                CVPixelBufferUnlockBaseAddress(buf, [])
                
                let frameTime = CMTime(value: Int64(i), timescale: kFPS)
                while !writerInput.isReadyForMoreMediaData {
                    usleep(1000)
                }
                adaptor.append(buf, withPresentationTime: frameTime)
            }
            
            if (i + 1) % 60 == 0 || i == kTotalFrames - 1 {
                let pct = Double(i + 1) / Double(kTotalFrames) * 100
                print(String(format: "  Rendered %d / %d frames (%.0f%%)", i + 1, kTotalFrames, pct))
            }
        }
    }
    
    writerInput.markAsFinished()
    let sema = DispatchSemaphore(value: 0)
    writer.finishWriting {
        sema.signal()
    }
    sema.wait()
    
    let elapsed = Date().timeIntervalSince(startTime)
    print(String(format: "Successfully exported POC MP4 in %.2f seconds!", elapsed))
    print("Video saved to: \(outVideoURL.path)")
}

exportPOC()
