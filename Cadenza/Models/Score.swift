import Foundation

struct ScoreEvent: Identifiable, Hashable, Codable, Sendable {
    var id: Int
    var beat: Double
    var durationBeats: Double
    var notes: [Int]
    var guitar: [GuitarPosition]
    var label: String
    var hint: String

    var isRest: Bool { notes.isEmpty }
    var isChord: Bool { notes.count > 1 }

    var handsSpoken: String {
        let left = notes.filter { $0 < 60 }
        let right = notes.filter { $0 >= 60 }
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
}

struct Piece: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var composer: String
    var instrument: Instrument
    var tempoBPM: Double
    var difficulty: String
    var summary: String
    var events: [ScoreEvent]

    var durationBeats: Double {
        events.map { $0.beat + $0.durationBeats }.max() ?? 0
    }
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
}

struct Lesson: Identifiable, Hashable, Sendable {
    var id: String
    var instrument: Instrument
    var title: String
    var summary: String
    var steps: [LessonStep]
}

enum ScoreBuilder {
    static func melody(
        _ midis: [Int?],
        beat: Double = 1,
        guitarMap: Bool = false
    ) -> [ScoreEvent] {
        var events: [ScoreEvent] = []
        var cursor = 0.0
        for (index, midi) in midis.enumerated() {
            if let midi {
                let position = guitarMap ? GuitarString.closest(to: midi).map { [$0] } ?? [] : []
                events.append(
                    ScoreEvent(
                        id: index,
                        beat: cursor,
                        durationBeats: beat,
                        notes: [midi],
                        guitar: position,
                        label: Pitch.name(midi: midi),
                        hint: position.first?.label ?? Pitch.name(midi: midi)
                    )
                )
            } else {
                events.append(
                    ScoreEvent(
                        id: index,
                        beat: cursor,
                        durationBeats: beat,
                        notes: [],
                        guitar: [],
                        label: "Rest",
                        hint: "Rest"
                    )
                )
            }
            cursor += beat
        }
        return events
    }

    static func chords(_ items: [(String, [Int], Double)]) -> [ScoreEvent] {
        var events: [ScoreEvent] = []
        var cursor = 0.0
        for (index, item) in items.enumerated() {
            events.append(
                ScoreEvent(
                    id: index,
                    beat: cursor,
                    durationBeats: item.2,
                    notes: item.1,
                    guitar: [],
                    label: item.0,
                    hint: Self.handsHint(item.1)
                )
            )
            cursor += item.2
        }
        return events
    }

    static func handsHint(_ notes: [Int]) -> String {
        let left = notes.filter { $0 < 60 }
        let right = notes.filter { $0 >= 60 }
        if !left.isEmpty && !right.isEmpty {
            return "Left \(Pitch.names(of: left)) · Right \(Pitch.names(of: right))"
        }
        return Pitch.names(of: notes)
    }

    static func guitarLine(_ positions: [(Int, Int, Double)]) -> [ScoreEvent] {
        var events: [ScoreEvent] = []
        var cursor = 0.0
        for (index, item) in positions.enumerated() {
            let position = GuitarPosition(string: item.0, fret: item.1)
            events.append(
                ScoreEvent(
                    id: index,
                    beat: cursor,
                    durationBeats: item.2,
                    notes: [position.midi],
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
