import Accelerate
import Foundation

enum TimingVerdict: String, Codable, Sendable {
    case early
    case onTime
    case late
}

/// How far from the beat a note landed. Negative is early.
struct TimingResult: Equatable, Sendable {
    var offset: TimeInterval
    var verdict: TimingVerdict

    /// MIDI timestamps are exact. The microphone adds buffering, so it gets a wider allowance.
    static let midiTolerance = 0.07
    static let microphoneTolerance = 0.12

    init(offset: TimeInterval, tolerance: TimeInterval) {
        self.offset = offset
        verdict = offset < -tolerance ? .early : offset > tolerance ? .late : .onTime
    }

    var text: String {
        let milliseconds = Int((abs(offset) * 1000).rounded())
        switch verdict {
        case .early: return "Early by \(milliseconds) ms"
        case .late: return "Late by \(milliseconds) ms"
        case .onTime: return "On time"
        }
    }
}

struct TimingTally: Equatable, Sendable {
    var early = 0
    var onTime = 0
    var late = 0

    var total: Int { early + onTime + late }

    mutating func add(_ verdict: TimingVerdict) {
        switch verdict {
        case .early: early += 1
        case .onTime: onTime += 1
        case .late: late += 1
        }
    }

    var summary: String {
        guard total > 0 else { return "" }
        if early * 2 > total { return "You tended to play early." }
        if late * 2 > total { return "You tended to play late." }
        return "\(onTime) of \(total) notes landed on time."
    }
}

/// How long a key was held against its written length.
struct HoldResult: Equatable, Sendable {
    enum Verdict: Sendable {
        case short
        case good
        case long
    }

    var midi: Int
    var heldBeats: Double
    var writtenBeats: Double

    /// A repeated note must be let go before it is played again, so half the written length is enough.
    var verdict: Verdict {
        if heldBeats < writtenBeats * 0.5 { return .short }
        if heldBeats > writtenBeats + max(0.5, writtenBeats * 0.5) { return .long }
        return .good
    }

    var text: String {
        let held = heldBeats.formatted(.number.precision(.fractionLength(1)))
        let written = writtenBeats.formatted(.number.precision(.fractionLength(0...1)))
        let lengths = "\(Pitch.name(midi: midi)) held \(held) of \(written) \(writtenBeats == 1 ? "beat" : "beats")"
        switch verdict {
        case .short: return "\(lengths). Hold it longer."
        case .good: return "\(lengths). Good."
        case .long: return "\(lengths). Let go sooner."
        }
    }
}

/// A click pitched above the notes, so the microphone can tell it from a plucked string.
enum MetronomeSound {
    static let beat = 4200.0
    static let downbeat = 5600.0

    static func render(frequency: Double, gain: Double, sampleRate: Double) -> [Float] {
        let attack = 0.002
        return (0..<Int(0.03 * sampleRate)).map { index in
            let t = Double(index) / sampleRate
            // A sudden start would spread the click over every pitch.
            let rise = t < attack ? 0.5 - 0.5 * cos(.pi * t / attack) : 1
            return Float(gain * rise * exp(-t * 160) * sin(2 * .pi * frequency * t))
        }
    }
}

/// Finds the attacks in a block of microphone samples.
enum OnsetFinder {
    /// Above the written notes and below the metronome.
    private static let cutoff = 1300.0

    private static let window = 1024
    private static let hop = 256

    /// Seconds between each attack and the end of the samples, oldest first.
    static func secondsSinceOnsets(in samples: [Float], sampleRate: Double) -> [TimeInterval] {
        guard samples.count >= window * 2, sampleRate > 0 else { return [] }
        let samples = lowPassed(samples, sampleRate: sampleRate)
        var energies: [Double] = []
        var start = 0
        while start + window <= samples.count {
            energies.append(PitchDetector.rms(Array(samples[start..<start + window])))
            start += hop
        }
        let lag = window / hop
        var attacks: [Int] = []
        var wasRising = false
        for index in lag..<max(lag, energies.count) {
            let isRising = energies[index] > 0.02 && energies[index] > energies[index - lag] * 1.6
            // The first window that rises has only just reached the attack.
            if isRising, !wasRising { attacks.append(index * hop + window - hop) }
            wasRising = isRising
        }
        return attacks.map { Double(samples.count - $0) / sampleRate }
    }

    /// A fourth-order Butterworth low-pass filter.
    static func lowPassed(_ samples: [Float], sampleRate: Double) -> [Float] {
        guard sampleRate > cutoff * 2 else { return samples }
        let omega = 2 * Double.pi * cutoff / sampleRate
        let coefficients = [0.5412, 1.3066].flatMap { quality in
            let alpha = sin(omega) / (2 * quality)
            let b1 = 1 - cos(omega)
            return [b1 / 2, b1, b1 / 2, -2 * cos(omega), 1 - alpha].map { $0 / (1 + alpha) }
        }
        guard var filter = vDSP.Biquad(
            coefficients: coefficients,
            channelCount: 1,
            sectionCount: 2,
            ofType: Float.self
        ) else { return samples }
        return filter.apply(input: samples)
    }
}

/// Hands out each beat once as a moving horizon passes it, so sounds can be queued a little ahead.
struct BeatCursor: Equatable, Sendable {
    private(set) var position: Double

    init(startingAt beat: Double) {
        position = beat
    }

    /// The half-open range of beats that became due.
    mutating func advance(to horizon: Double) -> Range<Double> {
        guard horizon > position else { return position..<position }
        defer { position = horizon }
        return position..<horizon
    }

    static func wholeBeats(in range: Range<Double>) -> [Int] {
        guard !range.isEmpty else { return [] }
        let first = Int(range.lowerBound.rounded(.up))
        let end = Int(range.upperBound.rounded(.up))
        return first < end ? Array(first..<end) : []
    }

    static func isDownbeat(_ beat: Int, beatsPerBar: Int?) -> Bool {
        guard let beatsPerBar, beatsPerBar > 0 else { return false }
        return ((beat % beatsPerBar) + beatsPerBar) % beatsPerBar == 0
    }
}
