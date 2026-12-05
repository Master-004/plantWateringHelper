// Lays voice-over clips onto a silent screen recording at given offsets.
// Usage: mix_voiceover <video.mp4> <timeline.txt> <voice-dir> <out.mp4>
// timeline.txt lines: "<scene-id> <seconds-from-video-start>"; clips are <voice-dir>/<scene-id>.aiff
import AVFoundation
import Foundation

let args = CommandLine.arguments
guard args.count == 5 else { print("usage: mix_voiceover video timeline voiceDir out"); exit(1) }
let videoURL = URL(fileURLWithPath: args[1])
let timeline = (try? String(contentsOfFile: args[2], encoding: .utf8)) ?? ""
let voiceDir = URL(fileURLWithPath: args[3])
let outURL = URL(fileURLWithPath: args[4])

let composition = AVMutableComposition()
let video = AVURLAsset(url: videoURL)
let semaphore = DispatchSemaphore(value: 0)

Task {
    do {
        let duration = try await video.load(.duration)
        guard let sourceVideo = try await video.loadTracks(withMediaType: .video).first,
              let videoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
              let audioTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
        else { print("no video track"); exit(1) }
        try videoTrack.insertTimeRange(CMTimeRange(start: .zero, duration: duration), of: sourceVideo, at: .zero)
        videoTrack.preferredTransform = try await sourceVideo.load(.preferredTransform)

        var lastEnd = CMTime.zero
        for line in timeline.split(separator: "\n") {
            let parts = line.split(separator: " ")
            guard parts.count == 2, let seconds = Double(parts[1]) else { continue }
            let clipURL = voiceDir.appendingPathComponent("\(parts[0]).aiff")
            let clip = AVURLAsset(url: clipURL)
            guard let clipTrack = try await clip.loadTracks(withMediaType: .audio).first else { continue }
            let clipDuration = try await clip.load(.duration)
            // Never overlap the previous line; never run past the end of the video.
            var at = CMTime(seconds: max(seconds, 0), preferredTimescale: 600)
            if at < lastEnd { at = lastEnd }
            let room = CMTimeSubtract(duration, at)
            guard room > .zero else { continue }
            let length = CMTimeMinimum(clipDuration, room)
            try audioTrack.insertTimeRange(CMTimeRange(start: .zero, duration: length), of: clipTrack, at: at)
            lastEnd = CMTimeAdd(at, length)
            print(String(format: "  %-9@ at %5.1fs (%.1fs)", String(parts[0]) as NSString, at.seconds, length.seconds))
        }

        try? FileManager.default.removeItem(at: outURL)
        guard let export = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
            print("export unavailable"); exit(1)
        }
        try await export.export(to: outURL, as: .mp4)
        print("wrote \(outURL.path)")
    } catch {
        print("mix failed: \(error)"); exit(1)
    }
    semaphore.signal()
}
semaphore.wait()
