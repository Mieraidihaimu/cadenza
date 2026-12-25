import Foundation

enum Clef: String, CaseIterable, Identifiable, Codable, Sendable {
    case treble
    case bass

    var id: String { rawValue }

    var title: String {
        switch self {
        case .treble: "Treble"
        case .bass: "Bass"
        }
    }

    var spokenName: String {
        switch self {
        case .treble: "treble clef"
        case .bass: "bass clef"
        }
    }

    /// Bottom staff line. Treble starts on E4, bass starts on G2.
    var bottomLineMIDI: Int {
        switch self {
        case .treble: 64
        case .bass: 43
        }
    }
}

enum Accidental: String, Sendable {
    case sharp
    case flat
    case natural

    var symbol: String {
        switch self {
        case .sharp: "♯"
        case .flat: "♭"
        case .natural: "♮"
        }
    }
}

struct StaffNote: Identifiable, Equatable, Hashable, Sendable {
    var id: String
    var midi: Int
    var clef: Clef
    var durationBeats: Double = 1
    /// Writes a black key as a flat instead of a sharp.
    var prefersFlat: Bool = false

    var written: WrittenPitch { WrittenPitch(midi: midi, prefersFlat: prefersFlat) }
    var letter: String { written.letter }
    var name: String { written.name }
    var spokenName: String { written.spokenName }
}

/// A pitch as it is spelled on the page: letter, octave, and sharp or flat.
struct WrittenPitch: Hashable, Sendable {
    /// C is 0 and B is 6.
    var letterIndex: Int
    var octave: Int
    /// 1 is sharp, -1 is flat.
    var alteration: Int

    init(midi: Int, prefersFlat: Bool = false) {
        let isBlack = PianoKeyboardLayout.isBlack(midi)
        alteration = isBlack ? (prefersFlat ? -1 : 1) : 0
        let natural = midi - alteration
        letterIndex = StaffLayout.letterIndex(midi: natural)
        octave = StaffLayout.octave(midi: natural)
    }

    init(midi: Int, keyFifths: Int) {
        self.init(midi: midi, prefersFlat: keyFifths < 0)
    }

    var letter: String { ["C", "D", "E", "F", "G", "A", "B"][letterIndex] }
    var letterWithAccidental: String { letter + (["♭", "", "♯"][alteration + 1]) }
    var name: String { "\(letterWithAccidental)\(octave)" }
    var spokenName: String { "\(letter)\([" flat", "", " sharp"][alteration + 1]) \(octave)" }

    func staffStep(clef: Clef) -> Int {
        octave * 7 + letterIndex - StaffLayout.diatonicIndex(midi: clef.bottomLineMIDI)
    }
}

enum KeySignature {
    /// Letter indices in the order sharps and flats are added.
    static let sharpOrder = [3, 0, 4, 1, 5, 2, 6]
    static let flatOrder = [6, 2, 5, 1, 4, 0, 3]
    private static let trebleSharpSteps = [8, 5, 9, 6, 3, 7, 4]
    private static let trebleFlatSteps = [4, 7, 3, 6, 2, 5, 1]

    static func alteration(letterIndex: Int, fifths: Int) -> Int {
        if fifths > 0, sharpOrder.prefix(fifths).contains(letterIndex) { return 1 }
        if fifths < 0, flatOrder.prefix(-fifths).contains(letterIndex) { return -1 }
        return 0
    }

    static func staffSteps(fifths: Int, clef: Clef) -> [Int] {
        let steps = fifths >= 0 ? trebleSharpSteps.prefix(fifths) : trebleFlatSteps.prefix(-fifths)
        return steps.map { clef == .treble ? $0 : $0 - 2 }
    }

    static func majorKeyName(fifths: Int) -> String {
        let names = ["C♭", "G♭", "D♭", "A♭", "E♭", "B♭", "F", "C", "G", "D", "A", "E", "B", "F♯", "C♯"]
        return "\(names[min(max(fifths + 7, 0), 14)]) major"
    }
}

/// Decides which notes need a printed sharp, flat or natural. A mark lasts until the bar line.
struct AccidentalTracker {
    private let fifths: Int
    private var inForce: [Int: Int] = [:]

    init(keyFifths: Int) {
        fifths = keyFifths
    }

    mutating func startBar() {
        inForce.removeAll()
    }

    mutating func mark(for pitch: WrittenPitch) -> Accidental? {
        let position = pitch.octave * 7 + pitch.letterIndex
        let current = inForce[position] ?? KeySignature.alteration(letterIndex: pitch.letterIndex, fifths: fifths)
        guard current != pitch.alteration else { return nil }
        inForce[position] = pitch.alteration
        switch pitch.alteration {
        case 1: return .sharp
        case -1: return .flat
        default: return .natural
        }
    }
}

/// A printable note or rest length.
struct NoteValue: Hashable, Sendable {
    var beats: Double

    static let printable: [Double] = [4, 3, 2, 1.5, 1, 0.75, 0.5, 0.25]

    var isDotted: Bool { [3, 1.5, 0.75].contains(beats) }
    /// The value without its dot.
    var base: Double { isDotted ? beats / 1.5 : beats }
    var isFilled: Bool { base <= 1 }
    var hasStem: Bool { base < 4 }
    var flags: Int { base <= 0.25 ? 2 : base <= 0.5 ? 1 : 0 }

    var name: String {
        let plain = switch base {
        case 4: "whole note"
        case 2: "half note"
        case 1: "quarter note"
        case 0.5: "eighth note"
        default: "sixteenth note"
        }
        return isDotted ? "dotted \(plain)" : plain
    }

    /// Splits a length into printable values, longest first.
    static func split(_ beats: Double) -> [NoteValue] {
        var remaining = beats
        var values: [NoteValue] = []
        while let next = printable.first(where: { $0 <= remaining + 0.001 }) {
            values.append(NoteValue(beats: next))
            remaining -= next
        }
        return values
    }

    /// Splits a length at bar lines, then into printable values.
    static func split(from start: Double, beats: Double, beatsPerBar: Int?) -> [(start: Double, value: NoteValue)] {
        var pieces: [(Double, NoteValue)] = []
        var cursor = start
        let end = start + beats
        while cursor < end - 0.001 {
            var segmentEnd = end
            if let beatsPerBar {
                let bar = Double(beatsPerBar)
                segmentEnd = min(end, ((cursor + 0.001) / bar).rounded(.down) * bar + bar)
            }
            for value in split(segmentEnd - cursor) {
                pieces.append((cursor, value))
                cursor += value.beats
            }
            cursor = segmentEnd
        }
        return pieces
    }
}

enum StaffLayout {
    /// Letter index C=0 ... B=6. Sharps keep the letter of the natural below.
    static func letterIndex(midi: Int) -> Int {
        switch Pitch.pitchClass(midi) {
        case 0, 1: 0
        case 2, 3: 1
        case 4: 2
        case 5, 6: 3
        case 7, 8: 4
        case 9, 10: 5
        default: 6
        }
    }

    static func letter(midi: Int) -> String {
        ["C", "D", "E", "F", "G", "A", "B"][letterIndex(midi: midi)]
    }

    static func octave(midi: Int) -> Int {
        midi / 12 - 1
    }

    static func diatonicIndex(midi: Int) -> Int {
        octave(midi: midi) * 7 + letterIndex(midi: midi)
    }

    /// 0 is the bottom line, 1 is the first space, 8 is the top line.
    static func staffStep(midi: Int, clef: Clef) -> Int {
        diatonicIndex(midi: midi) - diatonicIndex(midi: clef.bottomLineMIDI)
    }

    /// Ledger-line steps needed for this note. Lines are the even steps.
    static func ledgerSteps(for step: Int) -> [Int] {
        if step <= -2 {
            let lastLine = step.isMultiple(of: 2) ? step : step + 1
            return Array(stride(from: -2, through: lastLine, by: -2))
        }
        if step >= 10 {
            let last = step.isMultiple(of: 2) ? step : step - 1
            return Array(stride(from: 10, through: last, by: 2))
        }
        return []
    }

    static func stemUp(step: Int) -> Bool {
        step < 4
    }

    /// The left hand reads the bass staff and the right hand the treble staff. A hand that travels far moves to the other staff.
    static func clef(forPiano midi: Int, hand: Hand?) -> Clef {
        switch hand {
        case .left: midi > 67 ? .treble : .bass
        case .right: midi < 53 ? .bass : .treble
        case nil: midi >= 60 ? .treble : .bass
        }
    }
}
