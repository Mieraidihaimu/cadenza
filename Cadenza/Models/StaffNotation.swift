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

    var symbol: String {
        switch self {
        case .sharp: "♯"
        case .flat: "♭"
        }
    }
}

struct StaffNote: Identifiable, Equatable, Hashable, Sendable {
    var id: String
    var midi: Int
    var clef: Clef

    var letter: String { StaffLayout.letter(midi: midi) }
    var spokenName: String { Pitch.spokenName(midi: midi) }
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

    static func accidental(midi: Int) -> Accidental? {
        [1, 3, 6, 8, 10].contains(Pitch.pitchClass(midi)) ? .sharp : nil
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

    /// Piano writing: middle C and above on the treble staff, below middle C on the bass staff.
    static func clef(forPiano midi: Int) -> Clef {
        midi >= 60 ? .treble : .bass
    }
}
