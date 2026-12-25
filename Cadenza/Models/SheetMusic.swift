import Foundation

/// Notes one hand strikes together on one staff. They share a stem.
struct SheetChord: Identifiable, Equatable, Sendable {
    struct Head: Equatable, Sendable {
        var midi: Int
        var step: Int
        var accidental: Accidental?
    }

    var id: String
    var eventID: Int
    var beat: Double
    var value: NoteValue
    var clef: Clef
    var hand: Hand?
    var heads: [Head]
    /// The note carries on past a bar line, or needs two printed values.
    var tiesToNext: Bool
    /// The next printed part of the tied note.
    var nextBeat: Double
}

struct SheetRest: Equatable, Sendable {
    var beat: Double
    var value: NoteValue
    var clef: Clef
}

/// A piece laid out in beats, ready to draw.
struct SheetMusic: Equatable, Sendable {
    var chords: [SheetChord] = []
    var rests: [SheetRest] = []
    var barLines: [Double] = []
    var clefs: [Clef]
    var keyFifths: Int
    var beatsPerBar: Int?
    /// Guitar music is written an octave above its sound.
    var soundsOctaveLower: Bool
    var durationBeats: Double

    init(piece: Piece) {
        let isPiano = piece.instrument == .piano
        keyFifths = piece.keyFifths
        beatsPerBar = piece.beatsPerBar
        soundsOctaveLower = !isPiano
        durationBeats = piece.durationBeats
        clefs = isPiano && piece.usesBothHands ? [.treble, .bass] : [.treble]

        if let beatsPerBar {
            barLines = Array(stride(from: Double(beatsPerBar), through: durationBeats, by: Double(beatsPerBar)))
        }

        var trackers: [Clef: AccidentalTracker] = [:]
        var bar = -1
        for event in piece.events {
            // Without bar lines nothing cancels a mark, so every note shows its own.
            let eventBar = beatsPerBar.map { Int((event.beat + 0.001) / Double($0)) } ?? event.id
            if eventBar != bar {
                bar = eventBar
                trackers = [.treble: AccidentalTracker(keyFifths: keyFifths), .bass: AccidentalTracker(keyFifths: keyFifths)]
            }
            layOut(event, isPiano: isPiano, trackers: &trackers)
        }
        if clefs.count == 2 {
            addRests(for: .right, clef: .treble, events: piece.events)
            addRests(for: .left, clef: .bass, events: piece.events)
        }
    }

    private struct Voice: Hashable {
        var clef: Clef
        var hand: Hand?
        var duration: Double
    }

    private mutating func layOut(_ event: ScoreEvent, isPiano: Bool, trackers: inout [Clef: AccidentalTracker]) {
        var voices: [(Voice, [Int])] = []
        for note in event.parts {
            let clef = isPiano && clefs.count == 2 ? StaffLayout.clef(forPiano: note.midi, hand: note.hand) : .treble
            let voice = Voice(clef: clef, hand: note.hand, duration: note.durationBeats)
            if let index = voices.firstIndex(where: { $0.0 == voice }) {
                voices[index].1.append(note.midi)
            } else {
                voices.append((voice, [note.midi]))
            }
        }
        for (voice, midis) in voices {
            let heads = midis.sorted().map { midi in
                let written = WrittenPitch(midi: soundsOctaveLower ? midi + 12 : midi, keyFifths: keyFifths)
                return SheetChord.Head(
                    midi: midi,
                    step: written.staffStep(clef: voice.clef),
                    accidental: trackers[voice.clef]?.mark(for: written)
                )
            }
            let segments = NoteValue.split(from: event.beat, beats: voice.duration, beatsPerBar: beatsPerBar)
            for (index, segment) in segments.enumerated() {
                let isLast = index == segments.count - 1
                chords.append(
                    SheetChord(
                        id: "\(event.id)-\(voice.clef.rawValue)-\(voice.hand?.rawValue ?? "")-\(index)",
                        eventID: event.id,
                        beat: segment.start,
                        value: segment.value,
                        clef: voice.clef,
                        hand: voice.hand,
                        heads: index == 0 ? heads : heads.map { SheetChord.Head(midi: $0.midi, step: $0.step, accidental: nil) },
                        tiesToNext: !isLast,
                        nextBeat: isLast ? segment.start : segments[index + 1].start
                    )
                )
            }
        }
    }

    private mutating func addRests(for hand: Hand, clef: Clef, events: [ScoreEvent]) {
        var cursor = 0.0
        func gap(until beat: Double) -> [SheetRest] {
            guard beat > cursor + 0.001 else { return [] }
            return NoteValue.split(from: cursor, beats: beat - cursor, beatsPerBar: beatsPerBar)
                .map { SheetRest(beat: $0.start, value: $0.value, clef: clef) }
        }
        for event in events {
            let notes = event.parts.filter { $0.hand == hand }
            guard !notes.isEmpty else { continue }
            rests += gap(until: event.beat)
            cursor = max(cursor, event.beat + (notes.map(\.durationBeats).max() ?? 0))
        }
        rests += gap(until: durationBeats)
    }
}
