import Foundation
import AVFoundation

func envPath(_ key: String, fallback: String) -> URL {
    let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let value = ProcessInfo.processInfo.environment[key] ?? fallback
    return URL(fileURLWithPath: value, relativeTo: root).standardizedFileURL
}

func envFloat(_ key: String, fallback: Float) -> Float {
    guard let value = ProcessInfo.processInfo.environment[key], let parsed = Float(value) else { return fallback }
    return max(0, min(1, parsed))
}

let videoURL = envPath("MUX_VIDEO_PATH", fallback: "export/how_load_balancer_works_reel_voiceover_refined_visual.mp4")
let voiceURL = envPath("VOICEOVER_AUDIO_PATH", fallback: "export/how_load_balancer_works_voiceover_normalized.wav")
let outputURL = envPath("MUX_OUTPUT_PATH", fallback: "export/how_load_balancer_works_reel_voiceover_refined.mp4")
let timingURL = envPath("LOAD_BALANCER_TIMING_JSON", fallback: "export/how_load_balancer_works_scene_timing.json")
let musicPath = ProcessInfo.processInfo.environment["BACKGROUND_MUSIC_PATH"]
let musicVolume = envFloat("BACKGROUND_MUSIC_VOLUME", fallback: 0.10)
let duckedMusicVolume = envFloat("BACKGROUND_MUSIC_DUCKED_VOLUME", fallback: 0.025)

let timing = try JSONSerialization.jsonObject(with: Data(contentsOf: timingURL)) as? [String: Any]
let narrationDuration = (timing?["audioDuration"] as? NSNumber)?.doubleValue ?? 0
let videoAsset = AVURLAsset(url: videoURL)
let voiceAsset = AVURLAsset(url: voiceURL)
guard let sourceVideo = videoAsset.tracks(withMediaType: .video).first,
      let sourceVoice = voiceAsset.tracks(withMediaType: .audio).first else {
    fatalError("Input video or generated voiceover track is missing")
}

let videoDuration = videoAsset.duration
let composition = AVMutableComposition()
guard let videoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
      let voiceTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else {
    fatalError("Could not create composition tracks")
}
try videoTrack.insertTimeRange(CMTimeRange(start: .zero, duration: videoDuration), of: sourceVideo, at: .zero)
videoTrack.preferredTransform = sourceVideo.preferredTransform
let voiceDuration = min(voiceAsset.duration, videoDuration)
try voiceTrack.insertTimeRange(CMTimeRange(start: .zero, duration: voiceDuration), of: sourceVoice, at: .zero)

let voiceParameters = AVMutableAudioMixInputParameters(track: voiceTrack)
voiceParameters.setVolume(1.0, at: .zero)
var mixParameters: [AVAudioMixInputParameters] = [voiceParameters]

if let musicPath, !musicPath.isEmpty {
    let musicURL = URL(fileURLWithPath: musicPath, relativeTo: URL(fileURLWithPath: FileManager.default.currentDirectoryPath)).standardizedFileURL
    let musicAsset = AVURLAsset(url: musicURL)
    guard let sourceMusic = musicAsset.tracks(withMediaType: .audio).first,
          let musicTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid),
          musicAsset.duration > .zero else {
        fatalError("Background music has no usable audio track: \(musicURL.path)")
    }
    var cursor = CMTime.zero
    while cursor < videoDuration {
        let remaining = videoDuration - cursor
        let segmentDuration = min(musicAsset.duration, remaining)
        try musicTrack.insertTimeRange(CMTimeRange(start: .zero, duration: segmentDuration), of: sourceMusic, at: cursor)
        cursor = cursor + segmentDuration
    }
    let musicParameters = AVMutableAudioMixInputParameters(track: musicTrack)
    musicParameters.setVolume(musicVolume, at: .zero)
    let duckStart = CMTime(seconds: min(0.08, max(0.02, narrationDuration * 0.02)), preferredTimescale: 600)
    let duckEnd = CMTime(seconds: min(max(0.12, narrationDuration * 0.08), max(0.12, narrationDuration)), preferredTimescale: 600)
    if duckEnd > duckStart {
        musicParameters.setVolumeRamp(fromStartVolume: musicVolume, toEndVolume: duckedMusicVolume,
                                      timeRange: CMTimeRange(start: .zero, end: duckEnd))
    }
    let releaseStart = CMTime(seconds: max(0, narrationDuration - 0.15), preferredTimescale: 600)
    let releaseEnd = CMTime(seconds: min(CMTimeGetSeconds(videoDuration), narrationDuration + 0.35), preferredTimescale: 600)
    if releaseEnd > releaseStart {
        musicParameters.setVolumeRamp(fromStartVolume: duckedMusicVolume, toEndVolume: musicVolume,
                                      timeRange: CMTimeRange(start: releaseStart, end: releaseEnd))
    }
    mixParameters.append(musicParameters)
    print("Optional music mixed at \(musicVolume), ducked to \(duckedMusicVolume) during narration")
} else {
    print("No background music selected; exporting voiceover only")
}

let audioMix = AVMutableAudioMix()
audioMix.inputParameters = mixParameters
try? FileManager.default.removeItem(at: outputURL)
try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
    fatalError("Could not create MP4 exporter")
}
exporter.outputURL = outputURL
exporter.outputFileType = .mp4
exporter.audioMix = audioMix
exporter.shouldOptimizeForNetworkUse = true
let finished = DispatchSemaphore(value: 0)
exporter.exportAsynchronously { finished.signal() }
finished.wait()
guard exporter.status == .completed else {
    fatalError("Audio mux failed: \(exporter.error?.localizedDescription ?? "unknown error")")
}
print("Voiceover MP4 exported: \(outputURL.path)")
