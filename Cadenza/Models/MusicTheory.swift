import Foundation

enum Instrument: String, CaseIterable, Identifiable, Codable, Sendable {
    case guitar
    case piano

    var id: String { rawValue }

    var title: String {
        switch self {
        case .guitar: "Guitar"
        case .piano: "Piano"
        }
    }

    var symbol: String {
        switch self {
        case .guitar: "guitars"
        case .piano: "pianokeys"
        }
    }
}

enum PianoKeyboard {
    /// Standard 88-key piano: A0 through C8.
    static let lowestMIDI = 21
    static let highestMIDI = 108
    static let keyCount = highestMIDI - lowestMIDI + 1
}

enum Pitch {
    static let names = ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"]
    static let spokenNames = ["C", "C sharp", "D", "D sharp", "E", "F", "F sharp", "G", "G sharp", "A", "A sharp", "B"]

    static func frequency(midi: Int, a4: Double = 440) -> Double {
        a4 * pow(2.0, Double(midi - 69) / 12.0)
    }

    static func midi(frequency: Double, a4: Double = 440) -> Double {
        69 + 12 * log2(frequency / a4)
    }

    static func nearestMIDI(frequency: Double, a4: Double = 440) -> Int {
        Int(midi(frequency: frequency, a4: a4).rounded())
    }

    static func cents(frequency: Double, midi: Int, a4: Double = 440) -> Double {
        1200 * log2(frequency / Self.frequency(midi: midi, a4: a4))
    }

    static func name(midi: Int) -> String {
        let pc = ((midi % 12) + 12) % 12
        let octave = midi / 12 - 1
        return "\(names[pc])\(octave)"
    }

    static func spokenName(midi: Int) -> String {
        let pc = ((midi % 12) + 12) % 12
        let octave = midi / 12 - 1
        return "\(spokenNames[pc]) \(octave)"
    }

    static func pitchClass(_ midi: Int) -> Int {
        ((midi % 12) + 12) % 12
    }

    static func names(of midis: [Int]) -> String {
        midis.map(name(midi:)).joined(separator: " ")
    }

    static func spokenNames(of midis: [Int]) -> String {
        midis.map(spokenName(midi:)).joined(separator: ", ")
    }
}

enum GuitarString: Int, CaseIterable, Identifiable, Codable, Sendable {
    case highE = 1
    case b = 2
    case g = 3
    case d = 4
    case a = 5
    case lowE = 6

    var id: Int { rawValue }

    var openMIDI: Int {
        switch self {
        case .lowE: 40
        case .a: 45
        case .d: 50
        case .g: 55
        case .b: 59
        case .highE: 64
        }
    }

    var label: String {
        switch self {
        case .lowE: "E"
        case .a: "A"
        case .d: "D"
        case .g: "G"
        case .b: "B"
        case .highE: "e"
        }
    }

    var spokenName: String {
        switch self {
        case .lowE: "low E"
        case .a: "A"
        case .d: "D"
        case .g: "G"
        case .b: "B"
        case .highE: "high E"
        }
    }

    func midi(fret: Int) -> Int {
        openMIDI + fret
    }

    static func closest(to midi: Int, maxFret: Int = 12) -> GuitarPosition? {
        var best: GuitarPosition?
        var bestScore = Int.max
        for string in GuitarString.allCases {
            let fret = midi - string.openMIDI
            guard (0...maxFret).contains(fret) else { continue }
            let score = fret + (string == .highE || string == .b ? 0 : 1)
            if score < bestScore {
                bestScore = score
                best = GuitarPosition(string: string.rawValue, fret: fret)
            }
        }
        return best
    }
}

struct GuitarPosition: Hashable, Codable, Sendable {
    var string: Int
    var fret: Int

    var midi: Int {
        (GuitarString(rawValue: string) ?? .highE).midi(fret: fret)
    }

    var label: String {
        let name = GuitarString(rawValue: string)?.label ?? "?"
        return fret == 0 ? "\(name) open" : "\(name) fret \(fret)"
    }
}

enum ChordNamer {
    static func label(for midis: [Int]) -> String {
        let unique = Array(Set(midis)).sorted()
        guard !unique.isEmpty else { return "Rest" }
        if unique.count == 1 { return Pitch.name(midi: unique[0]) }

        let classes = Set(unique.map(Pitch.pitchClass))
        let bass = unique[0]
        let bassPC = Pitch.pitchClass(bass)
        let templates: [(String, Set<Int>)] = [
            ("", [0, 4, 7]),
            ("m", [0, 3, 7]),
            ("7", [0, 4, 7, 10]),
            ("maj7", [0, 4, 7, 11]),
            ("m7", [0, 3, 7, 10]),
            ("dim", [0, 3, 6]),
            ("sus4", [0, 5, 7]),
            ("5", [0, 7])
        ]
        for root in 0..<12 {
            let shifted = Set(classes.map { ($0 - root + 12) % 12 })
            for (suffix, intervals) in templates where shifted == intervals {
                let rootName = Pitch.names[root]
                if root == bassPC {
                    return rootName + suffix
                }
                return "\(rootName)\(suffix)/\(Pitch.names[bassPC])"
            }
        }
        return Pitch.names(of: unique)
    }
}
