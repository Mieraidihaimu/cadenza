import XCTest
@testable import Cadenza

@MainActor
final class ScoreDetailTests: XCTestCase {
    func testPracticeRepertoireFillsItsMeasures() throws {
        for piece in PracticeRepertoire.guitar + PracticeRepertoire.piano {
            XCTAssertEqual(Library.piece(id: piece.id), piece)
            let beatsPerBar = Double(try XCTUnwrap(piece.beatsPerBar))
            XCTAssertEqual(piece.durationBeats.truncatingRemainder(dividingBy: beatsPerBar), 0, piece.id)
            var beat = 0.0
            for event in piece.events {
                XCTAssertEqual(event.beat, beat, piece.id)
                let offset = beat.truncatingRemainder(dividingBy: beatsPerBar)
                XCTAssertLessThanOrEqual(offset + event.durationBeats, beatsPerBar, piece.id)
                beat = event.endBeat
            }
        }
    }

    func testEveryPieceNoteHasAFinger() {
        for piece in Library.pieces {
            for event in piece.events {
                for note in event.parts {
                    let finger = try? XCTUnwrap(note.finger, "\(piece.id) event \(event.id)")
                    if piece.instrument == .piano {
                        XCTAssertTrue((1...5).contains(finger ?? 0), "\(piece.id) event \(event.id)")
                        XCTAssertNotNil(note.hand)
                    } else {
                        XCTAssertNil(note.hand)
                        XCTAssertEqual(finger == 0, event.guitar.first?.fret == 0, "\(piece.id) event \(event.id)")
                        XCTAssertTrue((0...4).contains(finger ?? -1))
                    }
                }
            }
        }
    }

    func testEachHandCanReachItsNotes() {
        for piece in Library.pieces(for: .piano) {
            for event in piece.events {
                for hand in Hand.allCases {
                    let notes = event.parts.filter { $0.hand == hand }.sorted { $0.midi < $1.midi }
                    guard let low = notes.first, let high = notes.last else { continue }
                    XCTAssertLessThanOrEqual(high.midi - low.midi, 12, "\(piece.id) event \(event.id)")
                    let fingers = notes.compactMap(\.finger)
                    XCTAssertEqual(fingers, hand == .right ? fingers.sorted() : fingers.sorted(by: >), "\(piece.id) event \(event.id)")
                    XCTAssertEqual(Set(fingers).count, fingers.count)
                }
            }
        }
    }

    /// Neighbouring notes never ask for an impossible stretch between two fingers without a change of position.
    func testStepwiseMovesDoNotReuseAFinger() {
        for piece in Library.pieces(for: .piano) {
            for hand in Hand.allCases {
                let line = piece.events.compactMap { event -> ScoreNote? in
                    let notes = event.parts.filter { $0.hand == hand }
                    return notes.count == 1 ? notes[0] : nil
                }
                for (first, second) in zip(line, line.dropFirst()) where (1...2).contains(abs(first.midi - second.midi)) {
                    XCTAssertNotEqual(first.finger, second.finger, "\(piece.id) \(hand) \(first.midi) to \(second.midi)")
                }
            }
        }
    }

    func testHandsMayCrossMiddleC() {
        let scale = Library.piece(id: "piano-c-major-hands")!
        let top = scale.events[14]
        XCTAssertEqual(top.notes(for: .left), [72])
        XCTAssertEqual(top.notes(for: .right), [84])
        XCTAssertTrue(PianoHighway.notes(for: scale).contains { $0.midi == 72 && $0.isLeftHand })

        let chords = Library.piece(id: "piano-first-chords")!
        XCTAssertFalse(chords.usesBothHands)
        XCTAssertEqual(chords.events[1].hint, "F3 A3 C4")

        let contrary = Library.piece(id: "piano-contrary-motion")!
        XCTAssertEqual(contrary.events[0].notes(for: .right), [60])
        XCTAssertEqual(contrary.events[7].finger(for: 48), 5)
        XCTAssertEqual(contrary.events[7].finger(for: 72), 5)
    }

    func testLeftHandPatternPutsTheLittleFingerOnC3() {
        let piece = Library.piece(id: "piano-both-hands-fifths")!
        XCTAssertEqual(piece.events[0].finger(for: 48), 5)
        XCTAssertEqual(piece.events[4].finger(for: 55), 1)
        let step = Library.lessons.flatMap(\.steps).first { $0.id == "p3b" }!
        XCTAssertTrue(step.instruction.contains("little finger on C3"))
        XCTAssertFalse(step.spoken.contains("Left thumb on C3"))
        XCTAssertEqual(step.targets.map(\.finger), [5, 1])
        XCTAssertEqual(step.targets.map(\.hand), [.left, .right])
    }

    func testEveryGuitarNoteHasAFretToShow() {
        for piece in Library.pieces(for: .guitar) {
            for event in piece.events {
                XCTAssertEqual(event.guitar.map(\.midi), event.notes, "\(piece.id) event \(event.id)")
            }
        }
    }

    func testPlayingOneHandHidesTheOther() {
        let piece = Library.piece(id: "piano-ode-chords")!
        let right = piece.events[0].playing(.right)
        XCTAssertEqual(right.notes, [64])
        XCTAssertEqual(right.label, "E4")
        let left = piece.events[0].playing(.left)
        XCTAssertEqual(left.notes, [48, 52, 55])
        XCTAssertEqual(left.label, "C")
        XCTAssertTrue(Library.piece(id: "piano-prelude-c")!.events[0].playing(.right).isRest)
        XCTAssertEqual(piece.events[0].playing(.both), piece.events[0])
    }
}
