import CoreGraphics
import Foundation

struct HighwayNote: Identifiable, Equatable, Sendable {
    var id: String
    var midi: Int
    var startBeat: Double
    var durationBeats: Double
    var isLeftHand: Bool
    var finger: Int? = nil
    /// Cadenza plays this note, so it is drawn faintly.
    var isAccompaniment: Bool = false

    var endBeat: Double { startBeat + durationBeats }
}

enum PianoKeyboardLayout {
    static let whiteKeyWidth: CGFloat = 26
    static let whiteKeySpacing: CGFloat = 1
    static let blackKeyWidth: CGFloat = whiteKeyWidth * 0.62

    static var whiteKeys: [Int] {
        (PianoKeyboard.lowestMIDI...PianoKeyboard.highestMIDI).filter { !isBlack($0) }
    }

    static var blackKeys: [Int] {
        (PianoKeyboard.lowestMIDI...PianoKeyboard.highestMIDI).filter { isBlack($0) }
    }

    static var width: CGFloat {
        let count = whiteKeys.count
        return CGFloat(count) * whiteKeyWidth + CGFloat(max(count - 1, 0)) * whiteKeySpacing
    }

    static func isBlack(_ midi: Int) -> Bool {
        [1, 3, 6, 8, 10].contains(Pitch.pitchClass(midi))
    }

    /// Horizontal placement that matches the on-screen key for this MIDI note.
    static func frame(for midi: Int) -> (x: CGFloat, width: CGFloat)? {
        guard (PianoKeyboard.lowestMIDI...PianoKeyboard.highestMIDI).contains(midi) else { return nil }
        if isBlack(midi) {
            guard let index = whiteKeys.firstIndex(of: midi - 1) else { return nil }
            let x = CGFloat(index + 1) * (whiteKeyWidth + whiteKeySpacing) - blackKeyWidth / 2
            return (x, blackKeyWidth)
        }
        guard let index = whiteKeys.firstIndex(of: midi) else { return nil }
        return (CGFloat(index) * (whiteKeyWidth + whiteKeySpacing), whiteKeyWidth)
    }
}

enum PianoHighway {
    static let pixelsPerBeat: CGFloat = 34
    static let height: CGFloat = 118

    static func notes(for piece: Piece, practising practice: HandPractice = .both) -> [HighwayNote] {
        piece.events.flatMap { event in
            event.parts.map { note in
                HighwayNote(
                    id: "\(event.id)-\(note.midi)",
                    midi: note.midi,
                    startBeat: event.beat,
                    durationBeats: max(note.durationBeats, 0.25),
                    isLeftHand: note.hand == .left,
                    finger: note.finger,
                    isAccompaniment: !practice.includes(note)
                )
            }
        }
    }

    /// Top and height of a falling bar. The bottom reaches the strike line at `startBeat`, and the top reaches it at the end of the hold.
    static func bar(for note: HighwayNote, playhead: Double, height: CGFloat = height, pixelsPerBeat: CGFloat = pixelsPerBeat) -> (y: CGFloat, height: CGFloat) {
        let strike = height
        let bottom = strike - CGFloat(note.startBeat - playhead) * pixelsPerBeat
        let top = strike - CGFloat(note.endBeat - playhead) * pixelsPerBeat
        return (top, max(8, bottom - top))
    }
}
