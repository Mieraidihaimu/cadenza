import XCTest
@testable import Cadenza

@MainActor
final class SheetMusicTests: XCTestCase {
    func testKeySignaturesSitOnTheRightLines() {
        XCTAssertEqual(KeySignature.staffSteps(fifths: 2, clef: .treble), [8, 5])
        XCTAssertEqual(KeySignature.staffSteps(fifths: 2, clef: .bass), [6, 3])
        XCTAssertEqual(KeySignature.staffSteps(fifths: -2, clef: .treble), [4, 7])
        XCTAssertEqual(KeySignature.majorKeyName(fifths: 1), "G major")
        XCTAssertEqual(KeySignature.majorKeyName(fifths: -2), "B♭ major")
        // F5 and C5 are the first two sharps in the treble clef.
        XCTAssertEqual(WrittenPitch(midi: 78).staffStep(clef: .treble), 8)
        XCTAssertEqual(WrittenPitch(midi: 73).staffStep(clef: .treble), 5)
    }

    func testFlatsMoveToTheNoteAbove() {
        let flat = WrittenPitch(midi: 70, prefersFlat: true)
        XCTAssertEqual(flat.name, "B♭4")
        XCTAssertEqual(flat.spokenName, "B flat 4")
        XCTAssertEqual(WrittenPitch(midi: 70).name, "A♯4")
        XCTAssertEqual(flat.staffStep(clef: .treble), WrittenPitch(midi: 71).staffStep(clef: .treble))
    }

    func testAccidentalsFollowTheKeyAndTheBar() {
        var tracker = AccidentalTracker(keyFifths: 1)
        XCTAssertNil(tracker.mark(for: WrittenPitch(midi: 66)), "F sharp is in the key of G")
        XCTAssertEqual(tracker.mark(for: WrittenPitch(midi: 65)), .natural)
        XCTAssertNil(tracker.mark(for: WrittenPitch(midi: 65)))
        XCTAssertEqual(tracker.mark(for: WrittenPitch(midi: 66)), .sharp)
        tracker.startBar()
        XCTAssertNil(tracker.mark(for: WrittenPitch(midi: 66)))
    }

    func testNoteValues() {
        XCTAssertEqual(NoteValue.split(2.5).map(\.beats), [2, 0.5])
        XCTAssertEqual(NoteValue(beats: 3).name, "dotted half note")
        XCTAssertEqual(NoteValue(beats: 0.5).flags, 1)
        XCTAssertFalse(NoteValue(beats: 2).isFilled)
        let acrossBar = NoteValue.split(from: 2, beats: 2, beatsPerBar: 3)
        XCTAssertEqual(acrossBar.map(\.start), [2, 3])
        XCTAssertEqual(acrossBar.map(\.value.beats), [1, 1])
    }

    func testEveryPieceKeepsAllItsNotesAndLengthsOnTheStaff() {
        for piece in Library.pieces {
            let sheet = SheetMusic(piece: piece)
            for event in piece.events {
                let chords = sheet.chords.filter { $0.eventID == event.id }
                XCTAssertEqual(chords.filter { $0.beat == event.beat }.flatMap(\.heads).map(\.midi).sorted(), event.notes.sorted(), piece.id)
                for hand in Set(event.parts.map(\.hand)) {
                    for clef in Clef.allCases {
                        let voice = chords.filter { $0.hand == hand && $0.clef == clef }
                        guard !voice.isEmpty else { continue }
                        XCTAssertEqual(voice.map(\.value.beats).reduce(0, +), event.durationBeats, accuracy: 0.001, piece.id)
                    }
                }
            }
            XCTAssertEqual(sheet.barLines.isEmpty, piece.beatsPerBar == nil, piece.id)
            for chord in sheet.chords {
                XCTAssertTrue((-9...15).contains(chord.heads.map(\.step).min() ?? 0), "\(piece.id) \(chord)")
            }
        }
    }

    func testCanonShowsNoAccidentalsInItsKey() {
        let sheet = SheetMusic(piece: Library.piece(id: "piano-canon-d")!)
        XCTAssertEqual(sheet.keyFifths, 2)
        XCTAssertTrue(sheet.chords.flatMap(\.heads).allSatisfy { $0.accidental == nil })
        let elise = SheetMusic(piece: Library.piece(id: "piano-fur-elise")!)
        XCTAssertEqual(elise.chords.first { $0.eventID == 1 && $0.hand == .right }?.heads[0].accidental, .sharp)
    }

    func testHandsUseTheirOwnStaffAndRestsFillTheGaps() {
        let prelude = SheetMusic(piece: Library.piece(id: "piano-prelude-c")!)
        XCTAssertEqual(prelude.chords.first { $0.eventID == 1 }?.clef, .bass)
        XCTAssertEqual(prelude.chords.first { $0.eventID == 2 }?.clef, .treble)
        XCTAssertEqual(prelude.rests.filter { $0.clef == .treble }.first?.value.beats, 1)
        XCTAssertEqual(prelude.rests.filter { $0.clef == .bass }.first?.value.beats, 3)
        XCTAssertEqual(SheetMusic(piece: Library.piece(id: "piano-five-finger")!).clefs, [.treble])
    }

    func testGuitarIsWrittenAnOctaveUp() {
        let sheet = SheetMusic(piece: Library.piece(id: "guitar-open-strings")!)
        XCTAssertTrue(sheet.soundsOctaveLower)
        XCTAssertEqual(sheet.chords[5].heads[0].midi, 64)
        XCTAssertEqual(sheet.chords[5].heads[0].step, 7, "Open high E is written on the top space")
    }

    func testQuizzesHaveOneRightAnswer() {
        for topic in [TheoryTopic.rhythm, .accidentals, .keySignatures] {
            let questions = TheoryQuiz.questions(for: topic)
            XCTAssertGreaterThan(questions.count, 5)
            for question in questions {
                XCTAssertEqual(question.choices.filter { $0 == question.answer }.count, 1, question.id)
            }
        }
        let session = TheoryQuizSession()
        session.start(.accidentals)
        let question = session.question!
        XCTAssertFalse(session.answer(question.choices.first { $0 != question.answer }!))
        XCTAssertTrue(session.answer(midi: question.midi!))
        XCTAssertEqual(session.score, 1)
        XCTAssertEqual(session.attempts, 2)
    }

    func testTimedLessonLinesFillTheirBars() {
        for step in NoteReadingLibrary.lessons.flatMap(\.steps) {
            guard let beatsPerBar = step.beatsPerBar else { continue }
            let total = step.notes.map(\.durationBeats).reduce(0, +)
            XCTAssertEqual(total.truncatingRemainder(dividingBy: Double(beatsPerBar)), 0, accuracy: 0.001, step.id)
            var beat = 0.0
            for note in step.notes {
                XCTAssertLessThanOrEqual(beat.truncatingRemainder(dividingBy: Double(beatsPerBar)) + note.durationBeats, Double(beatsPerBar), step.id)
                beat += note.durationBeats
            }
        }
    }

    @MainActor
    func testVoiceOverDescribesQuizStaffWithoutTheAnswer() {
        let dotted = StaffView(notes: [StaffNote(id: "a", midi: 67, clef: .treble, durationBeats: 1.5)], hidesAnswer: true)
        XCTAssertEqual(dotted.drawnDescription, "Staff showing filled note with a stem and a dot, on line 2, Treble clef")
        XCTAssertEqual(StaffView(notes: [], keyFifths: -2, hidesAnswer: true).drawnDescription, "Staff showing 2 flats after the clef")
    }
}
