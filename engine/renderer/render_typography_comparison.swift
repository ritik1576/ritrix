import Foundation
import CoreGraphics
import CoreText
import ImageIO
import AppKit

// MARK: - Canvas & Tokens
let kWidth = 1080
let kHeight = 1920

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
    
    static let cardBg = CGColor(red: 0.988, green: 0.982, blue: 0.962, alpha: 1.0)
    static let border = CGColor(red: 0.15, green: 0.15, blue: 0.15, alpha: 1.0)
}

// MARK: - Font Registration
var registeredFonts: [String: String] = [:]

func registerFont(file: String, key: String) {
    let path = "/Users/mindshine/Desktop/ritworkspace/test/style-reference/fonts/\(file)"
    let url = URL(fileURLWithPath: path)
    guard let dataProvider = CGDataProvider(url: url as CFURL),
          let cgFont = CGFont(dataProvider) else {
        print("Failed to load \(file)")
        return
    }
    var err: Unmanaged<CFError>?
    CTFontManagerRegisterGraphicsFont(cgFont, &err)
    if let psName = cgFont.postScriptName as String? {
        registeredFonts[key] = psName
        print("Registered \(key): \(psName)")
    }
}

func loadAllFonts() {
    registerFont(file: "Kalam-Bold.ttf", key: "KalamBold")
    registerFont(file: "Kalam-Regular.ttf", key: "KalamRegular")
    registerFont(file: "Excalifont-Regular.ttf", key: "Excalifont")
    registerFont(file: "Virgil.ttf", key: "Virgil")
    registerFont(file: "Caveat-Bold.ttf", key: "CaveatBold")
    registerFont(file: "Caveat-Medium.ttf", key: "CaveatMedium")
    registerFont(file: "Caveat.ttf", key: "CaveatRegular")
    registerFont(file: "JetBrainsMono-Regular.ttf", key: "JetBrainsMono")
}

func fontForKey(_ key: String, size: CGFloat) -> CTFont {
    let name = registeredFonts[key] ?? "Helvetica"
    return CTFontCreateWithName(name as CFString, size, nil)
}

// MARK: - Drawing Helpers (Top-Down Coordinates)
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
    
    ctx.saveGState()
    ctx.translateBy(x: originX, y: originY)
    ctx.scaleBy(x: 1.0, y: -1.0)
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

func getTextWidth(_ text: String, font: CTFont) -> CGFloat {
    let attrs: [NSAttributedString.Key: Any] = [.font: font]
    let attrStr = NSAttributedString(string: text, attributes: attrs)
    let line = CTLineCreateWithAttributedString(attrStr)
    var ascent: CGFloat = 0
    var descent: CGFloat = 0
    var leading: CGFloat = 0
    return CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
}

func drawPill(_ ctx: CGContext, rect: CGRect, fill: CGColor, stroke: CGColor, lineWidth: CGFloat = 2.2) {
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

func drawCard(_ ctx: CGContext, rect: CGRect, fill: CGColor, stroke: CGColor, radius: CGFloat = 16, lineWidth: CGFloat = 2.5, dashed: Bool = false) {
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.saveGState()
    ctx.setFillColor(fill)
    ctx.addPath(path)
    ctx.fillPath()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(lineWidth)
    if dashed {
        let dashes: [CGFloat] = [7, 5]
        ctx.setLineDash(phase: 0, lengths: dashes)
    }
    ctx.addPath(path)
    ctx.strokePath()
    ctx.restoreGState()
}

func drawHandUnderline(_ ctx: CGContext, start: CGPoint, end: CGPoint, color: CGColor = Brand.accent) {
    ctx.saveGState()
    ctx.setStrokeColor(color)
    ctx.setLineWidth(4.2)
    ctx.setLineCap(.round)
    ctx.move(to: start)
    let midX = (start.x + end.x) / 2.0
    let midY = (start.y + end.y) / 2.0 + 4.0
    ctx.addQuadCurve(to: end, control: CGPoint(x: midX, y: midY))
    ctx.strokePath()
    ctx.restoreGState()
}

// MARK: - Headline Option Section Drawer
func drawFontOptionCard(
    _ ctx: CGContext,
    rect: CGRect,
    badgeText: String,
    badgeFill: CGColor,
    fontKey: String,
    fontName: String,
    roleTag: String,
    subtitleFontKey: String,
    notes: String,
    isRecommended: Bool
) {
    let strokeColor = isRecommended ? Brand.accent : Brand.border
    let cardFill = isRecommended ? CGColor(red: 0.992, green: 0.982, blue: 0.945, alpha: 1.0) : Brand.cardBg
    drawCard(ctx, rect: rect, fill: cardFill, stroke: strokeColor, radius: 18, lineWidth: isRecommended ? 3.0 : 2.2)
    
    // Top Row: Font Name Badge & Role Tag
    let pillRect = CGRect(x: rect.minX + 24, y: rect.minY + 20, width: 220, height: 36)
    drawPill(ctx, rect: pillRect, fill: badgeFill, stroke: Brand.ink, lineWidth: 2.0)
    let badgeFont = fontForKey("KalamBold", size: 20)
    drawText(ctx, text: badgeText, font: badgeFont, color: Brand.ink, at: CGPoint(x: pillRect.midX, y: pillRect.minY + 6), align: .center)
    
    // Role Tag on Right
    let tagFont = fontForKey("JetBrainsMono", size: 16)
    drawText(ctx, text: roleTag, font: tagFont, color: isRecommended ? Brand.accent : Brand.secondary, at: CGPoint(x: rect.maxX - 24, y: rect.minY + 28), align: .right)
    
    // Candidate Headline: "Why Redis Feels So Fast"
    let headlineText = "Why Redis Feels So Fast"
    let headFont = fontForKey(fontKey, size: 56)
    let headPt = CGPoint(x: rect.minX + 28, y: rect.minY + 70)
    drawText(ctx, text: headlineText, font: headFont, color: Brand.ink, at: headPt, align: .left)
    
    // Measure "Why Redis " to position the underline under "Feels So Fast"
    let prefixWidth = getTextWidth("Why Redis ", font: headFont)
    let fullWidth = getTextWidth(headlineText, font: headFont)
    let ulStart = CGPoint(x: headPt.x + prefixWidth - 4, y: headPt.y + 64)
    let ulEnd = CGPoint(x: headPt.x + fullWidth + 4, y: headPt.y + 64)
    drawHandUnderline(ctx, start: ulStart, end: ulEnd)
    
    // Subheading Sample
    let subText = "A whiteboard view of cache vs database access"
    let subFont = fontForKey(subtitleFontKey, size: 28)
    drawText(ctx, text: subText, font: subFont, color: Brand.secondary, at: CGPoint(x: rect.minX + 28, y: headPt.y + 82), align: .left)
    
    // Evaluation Notes / Traits
    let notesFont = fontForKey("CaveatMedium", size: 24)
    let noteColor = isRecommended ? Brand.accent : Brand.secondary
    drawText(ctx, text: "✎ \(notes)", font: notesFont, color: noteColor, at: CGPoint(x: rect.minX + 28, y: headPt.y + 124), align: .left)
}

// MARK: - Main Comparison Renderer
func renderComparison() -> CGImage {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
    let ctx = CGContext(data: nil, width: kWidth, height: kHeight, bitsPerComponent: 8, bytesPerRow: kWidth * 4, space: colorSpace, bitmapInfo: bitmapInfo)!
    
    // Top-down coordinates
    ctx.translateBy(x: 0, y: CGFloat(kHeight))
    ctx.scaleBy(x: 1.0, y: -1.0)
    
    // Background Canvas
    ctx.setFillColor(Brand.paper)
    ctx.fill(CGRect(x: 0, y: 0, width: kWidth, height: kHeight))
    
    // Top Header Banner
    let catPillRect = CGRect(x: 70, y: 55, width: 280, height: 38)
    drawPill(ctx, rect: catPillRect, fill: Brand.pastelYellow, stroke: Brand.ink, lineWidth: 2.2)
    let catFont = fontForKey("KalamBold", size: 22)
    drawText(ctx, text: "DESIGN SYSTEM / TYPOGRAPHY", font: catFont, color: Brand.ink, at: CGPoint(x: catPillRect.midX, y: catPillRect.minY + 6), align: .center)
    
    let mainTitleFont = fontForKey("KalamBold", size: 54)
    drawText(ctx, text: "Headline Typeface Comparison", font: mainTitleFont, color: Brand.ink, at: CGPoint(x: 70, y: 104), align: .left)
    
    let descFont = fontForKey("Excalifont", size: 23)
    drawText(ctx, text: "Testing 4 candidate handwritten fonts against why_redis_feels_so_fast.png reference", font: descFont, color: Brand.secondary, at: CGPoint(x: 70, y: 168), align: .left)
    
    // Divider line
    ctx.saveGState()
    ctx.setStrokeColor(Brand.ink)
    ctx.setLineWidth(2.0)
    ctx.move(to: CGPoint(x: 70, y: 204))
    ctx.addLine(to: CGPoint(x: CGFloat(kWidth) - 70, y: 204))
    ctx.strokePath()
    ctx.restoreGState()
    
    // 4 Comparison Cards
    let cardW = CGFloat(kWidth - 140)
    let cardH: CGFloat = 228
    let gap: CGFloat = 22
    var currentY: CGFloat = 224
    
    // Option 1: Kalam Bold (700) - PROPOSED NEW MAIN HEADING
    drawFontOptionCard(
        ctx,
        rect: CGRect(x: 70, y: currentY, width: cardW, height: cardH),
        badgeText: "1. Kalam Bold (700)",
        badgeFill: Brand.pastelGreen,
        fontKey: "KalamBold",
        fontName: "Kalam Bold",
        roleTag: "★ RECOMMENDED FOR HEADINGS",
        subtitleFontKey: "KalamRegular",
        notes: "Thick organic marker strokes, rounded loops, friendly authority. Closest visual match to reference image.",
        isRecommended: true
    )
    currentY += cardH + gap
    
    // Option 2: Excalifont Regular - OFFICIAL EXCALIDRAW FONT
    drawFontOptionCard(
        ctx,
        rect: CGRect(x: 70, y: currentY, width: cardW, height: cardH),
        badgeText: "2. Excalifont (Regular)",
        badgeFill: Brand.pastelBlue,
        fontKey: "Excalifont",
        fontName: "Excalifont",
        roleTag: "RECOMMENDED FOR DIAGRAM & BODY",
        subtitleFontKey: "Excalifont",
        notes: "Clean architectural sketch lettering, balanced x-height, high mobile readability inside diagram shapes.",
        isRecommended: false
    )
    currentY += cardH + gap
    
    // Option 3: Virgil Classic - ORIGINAL EXCALIDRAW FONT
    drawFontOptionCard(
        ctx,
        rect: CGRect(x: 70, y: currentY, width: cardW, height: cardH),
        badgeText: "3. Virgil (Classic)",
        badgeFill: Brand.pastelYellow,
        fontKey: "Virgil",
        fontName: "Virgil",
        roleTag: "LEGACY EXCALIDRAW FONT",
        subtitleFontKey: "Virgil",
        notes: "Angular marker rhythm, thinner geometric strokes, slightly more informal but lighter visual weight.",
        isRecommended: false
    )
    currentY += cardH + gap
    
    // Option 4: Caveat Bold (700) - PREVIOUS DEFAULT
    drawFontOptionCard(
        ctx,
        rect: CGRect(x: 70, y: currentY, width: cardW, height: cardH),
        badgeText: "4. Caveat Bold (700)",
        badgeFill: Brand.pastelPink,
        fontKey: "CaveatBold",
        fontName: "Caveat Bold",
        roleTag: "RECOMMENDED FOR ANNOTATIONS",
        subtitleFontKey: "CaveatMedium",
        notes: "Fast, cursive handwriting feel. Dynamic slant and tall ascenders; expressive for pointers & side notes.",
        isRecommended: false
    )
    currentY += cardH + gap + 10
    
    // Bottom Section: Complete Proposed Typography Hierarchy in Action
    let hierW = cardW
    let hierH: CGFloat = 530
    let hierRect = CGRect(x: 70, y: currentY, width: hierW, height: hierH)
    drawCard(ctx, rect: hierRect, fill: Brand.cardBg, stroke: Brand.ink, radius: 20, lineWidth: 2.8)
    
    // Hierarchy Header
    let hierBadge = CGRect(x: hierRect.minX + 24, y: hierRect.minY + 22, width: 330, height: 38)
    drawPill(ctx, rect: hierBadge, fill: Brand.pastelYellow, stroke: Brand.ink, lineWidth: 2.0)
    let hierBadgeFont = fontForKey("KalamBold", size: 21)
    drawText(ctx, text: "PROPOSED TYPOGRAPHY SYSTEM", font: hierBadgeFont, color: Brand.ink, at: CGPoint(x: hierBadge.midX, y: hierBadge.minY + 7), align: .center)
    
    let subTitle = "How the complete font stack harmonizes together:"
    let subTitleFont = fontForKey("Excalifont", size: 22)
    drawText(ctx, text: subTitle, font: subTitleFont, color: Brand.secondary, at: CGPoint(x: hierRect.minX + 28, y: hierRect.minY + 70), align: .left)
    
    // Row A: Main Heading & Subheading
    let r1_label = "MAIN HEADING (Kalam Bold, 46px):"
    let r1_font = fontForKey("JetBrainsMono", size: 14)
    drawText(ctx, text: r1_label, font: r1_font, color: Brand.secondary, at: CGPoint(x: hierRect.minX + 28, y: hierRect.minY + 106), align: .left)
    
    let r1_text = "Why Redis Feels So Fast"
    let r1_headingFont = fontForKey("KalamBold", size: 46)
    drawText(ctx, text: r1_text, font: r1_headingFont, color: Brand.ink, at: CGPoint(x: hierRect.minX + 28, y: hierRect.minY + 126), align: .left)
    
    // Row B: Diagram Node (Excalifont) + Side Annotation (Caveat Medium)
    let r2_label = "DIAGRAM NODES (Excalifont) + ANNOTATIONS (Caveat Medium, 500):"
    drawText(ctx, text: r2_label, font: r1_font, color: Brand.secondary, at: CGPoint(x: hierRect.minX + 28, y: hierRect.minY + 192), align: .left)
    
    // Node 1: Redis Cache (Pastel Green)
    let node1Rect = CGRect(x: hierRect.minX + 28, y: hierRect.minY + 218, width: 230, height: 58)
    drawCard(ctx, rect: node1Rect, fill: Brand.pastelGreen, stroke: Brand.ink, radius: 14, lineWidth: 2.4)
    let nodeFont = fontForKey("Excalifont", size: 26)
    drawText(ctx, text: "Redis Cache", font: nodeFont, color: Brand.ink, at: CGPoint(x: node1Rect.midX, y: node1Rect.minY + 14), align: .center)
    
    // Node 2: PostgreSQL (Pastel Pink)
    let node2Rect = CGRect(x: node1Rect.maxX + 20, y: hierRect.minY + 218, width: 230, height: 58)
    drawCard(ctx, rect: node2Rect, fill: Brand.pastelPink, stroke: Brand.ink, radius: 14, lineWidth: 2.4)
    drawText(ctx, text: "PostgreSQL", font: nodeFont, color: Brand.ink, at: CGPoint(x: node2Rect.midX, y: node2Rect.minY + 14), align: .center)
    
    // Annotation pointer pointing to Redis Cache
    let annoFont = fontForKey("CaveatMedium", size: 26)
    drawText(ctx, text: "in-memory (RAM) ~ sub-ms ➔", font: annoFont, color: Brand.accent, at: CGPoint(x: node2Rect.maxX + 18, y: hierRect.minY + 232), align: .left)
    
    // Row C: Code Snippet (JetBrains Mono)
    let r3_label = "CODE & SYNTAX (JetBrains Mono Regular):"
    drawText(ctx, text: r3_label, font: r1_font, color: Brand.secondary, at: CGPoint(x: hierRect.minX + 28, y: hierRect.minY + 296), align: .left)
    
    let codeRect = CGRect(x: hierRect.minX + 28, y: hierRect.minY + 320, width: hierW - 56, height: 58)
    drawCard(ctx, rect: codeRect, fill: CGColor(red: 0.94, green: 0.92, blue: 0.88, alpha: 1.0), stroke: Brand.ink, radius: 10, lineWidth: 2.0)
    let codeFont = fontForKey("JetBrainsMono", size: 20)
    drawText(ctx, text: "const user = await redis.get(`user:${id}`); // O(1) lookup", font: codeFont, color: Brand.ink, at: CGPoint(x: codeRect.minX + 18, y: codeRect.minY + 18), align: .left)
    
    // Row D: Takeaway Callout Box (Kalam Bold + Excalifont)
    let r4_label = "TAKEAWAY CALLOUT (Kalam Bold, 700 + Caveat Medium):"
    drawText(ctx, text: r4_label, font: r1_font, color: Brand.secondary, at: CGPoint(x: hierRect.minX + 28, y: hierRect.minY + 396), align: .left)
    
    let takeRect = CGRect(x: hierRect.minX + 28, y: hierRect.minY + 418, width: hierW - 56, height: 86)
    drawCard(ctx, rect: takeRect, fill: CGColor(red: 0.99, green: 0.95, blue: 0.88, alpha: 1.0), stroke: Brand.accent, radius: 14, lineWidth: 2.4, dashed: true)
    let takeTitleFont = fontForKey("KalamBold", size: 28)
    drawText(ctx, text: "💡 Right tool, right workload.", font: takeTitleFont, color: Brand.accent, at: CGPoint(x: takeRect.minX + 20, y: takeRect.minY + 14), align: .left)
    let takeBodyFont = fontForKey("Excalifont", size: 20)
    drawText(ctx, text: "Use Redis for sub-ms caching & sessions; use Postgres for durable truth.", font: takeBodyFont, color: Brand.ink, at: CGPoint(x: takeRect.minX + 20, y: takeRect.minY + 48), align: .left)
    
    // Footer watermark
    let footerFont = fontForKey("CaveatMedium", size: 26)
    drawText(ctx, text: "Engineering Whiteboard Design System v2.0 • Typography Evaluation", font: footerFont, color: Brand.secondary, at: CGPoint(x: CGFloat(kWidth) / 2.0, y: 1875), align: .center)
    
    return ctx.makeImage()!
}

// MARK: - Export Execution
func run() {
    loadAllFonts()
    let img = renderComparison()
    let outURL = URL(fileURLWithPath: "/Users/mindshine/Desktop/ritworkspace/test/export/typography_comparison.png")
    guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL, "public.png" as CFString, 1, nil) else {
        fatalError("Failed to create CGImageDestination")
    }
    CGImageDestinationAddImage(dest, img, nil)
    CGImageDestinationFinalize(dest)
    print("Saved side-by-side comparison to \(outURL.path)")
}

run()
