import Accelerate
import Foundation

struct PitchEstimate: Equatable, Sendable {
    var frequency: Double
    var midi: Int
    var cents: Double
    var confidence: Double
    var rms: Double
}

struct HarmonyEstimate: Equatable, Sendable {
    var midiNotes: [Int]
    var pitchClasses: [Int]
    var rms: Double
    var onset: Bool
}

enum PitchDetector {
    static func rms(_ samples: [Float]) -> Double {
        guard !samples.isEmpty else { return 0 }
        var value: Float = 0
        samples.withUnsafeBufferPointer { buffer in
            vDSP_rmsqv(buffer.baseAddress!, 1, &value, vDSP_Length(samples.count))
        }
        return Double(value)
    }

    static func yin(
        samples: [Float],
        sampleRate: Double,
        minHz: Double = 70,
        maxHz: Double = 1200,
        threshold: Double = 0.15,
        a4: Double = 440
    ) -> PitchEstimate? {
        let n = samples.count
        guard n >= 1024, sampleRate > 0 else { return nil }
        let energy = rms(samples)
        guard energy > 0.012 else { return nil }

        let tauMin = max(2, Int(sampleRate / maxHz))
        let tauMax = min(n / 2 - 1, Int(sampleRate / minHz))
        guard tauMax > tauMin + 2 else { return nil }

        var difference = [Float](repeating: 0, count: tauMax + 1)
        samples.withUnsafeBufferPointer { buffer in
            let x = buffer.baseAddress!
            for tau in 1...tauMax {
                var sum: Float = 0
                vDSP_distancesq(x, 1, x + tau, 1, &sum, vDSP_Length(n - tau))
                difference[tau] = sum
            }
        }

        var cmnd = [Float](repeating: 1, count: tauMax + 1)
        var running: Float = 0
        for tau in 1...tauMax {
            running += difference[tau]
            cmnd[tau] = running == 0 ? 1 : difference[tau] * Float(tau) / running
        }

        var tauEstimate: Int?
        var tau = tauMin
        while tau < tauMax {
            if Double(cmnd[tau]) < threshold {
                while tau + 1 < tauMax && cmnd[tau + 1] < cmnd[tau] {
                    tau += 1
                }
                tauEstimate = tau
                break
            }
            tau += 1
        }

        if tauEstimate == nil {
            var best = tauMin
            for candidate in tauMin...tauMax where cmnd[candidate] < cmnd[best] {
                best = candidate
            }
            if Double(cmnd[best]) < 0.35 {
                tauEstimate = best
            }
        }

        guard let tau0 = tauEstimate else { return nil }
        let betterTau = parabolicTau(cmnd, tau: tau0)
        let frequency = sampleRate / betterTau
        guard frequency.isFinite, frequency >= minHz, frequency <= maxHz else { return nil }
        let midi = Pitch.nearestMIDI(frequency: frequency, a4: a4)
        return PitchEstimate(
            frequency: frequency,
            midi: midi,
            cents: Pitch.cents(frequency: frequency, midi: midi, a4: a4),
            confidence: max(0, 1 - Double(cmnd[tau0])),
            rms: energy
        )
    }

    static func harmony(
        samples: [Float],
        sampleRate: Double,
        expected: [Int] = [],
        a4: Double = 440,
        previousRMS: Double = 0
    ) -> HarmonyEstimate {
        let energy = rms(samples)
        let onset = energy > 0.02 && energy > previousRMS * 1.45
        guard energy > 0.01, samples.count >= 1024 else {
            return HarmonyEstimate(midiNotes: [], pitchClasses: [], rms: energy, onset: false)
        }

        let spectrum = magnitudeSpectrum(samples)
        let binHz = sampleRate / Double(spectrum.count * 2)
        var classEnergy = [Double](repeating: 0, count: 12)
        var midiEnergy: [(Int, Double)] = []
        var midiFundamental: [(Int, Double)] = []

        for midi in PianoKeyboard.lowestMIDI...PianoKeyboard.highestMIDI {
            let f0 = Pitch.frequency(midi: midi, a4: a4)
            let fundamental = peak(around: f0, spectrum: spectrum, binHz: binHz)
            var energyAtNote = fundamental
            for harmonic in 2...4 {
                let freq = f0 * Double(harmonic)
                if freq >= sampleRate / 2 - binHz { break }
                energyAtNote += peak(around: freq, spectrum: spectrum, binHz: binHz) / Double(harmonic)
            }
            midiEnergy.append((midi, energyAtNote))
            midiFundamental.append((midi, fundamental))
            classEnergy[Pitch.pitchClass(midi)] += energyAtNote
        }

        let maxClass = classEnergy.max() ?? 0
        guard maxClass > 0 else {
            return HarmonyEstimate(midiNotes: [], pitchClasses: [], rms: energy, onset: onset)
        }

        var presentClasses: [Int] = []
        for pc in 0..<12 where classEnergy[pc] > maxClass * 0.38 {
            presentClasses.append(pc)
        }

        var notes: [Int] = []
        if expected.isEmpty {
            let ranked = midiEnergy.sorted { $0.1 > $1.1 }
            let peakEnergy = ranked.first?.1 ?? 0
            for (midi, value) in ranked where value > peakEnergy * 0.42 {
                if presentClasses.contains(Pitch.pitchClass(midi)) {
                    notes.append(midi)
                }
                if notes.count == 4 { break }
            }
        } else {
            let peak = midiFundamental.map(\.1).max() ?? 0
            for midi in expected where noteIsPresent(midi, fundamentals: midiFundamental, peak: peak) {
                notes.append(midi)
            }
            for pc in presentClasses where !expected.map(Pitch.pitchClass).contains(pc) {
                if let extra = midiEnergy.filter({ Pitch.pitchClass($0.0) == pc }).max(by: { $0.1 < $1.1 }) {
                    notes.append(extra.0)
                }
            }
        }

        return HarmonyEstimate(
            midiNotes: Array(Set(notes)).sorted(),
            pitchClasses: presentClasses.sorted(),
            rms: energy,
            onset: onset
        )
    }

    static func matches(
        heardMIDI: [Int],
        expected: [Int],
        guitarLooseOctave: Bool = false
    ) -> Bool {
        guard !expected.isEmpty else { return heardMIDI.isEmpty }
        if expected.count == 1, let heard = heardMIDI.first, heardMIDI.count == 1 {
            if heard == expected[0] { return true }
            if guitarLooseOctave && Pitch.pitchClass(heard) == Pitch.pitchClass(expected[0]) {
                return abs(heard - expected[0]) <= 12
            }
            return false
        }
        let heard = Set(heardMIDI)
        let wanted = Set(expected)
        let missing = wanted.subtracting(heard)
        let extras = heard.subtracting(wanted)
        return missing.isEmpty && extras.count <= 1
    }

    /// A note counts only when its own fundamental is present. The octave above can light up a lower note's harmonic series, and the octave below can light up this note as a harmonic.
    private static func noteIsPresent(_ midi: Int, fundamentals: [(Int, Double)], peak: Double) -> Bool {
        let value = energy(of: midi, in: fundamentals)
        guard peak > 0, value > peak * 0.20 else { return false }
        let lower = midi - 12
        guard lower >= PianoKeyboard.lowestMIDI else { return true }
        let lowerEnergy = energy(of: lower, in: fundamentals)
        if lowerEnergy > peak * 0.22, value <= lowerEnergy * 0.62 {
            return false
        }
        return true
    }

    private static func energy(of midi: Int, in midiEnergy: [(Int, Double)]) -> Double {
        midiEnergy.first(where: { $0.0 == midi })?.1 ?? 0
    }

    private static func parabolicTau(_ cmnd: [Float], tau: Int) -> Double {
        guard tau > 0, tau + 1 < cmnd.count else { return Double(tau) }
        let s0 = Double(cmnd[tau - 1])
        let s1 = Double(cmnd[tau])
        let s2 = Double(cmnd[tau + 1])
        let curvature = s0 - 2 * s1 + s2
        if abs(curvature) < 1e-9 { return Double(tau) }
        return Double(tau) + (s0 - s2) / (2 * curvature)
    }

    private static func magnitudeSpectrum(_ samples: [Float]) -> [Float] {
        let n = 1 << Int(log2(Double(samples.count)).rounded(.down))
        let log2n = vDSP_Length(log2(Double(n)))
        guard let setup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2)) else { return [] }
        defer { vDSP_destroy_fftsetup(setup) }

        var windowed = [Float](repeating: 0, count: n)
        var window = [Float](repeating: 0, count: n)
        vDSP_hann_window(&window, vDSP_Length(n), Int32(vDSP_HANN_NORM))
        samples.withUnsafeBufferPointer { buffer in
            vDSP_vmul(buffer.baseAddress!, 1, window, 1, &windowed, 1, vDSP_Length(n))
        }

        var real = [Float](repeating: 0, count: n / 2)
        var imag = [Float](repeating: 0, count: n / 2)
        var magnitudes = [Float](repeating: 0, count: n / 2)
        real.withUnsafeMutableBufferPointer { realPtr in
            imag.withUnsafeMutableBufferPointer { imagPtr in
                var split = DSPSplitComplex(realp: realPtr.baseAddress!, imagp: imagPtr.baseAddress!)
                windowed.withUnsafeBufferPointer { input in
                    input.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: n / 2) { complex in
                        vDSP_ctoz(complex, 2, &split, 1, vDSP_Length(n / 2))
                    }
                }
                vDSP_fft_zrip(setup, &split, 1, log2n, FFTDirection(FFT_FORWARD))
                vDSP_zvabs(&split, 1, &magnitudes, 1, vDSP_Length(n / 2))
            }
        }
        return magnitudes
    }

    private static func peak(around frequency: Double, spectrum: [Float], binHz: Double) -> Double {
        let center = frequency / binHz
        let start = max(1, Int(center.rounded()) - 1)
        let end = min(spectrum.count - 1, Int(center.rounded()) + 1)
        guard start <= end else { return 0 }
        var best: Float = 0
        for bin in start...end {
            best = max(best, spectrum[bin])
        }
        return Double(best)
    }
}

enum ToneSynth {
    /// A whole number of cycles keeps the reference continuous when the buffer loops.
    static func tuningLoop(midi: Int, a4: Double, sampleRate: Double) -> [Float] {
        let frequency = Pitch.frequency(midi: midi, a4: a4)
        let cycles = frequency.rounded()
        let frames = Int((cycles * sampleRate / frequency).rounded())
        let phaseStep = 2 * Double.pi * cycles / Double(frames)
        return (0..<frames).map { frame in
            let phase = Double(frame) * phaseStep
            // The harmonics make the lowest strings easier to hear on small speakers.
            return Float(0.22 * sin(phase) + 0.11 * sin(2 * phase) + 0.04 * sin(3 * phase))
        }
    }

    static func render(
        midis: [Int],
        duration: Double,
        sampleRate: Double = 44100,
        instrument: Instrument,
        a4: Double = 440
    ) -> [Float] {
        let count = max(1, Int(duration * sampleRate))
        var samples = [Float](repeating: 0, count: count)
        guard !midis.isEmpty else { return samples }
        let amplitude = Float(0.22 / Double(midis.count).squareRoot())
        for midi in midis {
            let freq = Pitch.frequency(midi: midi, a4: a4)
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let env = envelope(t: t, duration: duration, instrument: instrument)
                let phase = 2 * Double.pi * freq * t
                let sample: Double
                switch instrument {
                case .piano:
                    sample = sin(phase) + 0.35 * sin(2 * phase) + 0.12 * sin(3 * phase) + 0.05 * sin(4 * phase)
                case .guitar:
                    sample = sin(phase) + 0.45 * sin(2 * phase) + 0.22 * sin(3 * phase) + 0.08 * sin(5 * phase)
                }
                samples[i] += amplitude * Float(env * sample)
            }
        }
        return samples
    }

    private static func envelope(t: Double, duration: Double, instrument: Instrument) -> Double {
        let attack = instrument == .piano ? 0.008 : 0.012
        let release = min(0.18, duration * 0.35)
        if t < attack { return t / attack }
        if t > duration - release { return max(0, (duration - t) / release) }
        let decay = instrument == .piano ? 1.6 : 2.4
        return exp(-decay * (t - attack) / max(duration, 0.05))
    }
}
