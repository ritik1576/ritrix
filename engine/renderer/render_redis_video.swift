import Foundation
import AVFoundation
import CoreGraphics
import CoreText
import CoreVideo
import ImageIO
import UniformTypeIdentifiers

// MARK: - Video Configuration
let WIDTH = 1080
let HEIGHT = 1350
let FPS: Int32 = 30
let DURATION: Double = 27.5
let TOTAL_FRAMES = Int(DURATION * Double(FPS))

let OUTPUT_VIDEO_NO_AUDIO = "/Users/mindshine/Desktop/ritworkspace/test/export/redis_temp_noaudio.mp4"
let FINAL_OUTPUT = "/Users/mindshine/Desktop/ritworkspace/test/export/redis-vs-postgres-linkedin.mp4"
let PREVIEW_DIR = "/Users/mindshine/Desktop/ritworkspace/test/export/redis_previews"
let VOICE_AUDIO = "/Users/mindshine/Desktop/ritworkspace/test/engine/voice/redis_voice.m4a"
let BG_MUSIC = "/Users/mindshine/.gemini/antigravity/brain/03f084d4-d49b-4faf-8f05-060edec89c31/scratch/purrple_cat_brain_fog.m4a"
let LINKEDIN_HANDLE = "linkedin.com/in/ritik1842ba22a"

// MARK: - Color Palette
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

let cBg         = RGB(0x090D16)
let cSurface    = RGB(0x131B2E)
let cSurface2   = RGB(0x1A243D)
let cBorder     = RGB(0x263452)
let cText       = RGB(0xF8FAFC)
let cMuted      = RGB(0x94A3B8)
let cCyan       = RGB(0x38BDF8)
let cPurple     = RGB(0xA855F7)
let cAmber      = RGB(0xF59E0B)
let cGreen      = RGB(0x22C55E)
let cRed        = RGB(0xEF4444)
let cLinkedIn   = RGB(0x0A66C2)

// MARK: - Math Helpers
func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double { min(max(v, lo), hi) }
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
func easeInOutCubic(_ t: Double) -> Double {
    let x = clamp(t, 0, 1)
    return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
}
func easeOutCubic(_ t: Double) -> Double {
    let x = clamp(t, 0, 1)
    return 1.0 - pow(1.0 - x, 3.0)
}

// MARK: - Drawing Helpers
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

func drawPill(_ ctx: CGContext, text: String, cx: CGFloat, cy: CGFloat, bg: RGB, fg: RGB, border: RGB? = nil, fontSize: CGFloat = 20) {
    let tw = measureTextWidth(text, size: fontSize, weight: "Bold", mono: true)
    let pw = tw + 40
    let ph = fontSize + 22
    let rect = CGRect(x: cx - pw / 2, y: cy - ph / 2, width: pw, height: ph)
    fillRoundedRect(ctx, rect: rect, radius: ph / 2, color: bg)
    if let b = border {
        strokeRoundedRect(ctx, rect: rect, radius: ph / 2, color: b, lineWidth: 1.5)
    }
    drawText(ctx, text, x: cx, y: cy, size: fontSize, color: fg, weight: "Bold", align: .center, mono: true)
}

// MARK: - 3D Perspective Blueprint Background
func draw3DBlueprintGrid(_ ctx: CGContext, t: Double) {
    ctx.saveGState()
    // Base dark color
    ctx.setFillColor(cBg.cgColor)
    ctx.fill(CGRect(x: 0, y: 0, width: WIDTH, height: HEIGHT))

    // Radial lighting glow
    let glowColors = [RGB(0x162A45, 0.40).cgColor, RGB(0x090D16, 0.0).cgColor] as CFArray
    let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glowColors, locations: [0.0, 1.0])!
    ctx.drawRadialGradient(grad, startCenter: CGPoint(x: WIDTH / 2, y: 640), startRadius: 30,
                           endCenter: CGPoint(x: WIDTH / 2, y: 640), endRadius: 750, options: [])

    // Isometric / Blueprint Grid Lines
    ctx.setLineWidth(1.0)
    ctx.setStrokeColor(RGB(0x1E293B, 0.45).cgColor)

    let gridSize: CGFloat = 60
    for x in stride(from: CGFloat(30), through: CGFloat(WIDTH), by: gridSize) {
        ctx.beginPath()
        ctx.move(to: CGPoint(x: x, y: 80))
        ctx.addLine(to: CGPoint(x: x, y: 1220))
        ctx.strokePath()
    }
    for y in stride(from: CGFloat(100), through: CGFloat(1220), by: gridSize) {
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 30, y: y))
        ctx.addLine(to: CGPoint(x: CGFloat(WIDTH - 30), y: y))
        ctx.strokePath()
    }

    // Subtle coordinate tick marks
    ctx.setFillColor(RGB(0x334155, 0.6).cgColor)
    for x in stride(from: CGFloat(30), through: CGFloat(WIDTH), by: gridSize * 3) {
        for y in stride(from: CGFloat(100), through: CGFloat(1220), by: gridSize * 3) {
            fillCircle(ctx, center: CGPoint(x: x, y: y), radius: 2.5, color: cCyan.withAlpha(0.35))
        }
    }
    ctx.restoreGState()
}

// MARK: - Progress & Branding Footer
func drawProgressAndFooter(_ ctx: CGContext, progress: Double) {
    let barW: CGFloat = 900
    let barH: CGFloat = 4
    let bx = (CGFloat(WIDTH) - barW) / 2
    let by: CGFloat = 1210
    fillRoundedRect(ctx, rect: CGRect(x: bx, y: by, width: barW, height: barH), radius: 2, color: RGB(0x1E293B))
    fillRoundedRect(ctx, rect: CGRect(x: bx, y: by, width: barW * CGFloat(clamp(progress, 0, 1)), height: barH), radius: 2, color: cCyan)

    let footerY: CGFloat = 1260
    let textW = measureTextWidth(LINKEDIN_HANDLE, size: 22, weight: "Medium", mono: true)
    let iconSize: CGFloat = 30
    let gap: CGFloat = 14
    let totalW = iconSize + gap + textW
    let startX = (CGFloat(WIDTH) - totalW) / 2

    let iconRect = CGRect(x: startX, y: footerY - iconSize / 2, width: iconSize, height: iconSize)
    fillRoundedRect(ctx, rect: iconRect, radius: 6, color: cLinkedIn)
    drawText(ctx, "in", x: iconRect.midX, y: iconRect.midY, size: 19, color: cText, weight: "Bold", align: .center)

    drawText(ctx, LINKEDIN_HANDLE, x: startX + iconSize + gap, y: footerY,
             size: 22, color: cMuted, weight: "Medium", align: .left, mono: true)
}

// MARK: - Main Frame Renderer
func renderFrame(_ ctx: CGContext, frame: Int) {
    let t = Double(frame) / Double(FPS)

    ctx.saveGState()
    ctx.translateBy(x: 0, y: CGFloat(HEIGHT))
    ctx.scaleBy(x: 1, y: -1)

    // 1. Background Grid
    draw3DBlueprintGrid(ctx, t: t)

    // 2. Header
    drawPill(ctx, text: "02 · SYSTEM DESIGN ARCHITECTURE", cx: CGFloat(WIDTH) / 2, cy: 95,
             bg: cPurple.withAlpha(0.18), fg: cPurple, border: cPurple.withAlpha(0.50), fontSize: 18)
    drawText(ctx, "Why is Redis 100x Faster?", x: CGFloat(WIDTH) / 2, y: 165, size: 48, color: cText, weight: "Bold")

    // Sub-hook pill: DISK vs RAM
    let pillW: CGFloat = 340
    let pillH: CGFloat = 44
    let pillRect = CGRect(x: (CGFloat(WIDTH) - pillW) / 2, y: 200, width: pillW, height: pillH)
    fillRoundedRect(ctx, rect: pillRect, radius: 22, color: cRed.withAlpha(0.90))
    drawText(ctx, "⚡ THE SECRET: DISK vs RAM", x: pillRect.midX, y: pillRect.midY, size: 18, color: cText, weight: "Bold", mono: true)

    // 3. Middle Bento Comparison Section (Y: 275 to 975)
    let bentoW: CGFloat = 980
    let bentoX: CGFloat = 50

    // Card 1: Traditional Database (PostgreSQL / MongoDB / MySQL)
    let card1Rect = CGRect(x: bentoX, y: 275, width: bentoW, height: 320)
    let card1Active = (t >= 5.5 && t < 13.0) || t < 5.5
    fillRoundedRect(ctx, rect: card1Rect, radius: 24, color: cSurface)
    strokeRoundedRect(ctx, rect: card1Rect, radius: 24,
                      color: card1Active ? cRed.withAlpha(0.85) : cBorder,
                      lineWidth: card1Active ? 2.5 : 1.5)

    // Card 1 Header
    drawPill(ctx, text: "01 · TRADITIONAL DATABASE (POSTGRES / MONGO)", cx: card1Rect.minX + 240, cy: card1Rect.minY + 36,
             bg: cRed.withAlpha(0.18), fg: cRed, border: cRed.withAlpha(0.4), fontSize: 13)

    drawText(ctx, "Storage: Disk / NVMe SSD", x: card1Rect.minX + 35, y: card1Rect.minY + 95, size: 28, color: cText, weight: "Bold", align: .left)
    drawText(ctx, "I/O bottleneck: Kernel page cache & mechanical disk blocks.", x: card1Rect.minX + 35, y: card1Rect.minY + 135, size: 20, color: cMuted, weight: "Medium", align: .left)

    // Latency Bar 1 (Slow: 20ms)
    let bar1Track = CGRect(x: card1Rect.minX + 35, y: card1Rect.minY + 185, width: card1Rect.width - 70, height: 26)
    fillRoundedRect(ctx, rect: bar1Track, radius: 13, color: RGB(0x161F33))
    let bar1FillW = (bar1Track.width - 8) * CGFloat(clamp((t - 2.0) / 3.0, 0, 1))
    fillRoundedRect(ctx, rect: CGRect(x: bar1Track.minX + 4, y: bar1Track.minY + 4, width: bar1FillW, height: 18), radius: 9, color: cRed)

    drawText(ctx, "Latency: 10ms - 50ms (Slow)", x: card1Rect.minX + 35, y: card1Rect.minY + 250, size: 22, color: cRed, weight: "Bold", align: .left, mono: true)
    drawText(ctx, "💾 Physical Disk Read", x: card1Rect.maxX - 35, y: card1Rect.minY + 250, size: 20, color: cMuted, weight: "Medium", align: .right)


    // Card 2: Redis In-Memory Engine
    let card2Rect = CGRect(x: bentoX, y: 625, width: bentoW, height: 350)
    let card2Active = t >= 13.0
    fillRoundedRect(ctx, rect: card2Rect, radius: 24, color: cSurface)
    strokeRoundedRect(ctx, rect: card2Rect, radius: 24,
                      color: card2Active ? cGreen.withAlpha(0.95) : cBorder,
                      lineWidth: card2Active ? 3.0 : 1.5)

    if card2Active {
        // Glowing aura behind active card
        fillRoundedRect(ctx, rect: card2Rect.insetBy(dx: -6, dy: -6), radius: 30, color: cGreen.withAlpha(0.12))
    }

    // Card 2 Header
    drawPill(ctx, text: "02 · REDIS IN-MEMORY ENGINE", cx: card2Rect.minX + 175, cy: card2Rect.minY + 36,
             bg: cGreen.withAlpha(0.20), fg: cGreen, border: cGreen.withAlpha(0.5), fontSize: 13)

    if card2Active {
        drawPill(ctx, text: "⚡ 200x FASTER", cx: card2Rect.maxX - 110, cy: card2Rect.minY + 36,
                 bg: cGreen.withAlpha(0.95), fg: RGB(0x000000), border: nil, fontSize: 14)
    }

    drawText(ctx, "Storage: Direct System RAM", x: card2Rect.minX + 35, y: card2Rect.minY + 95, size: 30, color: cText, weight: "Bold", align: .left)
    drawText(ctx, "Direct memory pointer lookup. Single-threaded event loop.", x: card2Rect.minX + 35, y: card2Rect.minY + 135, size: 20, color: cCyan, weight: "Medium", align: .left)

    // Latency Bar 2 (Ultra Fast: 0.1ms)
    let bar2Track = CGRect(x: card2Rect.minX + 35, y: card2Rect.minY + 185, width: card2Rect.width - 70, height: 26)
    fillRoundedRect(ctx, rect: bar2Track, radius: 13, color: RGB(0x161F33))
    let bar2FillW: CGFloat = t >= 13.0 ? 35 : 0
    fillRoundedRect(ctx, rect: CGRect(x: bar2Track.minX + 4, y: bar2Track.minY + 4, width: bar2FillW, height: 18), radius: 9, color: cGreen)

    drawText(ctx, "Latency: < 0.1ms (Sub-millisecond)", x: card2Rect.minX + 35, y: card2Rect.minY + 250, size: 24, color: cGreen, weight: "Bold", align: .left, mono: true)
    drawText(ctx, "🧠 Zero Disk Seek", x: card2Rect.maxX - 35, y: card2Rect.minY + 250, size: 20, color: cCyan, weight: "Medium", align: .right)

    // Mini feature pills inside Card 2
    let featPill1 = CGRect(x: card2Rect.minX + 35, y: card2Rect.minY + 288, width: 230, height: 36)
    fillRoundedRect(ctx, rect: featPill1, radius: 8, color: cSurface2)
    strokeRoundedRect(ctx, rect: featPill1, radius: 8, color: cBorder, lineWidth: 1.0)
    drawText(ctx, "O(1) Hash Table", x: featPill1.midX, y: featPill1.midY, size: 15, color: cText, weight: "Bold", mono: true)

    let featPill2 = CGRect(x: card2Rect.minX + 280, y: card2Rect.minY + 288, width: 270, height: 36)
    fillRoundedRect(ctx, rect: featPill2, radius: 8, color: cSurface2)
    strokeRoundedRect(ctx, rect: featPill2, radius: 8, color: cBorder, lineWidth: 1.0)
    drawText(ctx, "Zero Mutex Lock Wait", x: featPill2.midX, y: featPill2.midY, size: 15, color: cText, weight: "Bold", mono: true)

    let featPill3 = CGRect(x: card2Rect.minX + 565, y: card2Rect.minY + 288, width: 260, height: 36)
    fillRoundedRect(ctx, rect: featPill3, radius: 8, color: cSurface2)
    strokeRoundedRect(ctx, rect: featPill3, radius: 8, color: cBorder, lineWidth: 1.0)
    drawText(ctx, "100,000+ Req / Sec", x: featPill3.midX, y: featPill3.midY, size: 15, color: cCyan, weight: "Bold", mono: true)


    // 4. Dynamic Bottom Kinetic Caption Card (Y: 1010 to 1180)
    let captionRect = CGRect(x: 50, y: 1015, width: 980, height: 165)
    fillRoundedRect(ctx, rect: captionRect, radius: 22, color: cSurface2)
    strokeRoundedRect(ctx, rect: captionRect, radius: 22, color: cCyan.withAlpha(0.40), lineWidth: 1.5)

    if t < 6.8 {
        // Line 1: Hook
        drawText(ctx, "Redis PostgreSQL se 100x fast kyun hai?", x: CGFloat(WIDTH) / 2, y: 1060, size: 30, color: cText, weight: "Bold")
        drawText(ctx, "Simple reason: Disk versus RAM!", x: CGFloat(WIDTH) / 2, y: 1115, size: 28, color: cAmber, weight: "Bold", serif: true)
    } else if t < 13.2 {
        // Line 2: Traditional DB
        drawText(ctx, "Normal databases data disk par likhte hain,", x: CGFloat(WIDTH) / 2, y: 1060, size: 28, color: cText, weight: "Bold")
        drawText(ctx, "Jisme 10 se 50 milliseconds lagte hain.", x: CGFloat(WIDTH) / 2, y: 1115, size: 26, color: cRed, weight: "Bold", mono: true)
    } else if t < 19.5 {
        // Line 3: Redis In-Memory
        drawText(ctx, "Par Redis har data direct RAM me rakhta hai —", x: CGFloat(WIDTH) / 2, y: 1060, size: 28, color: cText, weight: "Bold")
        drawText(ctx, "Response time less than 1 millisecond! ⚡", x: CGFloat(WIDTH) / 2, y: 1115, size: 28, color: cGreen, weight: "Bold", mono: true)
    } else if t < 22.8 {
        // Line 4: Architecture
        drawText(ctx, "Single-threaded event loop, zero locking wait.", x: CGFloat(WIDTH) / 2, y: 1060, size: 28, color: cText, weight: "Bold")
        drawText(ctx, "100,000+ operations/second on a single core.", x: CGFloat(WIDTH) / 2, y: 1115, size: 24, color: cCyan, weight: "Medium")
    } else {
        // Line 5: Takeaway
        drawText(ctx, "Caching ho ya rate limiting, fast backend ka secret!", x: CGFloat(WIDTH) / 2, y: 1060, size: 27, color: cGreen, weight: "Bold")
        drawText(ctx, "RAM is expensive, but latency is lethal.", x: CGFloat(WIDTH) / 2, y: 1115, size: 24, color: cAmber, weight: "Bold", serif: true)
    }

    // 5. Progress Bar & LinkedIn Footer
    drawProgressAndFooter(ctx, progress: t / DURATION)

    ctx.restoreGState()
}

// MARK: - Save Preview PNG
func savePreviewPNG(from pixelBuffer: CVPixelBuffer, path: String) {
    CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
    guard let base = CVPixelBufferGetBaseAddress(pixelBuffer) else { return }
    let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
    guard let ctx = CGContext(data: base, width: WIDTH, height: HEIGHT, bitsPerComponent: 8,
                              bytesPerRow: bytesPerRow, space: colorSpace, bitmapInfo: bitmapInfo),
          let cgImg = ctx.makeImage() else { return }

    let url = URL(fileURLWithPath: path)
    if let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) {
        CGImageDestinationAddImage(dest, cgImg, nil)
        CGImageDestinationFinalize(dest)
    }
}

// MARK: - Video Export & Muxing Pipeline
func main() throws {
    let fm = FileManager.default
    try fm.createDirectory(atPath: PREVIEW_DIR, withIntermediateDirectories: true)
    if fm.fileExists(atPath: OUTPUT_VIDEO_NO_AUDIO) {
        try fm.removeItem(atPath: OUTPUT_VIDEO_NO_AUDIO)
    }
    if fm.fileExists(atPath: FINAL_OUTPUT) {
        try fm.removeItem(atPath: FINAL_OUTPUT)
    }

    let outputURL = URL(fileURLWithPath: OUTPUT_VIDEO_NO_AUDIO)
    let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)

    let videoSettings: [String: Any] = [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: WIDTH,
        AVVideoHeightKey: HEIGHT,
        AVVideoCompressionPropertiesKey: [
            AVVideoAverageBitRateKey: 8_000_000,
            AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
            AVVideoMaxKeyFrameIntervalKey: Int(FPS)
        ]
    ]

    let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
    writerInput.expectsMediaDataInRealTime = false

    let sourceAttrs: [String: Any] = [
        kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
        kCVPixelBufferWidthKey as String: WIDTH,
        kCVPixelBufferHeightKey as String: HEIGHT,
        kCVPixelBufferCGImageCompatibilityKey as String: true,
        kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
    ]

    let adaptor = AVAssetWriterInputPixelBufferAdaptor(
        assetWriterInput: writerInput,
        sourcePixelBufferAttributes: sourceAttrs
    )

    guard writer.canAdd(writerInput) else { fatalError("Cannot add video writer input") }
    writer.add(writerInput)
    guard writer.startWriting() else { fatalError("Failed to start writing: \(String(describing: writer.error))") }
    writer.startSession(atSourceTime: .zero)
    guard let pool = adaptor.pixelBufferPool else { fatalError("No pixel buffer pool") }

    let previewSeconds = [3, 9, 16, 24]
    let previewFrames = Set(previewSeconds.map { $0 * Int(FPS) })

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue

    print("Rendering \(TOTAL_FRAMES) frames (\(WIDTH)x\(HEIGHT) @ \(FPS)fps, \(DURATION)s)...")
    let startWall = Date()

    for frame in 0..<TOTAL_FRAMES {
        while !writerInput.isReadyForMoreMediaData {
            Thread.sleep(forTimeInterval: 0.005)
        }

        var pixelBufferOut: CVPixelBuffer?
        let status = CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &pixelBufferOut)
        guard status == kCVReturnSuccess, let pixelBuffer = pixelBufferOut else {
            fatalError("Failed to create pixel buffer at frame \(frame)")
        }

        CVPixelBufferLockBaseAddress(pixelBuffer, [])
        if let base = CVPixelBufferGetBaseAddress(pixelBuffer) {
            let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
            if let ctx = CGContext(data: base, width: WIDTH, height: HEIGHT, bitsPerComponent: 8,
                                   bytesPerRow: bytesPerRow, space: colorSpace, bitmapInfo: bitmapInfo) {
                renderFrame(ctx, frame: frame)
            }
        }
        CVPixelBufferUnlockBaseAddress(pixelBuffer, [])

        if previewFrames.contains(frame) {
            let sec = frame / Int(FPS)
            savePreviewPNG(from: pixelBuffer, path: "\(PREVIEW_DIR)/preview_\(sec)s.png")
            print("  📸 Saved preview_\(sec)s.png")
        }

        let pts = CMTime(value: CMTimeValue(frame), timescale: FPS)
        if !adaptor.append(pixelBuffer, withPresentationTime: pts) {
            fatalError("Failed to append frame \(frame): \(String(describing: writer.error))")
        }

        if frame % 250 == 0 && frame > 0 {
            let pct = Int(Double(frame) / Double(TOTAL_FRAMES) * 100.0)
            print("  \(pct)% (\(frame)/\(TOTAL_FRAMES))")
        }
    }

    writerInput.markAsFinished()
    let sem = DispatchSemaphore(value: 0)
    writer.finishWriting { sem.signal() }
    sem.wait()

    guard writer.status == .completed else {
        fatalError("Video writer failed: \(String(describing: writer.error))")
    }

    print("Video track rendered! Now muxing voiceover and Lo-Fi music...")

    // Mux Audio: Voice Track + Ducked Background Music
    let composition = AVMutableComposition()
    let videoAsset = AVURLAsset(url: outputURL)
    let voiceAsset = AVURLAsset(url: URL(fileURLWithPath: VOICE_AUDIO))
    let bgAsset = AVURLAsset(url: URL(fileURLWithPath: BG_MUSIC))

    let compVideoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
    let srcVideoTrack = videoAsset.tracks(withMediaType: .video).first!
    try compVideoTrack.insertTimeRange(CMTimeRange(start: .zero, duration: videoAsset.duration), of: srcVideoTrack, at: .zero)

    // Voice track
    let compVoiceTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    if let srcVoiceTrack = voiceAsset.tracks(withMediaType: .audio).first {
        let voiceDur = min(voiceAsset.duration, videoAsset.duration)
        try compVoiceTrack.insertTimeRange(CMTimeRange(start: .zero, duration: voiceDur), of: srcVoiceTrack, at: .zero)
    }

    // Background music track (ducked)
    let compBgTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    if let srcBgTrack = bgAsset.tracks(withMediaType: .audio).first {
        let musicStart = CMTime(seconds: 4.0, preferredTimescale: 600)
        try compBgTrack.insertTimeRange(CMTimeRange(start: musicStart, duration: videoAsset.duration), of: srcBgTrack, at: .zero)
    }

    // Audio Mix: Voice 1.0, Background 0.16 with gentle fade in and fade out
    let bgMixParams = AVMutableAudioMixInputParameters(track: compBgTrack)
    bgMixParams.setVolumeRamp(fromStartVolume: 0.05, toEndVolume: 0.16, timeRange: CMTimeRange(start: .zero, duration: CMTime(seconds: 1.0, preferredTimescale: 600)))
    bgMixParams.setVolumeRamp(fromStartVolume: 0.16, toEndVolume: 0.0, timeRange: CMTimeRange(start: CMTime(seconds: DURATION - 1.5, preferredTimescale: 600), duration: CMTime(seconds: 1.5, preferredTimescale: 600)))

    let voiceMixParams = AVMutableAudioMixInputParameters(track: compVoiceTrack)
    voiceMixParams.setVolume(1.0, at: .zero)

    let audioMix = AVMutableAudioMix()
    audioMix.inputParameters = [voiceMixParams, bgMixParams]

    guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
        fatalError("Failed to create AVAssetExportSession")
    }
    exporter.outputURL = URL(fileURLWithPath: FINAL_OUTPUT)
    exporter.outputFileType = .mp4
    exporter.audioMix = audioMix
    exporter.shouldOptimizeForNetworkUse = true

    let sem2 = DispatchSemaphore(value: 0)
    exporter.exportAsynchronously { sem2.signal() }
    sem2.wait()

    if exporter.status == .completed {
        try? fm.removeItem(atPath: OUTPUT_VIDEO_NO_AUDIO)
        let elapsed = String(format: "%.1f", Date().timeIntervalSince(startWall))
        let attrs = try fm.attributesOfItem(atPath: FINAL_OUTPUT)
        let sizeMB = Double((attrs[.size] as? NSNumber)?.int64Value ?? 0) / (1024.0 * 1024.0)
        print("🎉 SUCCESS! Rendered \(FINAL_OUTPUT) (\(String(format: "%.2f", sizeMB)) MB) in \(elapsed)s")
    } else {
        fatalError("Export failed: \(String(describing: exporter.error))")
    }
}

try main()
