import Foundation
import CoreGraphics
import ImageIO

let url = URL(fileURLWithPath: "export/reference_frames/frame_01_at_3.6s.png")
let src = CGImageSourceCreateWithURL(url as CFURL, nil)!
let img = CGImageSourceCreateImageAtIndex(src, 0, nil)!
print("Ref image size: \(img.width) x \(img.height)")

// Sample colors in the reference image
let data = img.dataProvider!.data!
let ptr = CFDataGetBytePtr(data)!
let bpr = img.bytesPerRow
let bpp = img.bitsPerPixel / 8

func px(x: Int, y: Int) -> (r: UInt8, g: UInt8, b: UInt8) {
    let off = y * bpr + x * bpp
    return (ptr[off], ptr[off+1], ptr[off+2])
}

// Sample background at (100, 100)
let bg = px(x: 100, y: 100)
print("Background: R=\(bg.r), G=\(bg.g), B=\(bg.b)")

// Search for colored regions (platforms, servers, etc.)
var colorSamples: [String: (Int, Int, UInt8, UInt8, UInt8)] = [:]
for y in stride(from: 100, to: img.height - 100, by: 50) {
    for x in stride(from: 100, to: img.width - 100, by: 50) {
        let p = px(x: x, y: y)
        // If not white/light gray background:
        if p.r < 240 || p.g < 240 || p.b < 240 {
            // Is it colorful?
            let diff = max(abs(Int(p.r) - Int(p.g)), max(abs(Int(p.r) - Int(p.b)), abs(Int(p.g) - Int(p.b))))
            if diff > 25 {
                let key = "(\(p.r/30*30),\(p.g/30*30),\(p.b/30*30))"
                if colorSamples[key] == nil {
                    colorSamples[key] = (x, y, p.r, p.g, p.b)
                }
            }
        }
    }
}

print("Found \(colorSamples.count) distinct colored sample regions:")
for (k, v) in colorSamples.prefix(15) {
    print("  \(k) at (\(v.0), \(v.1)): RGB=(\(v.2), \(v.3), \(v.4))")
}
