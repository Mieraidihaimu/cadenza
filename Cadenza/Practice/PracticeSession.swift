import Foundation

enum PracticePhase: Equatable {
    case idle
    case listening
    case pausedOnMistake
    case finished
}

struct PracticeFeedback: Equatable {
    var kind: Kind
    var message: String
    var spoken: String

    enum Kind: Equatable {
        case waiting
        case correct
        case wrong
        case missed
        case info
    }
}

@MainActor
final class PracticeSession: ObservableObject {
    @Published private(set) var piece: Piece?
    @Published private(set) var index = 0
    @Published private(set) var phase: PracticePhase = .idle
    @Published private(set) var feedback = PracticeFeedback(kind: .info, message: "Choose a piece to begin.", spoken: "")
    @Published private(set) var heardNotes: [Int] = []
    @Published private(set) var mistakes = 0
    @Published private(set) var hits = 0
    @Published var mode: PianoPlayMode = .slow
    @Published var policy: MistakePolicy = .stopAndRestart

    private var startedAt: Date?
    private var eventStartedAt: Date?
    private var matchedCurrent = false
    private var lastOnscreen: [Int] = []
    private var lastOnscreenAt: Date?
    private var onscreenConsumed = true
    private var previousRMS = 0.0
    private var stableWrongCount = 0
    private var ignoreMicUntil: Date?

    var currentEvent: ScoreEvent? {
        guard let piece, piece.events.indices.contains(index) else { return nil }
        return piece.events[index]
    }

    var progress: Double {
        guard let piece, !piece.events.isEmpty else { return 0 }
        return Double(index) / Double(piece.events.count)
    }

    func load(_ piece: Piece, mode: PianoPlayMode, policy: MistakePolicy) {
        self.piece = piece
        self.mode = piece.instrument == .piano ? mode : (mode == .slow ? .slow : .listen)
        self.policy = policy
        index = 0
        phase = .idle
        mistakes = 0
        hits = 0
        heardNotes = []
        matchedCurrent = false
        lastOnscreen = []
        lastOnscreenAt = nil
        onscreenConsumed = true
        feedback = PracticeFeedback(
            kind: .info,
            message: "Press Start, then play \(piece.title).",
            spoken: "Let's play \(piece.title)."
        )
    }

    func start() {
        guard piece != nil else { return }
        phase = .listening
        startedAt = Date()
        eventStartedAt = Date()
        matchedCurrent = false
        stableWrongCount = 0
        onscreenConsumed = true
        announceCurrent()
    }

    func stop() {
        phase = .idle
        startedAt = nil
        eventStartedAt = nil
    }

    func continueAfterMistake() {
        guard phase == .pausedOnMistake else { return }
        phase = .listening
        advance(success: false)
    }

    func restartFromPreviousChord() {
        guard piece != nil else { return }
        index = max(0, index - 1)
        phase = .listening
        eventStartedAt = Date()
        matchedCurrent = false
        stableWrongCount = 0
        onscreenConsumed = true
        announceCurrent()
    }

    func ignoreMicrophone(for seconds: TimeInterval) {
        ignoreMicUntil = Date().addingTimeInterval(seconds)
    }

    func registerOnscreen(_ notes: [Int]) {
        lastOnscreen = notes
        lastOnscreenAt = Date()
        onscreenConsumed = false
        ignoreMicUntil = Date().addingTimeInterval(0.9)
        heardNotes = notes
        if phase == .listening {
            onscreenConsumed = true
            evaluate(heard: notes, onset: true, tempoBPM: piece?.tempoBPM ?? 80, tempoScale: 1, immediate: true)
        }
    }

    func modeDidChange() {
        eventStartedAt = Date()
        matchedCurrent = false
        stableWrongCount = 0
    }

    func tick(
        samples: [Float],
        sampleRate: Double,
        a4: Double,
        tempoScale: Double,
        now: Date = Date()
    ) {
        guard phase == .listening, let piece, let event = currentEvent else { return }
        if let ignoreMicUntil, now < ignoreMicUntil {
            if mode == .listen {
                evaluate(heard: matchedCurrent ? event.notes : [], onset: false, tempoBPM: piece.tempoBPM, tempoScale: tempoScale, now: now)
            }
            return
        }

        var heard: [Int] = []
        var onset = false
        if let lastOnscreenAt, now.timeIntervalSince(lastOnscreenAt) < 0.45, !onscreenConsumed {
            heard = lastOnscreen
            onset = true
            onscreenConsumed = true
        } else if lastOnscreenAt != nil, now.timeIntervalSince(lastOnscreenAt!) < 0.45 {
            heardNotes = lastOnscreen
            return
        } else if piece.instrument == .guitar, event.notes.count <= 1 {
            if let pitch = PitchDetector.yin(samples: samples, sampleRate: sampleRate, a4: a4),
               pitch.rms > 0.03, pitch.confidence > 0.72 {
                heard = [pitch.midi]
                onset = true
            }
        } else {
            let harmony = PitchDetector.harmony(
                samples: samples,
                sampleRate: sampleRate,
                expected: event.notes,
                a4: a4,
                previousRMS: previousRMS
            )
            previousRMS = harmony.rms
            if harmony.rms > 0.03 {
                heard = harmony.midiNotes
                onset = harmony.onset
            }
        }

        heardNotes = heard
        evaluate(heard: heard, onset: onset, tempoBPM: piece.tempoBPM, tempoScale: tempoScale, now: now)
    }

    func evaluate(
        heard: [Int],
        onset: Bool,
        tempoBPM: Double,
        tempoScale: Double,
        now: Date = Date(),
        immediate: Bool = false
    ) {
        guard phase == .listening, let piece, let event = currentEvent else { return }
        if event.isRest {
            if mode == .slow {
                advance(success: true)
            } else if elapsed(now) >= duration(of: event, tempoBPM: tempoBPM, scale: tempoScale) {
                advance(success: true)
            }
            return
        }

        let guitarLoose = piece.instrument == .guitar
        let matched = PitchDetector.matches(heardMIDI: heard, expected: event.notes, guitarLooseOctave: guitarLoose)

        if matched {
            if !matchedCurrent {
                hits += 1
            }
            matchedCurrent = true
            stableWrongCount = 0
            feedback = PracticeFeedback(
                kind: .correct,
                message: "Yes. \(event.label).",
                spoken: "Yes."
            )
            if mode == .slow {
                advance(success: true)
            }
            return
        }

        if onset, !heard.isEmpty, !matched {
            stableWrongCount += immediate ? 3 : 1
        } else if heard.isEmpty {
            stableWrongCount = 0
        }

        if stableWrongCount >= 3 {
            handleMistake(
                heard: heard,
                expected: event,
                missed: false
            )
            return
        }

        if mode == .listen {
            let window = duration(of: event, tempoBPM: tempoBPM, scale: tempoScale)
            if elapsed(now) >= window {
                if matchedCurrent {
                    advance(success: true)
                } else {
                    handleMistake(heard: heard, expected: event, missed: true)
                }
            }
        } else if heard.isEmpty {
            feedback = PracticeFeedback(
                kind: .waiting,
                message: "Play \(event.hint).",
                spoken: ""
            )
        }
    }

    private func handleMistake(heard: [Int], expected: ScoreEvent, missed: Bool) {
        mistakes += 1
        stableWrongCount = 0
        let heardText = heard.isEmpty ? "nothing clear" : Pitch.names(of: heard)
        let message: String
        let spoken: String
        if missed {
            message = "Missed \(expected.label). You played \(heardText)."
            spoken = "That one was missed. The score asks for \(expected.spokenTarget)."
        } else {
            message = "Heard \(heardText). The score asks for \(expected.label)."
            spoken = "Not quite. You played \(Pitch.spokenNames(of: heard)). The score asks for \(expected.spokenTarget)."
        }

        feedback = PracticeFeedback(kind: missed ? .missed : .wrong, message: message, spoken: spoken)

        switch policy {
        case .continuePlaying:
            if mode == .listen {
                advance(success: false)
            }
        case .stopAndRestart:
            phase = .pausedOnMistake
        }
    }

    private func advance(success: Bool) {
        guard let piece else { return }
        if success { matchedCurrent = false }
        if index + 1 >= piece.events.count {
            phase = .finished
            feedback = PracticeFeedback(
                kind: .correct,
                message: "Piece complete. \(hits) hits, \(mistakes) corrections.",
                spoken: "Well done. You finished \(piece.title)."
            )
            return
        }
        index += 1
        eventStartedAt = Date()
        matchedCurrent = false
        announceCurrent()
    }

    private func announceCurrent() {
        guard let event = currentEvent else { return }
        feedback = PracticeFeedback(
            kind: .waiting,
            message: "Play \(event.hint).",
            spoken: "Next, \(event.spokenTarget)."
        )
    }

    private func duration(of event: ScoreEvent, tempoBPM: Double, scale: Double) -> Double {
        let bpm = max(30, tempoBPM * scale)
        return event.durationBeats * 60.0 / bpm
    }

    private func elapsed(_ now: Date) -> Double {
        now.timeIntervalSince(eventStartedAt ?? now)
    }
}
