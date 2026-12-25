import XCTest
@testable import Cadenza

@MainActor
final class NoteReadingTests: XCTestCase {
    func testTrebleStaffPlacesLandmarkNotes() {
        XCTAssertEqual(StaffLayout.staffStep(midi: 64, clef: .treble), 0) // E4 bottom line
        XCTAssertEqual(StaffLayout.staffStep(midi: 65, clef: .treble), 1) // F4 first space
        XCTAssertEqual(StaffLayout.staffStep(midi: 67, clef: .treble), 2) // G4 second line
        XCTAssertEqual(StaffLayout.staffStep(midi: 77, clef: .treble), 8) // F5 top line
        XCTAssertEqual(StaffLayout.staffStep(midi: 60, clef: .treble), -2) // middle C ledger
        XCTAssertEqual(StaffLayout.ledgerSteps(for: -2), [-2])
        XCTAssertEqual(StaffLayout.ledgerSteps(for: -3), [-2])
    }

    func testBassStaffPlacesLandmarkNotes() {
        XCTAssertEqual(StaffLayout.staffStep(midi: 43, clef: .bass), 0) // G2 bottom line
        XCTAssertEqual(StaffLayout.staffStep(midi: 45, clef: .bass), 1) // A2 first space
        XCTAssertEqual(StaffLayout.staffStep(midi: 53, clef: .bass), 6) // F3 fourth line
        XCTAssertEqual(StaffLayout.staffStep(midi: 57, clef: .bass), 8) // A3 top line
        XCTAssertEqual(StaffLayout.staffStep(midi: 60, clef: .bass), 10) // middle C ledger
        XCTAssertEqual(StaffLayout.ledgerSteps(for: 10), [10])
        XCTAssertEqual(StaffLayout.ledgerSteps(for: 11), [10])
    }

    func testSharpsShareTheNaturalStaffStep() {
        XCTAssertEqual(StaffLayout.staffStep(midi: 61, clef: .treble), StaffLayout.staffStep(midi: 60, clef: .treble))
        XCTAssertEqual(StaffLayout.letter(midi: 61), "C")
        XCTAssertEqual(WrittenPitch(midi: 61).alteration, 1)
        XCTAssertEqual(WrittenPitch(midi: 60).alteration, 0)
    }

    func testNoteReadingCourseCoversStaffTrebleBassAndMiddleC() {
        let ids = NoteReadingLibrary.lessons.map(\.id)
        XCTAssertEqual(ids, ["staff", "treble", "bass", "middle-c", "read-line", "rhythm", "accidentals", "key-signatures", "practice"])
        XCTAssertTrue(NoteReadingLibrary.lessons.allSatisfy { !$0.steps.isEmpty })

        let trebleLines = NoteReadingLibrary.lesson(id: "treble")!.steps[1].notes.map(\.midi)
        XCTAssertEqual(trebleLines, [64, 67, 71, 74, 77])
        let bassSpaces = NoteReadingLibrary.lesson(id: "bass")!.steps[2].notes.map(\.midi)
        XCTAssertEqual(bassSpaces, [45, 48, 52, 55])

        let middle = NoteReadingLibrary.lesson(id: "middle-c")!.steps[0].notes
        XCTAssertEqual(Set(middle.map(\.midi)), [60])
        XCTAssertEqual(Set(middle.map(\.clef)), [.treble, .bass])
    }

    func testDrillAcceptsTheWrittenNoteAndRejectsANeighbour() {
        let session = NoteReadingSession()
        session.clefChoice = .treble
        session.startDrill()
        let note = session.current!
        XCTAssertEqual(note.clef, .treble)
        XCTAssertTrue(NoteReadingLibrary.trebleDrillMIDIs.contains(note.midi))

        XCTAssertFalse(session.answerLetter(note.letter == "C" ? "D" : "C"))
        XCTAssertEqual(session.score, 0)
        XCTAssertTrue(session.answerLetter(note.letter))
        XCTAssertEqual(session.score, 1)

        session.answerMode = .play
        session.nextDrillNote()
        let next = session.current!
        XCTAssertFalse(session.answerMIDI(next.midi + 1))
        XCTAssertTrue(session.answerMIDI(next.midi))
        XCTAssertEqual(session.score, 2)
    }

    func testReadingLineAdvancesOnlyOnTheWrittenKey() {
        let session = NoteReadingSession()
        let line = NoteReadingLibrary.lesson(id: "read-line")!.steps[0].notes
        session.startLine(line)
        XCTAssertEqual(session.currentLineNote?.midi, 60)
        XCTAssertFalse(session.playLineNote(62))
        XCTAssertEqual(session.lineIndex, 0)
        XCTAssertTrue(session.playLineNote(60))
        XCTAssertEqual(session.currentLineNote?.midi, 62)
        XCTAssertFalse(session.feedback.contains("D 4"))
        XCTAssertFalse(session.feedback.contains("C 4"))
    }
}
