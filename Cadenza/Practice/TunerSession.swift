import Foundation

struct TunerReading: Equatable {
    var string: GuitarString?
    var targetMIDI: Int
    var heardMIDI: Int?
    var frequency: Double?
    var cents: Double
    var locked: Bool
    var status: String
}

@MainActor
final class TunerSession: ObservableObject {
    @Published var selected: GuitarString = .lowE
    @Published var autoDetect = true
    @Published private(set) var isPlayingReference = false
    @Published private(set) var referenceError: String?
    @Published var reading = TunerReading(
        string: .lowE,
        targetMIDI: 40,
        heardMIDI: nil,
        frequency: nil,
        cents: 0,
        locked: false,
        status: "Play the low E string."
    )

    // Let the output and the microphone's most recent samples clear between modes.
    private static let outputSettleTime: TimeInterval = 0.35
    private let referencePlayer = TonePlayer()
    private var resumeListeningAt = Date.distantPast

    var canReadMicrophone: Bool {
        !isPlayingReference && Date() >= resumeListeningAt
    }

    func select(_ string: GuitarString, a4: Double) {
        autoDetect = false
        guard selected != string else { return }
        selected = string
        if isPlayingReference {
            playReference(a4: a4)
        } else {
            update(estimate: nil, a4: a4)
        }
    }

    func playReference(a4: Double) {
        isPlayingReference = referencePlayer.playTuningReference(midi: selected.openMIDI, a4: a4)
        referenceError = isPlayingReference ? nil : "The reference tone could not play. Check your audio output."
        update(estimate: nil, a4: a4)
        resumeListeningAt = Date().addingTimeInterval(Self.outputSettleTime)
    }

    func playGuitarNote(a4: Double) {
        stopReference()
        let duration = 1.1
        referencePlayer.play(midis: [selected.openMIDI], duration: duration, instrument: .guitar, a4: a4)
        update(estimate: nil, a4: a4)
        resumeListeningAt = Date().addingTimeInterval(duration + Self.outputSettleTime)
    }

    func stopReference() {
        referencePlayer.stop()
        referenceError = nil
        isPlayingReference = false
        resumeListeningAt = Date().addingTimeInterval(Self.outputSettleTime)
    }

    func update(estimate: PitchEstimate?, a4: Double) {
        guard let estimate else {
            reading = TunerReading(
                string: selected,
                targetMIDI: selected.openMIDI,
                heardMIDI: nil,
                frequency: nil,
                cents: 0,
                locked: false,
                status: "Play \(selected.spokenName)."
            )
            return
        }

        if autoDetect {
            selected = nearestString(to: estimate.frequency, a4: a4)
        }

        let target = selected.openMIDI
        let cents = Pitch.cents(frequency: estimate.frequency, midi: target, a4: a4)
        let locked = abs(cents) <= 5
        let status: String
        if locked {
            status = "\(selected.spokenName) is in tune."
        } else if cents > 0 {
            status = "\(selected.spokenName) is sharp. Loosen the peg a little."
        } else {
            status = "\(selected.spokenName) is flat. Tighten the peg a little."
        }

        reading = TunerReading(
            string: selected,
            targetMIDI: target,
            heardMIDI: estimate.midi,
            frequency: estimate.frequency,
            cents: cents,
            locked: locked,
            status: status
        )
    }

    private func nearestString(to frequency: Double, a4: Double) -> GuitarString {
        GuitarString.allCases.min { lhs, rhs in
            abs(Pitch.cents(frequency: frequency, midi: lhs.openMIDI, a4: a4))
                < abs(Pitch.cents(frequency: frequency, midi: rhs.openMIDI, a4: a4))
        } ?? .lowE
    }
}
