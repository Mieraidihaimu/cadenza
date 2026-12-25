import XCTest
@testable import Cadenza

@MainActor
final class PracticeSessionTests: XCTestCase {
    func testSlowModeAdvancesWhenChordMatches() {
        let session = PracticeSession()
        let piece = Library.piece(id: "piano-ode-chords")!
        session.load(piece, mode: .slow, policy: .stopAndRestart)
        session.start()
        session.evaluate(heard: [48, 52, 55], onset: true, tempoBPM: 72, tempoScale: 1)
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
        session.evaluate(heard: [50, 54, 57], onset: true, tempoBPM: 68, tempoScale: 1)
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
        session.registerOnscreen([48, 52, 55])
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
    }
}
