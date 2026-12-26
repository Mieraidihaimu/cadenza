import AVFoundation
import Foundation

/// Captures microphone audio off the main actor. The tap callback must stay
/// nonisolated: AVAudioEngine delivers buffers on a realtime queue.
final class AudioCaptureEngine: @unchecked Sendable {
    private let engine = AVAudioEngine()
    let store = SampleStore()
    private(set) var sampleRate: Double = 44100
    private(set) var isRunning = false

    func start() throws {
        guard !isRunning else { return }
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            throw CaptureError.noInput
        }
        sampleRate = format.sampleRate
        input.removeTap(onBus: 0)
        let store = self.store
        input.installTap(onBus: 0, bufferSize: 2048, format: format) { buffer, time in
            Self.append(buffer, at: time, to: store)
        }
        try engine.start()
        isRunning = true
    }

    func stop() {
        guard isRunning || engine.isRunning else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRunning = false
        store.clear()
    }

    private static func append(_ buffer: AVAudioPCMBuffer, at time: AVAudioTime, to store: SampleStore) {
        guard let channels = buffer.floatChannelData else { return }
        let frames = Int(buffer.frameLength)
        let channelCount = Int(buffer.format.channelCount)
        var mono = [Float](repeating: 0, count: frames)
        for frame in 0..<frames {
            var sum: Float = 0
            for channel in 0..<channelCount {
                sum += channels[channel][frame]
            }
            mono[frame] = sum / Float(channelCount)
        }
        var endsAt: Date?
        if time.isHostTimeValid {
            let age = AVAudioTime.seconds(forHostTime: mach_absolute_time()) - AVAudioTime.seconds(forHostTime: time.hostTime)
            endsAt = Date(timeIntervalSinceNow: Double(frames) / buffer.format.sampleRate - age)
        }
        store.append(mono, endsAt: endsAt)
    }

    enum CaptureError: LocalizedError {
        case noInput
        var errorDescription: String? { "No microphone input is available." }
    }
}

@MainActor
final class MicrophoneListener: ObservableObject {
    @Published private(set) var isRunning = false
    @Published private(set) var permissionDenied = false
    @Published private(set) var lastError: String?

    private let capture = AudioCaptureEngine()
    var sampleRate: Double { capture.sampleRate }

    func requestAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            permissionDenied = false
            return true
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .audio)
            permissionDenied = !granted
            return granted
        default:
            permissionDenied = true
            return false
        }
    }

    func start() async {
        guard !isRunning else { return }
        lastError = nil
        guard await requestAccess() else {
            lastError = "Microphone access is off. Enable it in System Settings, or use the on-screen instrument."
            return
        }
        guard !Task.isCancelled else { return }
        do {
            try capture.start()
            isRunning = true
        } catch {
            lastError = error.localizedDescription
        }
    }

    func stop() {
        capture.stop()
        isRunning = false
    }

    func latest(count: Int) -> [Float] {
        capture.store.latest(count)
    }

    func latestTimed(count: Int) -> (samples: [Float], endsAt: Date?) {
        capture.store.latestTimed(count)
    }
}
