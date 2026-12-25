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
    private var clockStartedAt: Date?
    private var frozenBeats: Double?
    private var tempoScaleForClock: Double = 1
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
        if piece.instrument == .piano {
            self.mode = mode
        } else {
            self.mode = mode == .slow ? .slow : .listen
        }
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
        clockStartedAt = nil
        frozenBeats = 0
        feedback = PracticeFeedback(
            kind: .info,
            message: "Press Start, then play \(piece.title).",
            spoken: "Let's play \(piece.title)."
        )
    }

    func start() {
        guard piece != nil else { return }
        index = 0
        hits = 0
        mistakes = 0
        heardNotes = []
        phase = .listening
        startedAt = Date()
        eventStartedAt = Date()
        matchedCurrent = false
        stableWrongCount = 0
        onscreenConsumed = true
        frozenBeats = nil
        clockStartedAt = Date()
        if mode == .guide {
            feedback = PracticeFeedback(
                kind: .waiting,
                message: "Follow the falling notes. Press each key when its bar reaches the line, and hold for the length of the bar.",
                spoken: "Follow the falling notes."
            )
        } else {
            announceCurrent()
        }
    }

    func stop() {
        freezeClock(at: Date())
        phase = .idle
        startedAt = nil
        eventStartedAt = nil
    }

    func continueAfterMistake() {
        guard phase == .pausedOnMistake else { return }
        phase = .listening
        resumeClock(at: Date())
        advance(success: false)
    }

    func restartFromPreviousChord() {
        guard let piece else { return }
        index = max(0, index - 1)
        phase = .listening
        eventStartedAt = Date()
        matchedCurrent = false
        stableWrongCount = 0
        onscreenConsumed = true
        if mode == .guide, piece.events.indices.contains(index) {
            seekClock(to: piece.events[index].beat, at: Date())
        } else {
            resumeClock(at: Date())
        }
        announceCurrent()
    }

    /// Beat position used by the falling-note highway. Frozen while practice is stopped or paused.
    func playheadBeats(at now: Date, tempoScale: Double) -> Double {
        tempoScaleForClock = tempoScale
        if let frozenBeats { return frozenBeats }
        guard let clockStartedAt, let piece else { return 0 }
        let bpm = max(30, piece.tempoBPM * tempoScale)
        return max(0, now.timeIntervalSince(clockStartedAt) * bpm / 60)
    }

    func ignoreMicrophone(for seconds: TimeInterval) {
        ignoreMicUntil = Date().addingTimeInterval(seconds)
    }

    func registerOnscreen(_ notes: [Int], tempoScale: Double = 1) {
        lastOnscreen = notes
        lastOnscreenAt = Date()
        onscreenConsumed = false
        ignoreMicUntil = Date().addingTimeInterval(0.9)
        heardNotes = notes
        if phase == .listening {
            onscreenConsumed = true
            evaluate(heard: notes, onset: true, tempoBPM: piece?.tempoBPM ?? 80, tempoScale: tempoScale, immediate: true)
        }
    }

    func modeDidChange() {
        eventStartedAt = Date()
        matchedCurrent = false
        stableWrongCount = 0
        if mode == .guide, phase == .listening, let event = currentEvent {
            seekClock(to: event.beat, at: Date())
        }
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
            if mode == .guide {
                // Speech and the app's own tones should not hide a chord the player is already holding.
                let harmony = PitchDetector.harmony(
                    samples: samples,
                    sampleRate: sampleRate,
                    expected: event.notes,
                    a4: a4,
                    previousRMS: previousRMS
                )
                previousRMS = harmony.rms
                if harmony.rms > 0.03, PitchDetector.matches(heardMIDI: harmony.midiNotes, expected: event.notes, guitarLooseOctave: false) {
                    heardNotes = harmony.midiNotes
                    evaluate(heard: harmony.midiNotes, onset: harmony.onset, tempoBPM: piece.tempoBPM, tempoScale: tempoScale, now: now)
                } else {
                    evaluate(heard: matchedCurrent ? event.notes : [], onset: false, tempoBPM: piece.tempoBPM, tempoScale: tempoScale, now: now)
                }
            } else if mode.keepsTime {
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
            } else if noteWindowElapsed(event, now: now, tempoBPM: tempoBPM, scale: tempoScale) {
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
        } else {
            if onset, !heard.isEmpty {
                stableWrongCount += immediate ? 3 : 1
            } else if heard.isEmpty {
                stableWrongCount = 0
            }

            if stableWrongCount >= 3 {
                handleMistake(
                    heard: heard,
                    expected: event,
                    missed: false,
                    now: now
                )
                return
            }
        }

        if mode == .guide {
            syncGuide(now: now, tempoBPM: tempoBPM, tempoScale: tempoScale)
        } else if mode == .listen {
            let window = duration(of: event, tempoBPM: tempoBPM, scale: tempoScale)
            if elapsed(now) >= window {
                if matchedCurrent {
                    advance(success: true)
                } else {
                    handleMistake(heard: heard, expected: event, missed: true, now: now)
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

    private func handleMistake(heard: [Int], expected: ScoreEvent, missed: Bool, now: Date = Date()) {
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
            if mode.keepsTime {
                advance(success: false)
            }
        case .stopAndRestart:
            freezeClock(at: now)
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

    private func syncGuide(now: Date, tempoBPM: Double, tempoScale: Double) {
        guard let piece, phase == .listening else { return }
        let beats = playheadBeats(at: now, tempoScale: tempoScale)
        while phase == .listening, let event = currentEvent, beats >= event.beat + event.durationBeats {
            if event.isRest || matchedCurrent {
                advance(success: matchedCurrent || event.isRest)
            } else {
                handleMistake(heard: heardNotes, expected: event, missed: true, now: now)
                if phase != .listening { return }
            }
            if index + 1 >= piece.events.count, phase == .finished { return }
        }
    }

    private func noteWindowElapsed(_ event: ScoreEvent, now: Date, tempoBPM: Double, scale: Double) -> Bool {
        if mode == .guide {
            return playheadBeats(at: now, tempoScale: scale) >= event.beat + event.durationBeats
        }
        return elapsed(now) >= duration(of: event, tempoBPM: tempoBPM, scale: scale)
    }

    private func freezeClock(at now: Date) {
        frozenBeats = playheadBeats(at: now, tempoScale: tempoScaleForClock)
        clockStartedAt = nil
    }

    private func resumeClock(at now: Date) {
        let beats = frozenBeats ?? 0
        seekClock(to: beats, at: now)
    }

    private func seekClock(to beats: Double, at now: Date) {
        guard let piece else { return }
        let bpm = max(30, piece.tempoBPM * tempoScaleForClock)
        let seconds = beats * 60 / bpm
        clockStartedAt = now.addingTimeInterval(-seconds)
        frozenBeats = nil
    }

    private func announceCurrent() {
        guard let event = currentEvent else { return }
        feedback = PracticeFeedback(
            kind: .waiting,
            message: "Play \(event.hint).",
            spoken: mode == .guide ? "" : "Next, \(event.spokenTarget)."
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
