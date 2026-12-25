import XCTest
@testable import Cadenza

@MainActor
final class PracticeSessionTests: XCTestCase {
    func testSlowModeAdvancesWhenChordMatches() {
        let session = PracticeSession()
        let piece = Library.piece(id: "piano-ode-chords")!
        session.load(piece, mode: .slow, policy: .stopAndRestart)
        session.start()
        session.evaluate(heard: [48, 52, 55, 64], onset: true, tempoBPM: 72, tempoScale: 1)
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.phase, .listening)
    }

    func testWrongChordStopsWhenPolicyAsks() {
        let session = PracticeSession()
        let piece = Library.piece(id: "piano-ode-chords")!
        session.load(piece, mode: .slow, policy: .stopAndRestart)
        session.start()
        session.registerOnscreen([50, 54, 57])
        XCTAssertEqual(session.phase, .pausedOnMistake)
        XCTAssertEqual(session.index, 0)
    }

    func testContinuePolicyKeepsGoingInListenMode() {
        let session = PracticeSession()
        let piece = Library.piece(id: "piano-ode-to-joy")!
        session.load(piece, mode: .listen, policy: .continuePlaying)
        session.start()
        let start = Date()
        session.evaluate(heard: [62], onset: true, tempoBPM: 96, tempoScale: 1, now: start)
        session.evaluate(heard: [62], onset: true, tempoBPM: 96, tempoScale: 1, now: start)
        session.evaluate(heard: [62], onset: true, tempoBPM: 96, tempoScale: 1, now: start)
        XCTAssertEqual(session.phase, .listening)
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.mistakes, 1)
    }

    func testRestartReturnsToPreviousChord() {
        let session = PracticeSession()
        let piece = Library.piece(id: "piano-canon-d")!
        session.load(piece, mode: .slow, policy: .stopAndRestart)
        session.start()
        session.evaluate(heard: [50, 54, 57, 78], onset: true, tempoBPM: 66, tempoScale: 1)
        XCTAssertEqual(session.index, 1)
        session.evaluate(heard: [48, 52, 55], onset: true, tempoBPM: 68, tempoScale: 1)
        session.evaluate(heard: [48, 52, 55], onset: true, tempoBPM: 68, tempoScale: 1)
        session.evaluate(heard: [48, 52, 55], onset: true, tempoBPM: 68, tempoScale: 1)
        XCTAssertEqual(session.phase, .pausedOnMistake)
        session.restartFromPreviousChord()
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.phase, .listening)
    }

    func testOnscreenChordAdvancesOnlyOnce() {
        let session = PracticeSession()
        let piece = Library.piece(id: "piano-ode-chords")!
        session.load(piece, mode: .slow, policy: .stopAndRestart)
        session.start()
        session.registerOnscreen([48, 52, 55, 64])
        XCTAssertEqual(session.index, 1)
        session.tick(samples: [], sampleRate: 44100, a4: 440, tempoScale: 1)
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.hits, 1)
    }

    func testLibraryHasClassicalPiecesForBothInstruments() {
        XCTAssertFalse(Library.pieces(for: .guitar).isEmpty)
        XCTAssertFalse(Library.pieces(for: .piano).isEmpty)
        XCTAssertTrue(Library.pieces.contains { $0.title.contains("Für Elise") })
        XCTAssertTrue(Library.pieces.contains { $0.title.contains("Romance") })
        XCTAssertTrue(Library.lessons(for: .guitar).contains { $0.steps.contains { $0.kind == .tune } })
        XCTAssertEqual(PianoKeyboard.keyCount, 88)
        XCTAssertEqual(PianoKeyboard.lowestMIDI, 21)
        XCTAssertEqual(PianoKeyboard.highestMIDI, 108)
    }

    func testBothHandsPiecesUseMoreNotesAndBothHands() {
        let bothHandsIDs = [
            "piano-both-hands-fifths",
            "piano-contrary-motion",
            "piano-c-major-hands",
            "piano-ode-to-joy",
            "piano-ode-chords",
            "piano-minuet-g",
            "piano-fur-elise",
            "piano-prelude-c",
            "piano-canon-d",
            "piano-gymnopedie"
        ]
        for id in bothHandsIDs {
            let piece = Library.piece(id: id)!
            let notes = piece.events.flatMap(\.notes)
            XCTAssertGreaterThan(piece.events.count, 12, id)
            XCTAssertTrue(notes.contains { $0 < 60 }, id)
            XCTAssertTrue(notes.contains { $0 >= 60 }, id)
            XCTAssertTrue(notes.allSatisfy { (PianoKeyboard.lowestMIDI...PianoKeyboard.highestMIDI).contains($0) }, id)
            XCTAssertEqual(piece.events.map(\.id), Array(0..<piece.events.count), id)
        }
    }

    func testGuideHighwayShowsEveryPianoPieceWithHoldLengths() {
        for piece in Library.pieces(for: .piano) {
            let notes = PianoHighway.notes(for: piece)
            XCTAssertFalse(notes.isEmpty, piece.id)
            XCTAssertEqual(notes.count, piece.events.flatMap(\.notes).count, piece.id)
            XCTAssertTrue(notes.allSatisfy { $0.durationBeats > 0 }, piece.id)
            let held = notes.contains { $0.durationBeats >= 2 }
            let short = notes.contains { $0.durationBeats <= 1 }
            XCTAssertTrue(held || short, piece.id)
        }

        let longNote = HighwayNote(id: "long", midi: 60, startBeat: 0, durationBeats: 2, isLeftHand: false)
        let shortNote = HighwayNote(id: "short", midi: 62, startBeat: 0, durationBeats: 0.5, isLeftHand: false)
        let longBar = PianoHighway.bar(for: longNote, playhead: 0)
        let shortBar = PianoHighway.bar(for: shortNote, playhead: 0)
        XCTAssertGreaterThan(longBar.height, shortBar.height)
        XCTAssertEqual(PianoKeyboardLayout.frame(for: 60)?.width, PianoKeyboardLayout.whiteKeyWidth)
        XCTAssertLessThan(PianoKeyboardLayout.frame(for: 61)?.width ?? 99, PianoKeyboardLayout.whiteKeyWidth)
    }

    func testGuideModeFollowsTheClockAndKeepsHoldTiming() {
        let session = PracticeSession()
        let piece = Library.piece(id: "piano-ode-to-joy")!
        session.load(piece, mode: .guide, policy: .continuePlaying)
        session.start()
        let start = Date()
        XCTAssertEqual(session.playheadBeats(at: start, tempoScale: 1), 0, accuracy: 0.05)

        session.evaluate(heard: piece.events[0].notes, onset: true, tempoBPM: piece.tempoBPM, tempoScale: 1, now: start)
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.hits, 1)

        let later = start.addingTimeInterval(60 / piece.tempoBPM + 0.02)
        session.evaluate(heard: [], onset: false, tempoBPM: piece.tempoBPM, tempoScale: 1, now: later)
        XCTAssertEqual(session.index, 1)
        XCTAssertGreaterThan(session.playheadBeats(at: later, tempoScale: 1), 0.9)
    }

    func testGuideOnscreenHitKeepsTheSlowedClock() {
        let session = PracticeSession()
        let piece = Library.piece(id: "piano-ode-to-joy")!
        session.load(piece, mode: .guide, policy: .stopAndRestart)
        session.start()
        _ = session.playheadBeats(at: Date(), tempoScale: 0.8)

        // One beat at the written tempo has passed. At 0.8 the hold is still open.
        Thread.sleep(forTimeInterval: 60 / piece.tempoBPM + 0.03)
        session.registerOnscreen(piece.events[0].notes, tempoScale: 0.8)
        XCTAssertEqual(session.hits, 1)
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.phase, .listening)
        XCTAssertLessThan(session.playheadBeats(at: Date(), tempoScale: 0.8), 1)
    }

    func testGuideMissPausesAndFreezesTheFallingNotes() {
        let session = PracticeSession()
        let piece = Library.piece(id: "piano-ode-to-joy")!
        session.load(piece, mode: .guide, policy: .stopAndRestart)
        session.start()
        let start = Date()
        let missedAt = start.addingTimeInterval(60 / piece.tempoBPM + 0.05)
        session.evaluate(heard: [], onset: false, tempoBPM: piece.tempoBPM, tempoScale: 1, now: missedAt)
        XCTAssertEqual(session.phase, .pausedOnMistake)
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.mistakes, 1)

        let frozen = session.playheadBeats(at: missedAt, tempoScale: 1)
        let later = missedAt.addingTimeInterval(1.5)
        XCTAssertEqual(session.playheadBeats(at: later, tempoScale: 1), frozen, accuracy: 0.001)
        session.evaluate(heard: [], onset: false, tempoBPM: piece.tempoBPM, tempoScale: 1, now: later)
        XCTAssertEqual(session.phase, .pausedOnMistake)
        XCTAssertEqual(session.mistakes, 1)
    }

    func testBothHandsMatchRequiresBothOctaves() {
        XCTAssertFalse(PitchDetector.matches(heardMIDI: [60], expected: [48, 60]))
        XCTAssertTrue(PitchDetector.matches(heardMIDI: [48, 60], expected: [48, 60]))
        XCTAssertFalse(PitchDetector.matches(heardMIDI: [48, 52, 55], expected: [48, 52, 55, 64]))
    }
}
