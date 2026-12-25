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

/// What one run through a piece achieved.
struct PracticeResult: Equatable, Sendable {
    var pieceID: String
    var mode: PianoPlayMode
    var hands: HandPractice
    var tempoScale: Double
    var cleanEvents: Int
    var totalEvents: Int
    var timing: TimingTally

    var accuracy: Double {
        totalEvents == 0 ? 0 : Double(cleanEvents) / Double(totalEvents)
    }
}

@MainActor
final class PracticeSession: ObservableObject {
    @Published private(set) var piece: Piece?
    /// The piece with only the notes the learner plays.
    @Published private(set) var playerEvents: [ScoreEvent] = []
    @Published private(set) var hands: HandPractice = .both
    @Published private(set) var index = 0
    @Published private(set) var phase: PracticePhase = .idle
    @Published private(set) var feedback = PracticeFeedback(kind: .info, message: "Choose a piece to begin.", spoken: "")
    @Published private(set) var heardNotes: [Int] = []
    @Published private(set) var mistakes = 0
    @Published private(set) var hits = 0
    @Published private(set) var lastTiming: TimingResult?
    @Published private(set) var timing = TimingTally()
    @Published private(set) var lastHold: HoldResult?
    @Published private(set) var shortHolds = 0
    @Published var mode: PianoPlayMode = .slow
    @Published var policy: MistakePolicy = .stopAndRestart

    /// Called once for each event: true when it was right first time, false on its first mistake.
    var onEventJudged: ((Int, Bool) -> Void)?
    var onFinish: ((PracticeResult) -> Void)?
    /// Slow mode has no clock, so the other hand sounds when this is called.
    var onAccompany: (([Int], TimeInterval) -> Void)?

    /// Changes whenever the clock starts, stops or jumps, so queued sounds can be dropped.
    private(set) var clockGeneration = 0

    private struct Attempt {
        var struck: [Int: TimeInterval] = [:]
        var isMatched = false
    }

    private struct HeldKey {
        var eventIndex: Int
        var struckAt: Date
        var secondsPerBeat: Double
    }

    private var eventStartedAt: Date?
    private var clockStartedAt: Date?
    private var frozenBeats: Double?
    private var tempoScaleForClock: Double = 1
    private var slowestTempoScale: Double = 1
    private var playedUntimed = false
    private var leadInStart = 0.0
    private var leadInEnd = 0.0

    private var attempts: [Int: Attempt] = [:]
    private var flawedEvents: Set<Int> = []
    private var cleanEvents: Set<Int> = []
    /// Silent misses wait here, because a long run of them means the learner stopped or was not heard.
    private var silentMisses: [Int] = []

    private var pressedKeys: Set<Int> = []
    private var heldKeys: [Int: HeldKey] = [:]
    private var usesMIDI = false

    private var lastOnscreen: [Int] = []
    private var lastOnscreenAt: Date?
    private var onscreenConsumed = true
    private var previousRMS = 0.0
    private var stableWrongCount = 0
    private var ignoreMicUntil: Date?
    /// Attacks heard and not yet credited to a note, oldest first.
    private var freshOnsets: [Date] = []
    private var newestOnsetAt: Date?
    private var accompaniedIndex: Int?

    /// A missed note waits this long for a MIDI message that is still in flight.
    private static let midiGrace = 0.06
    private static let silentMissLimit = 4

    var currentEvent: ScoreEvent? {
        playerEvents.indices.contains(index) ? playerEvents[index] : nil
    }

    var progress: Double {
        guard !playerEvents.isEmpty else { return 0 }
        return Double(index) / Double(playerEvents.count)
    }

    var secondsPerBeat: Double {
        60 / max(30, (piece?.tempoBPM ?? 80) * tempoScaleForClock)
    }

    private var matchedCurrent: Bool {
        attempts[index]?.isMatched ?? false
    }

    func load(_ piece: Piece, mode: PianoPlayMode, policy: MistakePolicy, hands: HandPractice = .both) {
        self.piece = piece
        if piece.instrument == .piano {
            self.mode = mode
        } else {
            self.mode = mode == .slow ? .slow : .listen
        }
        self.policy = policy
        phase = .idle
        applyHands(hands)
        resetRun()
        clockStartedAt = nil
        frozenBeats = 0
        clockGeneration += 1
        feedback = PracticeFeedback(
            kind: .info,
            message: "Press Start, then play \(piece.title).",
            spoken: "Let's play \(piece.title)."
        )
    }

    /// Stops the run, because the notes the learner owes have changed.
    func setHands(_ hands: HandPractice) {
        guard let piece else { return }
        load(piece, mode: mode, policy: policy, hands: hands)
    }

    private func applyHands(_ hands: HandPractice) {
        guard let piece else { return }
        self.hands = piece.usesBothHands ? hands : .both
        playerEvents = piece.events.map { $0.playing(self.hands) }
    }

    private func resetRun() {
        index = 0
        hits = 0
        mistakes = 0
        heardNotes = []
        attempts = [:]
        flawedEvents = []
        cleanEvents = []
        silentMisses = []
        lastTiming = nil
        timing = TimingTally()
        lastHold = nil
        shortHolds = 0
        heldKeys = [:]
        lastOnscreen = []
        lastOnscreenAt = nil
        onscreenConsumed = true
        stableWrongCount = 0
        freshOnsets = []
        newestOnsetAt = nil
        accompaniedIndex = nil
        leadInStart = 0
        leadInEnd = 0
        slowestTempoScale = tempoScaleForClock
        playedUntimed = false
    }

    func start(leadInBeats: Int = 0, tempoScale: Double? = nil, now: Date = Date()) {
        guard piece != nil else { return }
        if let tempoScale { tempoScaleForClock = tempoScale }
        resetRun()
        phase = .listening
        eventStartedAt = now
        seekClock(to: 0, leadInBeats: leadInBeats, at: now)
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
        eventStartedAt = nil
    }

    func continueAfterMistake(leadInBeats: Int = 0) {
        guard phase == .pausedOnMistake else { return }
        phase = .listening
        let now = Date()
        if mode.keepsTime, leadInBeats > 0, playerEvents.indices.contains(index + 1) {
            seekClock(to: playerEvents[index + 1].beat, leadInBeats: leadInBeats, at: now)
        } else {
            seekClock(to: frozenBeats ?? 0, at: now)
        }
        advance(success: matchedCurrent, now: now)
    }

    func restartFromPreviousChord(leadInBeats: Int = 0) {
        guard piece != nil else { return }
        index = max(0, index - 1)
        // Skip back over moments that only Cadenza plays.
        while index > 0, playerEvents[index].isRest { index -= 1 }
        phase = .listening
        let now = Date()
        eventStartedAt = now
        attempts = attempts.filter { $0.key < index }
        stableWrongCount = 0
        onscreenConsumed = true
        freshOnsets = []
        accompaniedIndex = nil
        seekClock(to: currentEvent?.beat ?? 0, leadInBeats: mode.keepsTime ? leadInBeats : 0, at: now)
        announceCurrent()
    }

    // MARK: Clock

    /// Beat position of the music. Negative during the first count-in, and frozen while practice is stopped or paused.
    func playheadBeats(at now: Date, tempoScale: Double) -> Double {
        if tempoScale != tempoScaleForClock {
            let beats = frozenBeats ?? runningBeats(at: now)
            tempoScaleForClock = tempoScale
            slowestTempoScale = min(slowestTempoScale, tempoScale)
            if frozenBeats == nil, clockStartedAt != nil {
                clockStartedAt = now.addingTimeInterval(-beats * secondsPerBeat)
                clockGeneration += 1
            }
        }
        return frozenBeats ?? runningBeats(at: now)
    }

    private func runningBeats(at now: Date) -> Double {
        guard let clockStartedAt else { return 0 }
        return max(leadInStart, now.timeIntervalSince(clockStartedAt) / secondsPerBeat)
    }

    /// When a beat will sound. Nil while the clock is stopped.
    func date(ofBeat beat: Double) -> Date? {
        guard frozenBeats == nil, let clockStartedAt else { return nil }
        return clockStartedAt.addingTimeInterval(beat * secondsPerBeat)
    }

    func isCountingIn(atBeat beat: Double) -> Bool {
        phase == .listening && mode.keepsTime && beat < leadInEnd - 0.001
    }

    /// The number to call out during a count-in, starting at 1.
    func countInNumber(atBeat beat: Double) -> Int? {
        guard isCountingIn(atBeat: beat) else { return nil }
        return max(1, Int((beat - leadInStart + 0.001).rounded(.down)) + 1)
    }

    private func freezeClock(at now: Date) {
        frozenBeats = playheadBeats(at: now, tempoScale: tempoScaleForClock)
        clockStartedAt = nil
        heldKeys = [:]
        clockGeneration += 1
    }

    private func seekClock(to beats: Double, leadInBeats: Int = 0, at now: Date) {
        leadInEnd = beats
        leadInStart = beats - Double(leadInBeats)
        // A short pause lets the first click be queued before it is due.
        let start = leadInBeats > 0 ? now.addingTimeInterval(0.2) : now
        clockStartedAt = start.addingTimeInterval(-leadInStart * secondsPerBeat)
        frozenBeats = nil
        heldKeys = [:]
        clockGeneration += 1
    }

    // MARK: Input

    func ignoreMicrophone(for seconds: TimeInterval) {
        ignoreMicUntil = Date().addingTimeInterval(seconds)
    }

    func hearMicrophoneAgain() {
        ignoreMicUntil = nil
    }

    /// Clicking one key of a chord plays all of it.
    func onscreenChord(for midi: Int, at now: Date = Date()) -> [Int] {
        guard phase == .listening, mode.keepsTime else {
            return currentEvent.map { $0.notes.contains(midi) ? $0.notes : [midi] } ?? [midi]
        }
        guard let match = nearestEvent(to: runningBeats(at: now), containing: [midi]) else { return [midi] }
        return playerEvents[match].notes
    }

    func registerOnscreen(_ notes: [Int], tempoScale: Double = 1) {
        let now = Date()
        lastOnscreen = notes
        lastOnscreenAt = now
        onscreenConsumed = false
        ignoreMicUntil = now.addingTimeInterval(0.9)
        heardNotes = notes
        guard phase == .listening else { return }
        onscreenConsumed = true
        if mode.keepsTime {
            strike(notes, beat: playheadBeats(at: now, tempoScale: tempoScale), now: now)
        } else {
            evaluate(heard: notes, onset: true, tempoBPM: piece?.tempoBPM ?? 80, tempoScale: tempoScale, now: now, immediate: true)
        }
    }

    func midiNoteOn(_ midi: Int, at time: Date, tempoScale: Double) {
        usesMIDI = true
        pressedKeys.insert(midi)
        heardNotes = pressedKeys.sorted()
        guard phase == .listening else { return }
        let beat = playheadBeats(at: time, tempoScale: tempoScale)
        if mode.keepsTime {
            strike([midi], beat: beat, now: time)
        } else {
            strikeInSlowMode(midi, at: time)
        }
    }

    func midiNoteOff(_ midi: Int, at time: Date) {
        pressedKeys.remove(midi)
        heardNotes = pressedKeys.sorted()
        if mode == .slow, attempts[index]?.isMatched != true {
            // A chord counts only while all of its keys are down together.
            attempts[index]?.struck[midi] = nil
        }
        guard let key = heldKeys.removeValue(forKey: midi), playerEvents.indices.contains(key.eventIndex),
              let note = playerEvents[key.eventIndex].parts.first(where: { $0.midi == midi }) else { return }
        let result = HoldResult(
            midi: midi,
            heldBeats: time.timeIntervalSince(key.struckAt) / key.secondsPerBeat,
            writtenBeats: note.durationBeats
        )
        // Slow mode waits, so holding on is never too long there.
        if mode == .slow, result.verdict == .long {
            lastHold = nil
            return
        }
        lastHold = result
        if result.verdict == .short { shortHolds += 1 }
    }

    /// Returns to the microphone, for example after the keyboard is unplugged.
    func midiDisconnected() {
        usesMIDI = false
        pressedKeys = []
        heldKeys = [:]
        heardNotes = []
    }

    private func strikeInSlowMode(_ midi: Int, at time: Date) {
        guard let event = currentEvent, !event.isRest else { return }
        guard event.notes.contains(midi) else {
            handleMistake(heard: heardNotes, eventIndex: index, missed: false, now: time)
            return
        }
        attempts[index, default: Attempt()].struck[midi] = 0
        heldKeys[midi] = HeldKey(eventIndex: index, struckAt: time, secondsPerBeat: secondsPerBeat)
        guard Set(event.notes).isSubset(of: Set(attempts[index]?.struck.keys.map { $0 } ?? [])) else {
            let missing = event.notes.filter { attempts[index]?.struck[$0] == nil }
            feedback = PracticeFeedback(kind: .waiting, message: "Keep holding, and add \(Pitch.names(of: missing)).", spoken: "")
            return
        }
        recordHit(index, timing: nil)
        advance(success: true, now: time)
    }

    /// Judges a fresh key press against the clock, choosing the closest moment that still needs it.
    private func strike(_ notes: [Int], beat: Double, now: Date) {
        syncClock(beats: beat, now: now, missGrace: usesMIDI ? Self.midiGrace : 0)
        guard phase == .listening else { return }
        guard let match = nearestEvent(to: beat, containing: notes) else {
            if beat < leadInEnd - earlyLimit(for: index) / secondsPerBeat { return }
            let target = nearestEvent(to: beat, containing: [])
            // Striking a note of a chord twice is not a wrong note, even late in it when the next chord is closer.
            let isRepeat = [index, target ?? index].contains { Set(notes).isSubset(of: Set(playerEvents[$0].notes)) }
            if isRepeat { return }
            var blamed = target ?? index
            var isInWindow = (beat - playerEvents[blamed].beat) * secondsPerBeat >= -earlyLimit(for: blamed)
            if !isInWindow, let current = currentEvent, !current.isRest, !matchedCurrent, beat >= current.beat {
                // Late in a long note the next one is closer, but this one is still being played.
                blamed = index
                isInWindow = true
            }
            // Otherwise a stray key, for example during a rest, says nothing about the note that comes after it.
            handleMistake(heard: heardNotes, eventIndex: blamed, missed: false, now: now, advancesWhenContinuing: false, blamesEvent: isInWindow)
            return
        }
        let offset = (beat - playerEvents[match].beat) * secondsPerBeat
        for note in notes {
            attempts[match, default: Attempt()].struck[note] = offset
            if usesMIDI, pressedKeys.contains(note) {
                heldKeys[note] = HeldKey(eventIndex: match, struckAt: now, secondsPerBeat: secondsPerBeat)
            }
        }
        guard let struck = attempts[match]?.struck, struck.count == Set(playerEvents[match].notes).count else { return }
        let average = struck.values.reduce(0, +) / Double(struck.count)
        recordHit(match, timing: TimingResult(offset: average, tolerance: TimingResult.midiTolerance))
    }

    /// Looks at this event and the next. An empty note list matches any event the learner plays.
    private func nearestEvent(to beat: Double, containing notes: [Int]) -> Int? {
        var best: (index: Int, distance: Double)?
        var candidate = index
        var seen = 0
        while playerEvents.indices.contains(candidate), seen < 2 {
            defer { candidate += 1 }
            let event = playerEvents[candidate]
            guard !event.isRest else { continue }
            seen += 1
            let distance = beat - event.beat
            guard notes.isEmpty || distance * secondsPerBeat >= -earlyLimit(for: candidate) else { continue }
            let attempt = attempts[candidate] ?? Attempt()
            let isWanted = notes.isEmpty || (!attempt.isMatched && notes.allSatisfy { event.notes.contains($0) && attempt.struck[$0] == nil })
            guard isWanted else { continue }
            if best == nil || abs(distance) < best!.distance {
                best = (candidate, abs(distance))
            }
        }
        return best?.index
    }

    /// Up to halfway from the previous note, a key press belongs to the next one.
    private func earlyLimit(for eventIndex: Int) -> TimeInterval {
        guard playerEvents.indices.contains(eventIndex) else { return 0 }
        guard eventIndex > 0 else { return 0.5 * secondsPerBeat }
        let gap = playerEvents[eventIndex].beat - playerEvents[eventIndex - 1].beat
        return min(0.5, 0.5 * gap * secondsPerBeat)
    }

    func modeDidChange() {
        let now = Date()
        eventStartedAt = now
        attempts[index] = nil
        stableWrongCount = 0
        if mode.keepsTime, phase == .listening, let event = currentEvent {
            seekClock(to: event.beat, at: now)
        }
    }

    func tick(
        samples: [Float],
        sampleRate: Double,
        a4: Double,
        tempoScale: Double,
        now: Date = Date(),
        onsetSamples: [Float]? = nil,
        capturedAt: Date? = nil,
        usesMicrophone: Bool = true
    ) {
        guard phase == .listening, let piece, let event = currentEvent else { return }
        let beats = playheadBeats(at: now, tempoScale: tempoScale)
        if event.isRest {
            waitThroughRest(now: now, beats: beats)
            return
        }
        guard usesMicrophone else {
            if mode.keepsTime {
                syncClock(beats: beats, now: now, missGrace: Self.midiGrace)
            }
            return
        }
        if let ignoreMicUntil, now < ignoreMicUntil {
            if mode.keepsTime {
                evaluate(heard: matchedCurrent ? event.notes : [], onset: false, tempoBPM: piece.tempoBPM, tempoScale: tempoScale, now: now)
            }
            return
        }
        let endsAt = capturedAt ?? now
        noteOnsets(in: onsetSamples ?? samples, sampleRate: sampleRate, endsAt: endsAt)
        if mode.keepsTime, clockStartedAt != nil {
            // An attack from before this note could be played belongs to something else.
            let earliest = event.beat - earlyLimit(for: index) / secondsPerBeat
            freshOnsets.removeAll { runningBeats(at: $0) < earliest }
        }
        // Half the samples must follow an attack before their pitch can be its pitch.
        let settling = Double(samples.count) / sampleRate / 2
        var struckAt = freshOnsets.last { endsAt.timeIntervalSince($0) >= settling }
        if struckAt == nil, !repeatsPreviousNote(matchedCurrent ? nextPlayedIndex ?? index : index) {
            struckAt = freshOnsets.last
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
                // A string that is still ringing from the last note is not a wrong note.
                onset = struckAt != nil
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
        evaluate(
            heard: heard,
            onset: onset,
            tempoBPM: piece.tempoBPM,
            tempoScale: tempoScale,
            now: now,
            struckAt: struckAt,
            fromMicrophone: true
        )
    }

    private var nextPlayedIndex: Int? {
        playerEvents.indices.dropFirst(index + 1).first { !playerEvents[$0].isRest }
    }

    private func repeatsPreviousNote(_ eventIndex: Int) -> Bool {
        eventIndex > 0 && playerEvents[eventIndex - 1].notes == playerEvents[eventIndex].notes
    }

    private func noteOnsets(in samples: [Float], sampleRate: Double, endsAt: Date) {
        for age in OnsetFinder.secondsSinceOnsets(in: samples, sampleRate: sampleRate) {
            let struckAt = endsAt.addingTimeInterval(-age)
            if let newestOnsetAt, struckAt.timeIntervalSince(newestOnsetAt) < 0.1 { continue }
            freshOnsets.append(struckAt)
            newestOnsetAt = struckAt
        }
    }

    private func useOnsets(through struckAt: Date?) {
        guard let struckAt else { return }
        freshOnsets.removeAll { $0 <= struckAt }
    }

    func evaluate(
        heard: [Int],
        onset: Bool,
        tempoBPM: Double,
        tempoScale: Double,
        now: Date = Date(),
        immediate: Bool = false,
        struckAt: Date? = nil,
        fromMicrophone: Bool = false
    ) {
        guard phase == .listening, let piece, let event = currentEvent else { return }
        let beats = playheadBeats(at: now, tempoScale: tempoScale)
        if event.isRest {
            waitThroughRest(now: now, beats: beats)
            return
        }

        let guitarLoose = piece.instrument == .guitar
        var matched = PitchDetector.matches(heardMIDI: heard, expected: event.notes, guitarLooseOctave: guitarLoose)
        let isDue = !mode.keepsTime || beats >= event.beat - earlyLimit(for: index) / secondsPerBeat
        // One long note must not pass the same note written twice.
        let isRepeat = repeatsPreviousNote(index)
        let isStillRinging = fromMicrophone && isRepeat && !matchedCurrent && struckAt == nil
        if !isDue || isStillRinging { matched = false }

        if fromMicrophone, matchedCurrent, let struckAt, let next = nextPlayedIndex,
           PitchDetector.matches(heardMIDI: heard, expected: playerEvents[next].notes, guitarLooseOctave: guitarLoose),
           let result = timingResult(for: next, struckAt: struckAt) {
            // Judge an early note now. By its beat it may have faded.
            stableWrongCount = 0
            recordHit(next, timing: result)
            useOnsets(through: struckAt)
        } else if matched {
            stableWrongCount = 0
            if !matchedCurrent {
                recordHit(index, timing: timingResult(for: index, struckAt: struckAt ?? (onset && !fromMicrophone ? now : nil)))
                useOnsets(through: mode.keepsTime ? struckAt : newestOnsetAt)
            }
            if mode == .slow {
                advance(success: true, now: now)
            }
        } else if matchedCurrent, let next = nextPlayedIndex,
                  PitchDetector.matches(heardMIDI: heard, expected: playerEvents[next].notes, guitarLooseOctave: guitarLoose) {
            // This note is done, so hearing the next one means it came early, not wrong.
            stableWrongCount = 0
        } else if isDue, !isStillRinging {
            if onset, !heard.isEmpty {
                stableWrongCount += immediate ? 3 : 1
            } else if heard.isEmpty {
                stableWrongCount = 0
            }

            if stableWrongCount >= 3 {
                useOnsets(through: struckAt)
                handleMistake(heard: heard, eventIndex: index, missed: false, now: now)
                return
            }
        }

        if mode.keepsTime {
            syncClock(beats: beats, now: now)
        } else if heard.isEmpty {
            feedback = PracticeFeedback(kind: .waiting, message: "Play \(event.hint).", spoken: "")
        }
    }

    private func timingResult(for eventIndex: Int, struckAt: Date?) -> TimingResult? {
        guard mode.keepsTime, let struckAt, clockStartedAt != nil else { return nil }
        let offset = (runningBeats(at: struckAt) - playerEvents[eventIndex].beat) * secondsPerBeat
        // An older attack belongs to the note before.
        guard offset >= -earlyLimit(for: eventIndex) else { return nil }
        return TimingResult(offset: offset, tolerance: TimingResult.microphoneTolerance)
    }

    // MARK: Judging

    private func recordHit(_ eventIndex: Int, timing result: TimingResult?) {
        guard attempts[eventIndex]?.isMatched != true else { return }
        attempts[eventIndex, default: Attempt()].isMatched = true
        hits += 1
        if !mode.keepsTime { playedUntimed = true }
        reportSilentMisses()
        if !flawedEvents.contains(eventIndex) {
            cleanEvents.insert(eventIndex)
            onEventJudged?(eventIndex, true)
        }
        lastTiming = result
        if let result { timing.add(result.verdict) }
        let label = playerEvents[eventIndex].label
        feedback = PracticeFeedback(
            kind: .correct,
            message: ["Yes. \(label).", result.map { "\($0.text)." }].compactMap { $0 }.joined(separator: " "),
            spoken: "Yes."
        )
    }

    private func handleMistake(heard: [Int], eventIndex: Int, missed: Bool, now: Date, advancesWhenContinuing: Bool = true, blamesEvent: Bool = true) {
        let expected = playerEvents[eventIndex]
        let isRepeatedBlame = missed && flawedEvents.contains(eventIndex)
        if !isRepeatedBlame { mistakes += 1 }
        cleanEvents.remove(eventIndex)
        if blamesEvent, flawedEvents.insert(eventIndex).inserted {
            if missed {
                silentMisses.append(eventIndex)
            } else {
                reportSilentMisses()
                onEventJudged?(eventIndex, false)
            }
        }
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

        switch policy {
        case .continuePlaying:
            if mode.keepsTime, advancesWhenContinuing {
                advance(success: false, now: now)
            }
        case .stopAndRestart:
            reportSilentMisses()
            freezeClock(at: now)
            phase = .pausedOnMistake
        }
        if phase != .finished {
            feedback = PracticeFeedback(kind: missed ? .missed : .wrong, message: message, spoken: spoken)
        }
    }

    private func reportSilentMisses() {
        var runs: [[Int]] = []
        for eventIndex in silentMisses.sorted() {
            if let last = runs.last?.last, playerEvents[(last + 1)..<eventIndex].allSatisfy(\.isRest) {
                runs[runs.count - 1].append(eventIndex)
            } else {
                runs.append([eventIndex])
            }
        }
        for run in runs where run.count < Self.silentMissLimit {
            for eventIndex in run { onEventJudged?(eventIndex, false) }
        }
        silentMisses = []
    }

    private func advance(success: Bool, now: Date) {
        guard let piece else { return }
        if mode == .slow, success, let event = currentEvent, !event.isRest {
            playOtherHand(at: index)
        }
        if index + 1 >= playerEvents.count {
            finish(piece)
            return
        }
        index += 1
        eventStartedAt = now
        // In time, the last verdict stays up until the next note is judged.
        if mode == .slow { announceCurrent() }
    }

    private func finish(_ piece: Piece) {
        reportSilentMisses()
        // Keys still down can report how long they were held once they are let go.
        let stillHeld = heldKeys
        freezeClock(at: Date())
        heldKeys = stillHeld
        phase = .finished
        let summary = timing.summary
        feedback = PracticeFeedback(
            kind: .correct,
            message: "Piece complete. \(hits) hits, \(mistakes) corrections." + (summary.isEmpty ? "" : " \(summary)"),
            spoken: "Well done. You finished \(piece.title)." + (summary.isEmpty ? "" : " \(summary)")
        )
        onFinish?(
            PracticeResult(
                pieceID: piece.id,
                mode: playedUntimed ? .slow : mode,
                hands: hands,
                tempoScale: slowestTempoScale,
                cleanEvents: cleanEvents.count,
                totalEvents: playerEvents.filter { !$0.isRest }.count,
                timing: timing
            )
        )
    }

    /// Moves past every event whose time is up.
    private func syncClock(beats: Double, now: Date, missGrace: TimeInterval = 0) {
        while phase == .listening, let event = currentEvent {
            if event.isRest || matchedCurrent {
                guard beats >= event.endBeat else { return }
                advance(success: true, now: now)
            } else {
                guard beats >= event.endBeat + missGrace / secondsPerBeat else { return }
                handleMistake(heard: heardNotes, eventIndex: index, missed: true, now: now)
            }
        }
    }

    /// A moment with nothing for the learner to play: a written rest, or a passage in Cadenza's hand.
    private func waitThroughRest(now: Date, beats: Double) {
        guard let event = currentEvent, event.isRest else { return }
        if mode.keepsTime {
            syncClock(beats: beats, now: now)
            return
        }
        guard let piece, !piece.events[index].isRest else {
            advance(success: true, now: now)
            return
        }
        if accompaniedIndex != index {
            playOtherHand(at: index)
            eventStartedAt = now
        }
        if now.timeIntervalSince(eventStartedAt ?? now) >= event.durationBeats * secondsPerBeat {
            advance(success: true, now: now)
        }
    }

    // MARK: The other hand

    /// The notes Cadenza plays at one event.
    func accompaniment(at eventIndex: Int) -> [Int] {
        guard let piece, hands != .both, piece.events.indices.contains(eventIndex) else { return [] }
        return piece.events[eventIndex].parts.filter { !hands.includes($0) }.map(\.midi)
    }

    /// Accompaniment that starts inside a range of beats.
    func accompaniment(in range: Range<Double>) -> [ScoreEvent] {
        guard let piece, hands != .both, !range.isEmpty else { return [] }
        return piece.events[min(index, piece.events.count)...].compactMap { event in
            guard range.contains(event.beat) else { return nil }
            var other = event
            other.parts = event.parts.filter { !hands.includes($0) }
            return other.isRest ? nil : other
        }
    }

    private func playOtherHand(at eventIndex: Int) {
        guard accompaniedIndex != eventIndex else { return }
        accompaniedIndex = eventIndex
        let notes = accompaniment(at: eventIndex)
        guard let piece, !notes.isEmpty else { return }
        onAccompany?(notes, piece.events[eventIndex].durationBeats * secondsPerBeat)
    }

    private func announceCurrent() {
        guard let event = currentEvent else { return }
        feedback = PracticeFeedback(
            kind: .waiting,
            message: event.isRest ? "\(event.hint)." : "Play \(event.hint).",
            spoken: mode.keepsTime || event.isRest ? "" : "Next, \(event.spokenTarget)."
        )
    }
}
