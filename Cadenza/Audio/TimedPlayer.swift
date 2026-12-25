import AVFoundation
import Foundation

/// Plays metronome clicks and Cadenza's own part at exact times. Speech uses a separate player, so it never cuts these off.
@MainActor
final class TimedPlayer {
    private static let sampleRate = 44100.0

    private let engine = AVAudioEngine()
    private let clicks = AVAudioPlayerNode()
    private let music = AVAudioPlayerNode()
    /// Keys overlap, so each one gets its own player.
    private let keys = (0..<8).map { _ in AVAudioPlayerNode() }
    private var nextKey = 0
    private var isAttached = false

    private lazy var beatClick = Self.click(frequency: 1500, gain: 0.35)
    private lazy var downbeatClick = Self.click(frequency: 2200, gain: 0.5)

    /// Starts the audio engine ahead of time, so the first click is not held up.
    func prepare() {
        guard startIfNeeded() else { return }
        clicks.play()
    }

    func scheduleClick(at date: Date, isDownbeat: Bool) {
        schedule(isDownbeat ? downbeatClick : beatClick, on: clicks, at: date)
    }

    func scheduleNotes(_ midis: [Int], duration: TimeInterval, at date: Date, instrument: Instrument, a4: Double) {
        guard !midis.isEmpty else { return }
        // Ending just short of the next note keeps the queue on time.
        let samples = ToneSynth.render(midis: midis, duration: max(0.08, duration * 0.95), sampleRate: Self.sampleRate, instrument: instrument, a4: a4)
        schedule(samples, on: music, at: date)
    }

    func playNotes(_ midis: [Int], duration: TimeInterval, instrument: Instrument, a4: Double) {
        music.stop()
        scheduleNotes(midis, duration: duration, at: Date(), instrument: instrument, a4: a4)
    }

    func soundKey(_ midi: Int, a4: Double) {
        let node = keys[nextKey]
        nextKey = (nextKey + 1) % keys.count
        node.stop()
        schedule(ToneSynth.render(midis: [midi], duration: 1, sampleRate: Self.sampleRate, instrument: .piano, a4: a4), on: node, at: Date())
    }

    /// Drops everything that has not sounded yet.
    func stop() {
        clicks.stop()
        music.stop()
    }

    private func schedule(_ samples: [Float], on node: AVAudioPlayerNode, at date: Date) {
        guard startIfNeeded(),
              let format = AVAudioFormat(standardFormatWithSampleRate: Self.sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)) else { return }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { source in
            buffer.floatChannelData?[0].update(from: source.baseAddress!, count: samples.count)
        }
        let delay = date.timeIntervalSinceNow - engine.outputNode.presentationLatency
        let time = delay > 0.005
            ? AVAudioTime(hostTime: mach_absolute_time() + AVAudioTime.hostTime(forSeconds: delay))
            : nil
        node.scheduleBuffer(buffer, at: time, completionHandler: nil)
        if !node.isPlaying { node.play() }
    }

    private func startIfNeeded() -> Bool {
        if engine.isRunning { return true }
        if !isAttached {
            let format = AVAudioFormat(standardFormatWithSampleRate: Self.sampleRate, channels: 1)
            for node in [clicks, music] + keys {
                engine.attach(node)
                engine.connect(node, to: engine.mainMixerNode, format: format)
            }
            isAttached = true
        }
        do {
            try engine.start()
            return true
        } catch {
            return false
        }
    }

    private static func click(frequency: Double, gain: Double) -> [Float] {
        let count = Int(0.03 * sampleRate)
        return (0..<count).map { index in
            let t = Double(index) / sampleRate
            return Float(gain * exp(-t * 160) * sin(2 * .pi * frequency * t))
        }
    }
}
