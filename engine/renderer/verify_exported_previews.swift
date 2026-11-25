import Foundation
import AVFoundation
import CoreGraphics
import ImageIO

struct VerificationResult {
    let previewName: String
    let videoFile: String
    let duration: Double
    let width: Int
    let height: Int
    let isUpright: Bool
    let paperColorMatch: Bool
    let inkColorMatch: Bool
    let terracottaAccentMatch: Bool
    let details: String
}

func verifyVideo(name: String, filename: String, expectedDuration: Double) -> VerificationResult {
    let videoURL = URL(fileURLWithPath: "export/\(filename)")
    let asset = AVURLAsset(url: videoURL)
    let dur = CMTimeGetSeconds(asset.duration)

    guard let track = asset.tracks(withMediaType: .video).first else {
        return VerificationResult(previewName: name, videoFile: filename, duration: 0, width: 0, height: 0, isUpright: false, paperColorMatch: false, inkColorMatch: false, terracottaAccentMatch: false, details: "No video track found")
    }
    let size = track.naturalSize

    let gen = AVAssetImageGenerator(asset: asset)
    gen.appliesPreferredTrackTransform = true

    // Decode sample frame at 2.5s
    guard let cgImage = try? gen.copyCGImage(at: CMTime(seconds: 2.5, preferredTimescale: 600), actualTime: nil) else {
        return VerificationResult(previewName: name, videoFile: filename, duration: dur, width: Int(size.width), height: Int(size.height), isUpright: false, paperColorMatch: false, inkColorMatch: false, terracottaAccentMatch: false, details: "Failed to decode frame")
    }

    // Save decoded verification frame for direct visual reference
    let outURL = URL(fileURLWithPath: "export/verified_\(filename.replacingOccurrences(of: ".mp4", with: "")).png")
    if let dest = CGImageDestinationCreateWithURL(outURL as CFURL, "public.png" as CFString, 1, nil) {
        CGImageDestinationAddImage(dest, cgImage, nil)
        CGImageDestinationFinalize(dest)
    }

    // Reload decoded PNG to get standard RGB byte mapping
    let src = CGImageSourceCreateWithURL(outURL as CFURL, nil)!
    let img = CGImageSourceCreateImageAtIndex(src, 0, nil)!
    let data = img.dataProvider!.data!
    let ptr = CFDataGetBytePtr(data)!
    let bpr = img.bytesPerRow
    let bpp = img.bitsPerPixel / 8

    func getPixel(x: Int, y: Int) -> (r: UInt8, g: UInt8, b: UInt8) {
        let off = y * bpr + x * bpp
        return (ptr[off], ptr[off+1], ptr[off+2])
    }

    // 1. Paper check at top-left margin (x=50, y=50)
    let pPaper = getPixel(x: 50, y: 50)
    let paperMatch = pPaper.r >= 235 && pPaper.g >= 235 && pPaper.b >= 220

    // 2. Headline ink check at y=180..240, x=100..400
    var topInkCount = 0
    for y in 180..<240 {
        for x in 100..<400 {
            let p = getPixel(x: x, y: y)
            if p.r < 55 && p.g < 55 && p.b < 55 { topInkCount += 1 }
        }
    }

    // 3. Terracotta underline check at y=250..285, x=100..500
    var terracottaCount = 0
    for y in 250..<285 {
        for x in 100..<500 {
            let p = getPixel(x: x, y: y)
            if p.r > 180 && p.g < 125 && p.b < 90 { terracottaCount += 1 }
        }
    }

    // 4. Verify bottom area at 2.5s does not contain the headline (confirms not flipped upside down)
    var bottomInkCount = 0
    for y in 1700..<1850 {
        for x in 100..<500 {
            let p = getPixel(x: x, y: y)
            if p.r < 55 && p.g < 55 && p.b < 55 { bottomInkCount += 1 }
        }
    }

    let isUpright = (topInkCount > 100) && (bottomInkCount < 50)
    let inkMatch = topInkCount > 100
    let terracottaMatch = terracottaCount > 50

    let details = "Paper RGB=(\(pPaper.r),\(pPaper.g),\(pPaper.b)), TopInk=\(topInkCount)px, Terracotta=\(terracottaCount)px, BotInk=\(bottomInkCount)px"

    return VerificationResult(previewName: name,
                              videoFile: filename,
                              duration: dur,
                              width: Int(size.width),
                              height: Int(size.height),
                              isUpright: isUpright,
                              paperColorMatch: paperMatch,
                              inkColorMatch: inkMatch,
                              terracottaAccentMatch: terracottaMatch,
                              details: details)
}

print("================================================================================")
print("             AUTOMATED VERIFICATION REPORT FOR ALL EXPORTED MP4S                ")
print("================================================================================")

let videos = [
    ("Preview 1: Whiteboard Construction", "whiteboard_diagram_construction.mp4", 10.0),
    ("Preview 2: Isometric Architecture", "isometric_architecture_packets.mp4", 10.0),
    ("Preview 3: Traffic & Latency Simulation", "traffic_utilization_latency.mp4", 12.0)
]

var allPassed = true
for (name, file, dur) in videos {
    let res = verifyVideo(name: name, filename: file, expectedDuration: dur)
    print("\n[\(res.previewName)]")
    print("  File: \(res.videoFile) (\(res.width)x\(res.height), \(String(format: "%.1f", res.duration))s)")
    print("  Orientation Upright: \(res.isUpright ? "PASSED (Headline at top)" : "FAILED (Flipped)")")
    print("  Paper Color (#F4F1E8): \(res.paperColorMatch ? "PASSED" : "FAILED")")
    print("  Ink Color (#171717): \(res.inkColorMatch ? "PASSED (Neutral black, no blue tint)" : "FAILED")")
    print("  Accent Color (#D64B32): \(res.terracottaAccentMatch ? "PASSED (Rich terracotta, no cyan swap)" : "FAILED")")
    print("  Diagnostics: \(res.details)")

    if !res.isUpright || !res.paperColorMatch || !res.inkColorMatch || !res.terracottaAccentMatch {
        allPassed = false
    }
}

print("\n================================================================================")
if allPassed {
    print("  OVERALL STATUS: ALL PREVIEWS PASSED VERIFICATION GATE SUCCESSFULLY!")
} else {
    print("  OVERALL STATUS: ONE OR MORE VERIFICATION CHECKS FAILED.")
}
print("================================================================================")
