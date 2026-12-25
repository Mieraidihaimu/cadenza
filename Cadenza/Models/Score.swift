import Foundation

enum Hand: String, CaseIterable, Codable, Sendable {
    case left
    case right

    var title: String {
        switch self {
        case .left: "Left"
        case .right: "Right"
        }
    }

    var spoken: String {
        switch self {
        case .left: "left hand"
        case .right: "right hand"
        }
    }
}

/// Which hand the learner plays. Cadenza plays the other one.
enum HandPractice: String, CaseIterable, Identifiable, Codable, Sendable {
    case both
    case left
    case right

    var id: String { rawValue }

    var title: String {
        switch self {
        case .both: "Both hands"
        case .left: "Left hand"
        case .right: "Right hand"
        }
    }

    func includes(_ note: ScoreNote) -> Bool {
        switch self {
        case .both: true
        case .left: note.hand == .left
        case .right: note.hand == .right
        }
    }
}

struct ScoreNote: Hashable, Codable, Sendable {
    var midi: Int
    /// Piano hand. Guitar notes have none.
    var hand: Hand? = nil
    /// Piano fingers are 1 (thumb) to 5. Guitar left-hand fingers are 1 to 4, and 0 is an open string.
    var finger: Int? = nil
    var durationBeats: Double
}

struct ScoreEvent: Identifiable, Hashable, Codable, Sendable {
    var id: Int
    var beat: Double
    var durationBeats: Double
    var parts: [ScoreNote]
    var guitar: [GuitarPosition]
    var label: String
    var hint: String

    var notes: [Int] { parts.map(\.midi) }
    var isRest: Bool { parts.isEmpty }
    var isChord: Bool { parts.count > 1 }
    var endBeat: Double { beat + durationBeats }

    func notes(for hand: Hand) -> [Int] {
        parts.filter { $0.hand == hand }.map(\.midi)
    }

    func finger(for midi: Int) -> Int? {
        parts.first { $0.midi == midi }?.finger
    }

    var handsSpoken: String {
        let left = notes(for: .left)
        let right = notes(for: .right)
        if !left.isEmpty && !right.isEmpty {
            return "left hand \(Pitch.spokenNames(of: left)), right hand \(Pitch.spokenNames(of: right))"
        }
        return Pitch.spokenNames(of: notes)
    }

    var spokenTarget: String {
        if isRest { return "rest" }
        if !guitar.isEmpty {
            return guitar.map(\.label).joined(separator: ", ")
        }
        if isChord {
            return "\(label): \(handsSpoken)"
        }
        return Pitch.spokenName(midi: notes[0])
    }

    /// The same moment with only the notes the learner plays.
    func playing(_ practice: HandPractice) -> ScoreEvent {
        let mine = parts.filter(practice.includes)
        guard mine.count != parts.count else { return self }
        var event = self
        event.parts = mine
        if mine.isEmpty {
            event.label = "Listen"
            event.hint = "Cadenza plays \(Pitch.names(of: notes))"
        } else {
            event.label = ChordNamer.label(for: mine.map(\.midi))
            event.hint = Pitch.names(of: mine.map(\.midi))
        }
        return event
    }
}

struct Piece: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var composer: String
    var instrument: Instrument
    var tempoBPM: Double
    var difficulty: String
    var summary: String
    /// Sharps are positive, flats negative.
    var keyFifths: Int = 0
    /// Nil when the stored rhythm does not fit the original metre, so no bar lines or time signature are shown.
    var beatsPerBar: Int? = 4
    /// Tells the learner how the stored rhythm differs from the original.
    var rhythmNote: String? = nil
    var events: [ScoreEvent]

    var durationBeats: Double {
        events.map(\.endBeat).max() ?? 0
    }

    var usesBothHands: Bool {
        let hands = Set(events.flatMap(\.parts).compactMap(\.hand))
        return hands.count == 2
    }

    var countInBeats: Int { beatsPerBar ?? 4 }
}

enum LessonKind: String, Codable, Sendable {
    case teach
    case tune
    case play
}

struct LessonStep: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var instruction: String
    var spoken: String
    var kind: LessonKind
    var pieceID: String?
    var targetMIDI: [Int]
    var guitar: [GuitarPosition]
    /// One entry per target note. See `ScoreBuilder.parts`.
    var fingering: String? = nil

    var targets: [ScoreNote] {
        ScoreBuilder.parts(targetMIDI, fingering: fingering, duration: 1)
    }
}

struct Lesson: Identifiable, Hashable, Sendable {
    var id: String
    var instrument: Instrument
    var title: String
    var summary: String
    var steps: [LessonStep]
}

enum ScoreBuilder {
    /// Fingering text gives one digit per note, lowest note first, with the left hand before the bar: "531|5".
    /// The bar also decides which hand plays each note, so hands may cross middle C.
    static func parts(_ midis: [Int], fingering: String?, duration: Double) -> [ScoreNote] {
        guard let fingering else {
            return midis.map { ScoreNote(midi: $0, durationBeats: duration) }
        }
        let halves = fingering.split(separator: "|", omittingEmptySubsequences: false)
        let left = halves.first.map { $0.compactMap(\.wholeNumberValue) } ?? []
        let right = halves.count > 1 ? halves[1].compactMap(\.wholeNumberValue) : []
        let fingers = left + right
        return midis.enumerated().map { index, midi in
            ScoreNote(
                midi: midi,
                hand: index < left.count ? .left : .right,
                finger: fingers.indices.contains(index) ? fingers[index] : nil,
                durationBeats: duration
            )
        }
    }

    /// Splits a space-separated line of fingerings, one entry per event.
    private static func fingeringList(_ text: String?) -> [String] {
        text?.split(whereSeparator: \.isWhitespace).map(String.init) ?? []
    }

    static func melody(
        _ midis: [Int?],
        beat: Double = 1,
        guitarMap: Bool = false,
        fingering: String? = nil
    ) -> [ScoreEvent] {
        let fingerings = fingeringList(fingering)
        return midis.enumerated().map { index, midi in
            let start = Double(index) * beat
            guard let midi else {
                return ScoreEvent(id: index, beat: start, durationBeats: beat, parts: [], guitar: [], label: "Rest", hint: "Rest")
            }
            let position = guitarMap ? GuitarString.closest(to: midi, maxFret: 14).map { [$0] } ?? [] : []
            let entry = fingerings.indices.contains(index) ? fingerings[index] : nil
            let parts = guitarMap
                ? [ScoreNote(midi: midi, finger: entry.flatMap(Int.init), durationBeats: beat)]
                : parts([midi], fingering: entry, duration: beat)
            return ScoreEvent(
                id: index,
                beat: start,
                durationBeats: beat,
                parts: parts,
                guitar: position,
                label: Pitch.name(midi: midi),
                hint: position.first?.label ?? Pitch.name(midi: midi)
            )
        }
    }

    static func chords(_ items: [(String, [Int], Double)], fingering: String) -> [ScoreEvent] {
        let fingerings = fingeringList(fingering)
        var events: [ScoreEvent] = []
        var cursor = 0.0
        for (index, item) in items.enumerated() {
            let parts = parts(item.1, fingering: fingerings.indices.contains(index) ? fingerings[index] : nil, duration: item.2)
            events.append(
                ScoreEvent(
                    id: index,
                    beat: cursor,
                    durationBeats: item.2,
                    parts: parts,
                    guitar: [],
                    label: item.0,
                    hint: handsHint(parts)
                )
            )
            cursor += item.2
        }
        return events
    }

    static func handsHint(_ parts: [ScoreNote]) -> String {
        let left = parts.filter { $0.hand == .left }.map(\.midi)
        let right = parts.filter { $0.hand == .right }.map(\.midi)
        if !left.isEmpty && !right.isEmpty {
            return "Left \(Pitch.names(of: left)) · Right \(Pitch.names(of: right))"
        }
        return Pitch.names(of: parts.map(\.midi))
    }

    static func guitarLine(_ positions: [(Int, Int, Double)], fingering: String) -> [ScoreEvent] {
        let fingerings = fingeringList(fingering)
        var events: [ScoreEvent] = []
        var cursor = 0.0
        for (index, item) in positions.enumerated() {
            let position = GuitarPosition(string: item.0, fret: item.1)
            let finger = fingerings.indices.contains(index) ? Int(fingerings[index]) : nil
            events.append(
                ScoreEvent(
                    id: index,
                    beat: cursor,
                    durationBeats: item.2,
                    parts: [ScoreNote(midi: position.midi, finger: finger, durationBeats: item.2)],
                    guitar: [position],
                    label: Pitch.name(midi: position.midi),
                    hint: position.label
                )
            )
            cursor += item.2
        }
        return events
    }
}
