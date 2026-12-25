import XCTest
@testable import Cadenza

@MainActor
final class TimingAndHandsTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 1000)
    private var ode: Piece { Library.piece(id: "piano-ode-to-joy")! }

    private func session(
        _ id: String = "piano-ode-to-joy",
        mode: PianoPlayMode,
        policy: MistakePolicy = .continuePlaying,
        hands: HandPractice = .both,
        leadIn: Int = 0
    ) -> PracticeSession {
        let session = PracticeSession()
        session.load(Library.piece(id: id)!, mode: mode, policy: policy, hands: hands)
        session.start(leadInBeats: leadIn, tempoScale: 1, now: start)
        return session
    }

    private func press(_ notes: [Int], _ session: PracticeSession, beat: Double, offset: TimeInterval = 0) {
        let time = session.date(ofBeat: beat)!.addingTimeInterval(offset)
        for note in notes { session.midiNoteOn(note, at: time, tempoScale: 1) }
    }

    private func release(_ notes: [Int], _ session: PracticeSession, beat: Double) {
        let time = session.date(ofBeat: beat)!
        for note in notes { session.midiNoteOff(note, at: time) }
    }

    private func tick(_ session: PracticeSession, beat: Double) {
        session.tick(samples: [], sampleRate: 44100, a4: 440, tempoScale: 1, now: session.date(ofBeat: beat)!, usesMicrophone: false)
    }

    // MARK: Early and late

    func testMIDINotesAreJudgedByTheirOwnTimestamps() {
        for (offset, verdict) in [(-0.15, TimingVerdict.early), (0.02, .onTime), (0.2, .late)] {
            let session = session(mode: .listen, leadIn: 4)
            // The app only gets round to it later, which must not change the verdict.
            press([48, 64], session, beat: 0, offset: offset)
            XCTAssertEqual(session.lastTiming?.verdict, verdict)
            XCTAssertEqual(session.lastTiming?.offset ?? 9, offset, accuracy: 0.001)
            XCTAssertEqual(session.hits, 1)
        }
    }

    func testAnEarlyNoteCountsForTheNextEvent() {
        let session = session(mode: .guide)
        press([48, 64], session, beat: 0)
        release([48, 64], session, beat: 0.8)
        press([48, 64], session, beat: 1, offset: -0.12)
        XCTAssertEqual(session.hits, 2)
        XCTAssertEqual(session.mistakes, 0)
        XCTAssertEqual(session.lastTiming?.verdict, .early)
        XCTAssertEqual(session.timing, TimingTally(early: 1, onTime: 1, late: 0))
        XCTAssertEqual(session.index, 0, "The first beat is still playing")
        tick(session, beat: 1.05)
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.lastTiming?.verdict, .early, "The verdict stays up")
    }

    func testNotesBeforeTheCountInEndsAreIgnored() {
        let session = session(mode: .listen, policy: .stopAndRestart, leadIn: 4)
        XCTAssertEqual(session.playheadBeats(at: session.date(ofBeat: -3)!, tempoScale: 1), -3, accuracy: 0.001)
        XCTAssertEqual(session.countInNumber(atBeat: -4), 1)
        XCTAssertEqual(session.countInNumber(atBeat: -0.5), 4)
        XCTAssertNil(session.countInNumber(atBeat: 0))
        press([61], session, beat: -2)
        tick(session, beat: -1)
        XCTAssertEqual(session.phase, .listening)
        XCTAssertEqual(session.mistakes, 0)
    }

    func testAMissedNoteIsReportedOnce() {
        let session = session(mode: .listen)
        tick(session, beat: 1.01)
        XCTAssertEqual(session.mistakes, 0, "A message may still be on its way")
        tick(session, beat: 1.2)
        XCTAssertEqual(session.mistakes, 1)
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.feedback.kind, .missed)
    }

    func testAWrongKeyCanStillBeCorrectedInTime() {
        let session = session(mode: .guide)
        press([48], session, beat: 0)
        press([65], session, beat: 0.1)
        XCTAssertEqual(session.mistakes, 1)
        press([64], session, beat: 0.3)
        XCTAssertEqual(session.hits, 1)
        XCTAssertEqual(session.mistakes, 1)
    }

    func testRestartGivesAnotherCountIn() {
        let session = session(mode: .guide, policy: .stopAndRestart)
        press([48, 64], session, beat: 0)
        tick(session, beat: 1.1)
        press([50], session, beat: 1.2)
        XCTAssertEqual(session.phase, .pausedOnMistake)
        session.restartFromPreviousChord(leadInBeats: 4)
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.countInNumber(atBeat: session.playheadBeats(at: Date(), tempoScale: 1)), 1)
    }

    func testChangingTempoKeepsThePlace() {
        let session = session(mode: .listen)
        let later = session.date(ofBeat: 3)!
        XCTAssertEqual(session.playheadBeats(at: later, tempoScale: 0.5), 3, accuracy: 0.001)
        XCTAssertEqual(session.secondsPerBeat, 60 / (ode.tempoBPM * 0.5), accuracy: 0.001)
    }

    func testMicrophoneTimingComesFromTheAttackInTheSound() {
        let rate = 44100.0
        let quiet = [Float](repeating: 0, count: 6000)
        let tone = ToneSynth.render(midis: [64], duration: 1, sampleRate: rate, instrument: .guitar)
        let samples = quiet + tone.prefix(2192)
        let age = OnsetFinder.secondsSinceOnset(in: samples, sampleRate: rate)
        XCTAssertEqual(age ?? 9, 2192 / rate, accuracy: 0.02)
        XCTAssertNil(OnsetFinder.secondsSinceOnset(in: Array(tone[8000..<16192]), sampleRate: rate))
    }

    func testGuitarMicrophoneReportsLateNotes() {
        let session = session("guitar-open-strings", mode: .listen)
        let rate = 44100.0
        let tone = ToneSynth.render(midis: [40], duration: 1.5, sampleRate: rate, instrument: .guitar)
        let struckAt = start.addingTimeInterval(0.25)
        let samples = [Float](repeating: 0, count: 8192) + tone
        for step in 1...5 {
            let elapsed = Double(step) * 0.08
            let end = 8192 + Int(elapsed * rate)
            session.tick(
                samples: Array(samples[(end - 4096)..<end]),
                sampleRate: rate,
                a4: 440,
                tempoScale: 1,
                now: struckAt.addingTimeInterval(elapsed + 0.02),
                onsetSamples: Array(samples[(end - 8192)..<end])
            )
        }
        XCTAssertEqual(session.hits, 1)
        XCTAssertEqual(session.lastTiming?.verdict, .late)
        XCTAssertEqual(session.lastTiming?.offset ?? 9, 0.25, accuracy: 0.04)
    }

    func testARingingStringIsNotAWrongNote() {
        let session = session("guitar-open-strings", mode: .slow, policy: .stopAndRestart)
        let tone = ToneSynth.render(midis: [40], duration: 2, instrument: .guitar)
        for step in 0..<10 {
            let from = 9000 + step * 3500
            session.tick(
                samples: Array(tone[from..<from + 4096]),
                sampleRate: 44100,
                a4: 440,
                tempoScale: 1,
                now: start.addingTimeInterval(Double(step) * 0.08)
            )
        }
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.phase, .listening)
        XCTAssertEqual(session.mistakes, 0)
    }

    /// Audio arrives in 100 ms chunks and the app may look only every 320 ms on a busy Mac.
    func testSteadyGuitarPlayingGetsATimingVerdictForEachNote() {
        for (shift, verdict) in [(-0.3, TimingVerdict.early), (0, .onTime), (0.3, .late)] {
            let session = PracticeSession()
            let start = Date()
            let piece = Library.piece(id: "guitar-open-strings")!
            session.load(piece, mode: .listen, policy: .continuePlaying)
            session.start(leadInBeats: 4, tempoScale: 0.8, now: start)
            let rate = 44100.0
            let beat = session.secondsPerBeat
            let firstBeat = session.date(ofBeat: 0)!.timeIntervalSince(start)
            var audio = [Float](repeating: 0, count: Int(rate * (firstBeat + beat * 12)))
            for event in piece.events {
                let begin = Int((firstBeat + event.beat * beat + shift) * rate)
                let frequency = 440 * pow(2, (Double(event.notes[0]) - 69) / 12)
                for sample in 0..<Int(beat * 0.92 * rate) where begin + sample < audio.count {
                    let t = Double(sample) / rate
                    let wave = (1...6).reduce(0.0) { $0 + sin(2 * .pi * frequency * Double($1) * t) / Double($1) }
                    audio[begin + sample] += Float(0.3 * min(1, Double(sample) / 200) * exp(-1.8 * t) * wave)
                }
            }
            var time = 0.4
            while time < firstBeat + beat * 4.7, session.phase == .listening {
                let captured = (time / 0.1).rounded(.down) * 0.1
                let end = Int(captured * rate)
                session.tick(
                    samples: Array(audio[max(0, end - 4096)..<end]),
                    sampleRate: rate, a4: 440, tempoScale: 0.8,
                    now: start.addingTimeInterval(time),
                    onsetSamples: Array(audio[max(0, end - 24576)..<end]),
                    capturedAt: start.addingTimeInterval(captured)
                )
                time += 0.32
            }
            XCTAssertEqual(session.hits, 5, "\(verdict)")
            XCTAssertEqual(session.mistakes, 0, "\(verdict)")
            XCTAssertEqual(session.timing.total, 5, "\(verdict): \(session.timing)")
            XCTAssertEqual([session.timing.early, session.timing.onTime, session.timing.late].max(), 5, "\(verdict): \(session.timing)")
            XCTAssertEqual(session.lastTiming?.verdict, verdict)
        }
    }

    func testOneHeldNoteDoesNotPassTheSameNoteTwiceOnTheMicrophone() {
        let session = session("guitar-romance", mode: .slow)
        XCTAssertEqual(session.piece?.events[1].notes, [59])
        let tone = ToneSynth.render(midis: [59], duration: 2, instrument: .guitar)
        for step in 0..<10 {
            let from = 9000 + step * 3500
            session.tick(
                samples: Array(tone[from..<from + 4096]),
                sampleRate: 44100,
                a4: 440,
                tempoScale: 1,
                now: start.addingTimeInterval(Double(step) * 0.08)
            )
        }
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.mistakes, 0)
    }

    // MARK: Metronome

    func testEachBeatIsQueuedOnceAndDownbeatsAreMarked() {
        var cursor = BeatCursor(startingAt: -4.02)
        var beats: [Int] = []
        for horizon in stride(from: -3.9, through: 4.05, by: 0.13) {
            beats += BeatCursor.wholeBeats(in: cursor.advance(to: horizon))
        }
        XCTAssertEqual(beats, Array(-4...4))
        XCTAssertEqual(beats.filter { BeatCursor.isDownbeat($0, beatsPerBar: 4) }, [-4, 0, 4])
        XCTAssertFalse(BeatCursor.isDownbeat(0, beatsPerBar: nil))
        XCTAssertEqual(cursor.advance(to: 1), cursor.position..<cursor.position)
    }

    // MARK: MIDI in Slow mode

    func testSlowModeNeedsAFreshPressForARepeatedNote() {
        let session = session(mode: .slow)
        XCTAssertEqual(session.playerEvents[0].notes, session.playerEvents[1].notes)
        press([48, 64], session, beat: 0)
        XCTAssertEqual(session.index, 1)
        for step in 1...20 { tick(session, beat: Double(step)) }
        XCTAssertEqual(session.index, 1, "Holding the keys is not playing them again")
        release([48, 64], session, beat: 21)
        XCTAssertNil(session.lastHold, "Waiting on a chord is not a fault in Slow mode")
        press([48, 64], session, beat: 22)
        XCTAssertEqual(session.index, 2)
        XCTAssertEqual(session.mistakes, 0)
    }

    func testSlowModeChordNeedsAllKeysDownTogether() {
        let session = session(mode: .slow)
        press([48], session, beat: 0)
        release([48], session, beat: 0.5)
        press([64], session, beat: 1)
        XCTAssertEqual(session.index, 0)
        press([48], session, beat: 1.5)
        XCTAssertEqual(session.index, 1)
    }

    func testSlowModeWrongKeyPauses() {
        let session = session(mode: .slow, policy: .stopAndRestart)
        press([62], session, beat: 0)
        XCTAssertEqual(session.phase, .pausedOnMistake)
        XCTAssertEqual(session.mistakes, 1)
    }

    // MARK: Hold lengths

    func testHoldLengthsAreCompared() {
        let session = session("piano-first-chords", mode: .guide)
        press([60, 64, 67], session, beat: 0)
        release([60], session, beat: 0.4)
        XCTAssertEqual(session.lastHold?.verdict, .short)
        XCTAssertEqual(session.lastHold?.heldBeats ?? 0, 0.4, accuracy: 0.01)
        XCTAssertEqual(session.lastHold?.writtenBeats, 2)
        XCTAssertEqual(session.shortHolds, 1)
        release([64], session, beat: 1.9)
        XCTAssertEqual(session.lastHold?.verdict, .good)
        release([67], session, beat: 3.5)
        XCTAssertEqual(session.lastHold?.verdict, .long)
    }

    // MARK: Hands separately

    func testOnlyTheChosenHandIsJudged() {
        let session = session("piano-ode-chords", mode: .guide, hands: .right)
        press([64], session, beat: 0)
        XCTAssertEqual(session.hits, 1)
        XCTAssertEqual(session.accompaniment(at: 0), [48, 52, 55])
        let due = session.accompaniment(in: 0..<2)
        XCTAssertEqual(due.map(\.beat), [0, 1])
        XCTAssertEqual(due[0].notes, [48, 52, 55])
        session.setHands(.both)
        XCTAssertEqual(session.phase, .idle)
        XCTAssertTrue(session.accompaniment(in: 0..<2).isEmpty)
    }

    func testSlowModePlaysTheOtherHandWithTheLearner() {
        let session = PracticeSession()
        var heard: [[Int]] = []
        session.onAccompany = { notes, _ in heard.append(notes) }
        session.load(ode, mode: .slow, policy: .stopAndRestart, hands: .left)
        session.start(tempoScale: 1, now: start)
        XCTAssertTrue(heard.isEmpty)
        press([48], session, beat: 0)
        XCTAssertEqual(heard, [[64]])
        XCTAssertEqual(session.index, 1)
    }

    func testSlowModePlaysThroughPassagesInTheOtherHand() {
        let session = PracticeSession()
        var heard: [[Int]] = []
        session.onAccompany = { notes, _ in heard.append(notes) }
        session.load(Library.piece(id: "piano-prelude-c")!, mode: .slow, policy: .stopAndRestart, hands: .left)
        session.start(tempoScale: 1, now: start)
        press([48], session, beat: 0)
        press([52], session, beat: 0.5)
        XCTAssertEqual(session.currentEvent?.isRest, true)
        for step in 0...40 { tick(session, beat: 1 + Double(step) * 0.1) }
        XCTAssertEqual(heard, [[55], [60], [64], [55], [60], [64]])
        XCTAssertEqual(session.index, 8)
        XCTAssertEqual(session.currentEvent?.notes, [48])
        XCTAssertEqual(session.mistakes, 0)
    }

    func testAWholePieceOverMIDIFinishesCleanly() {
        for hands in HandPractice.allCases {
            let session = PracticeSession()
            var result: PracticeResult?
            session.onFinish = { result = $0 }
            session.load(Library.piece(id: "piano-prelude-c")!, mode: .guide, policy: .stopAndRestart, hands: hands)
            session.start(leadInBeats: 4, tempoScale: 1, now: start)
            let end = session.date(ofBeat: session.piece!.durationBeats + 0.5)!
            for event in session.playerEvents where !event.isRest {
                press(event.notes, session, beat: event.beat, offset: 0.01)
                release(event.notes, session, beat: event.beat + 0.45)
            }
            session.tick(samples: [], sampleRate: 44100, a4: 440, tempoScale: 1, now: end, usesMicrophone: false)
            XCTAssertEqual(session.phase, .finished, hands.rawValue)
            XCTAssertEqual(result?.accuracy, 1, hands.rawValue)
            XCTAssertEqual(result?.hands, hands)
            XCTAssertEqual(session.shortHolds, 0)
        }
    }

    func testSwitchingFromSlowMidPieceIsNotATimedRun() {
        let session = PracticeSession()
        var result: PracticeResult?
        session.onFinish = { result = $0 }
        session.load(Library.piece(id: "piano-five-finger")!, mode: .slow, policy: .continuePlaying)
        session.start(tempoScale: 1)
        let first = session.currentEvent!.notes[0]
        session.midiNoteOn(first, at: Date(), tempoScale: 1)
        session.midiNoteOff(first, at: Date())
        session.mode = .listen
        session.modeDidChange()
        session.tick(samples: [], sampleRate: 44100, a4: 440, tempoScale: 1, now: Date().addingTimeInterval(120), usesMicrophone: false)
        XCTAssertEqual(session.phase, .finished)
        XCTAssertEqual(result?.mode, .slow)
    }

    func testAStrayKeyDuringARestDoesNotBlameTheNextNote() {
        let session = PracticeSession()
        var blamed: [Int] = []
        session.onEventJudged = { index, clean in if !clean { blamed.append(index) } }
        let piece = Piece(
            id: "rest-test", title: "", composer: "", instrument: .piano, tempoBPM: 60, difficulty: "", summary: "",
            events: [
                ScoreEvent(id: 0, beat: 0, durationBeats: 4, parts: [], guitar: [], label: "Rest", hint: ""),
                ScoreEvent(id: 1, beat: 4, durationBeats: 1, parts: [ScoreNote(midi: 60, durationBeats: 1)], guitar: [], label: "C4", hint: "")
            ]
        )
        session.load(piece, mode: .guide, policy: .continuePlaying)
        session.start(tempoScale: 1)
        session.midiNoteOn(61, at: session.date(ofBeat: 1)!, tempoScale: 1)
        XCTAssertEqual(session.mistakes, 1)
        XCTAssertEqual(blamed, [])
        session.midiNoteOff(61, at: session.date(ofBeat: 1.2)!)
        session.midiNoteOn(61, at: session.date(ofBeat: 4.1)!, tempoScale: 1)
        XCTAssertEqual(blamed, [1])
    }

    func testAWrongKeyLateInALongNoteCountsAgainstThatNote() {
        let session = PracticeSession()
        var judged: [Int: Bool] = [:]
        session.onEventJudged = { judged[$0] = $1 }
        let piece = Piece(
            id: "long-test", title: "", composer: "", instrument: .piano, tempoBPM: 60, difficulty: "", summary: "",
            events: [
                ScoreEvent(id: 0, beat: 0, durationBeats: 4, parts: [ScoreNote(midi: 60, durationBeats: 4)], guitar: [], label: "C4", hint: ""),
                ScoreEvent(id: 1, beat: 4, durationBeats: 1, parts: [ScoreNote(midi: 62, durationBeats: 1)], guitar: [], label: "D4", hint: "")
            ]
        )
        session.load(piece, mode: .guide, policy: .continuePlaying)
        session.start(tempoScale: 1)
        session.midiNoteOn(61, at: session.date(ofBeat: 3)!, tempoScale: 1)
        session.midiNoteOff(61, at: session.date(ofBeat: 3.1)!)
        session.midiNoteOn(60, at: session.date(ofBeat: 3.2)!, tempoScale: 1)
        session.midiNoteOn(62, at: session.date(ofBeat: 4)!, tempoScale: 1)
        XCTAssertEqual(judged, [0: false, 1: true])
    }

    func testRepeatingAKeyLateInAChordIsNotAMistake() {
        let session = PracticeSession()
        var judged: [Int: Bool] = [:]
        session.onEventJudged = { judged[$0] = $1 }
        let piece = Piece(
            id: "repeat-test", title: "", composer: "", instrument: .piano, tempoBPM: 60, difficulty: "", summary: "",
            events: [
                ScoreEvent(id: 0, beat: 0, durationBeats: 4, parts: [60, 64].map { ScoreNote(midi: $0, durationBeats: 4) }, guitar: [], label: "C4 E4", hint: ""),
                ScoreEvent(id: 1, beat: 4, durationBeats: 1, parts: [ScoreNote(midi: 62, durationBeats: 1)], guitar: [], label: "D4", hint: "")
            ]
        )
        session.load(piece, mode: .guide, policy: .continuePlaying)
        session.start(tempoScale: 1)
        // Before and after the next note's window opens at beat 3.5, and after the chord is complete.
        for (key, beat) in [(60, 2.5), (60, 3.0), (60, 3.6), (64, 3.7), (60, 3.8), (62, 4.0)] {
            session.midiNoteOn(key, at: session.date(ofBeat: beat)!, tempoScale: 1)
            session.midiNoteOff(key, at: session.date(ofBeat: beat + 0.05)!)
        }
        XCTAssertEqual(session.mistakes, 0)
        XCTAssertEqual(judged, [0: true, 1: true])
    }

    func testTheFinalNoteStillReportsItsHoldAfterTheRunEnds() {
        let session = PracticeSession()
        session.load(Library.piece(id: "piano-five-finger")!, mode: .slow, policy: .continuePlaying)
        session.start(tempoScale: 1)
        var time = Date()
        var last = 0
        while session.phase == .listening, let note = session.currentEvent?.notes.first {
            last = note
            session.midiNoteOn(note, at: time, tempoScale: 1)
            if session.phase == .listening { session.midiNoteOff(note, at: time.addingTimeInterval(0.8)) }
            time.addTimeInterval(1)
        }
        XCTAssertEqual(session.phase, .finished)
        session.midiNoteOff(last, at: time.addingTimeInterval(-1 + 0.1))
        XCTAssertEqual(session.lastHold?.midi, last)
        XCTAssertEqual(session.lastHold?.verdict, .short)
    }
}
