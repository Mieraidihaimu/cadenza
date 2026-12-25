import AVFoundation
import Foundation

@MainActor
final class TonePlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var started = false

    func play(midis: [Int], duration: Double = 0.7, instrument: Instrument, a4: Double = 440) {
        let samples = ToneSynth.render(midis: midis, duration: duration, instrument: instrument, a4: a4)
        play(samples: samples, sampleRate: 44100)
    }

    func play(samples: [Float], sampleRate: Double) {
        guard !samples.isEmpty else { return }
        startIfNeeded(sampleRate: sampleRate)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)) else { return }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { source in
            buffer.floatChannelData?[0].update(from: source.baseAddress!, count: samples.count)
        }
        player.scheduleBuffer(buffer, completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }

    func playWAV(_ data: Data) {
        let url = FileManager.default.temporaryDirectory.appending(path: "cadenza-speech-\(UUID().uuidString).wav")
        do {
            try data.write(to: url)
            let file = try AVAudioFile(forReading: url)
            startIfNeeded(sampleRate: file.processingFormat.sampleRate)
            player.scheduleFile(file, at: nil, completionHandler: nil)
            if !player.isPlaying {
                player.play()
            }
        } catch {
            return
        }
    }

    func stop() {
        player.stop()
    }

    private func startIfNeeded(sampleRate: Double) {
        if started, engine.isRunning { return }
        engine.attach(player)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        do {
            try engine.start()
            started = true
        } catch {
            started = false
        }
    }
}
