import AVFoundation
import Foundation

@MainActor
final class TonePlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var isAttached = false

    func play(midis: [Int], duration: Double = 0.7, instrument: Instrument, a4: Double = 440) {
        let samples = ToneSynth.render(midis: midis, duration: duration, instrument: instrument, a4: a4)
        play(samples: samples, sampleRate: 44100)
    }

    func play(samples: [Float], sampleRate: Double) {
        guard let buffer = makeBuffer(samples: samples, sampleRate: sampleRate) else { return }
        startIfNeeded(sampleRate: sampleRate)
        guard engine.isRunning else { return }
        player.scheduleBuffer(buffer, completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }

    func playTuningReference(midi: Int, a4: Double) -> Bool {
        let sampleRate = 44100.0
        let samples = ToneSynth.tuningLoop(midi: midi, a4: a4, sampleRate: sampleRate)
        stop()
        guard let buffer = makeBuffer(samples: samples, sampleRate: sampleRate) else { return false }
        startIfNeeded(sampleRate: sampleRate)
        guard engine.isRunning else { return false }
        player.scheduleBuffer(buffer, at: nil, options: .loops)
        player.play()
        return true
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

    private func makeBuffer(samples: [Float], sampleRate: Double) -> AVAudioPCMBuffer? {
        guard !samples.isEmpty,
              let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))
        else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { source in
            buffer.floatChannelData?[0].update(from: source.baseAddress!, count: source.count)
        }
        return buffer
    }

    private func startIfNeeded(sampleRate: Double) {
        if engine.isRunning { return }
        if !isAttached {
            engine.attach(player)
            isAttached = true
        }
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        try? engine.start()
    }
}
