import AppKit
import AVFoundation
import Vision
import Foundation
// Read the actual encoded video metadata and OCR decoded evidence frames.
let args=CommandLine.arguments
let asset=AVURLAsset(url:URL(fileURLWithPath:args[1]))
let tracks=asset.tracks(withMediaType:.video),audio=asset.tracks(withMediaType:.audio)
guard let v=tracks.first else {fatalError("Video track missing")}
var frames:[[String:Any]]=[]
let urls=try FileManager.default.contentsOfDirectory(at:URL(fileURLWithPath:args[2]),includingPropertiesForKeys:nil).filter{$0.pathExtension=="png"}.sorted{$0.lastPathComponent<$1.lastPathComponent}
for url in urls {
    let request=VNRecognizeTextRequest();request.recognitionLevel = .accurate;request.usesLanguageCorrection=false;request.recognitionLanguages=["en-US"]
    do { try VNImageRequestHandler(url:url,options:[:]).perform([request]);frames.append(["file":url.lastPathComponent,"text":(request.results ?? []).compactMap{$0.topCandidates(1).first?.string}]) }
    catch { frames.append(["file":url.lastPathComponent,"error":String(describing:error)]) }
}
let report:[String:Any] = ["width":v.naturalSize.width,"height":v.naturalSize.height,"fps":v.nominalFrameRate,"duration":CMTimeGetSeconds(asset.duration),"videoTracks":tracks.count,"audioTracks":audio.count,"ocr":frames]
try JSONSerialization.data(withJSONObject:report,options:[.prettyPrinted,.sortedKeys]).write(to:URL(fileURLWithPath:args[3]))
print("Inspected encoded media and \(frames.count) decoded frames")
