import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers

let WIDTH = 1080
let HEIGHT = 1350
let OUTPUT_PATH = "/Users/mindshine/Desktop/ritworkspace/test/export/theme_preview_engineering.png"
let LINKEDIN_HANDLE = "linkedin.com/in/ritik1842ba22a"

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

// Sophisticated, Matte, Non-AI Color Palette (Linear / Vercel / GitHub style)
let cCanvas     = RGB(0x0C0E14)  // Deep matte obsidian
let cCard       = RGB(0x131720)  // Clean slate surface
let cCardHeader = RGB(0x181D29)  // Slightly lighter titlebar
let cBorder     = RGB(0x232938)  // Subtle razor-sharp border
let cText       = RGB(0xF1F5F9)  // Clean crisp white
let cMuted      = RGB(0x828D9F)  // Neutral cool gray
let cDim        = RGB(0x475569)  // Dim labels
let cRedisRed   = RGB(0xDC2626)  // Clean authentic Redis Red
let cGreen      = RGB(0x10B981)  // Clean Emerald Green (RAM fast)
let cAmber      = RGB(0xF59E0B)  // Warning amber (Disk latency)
let cBlue       = RGB(0x3B82F6)  // Clean developer blue
let cLinkedIn   = RGB(0x0A66C2)

func fillRoundedRect(_ ctx: CGContext, rect: CGRect, radius: CGFloat, color: RGB) {
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.setFillColor(color.cgColor)
    ctx.addPath(path)
    ctx.fillPath()
}

func strokeRoundedRect(_ ctx: CGContext, rect: CGRect, radius: CGFloat, color: RGB, lineWidth: CGFloat) {
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.setStrokeColor(color.cgColor)
    ctx.setLineWidth(lineWidth)
    ctx.addPath(path)
    ctx.strokePath()
}

func fillCircle(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGB) {
    ctx.setFillColor(color.cgColor)
    ctx.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
}

func makeFont(size: CGFloat, weight: String = "Bold", mono: Bool = false, serif: Bool = false) -> CTFont {
    if mono {
        let name = weight == "Bold" ? "Menlo-Bold" : "Menlo-Regular"
        return CTFontCreateWithName(name as CFString, size, nil)
    }
    if serif {
        let name = weight == "Bold" ? "Georgia-BoldItalic" : "Georgia-Italic"
        return CTFontCreateWithName(name as CFString, size, nil)
    }
    let name: String
    switch weight {
    case "Heavy": name = "HelveticaNeue-CondensedBlack"
    case "Bold": name = "HelveticaNeue-Bold"
    case "Medium": name = "HelveticaNeue-Medium"
    default: name = "HelveticaNeue"
    }
    return CTFontCreateWithName(name as CFString, size, nil)
}

func measureTextWidth(_ text: String, size: CGFloat, weight: String = "Bold", mono: Bool = false, serif: Bool = false) -> CGFloat {
    let font = makeFont(size: size, weight: weight, mono: mono, serif: serif)
    let attrs: [CFString: Any] = [kCTFontAttributeName: font]
    let attrStr = CFAttributedStringCreate(kCFAllocatorDefault, text as CFString, attrs as CFDictionary)!
    let line = CTLineCreateWithAttributedString(attrStr)
    return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
}

enum TextAlign { case left, center, right }

func drawText(_ ctx: CGContext, _ text: String, x: CGFloat, y: CGFloat, size: CGFloat,
              color: RGB, weight: String = "Bold", align: TextAlign = .center, mono: Bool = false, serif: Bool = false) {
    let font = makeFont(size: size, weight: weight, mono: mono, serif: serif)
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

func main() {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
    guard let ctx = CGContext(data: nil, width: WIDTH, height: HEIGHT, bitsPerComponent: 8,
                              bytesPerRow: WIDTH * 4, space: colorSpace, bitmapInfo: bitmapInfo) else {
        fatalError("Failed to create CGContext")
    }

    ctx.translateBy(x: 0, y: CGFloat(HEIGHT))
    ctx.scaleBy(x: 1, y: -1)

    // 1. Clean Matte Background (No flashy gradients)
    ctx.setFillColor(cCanvas.cgColor)
    ctx.fill(CGRect(x: 0, y: 0, width: WIDTH, height: HEIGHT))

    // Very subtle dot grid (Clean engineering blueprint, not glowing neon)
    ctx.setFillColor(RGB(0x1A202C).cgColor)
    for x in stride(from: CGFloat(40), through: CGFloat(WIDTH - 40), by: 48) {
        for y in stride(from: CGFloat(60), through: CGFloat(HEIGHT - 60), by: 48) {
            fillCircle(ctx, center: CGPoint(x: x, y: y), radius: 1.5, color: RGB(0x1F2937))
        }
    }

    // 2. Minimal Header (Clean, Understated Authority)
    let tagRect = CGRect(x: 60, y: 70, width: 230, height: 34)
    fillRoundedRect(ctx, rect: tagRect, radius: 6, color: cCard)
    strokeRoundedRect(ctx, rect: tagRect, radius: 6, color: cBorder, lineWidth: 1.0)
    drawText(ctx, "SYSTEM DESIGN #02", x: tagRect.midX, y: tagRect.midY, size: 13, color: cMuted, weight: "Bold", mono: true)

    // Headline
    drawText(ctx, "Why Redis is 100x Faster", x: 60, y: 140, size: 48, color: cText, weight: "Bold", align: .left)
    drawText(ctx, "Than Traditional Relational Databases", x: 60, y: 195, size: 30, color: cMuted, weight: "Medium", align: .left)

    // 3. Component 1: Real Interactive Terminal (Authentic Dev Tool, Zero AI vibe)
    let termX: CGFloat = 60
    let termY: CGFloat = 245
    let termW: CGFloat = CGFloat(WIDTH) - 120
    let termH: CGFloat = 360
    let termRect = CGRect(x: termX, y: termY, width: termW, height: termH)

    fillRoundedRect(ctx, rect: termRect, radius: 16, color: cCard)
    strokeRoundedRect(ctx, rect: termRect, radius: 16, color: cBorder, lineWidth: 1.5)

    // Terminal Titlebar
    let titlebarRect = CGRect(x: termX, y: termY, width: termW, height: 44)
    fillRoundedRect(ctx, rect: titlebarRect, radius: 16, color: cCardHeader)
    ctx.setFillColor(cCardHeader.cgColor)
    ctx.fill(CGRect(x: termX, y: termY + 20, width: termW, height: 24))
    strokeRoundedRect(ctx, rect: titlebarRect, radius: 16, color: cBorder, lineWidth: 1.0)

    // Terminal Dots (Muted mac style)
    fillCircle(ctx, center: CGPoint(x: termX + 24, y: termY + 22), radius: 5.5, color: RGB(0xEF4444, 0.8))
    fillCircle(ctx, center: CGPoint(x: termX + 42, y: termY + 22), radius: 5.5, color: RGB(0xF59E0B, 0.8))
    fillCircle(ctx, center: CGPoint(x: termX + 60, y: termY + 22), radius: 5.5, color: RGB(0x10B981, 0.8))
    drawText(ctx, "bash · benchmark-test", x: titlebarRect.midX, y: termY + 22, size: 13, color: cDim, weight: "Medium", mono: true)

    // Terminal Content
    let line1Y = termY + 80
    drawText(ctx, "$ psql -c \"SELECT * FROM sessions WHERE id = 'usr_982';\"", x: termX + 30, y: line1Y, size: 19, color: cText, weight: "Medium", align: .left, mono: true)
    drawText(ctx, "--> SSD Page Fetch: 18.42ms", x: termX + 30, y: line1Y + 36, size: 18, color: cAmber, weight: "Bold", align: .left, mono: true)
    drawText(ctx, "(Physical kernel I/O wait & disk seek bottleneck)", x: termX + 30, y: line1Y + 68, size: 15, color: cDim, weight: "Regular", align: .left, mono: true)

    // Separator line
    ctx.setStrokeColor(cBorder.cgColor)
    ctx.setLineWidth(1.0)
    ctx.beginPath()
    ctx.move(to: CGPoint(x: termX + 30, y: line1Y + 105))
    ctx.addLine(to: CGPoint(x: termX + termW - 30, y: line1Y + 105))
    ctx.strokePath()

    let line2Y = line1Y + 140
    drawText(ctx, "$ redis-cli GET session:usr_982", x: termX + 30, y: line2Y, size: 19, color: cText, weight: "Medium", align: .left, mono: true)
    drawText(ctx, "--> In-Memory Pointer: 0.08ms  (230x faster)", x: termX + 30, y: line2Y + 36, size: 19, color: cGreen, weight: "Bold", align: .left, mono: true)
    drawText(ctx, "(Direct DRAM bus lookup · Zero disk touch)", x: termX + 30, y: line2Y + 68, size: 15, color: cMuted, weight: "Regular", align: .left, mono: true)


    // 4. Component 2: Hardware Architecture Comparison (Clean ByteByteGo Style)
    let diagX: CGFloat = 60
    let diagY: CGFloat = 635
    let diagW: CGFloat = CGFloat(WIDTH) - 120
    let diagH: CGFloat = 360
    let diagRect = CGRect(x: diagX, y: diagY, width: diagW, height: diagH)

    fillRoundedRect(ctx, rect: diagRect, radius: 16, color: cCard)
    strokeRoundedRect(ctx, rect: diagRect, radius: 16, color: cBorder, lineWidth: 1.5)

    // Header label
    drawText(ctx, "HARDWARE ARCHITECTURE COMPARISON", x: diagX + 30, y: diagY + 40, size: 14, color: cMuted, weight: "Bold", align: .left, mono: true)

    // Left Column: Traditional DB (Postgres/MySQL)
    let col1X = diagX + 30
    let colW: CGFloat = (diagW - 80) / 2
    let box1Rect = CGRect(x: col1X, y: diagY + 70, width: colW, height: 250)
    fillRoundedRect(ctx, rect: box1Rect, radius: 12, color: RGB(0x181D2A))
    strokeRoundedRect(ctx, rect: box1Rect, radius: 12, color: RGB(0x2E384D), lineWidth: 1.0)

    drawText(ctx, "PostgreSQL / MySQL", x: box1Rect.midX, y: box1Rect.minY + 35, size: 21, color: cText, weight: "Bold")
    drawText(ctx, "Primary: NVMe SSD / Disk", x: box1Rect.midX, y: box1Rect.minY + 70, size: 15, color: cAmber, weight: "Bold", mono: true)
    
    // Latency visual chip
    let chip1 = CGRect(x: box1Rect.midX - 100, y: box1Rect.minY + 105, width: 200, height: 42)
    fillRoundedRect(ctx, rect: chip1, radius: 8, color: RGB(0x2A1B22))
    strokeRoundedRect(ctx, rect: chip1, radius: 8, color: cAmber.withAlpha(0.6), lineWidth: 1.0)
    drawText(ctx, "10ms - 50ms", x: chip1.midX, y: chip1.midY, size: 20, color: cAmber, weight: "Bold", mono: true)

    drawText(ctx, "• B-Tree on Disk Blocks", x: box1Rect.minX + 24, y: box1Rect.minY + 180, size: 15, color: cMuted, weight: "Medium", align: .left)
    drawText(ctx, "• Multi-thread lock wait", x: box1Rect.minX + 24, y: box1Rect.minY + 212, size: 15, color: cMuted, weight: "Medium", align: .left)

    // Right Column: Redis
    let col2X = diagX + colW + 50
    let box2Rect = CGRect(x: col2X, y: diagY + 70, width: colW, height: 250)
    fillRoundedRect(ctx, rect: box2Rect, radius: 12, color: RGB(0x132326))
    strokeRoundedRect(ctx, rect: box2Rect, radius: 12, color: cGreen.withAlpha(0.6), lineWidth: 1.5)

    drawText(ctx, "Redis In-Memory", x: box2Rect.midX, y: box2Rect.minY + 35, size: 21, color: cText, weight: "Bold")
    drawText(ctx, "Primary: System DRAM", x: box2Rect.midX, y: box2Rect.minY + 70, size: 15, color: cGreen, weight: "Bold", mono: true)

    // Latency visual chip
    let chip2 = CGRect(x: box2Rect.midX - 100, y: box2Rect.minY + 105, width: 200, height: 42)
    fillRoundedRect(ctx, rect: chip2, radius: 8, color: RGB(0x0E2E24))
    strokeRoundedRect(ctx, rect: chip2, radius: 8, color: cGreen, lineWidth: 1.0)
    drawText(ctx, "< 0.1ms", x: chip2.midX, y: chip2.midY, size: 20, color: cGreen, weight: "Bold", mono: true)

    drawText(ctx, "• In-Memory Hash Table", x: box2Rect.minX + 24, y: box2Rect.minY + 180, size: 15, color: cText, weight: "Medium", align: .left)
    drawText(ctx, "• Single thread (Zero lock)", x: box2Rect.minX + 24, y: box2Rect.minY + 212, size: 15, color: cGreen, weight: "Bold", align: .left)


    // 5. Component 3: Editorial Takeaway Box (Clean Vercel/Linear Quote)
    let quoteX: CGFloat = 60
    let quoteY: CGFloat = 1025
    let quoteW: CGFloat = CGFloat(WIDTH) - 120
    let quoteH: CGFloat = 145
    let quoteRect = CGRect(x: quoteX, y: quoteY, width: quoteW, height: quoteH)

    fillRoundedRect(ctx, rect: quoteRect, radius: 16, color: cCard)
    strokeRoundedRect(ctx, rect: quoteRect, radius: 16, color: cBorder, lineWidth: 1.0)

    drawText(ctx, "The Rule for Full-Stack Engineers:", x: quoteRect.midX, y: quoteY + 40, size: 18, color: cMuted, weight: "Bold")
    drawText(ctx, "“Keep durable relations in Postgres.", x: quoteRect.midX, y: quoteY + 80, size: 25, color: cText, weight: "Bold", serif: true)
    drawText(ctx, "Put sessions, rate limits & caches in Redis.”", x: quoteRect.midX, y: quoteY + 115, size: 25, color: cGreen, weight: "Bold", serif: true)


    // 6. Bottom Progress & Social Signature
    let barW: CGFloat = CGFloat(WIDTH) - 120
    let barH: CGFloat = 3
    let bx: CGFloat = 60
    let by: CGFloat = 1205
    fillRoundedRect(ctx, rect: CGRect(x: bx, y: by, width: barW, height: barH), radius: 1.5, color: RGB(0x1F2937))
    fillRoundedRect(ctx, rect: CGRect(x: bx, y: by, width: barW * 0.75, height: barH), radius: 1.5, color: cGreen)

    let footerY: CGFloat = 1255
    let textW = measureTextWidth(LINKEDIN_HANDLE, size: 20, weight: "Medium", mono: true)
    let iconSize: CGFloat = 26
    let gap: CGFloat = 12
    let totalW = iconSize + gap + textW
    let startX = (CGFloat(WIDTH) - totalW) / 2

    let iconRect = CGRect(x: startX, y: footerY - iconSize / 2, width: iconSize, height: iconSize)
    fillRoundedRect(ctx, rect: iconRect, radius: 5, color: cLinkedIn)
    drawText(ctx, "in", x: iconRect.midX, y: iconRect.midY, size: 16, color: cText, weight: "Bold", align: .center)

    drawText(ctx, LINKEDIN_HANDLE, x: startX + iconSize + gap, y: footerY,
             size: 20, color: cMuted, weight: "Medium", align: .left, mono: true)

    // Save PNG
    guard let cgImg = ctx.makeImage() else { fatalError("Could not make image") }
    let url = URL(fileURLWithPath: OUTPUT_PATH)
    if let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) {
        CGImageDestinationAddImage(dest, cgImg, nil)
        CGImageDestinationFinalize(dest)
        print("✅ Saved theme preview to \(OUTPUT_PATH)")
    }
}

main()
