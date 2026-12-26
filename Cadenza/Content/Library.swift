import Foundation

enum Library {
    static let pieces: [Piece] = guitarPieces + pianoPieces
    static let lessons: [Lesson] = guitarLessons + pianoLessons

    static func pieces(for instrument: Instrument) -> [Piece] {
        pieces.filter { $0.instrument == instrument }
    }

    static func lessons(for instrument: Instrument) -> [Lesson] {
        lessons.filter { $0.instrument == instrument }
    }

    static func piece(id: String) -> Piece? {
        pieces.first { $0.id == id }
    }

    // MARK: Guitar pieces

    static let guitarPieces: [Piece] = [
        Piece(
            id: "guitar-open-strings",
            title: "Open String Walk",
            composer: "Cadenza exercise",
            instrument: .guitar,
            tempoBPM: 72,
            difficulty: "Beginner",
            summary: "Play each open string from low E to high E, then back down.",
            events: ScoreBuilder.guitarLine([
                (6, 0, 1), (5, 0, 1), (4, 0, 1), (3, 0, 1), (2, 0, 1), (1, 0, 1),
                (2, 0, 1), (3, 0, 1), (4, 0, 1), (5, 0, 1), (6, 0, 1)
            ], fingering: """
                0 0 0 0 0 0 0 0 0 0 0
                """)
        ),
        Piece(
            id: "guitar-romance",
            title: "Romance",
            composer: "Anonymous, teaching arrangement",
            instrument: .guitar,
            tempoBPM: 76,
            difficulty: "Beginner",
            summary: "The well-known Spanish Romance melody, written as a single-line study.",
            keyFifths: 1,
            beatsPerBar: 3,
            events: ScoreBuilder.guitarLine([
                (2, 0, 1), (2, 0, 1), (2, 0, 1), (2, 1, 1), (2, 0, 1), (1, 0, 1),
                (1, 0, 1), (1, 0, 1), (1, 0, 1), (2, 0, 1), (1, 0, 1), (2, 4, 1),
                (2, 4, 1), (2, 4, 1), (2, 4, 1), (2, 5, 1), (2, 4, 1), (2, 2, 1),
                (2, 0, 1), (2, 0, 1), (2, 0, 1), (2, 1, 1), (2, 0, 1), (2, 0, 2)
            ], fingering: """
                0 0 0 1 0 0
                0 0 0 0 0 3
                3 3 3 4 3 1
                0 0 0 1 0 0
                """)
        ),
        Piece(
            id: "guitar-greensleeves",
            title: "Greensleeves",
            composer: "Traditional, teaching arrangement",
            instrument: .guitar,
            tempoBPM: 84,
            difficulty: "Beginner",
            summary: "A short classical guitar setting of the Greensleeves melody.",
            beatsPerBar: nil,
            rhythmNote: "The rhythm here is simplified to equal beats, so no bar lines are shown.",
            events: ScoreBuilder.melody(
                [69, 72, 74, 76, 77, 76, 74, 71, 67, 69, 71, 72, 69, 69, 68, 69, 71, 68, 64],
                guitarMap: true,
                fingering: """
                1 4 1 3 4 3 1 4 1 1
                3 4 1 1 1 2 4 1 0
                """
            )
        ),
        Piece(
            id: "guitar-lagrima",
            title: "Lágrima, opening",
            composer: "Francisco Tárrega, teaching arrangement",
            instrument: .guitar,
            tempoBPM: 66,
            difficulty: "Intermediate",
            summary: "The first phrases of Tárrega's Lágrima, reduced to the singing top line.",
            keyFifths: 1,
            beatsPerBar: nil,
            rhythmNote: "The rhythm here is simplified to equal beats, so no bar lines are shown.",
            events: ScoreBuilder.guitarLine([
                (2, 0, 1), (1, 0, 1), (2, 0, 1), (1, 0, 1),
                (2, 1, 1), (1, 0, 1), (2, 0, 1), (1, 0, 1),
                (2, 0, 1), (1, 3, 1), (2, 0, 1), (1, 2, 1),
                (2, 0, 1), (1, 0, 1), (2, 1, 1), (1, 0, 2)
            ], fingering: """
                0 0 0 0
                1 0 0 0
                0 3 0 2
                0 0 1 0
                """)
        ),
        Piece(
            id: "guitar-bourree",
            title: "Bourrée in E minor, opening",
            composer: "J. S. Bach, teaching arrangement",
            instrument: .guitar,
            tempoBPM: 92,
            difficulty: "Intermediate",
            summary: "The opening of Bach's Bourrée, arranged as a single line high on the first string.",
            keyFifths: 1,
            beatsPerBar: nil,
            rhythmNote: "The rhythm here is simplified to equal beats, so no bar lines are shown.",
            events: ScoreBuilder.melody(
                [71, 76, 75, 76, 78, 76, 74, 72, 71, 72, 74, 71, 67, 69, 71, 64],
                guitarMap: true,
                fingering: """
                1 2 1 2 4 2 4 2
                1 2 4 1 1 1 3 0
                """
            )
        )
    ] + PracticeRepertoire.guitar

    // MARK: Piano pieces

    static let pianoPieces: [Piece] = [
        Piece(
            id: "piano-five-finger",
            title: "Five-finger pattern",
            composer: "Cadenza exercise",
            instrument: .piano,
            tempoBPM: 72,
            difficulty: "Beginner",
            summary: "Right-hand C D E F G, then back down.",
            events: ScoreBuilder.melody([60, 62, 64, 65, 67, 65, 64, 62, 60], fingering: """
                |1 |2 |3 |4 |5 |4 |3 |2 |1
                """)
        ),
        Piece(
            id: "piano-first-chords",
            title: "C, F, and G chords",
            composer: "Cadenza exercise",
            instrument: .piano,
            tempoBPM: 60,
            difficulty: "Beginner",
            summary: "Hold each beginner chord until Cadenza hears it.",
            events: ScoreBuilder.chords([
                ("C", [60, 64, 67], 2),
                ("F", [53, 57, 60], 2),
                ("G", [55, 59, 62], 2),
                ("C", [60, 64, 67], 2)
            ], fingering: """
                |135 |135 |135 |135
                """)
        ),
        Piece(
            id: "piano-both-hands-fifths",
            title: "Both hands, five-finger pattern",
            composer: "Cadenza exercise",
            instrument: .piano,
            tempoBPM: 66,
            difficulty: "Beginner",
            summary: "Left hand on C3 and right hand on middle C, playing the same five-finger pattern together.",
            events: ScoreBuilder.chords([
                ("C", [48, 60], 1), ("D", [50, 62], 1), ("E", [52, 64], 1), ("F", [53, 65], 1), ("G", [55, 67], 1),
                ("F", [53, 65], 1), ("E", [52, 64], 1), ("D", [50, 62], 1), ("C", [48, 60], 1),
                ("C", [48, 60], 1), ("D", [50, 62], 1), ("E", [52, 64], 1), ("F", [53, 65], 1), ("G", [55, 67], 1),
                ("G", [55, 67], 1), ("F", [53, 65], 1), ("E", [52, 64], 1), ("D", [50, 62], 1), ("C", [48, 60], 2)
            ], fingering: """
                5|1 4|2 3|3 2|4 1|5 2|4 3|3 4|2 5|1
                5|1 4|2 3|3 2|4 1|5 1|5 2|4 3|3 4|2
                5|1
                """)
        ),
        Piece(
            id: "piano-contrary-motion",
            title: "Contrary motion",
            composer: "Cadenza exercise",
            instrument: .piano,
            tempoBPM: 60,
            difficulty: "Beginner",
            summary: "The hands start on middle C and move apart, then come back together.",
            events: ScoreBuilder.chords([
                ("C", [60], 1),
                ("Out", [59, 62], 1),
                ("Out", [57, 64], 1),
                ("Out", [55, 65], 1),
                ("Out", [53, 67], 1),
                ("Out", [52, 69], 1),
                ("Out", [50, 71], 1),
                ("Out", [48, 72], 1),
                ("Back", [50, 71], 1),
                ("Back", [52, 69], 1),
                ("Back", [53, 67], 1),
                ("Back", [55, 65], 1),
                ("Back", [57, 64], 1),
                ("Back", [59, 62], 1),
                ("C", [60], 2)
            ], fingering: """
                |1 2|2 3|3 1|1 2|2 3|3 4|4 5|5
                4|4 3|3 2|2 1|1 3|3 2|2 |1
                """)
        ),
        Piece(
            id: "piano-c-major-hands",
            title: "C major scale, hands together",
            composer: "Cadenza exercise",
            instrument: .piano,
            tempoBPM: 72,
            difficulty: "Beginner",
            summary: "Two octaves of C major, left hand one octave below the right, up and back down.",
            events: ScoreBuilder.chords([
                ("C", [48, 60], 1), ("D", [50, 62], 1), ("E", [52, 64], 1), ("F", [53, 65], 1),
                ("G", [55, 67], 1), ("A", [57, 69], 1), ("B", [59, 71], 1), ("C", [60, 72], 1),
                ("D", [62, 74], 1), ("E", [64, 76], 1), ("F", [65, 77], 1), ("G", [67, 79], 1),
                ("A", [69, 81], 1), ("B", [71, 83], 1), ("C", [72, 84], 1),
                ("B", [71, 83], 1), ("A", [69, 81], 1), ("G", [67, 79], 1), ("F", [65, 77], 1),
                ("E", [64, 76], 1), ("D", [62, 74], 1), ("C", [60, 72], 1), ("B", [59, 71], 1),
                ("A", [57, 69], 1), ("G", [55, 67], 1), ("F", [53, 65], 1), ("E", [52, 64], 1),
                ("D", [50, 62], 1), ("C", [48, 60], 2)
            ], fingering: """
                5|1 4|2 3|3 2|1 1|2 3|3 2|4 1|1
                4|2 3|3 2|1 1|2 3|3 2|4 1|5 2|4
                3|3 1|2 2|1 3|3 4|2 1|1 2|4 3|3
                1|2 2|1 3|3 4|2 5|1
                """)
        ),
        Piece(
            id: "piano-ode-to-joy",
            title: "Ode to Joy",
            composer: "Ludwig van Beethoven, teaching arrangement",
            instrument: .piano,
            tempoBPM: 88,
            difficulty: "Beginner",
            summary: "The Ninth Symphony theme with the right-hand melody and a left-hand bass on every note.",
            rhythmNote: "Dotted and shorter notes are simplified to equal beats.",
            events: ScoreBuilder.chords([
                ("E", [48, 64], 1), ("E", [48, 64], 1), ("F", [48, 65], 1), ("G", [48, 67], 1),
                ("G", [43, 67], 1), ("F", [43, 65], 1), ("E", [43, 64], 1), ("D", [43, 62], 1),
                ("C", [48, 60], 1), ("C", [48, 60], 1), ("D", [43, 62], 1), ("E", [43, 64], 1),
                ("E", [48, 64], 1), ("D", [43, 62], 1), ("D", [48, 62], 2),
                ("E", [48, 64], 1), ("E", [48, 64], 1), ("F", [48, 65], 1), ("G", [48, 67], 1),
                ("G", [43, 67], 1), ("F", [43, 65], 1), ("E", [43, 64], 1), ("D", [43, 62], 1),
                ("C", [48, 60], 1), ("C", [48, 60], 1), ("D", [43, 62], 1), ("E", [43, 64], 1),
                ("D", [43, 62], 1), ("C", [48, 60], 1), ("C", [48, 60], 2),
                ("D", [43, 62], 1), ("D", [43, 62], 1), ("E", [48, 64], 1), ("C", [48, 60], 1),
                ("D", [43, 62], 1), ("E", [48, 64], 1), ("F", [48, 65], 1), ("E", [48, 64], 1),
                ("C", [48, 60], 1), ("D", [43, 62], 1), ("E", [48, 64], 1), ("F", [48, 65], 1),
                ("E", [48, 64], 1), ("D", [43, 62], 1), ("C", [48, 60], 1), ("D", [43, 62], 1),
                ("G", [43, 55], 2)
            ], fingering: """
                2|3 2|3 2|4 2|5 5|5 5|4 5|3 5|2
                2|1 2|1 5|2 5|3 2|3 5|2 2|2 2|3
                2|3 2|4 2|5 5|5 5|4 5|3 5|2 2|1
                2|1 5|2 5|3 5|2 2|1 2|1 5|2 5|2
                2|3 2|1 5|2 2|3 2|4 2|3 2|1 5|2
                2|3 2|4 2|3 5|2 2|1 5|2 5|1
                """)
        ),
        Piece(
            id: "piano-ode-chords",
            title: "Ode to Joy, with chords",
            composer: "Ludwig van Beethoven, teaching arrangement",
            instrument: .piano,
            tempoBPM: 72,
            difficulty: "Beginner",
            summary: "Right-hand melody over left-hand chords, so both hands play on every step.",
            rhythmNote: "Dotted and shorter notes are simplified to equal beats.",
            events: ScoreBuilder.chords([
                ("C", [48, 52, 55, 64], 1), ("C", [48, 52, 55, 64], 1), ("C", [48, 52, 55, 65], 1), ("C", [48, 52, 55, 67], 1),
                ("G", [43, 47, 50, 67], 1), ("G", [43, 47, 50, 65], 1), ("G", [43, 47, 50, 64], 1), ("G", [43, 47, 50, 62], 1),
                ("C", [48, 52, 55, 60], 1), ("C", [48, 52, 55, 60], 1), ("G", [43, 47, 50, 62], 1), ("G", [43, 47, 50, 64], 1),
                ("C", [48, 52, 55, 64], 1), ("G", [43, 47, 50, 62], 1), ("C", [48, 52, 55, 62], 2),
                ("C", [48, 52, 55, 64], 1), ("C", [48, 52, 55, 64], 1), ("C", [48, 52, 55, 65], 1), ("C", [48, 52, 55, 67], 1),
                ("G", [43, 47, 50, 67], 1), ("G", [43, 47, 50, 65], 1), ("G", [43, 47, 50, 64], 1), ("G", [43, 47, 50, 62], 1),
                ("C", [48, 52, 55, 60], 1), ("C", [48, 52, 55, 60], 1), ("G", [43, 47, 50, 62], 1), ("G", [43, 47, 50, 64], 1),
                ("G", [43, 47, 50, 62], 1), ("C", [48, 52, 55, 60], 1), ("C", [48, 52, 55, 60], 2)
            ], fingering: """
                531|3 531|3 531|4 531|5 531|5 531|4 531|3 531|2
                531|1 531|1 531|2 531|3 531|3 531|2 531|2 531|3
                531|3 531|4 531|5 531|5 531|4 531|3 531|2 531|1
                531|1 531|2 531|3 531|2 531|1 531|1
                """)
        ),
        Piece(
            id: "piano-minuet-g",
            title: "Minuet in G",
            composer: "Christian Petzold, teaching arrangement",
            instrument: .piano,
            tempoBPM: 92,
            difficulty: "Beginner",
            summary: "The Minuet in G with the right-hand melody and a left-hand bass under each phrase.",
            keyFifths: 1,
            beatsPerBar: nil,
            rhythmNote: "The original is in 3/4. The rhythm here is simplified to equal beats, so no bar lines are shown.",
            events: ScoreBuilder.chords([
                ("D", [43, 74], 1), ("G", [47, 67], 1), ("A", [48, 69], 1), ("B", [50, 71], 1),
                ("C", [48, 72], 1), ("D", [47, 74], 1), ("G", [43, 67], 1), ("G", [43, 67], 1),
                ("E", [48, 76], 1), ("C", [48, 72], 1), ("D", [47, 74], 1), ("E", [48, 76], 1),
                ("F♯", [50, 78], 1), ("G", [43, 79], 1), ("G", [43, 67], 1), ("G", [43, 67], 1),
                ("C", [48, 72], 1), ("D", [50, 74], 1), ("C", [48, 72], 1), ("B", [47, 71], 1),
                ("A", [45, 69], 1), ("B", [47, 71], 1), ("A", [45, 69], 1), ("G", [43, 67], 1),
                ("F♯", [42, 66], 1), ("G", [43, 67], 1), ("A", [45, 69], 1), ("G", [43, 67], 1),
                ("F♯", [42, 66], 1), ("E", [40, 64], 1), ("D", [38, 62], 2),
                ("D", [43, 74], 1), ("G", [47, 67], 1), ("A", [48, 69], 1), ("B", [50, 71], 1),
                ("C", [48, 72], 1), ("D", [47, 74], 1), ("G", [43, 67], 1), ("G", [43, 67], 1)
            ], fingering: """
                5|5 3|1 2|2 1|3 2|4 3|5 5|1 5|1
                2|3 2|1 3|2 2|3 1|4 5|5 5|1 5|1
                2|4 1|5 2|4 3|3 4|2 3|3 1|2 2|1
                3|3 2|4 1|5 2|4 3|3 4|2 5|1 5|5
                3|1 2|2 1|3 2|4 3|5 5|1 5|1
                """)
        ),
        Piece(
            id: "piano-fur-elise",
            title: "Für Elise, opening",
            composer: "Ludwig van Beethoven, teaching arrangement",
            instrument: .piano,
            tempoBPM: 76,
            difficulty: "Intermediate",
            summary: "The opening of Für Elise with the right-hand neighbour notes and the left-hand A minor accompaniment.",
            beatsPerBar: nil,
            rhythmNote: "The original is in 3/8. The rhythm here is simplified to equal beats, so no bar lines are shown.",
            events: ScoreBuilder.chords([
                ("E", [45, 76], 1), ("D♯", [52, 75], 1), ("E", [57, 76], 1), ("D♯", [52, 75], 1),
                ("E", [45, 76], 1), ("B", [52, 71], 1), ("D", [57, 74], 1), ("C", [52, 72], 1),
                ("A", [45, 69], 2),
                ("C", [48, 60], 1), ("E", [52, 64], 1), ("A", [57, 69], 1), ("B", [52, 71], 2),
                ("E", [40, 64], 1), ("G♯", [52, 68], 1), ("B", [56, 71], 1), ("C", [52, 72], 2),
                ("E", [45, 76], 1), ("D♯", [52, 75], 1), ("E", [57, 76], 1), ("D♯", [52, 75], 1),
                ("E", [45, 76], 1), ("B", [52, 71], 1), ("D", [57, 74], 1), ("C", [52, 72], 1),
                ("A", [45, 69], 2),
                ("C", [48, 60], 1), ("E", [52, 64], 1), ("A", [57, 69], 1), ("B", [52, 71], 1),
                ("C", [48, 72], 1), ("B", [47, 71], 1), ("A", [45, 69], 2)
            ], fingering: """
                5|5 2|4 1|5 2|4 5|5 2|2 1|4 2|3
                5|1 4|1 2|2 1|4 2|5 5|1 1|2 2|4
                1|5 5|5 2|4 1|5 2|4 5|5 2|2 1|4
                2|3 5|1 4|1 2|2 1|3 2|4 3|5 4|4
                5|3
                """)
        ),
        Piece(
            id: "piano-prelude-c",
            title: "Prelude in C",
            composer: "J. S. Bach",
            instrument: .piano,
            tempoBPM: 60,
            difficulty: "Intermediate",
            summary: "The first eight bars of Bach's Prelude in C, with left-hand bass notes and right-hand broken chords.",
            rhythmNote: "Written in eighth notes. The original uses sixteenth notes, two of these bars to one of Bach's.",
            events: ScoreBuilder.melody([
                48, 52, 55, 60, 64, 55, 60, 64,
                48, 52, 55, 60, 64, 55, 60, 64,
                48, 50, 57, 62, 65, 57, 62, 65,
                48, 50, 57, 62, 65, 57, 62, 65,
                47, 50, 55, 62, 65, 55, 62, 65,
                47, 50, 55, 62, 65, 55, 62, 65,
                48, 52, 55, 60, 64, 55, 60, 64,
                48, 52, 55, 60, 64, 55, 60, 64,
                48, 52, 57, 60, 64, 57, 60, 64,
                48, 52, 57, 60, 64, 57, 60, 64,
                48, 50, 54, 57, 62, 54, 57, 62,
                48, 50, 54, 57, 62, 54, 57, 62
            ], beat: 0.5, fingering: """
                5| 3| |1 |2 |4 |1 |2 |4
                5| 3| |1 |2 |4 |1 |2 |4
                5| 4| |1 |2 |4 |1 |2 |4
                5| 4| |1 |2 |4 |1 |2 |4
                5| 3| |1 |3 |5 |1 |3 |5
                5| 3| |1 |3 |5 |1 |3 |5
                5| 3| |1 |2 |4 |1 |2 |4
                5| 3| |1 |2 |4 |1 |2 |4
                5| 3| |1 |3 |5 |1 |3 |5
                5| 3| |1 |3 |5 |1 |3 |5
                5| 4| |1 |2 |5 |1 |2 |5
                5| 4| |1 |2 |5 |1 |2 |5
                """)
        ),
        Piece(
            id: "piano-canon-d",
            title: "Canon in D",
            composer: "Johann Pachelbel, teaching arrangement",
            instrument: .piano,
            tempoBPM: 66,
            difficulty: "Beginner",
            summary: "The Canon in D melody in the right hand, with the repeating left-hand chords underneath.",
            keyFifths: 2,
            events: ScoreBuilder.chords([
                ("D", [50, 54, 57, 78], 1), ("D", [50, 54, 57, 76], 1),
                ("A", [45, 49, 52, 74], 1), ("A", [45, 49, 52, 73], 1),
                ("Bm", [47, 50, 54, 71], 1), ("Bm", [47, 50, 54, 69], 1),
                ("F♯m", [42, 45, 49, 71], 1), ("F♯m", [42, 45, 49, 73], 1),
                ("G", [43, 47, 50, 74], 1), ("G", [43, 47, 50, 73], 1),
                ("D", [50, 54, 57, 71], 1), ("D", [50, 54, 57, 69], 1),
                ("G", [43, 47, 50, 67], 1), ("G", [43, 47, 50, 69], 1),
                ("A", [45, 49, 52, 71], 1), ("A", [45, 49, 52, 73], 1),
                ("D", [50, 54, 57, 78], 1), ("D", [50, 54, 57, 76], 1),
                ("A", [45, 49, 52, 74], 1), ("A", [45, 49, 52, 73], 1),
                ("Bm", [47, 50, 54, 71], 1), ("Bm", [47, 50, 54, 69], 1),
                ("F♯m", [42, 45, 49, 71], 1), ("F♯m", [42, 45, 49, 73], 1),
                ("G", [43, 47, 50, 74], 1), ("D", [50, 54, 57, 69], 1),
                ("G", [43, 47, 50, 71], 1), ("A", [45, 49, 52, 73], 1),
                ("D", [50, 54, 57, 74], 2)
            ], fingering: """
                531|3 531|2 531|1 531|4 531|3 531|2 531|3 531|4
                531|5 531|4 531|3 531|2 531|1 531|2 531|1 531|2
                531|3 531|2 531|1 531|4 531|3 531|2 531|3 531|4
                531|5 531|2 531|3 531|4 531|5
                """)
        ),
        Piece(
            id: "piano-gymnopedie",
            title: "Gymnopédie No. 1",
            composer: "Erik Satie, teaching arrangement",
            instrument: .piano,
            tempoBPM: 58,
            difficulty: "Intermediate",
            summary: "A longer opening of Gymnopédie No. 1. The left hand holds the bass while the right hand plays the chords and the melody.",
            keyFifths: 2,
            beatsPerBar: nil,
            rhythmNote: "The original is in 3/4. The rhythm here is simplified, so no bar lines are shown.",
            events: ScoreBuilder.chords([
                ("G", [43, 59, 62, 66], 2), ("G", [43, 78], 1), ("G", [43, 76], 1),
                ("D", [38, 57, 61, 66], 2), ("D", [38, 74], 1), ("D", [38, 73], 1),
                ("G", [43, 59, 62, 66], 2), ("G", [43, 71], 1), ("G", [43, 69], 1),
                ("D", [38, 57, 61, 66], 2), ("D", [38, 74], 1), ("D", [38, 76], 1),
                ("G", [43, 59, 62, 66], 2), ("G", [43, 78], 1), ("G", [43, 81], 1),
                ("C", [36, 55, 59, 64], 2), ("C", [36, 79], 1), ("C", [36, 76], 1),
                ("G", [43, 59, 62, 66], 2), ("G", [43, 74], 1), ("G", [43, 71], 1),
                ("D", [38, 57, 61, 66], 2), ("D", [38, 69], 1), ("D", [38, 66], 2)
            ], fingering: """
                1|135 1|4 1|3 4|125 4|4 4|3
                1|135 1|4 1|3 4|125 4|3 4|4
                1|135 1|3 1|5 5|125 5|4 5|2
                1|135 1|4 1|2 4|125 4|4 4|2
                """)
        )
    ] + PracticeRepertoire.piano

    // MARK: Lessons

    static let guitarLessons: [Lesson] = [
        Lesson(
            id: "guitar-first-steps",
            instrument: .guitar,
            title: "First steps on guitar",
            summary: "Hold the guitar, name the strings, and play the first open notes.",
            steps: [
                LessonStep(
                    id: "g1",
                    title: "Sit and hold the guitar",
                    instruction: "Sit tall. Rest the guitar on your right leg if you play right-handed. The neck should slope slightly upward. Keep your left thumb behind the neck, not wrapped over the top.",
                    spoken: "Sit tall, rest the guitar on your leg, and keep your left thumb behind the neck.",
                    kind: .teach,
                    pieceID: nil,
                    targetMIDI: [],
                    guitar: []
                ),
                LessonStep(
                    id: "g2",
                    title: "Name the six strings",
                    instruction: "From the thickest string to the thinnest, the open strings are E A D G B E. The thick low E is string 6. The thin high E is string 1.",
                    spoken: "From thick to thin, the strings are low E, A, D, G, B, and high E.",
                    kind: .teach,
                    pieceID: nil,
                    targetMIDI: [40, 45, 50, 55, 59, 64],
                    guitar: []
                ),
                LessonStep(
                    id: "g3",
                    title: "Tune before you play",
                    instruction: "Open the tuner and play one string at a time. If the needle is sharp, loosen the peg. If it is flat, tighten the peg. Tune low E first, then A, D, G, B, and high E.",
                    spoken: "Open the tuner and play one string at a time. Start with low E.",
                    kind: .tune,
                    pieceID: nil,
                    targetMIDI: [],
                    guitar: []
                ),
                LessonStep(
                    id: "g4",
                    title: "Play the open strings",
                    instruction: "Pluck each open string slowly and listen. Then play the Open String Walk in follow mode. Cadenza waits until it hears the right pitch.",
                    spoken: "Play each open string, from low E to high E.",
                    kind: .play,
                    pieceID: "guitar-open-strings",
                    targetMIDI: [],
                    guitar: []
                )
            ]
        ),
        Lesson(
            id: "guitar-classical-melodies",
            instrument: .guitar,
            title: "Classical guitar melodies",
            summary: "Move from open strings into Romance, Greensleeves, and a Bach bourrée.",
            steps: [
                LessonStep(
                    id: "g5",
                    title: "Frets and fingers",
                    instruction: "Count frets from the nut. Fret 1 is the first space. Your index finger is 1 and your little finger is 4. Low on the neck, use finger 1 for fret 1, finger 2 for fret 2, and so on. The number in each fret mark shows which finger to use, and 0 is an open string. Press just behind the fret wire, not on top of it.",
                    spoken: "Press just behind the fret, and use one finger for each fret.",
                    kind: .teach,
                    pieceID: nil,
                    targetMIDI: [],
                    guitar: [GuitarPosition(string: 2, fret: 1)]
                ),
                LessonStep(
                    id: "g6",
                    title: "Romance",
                    instruction: "Play the Romance melody on the B and high E strings. In slow mode, wait for Cadenza to accept each note. In play mode, it listens while you keep going.",
                    spoken: "Let's play Romance. Watch the fret marks and listen for each note.",
                    kind: .play,
                    pieceID: "guitar-romance",
                    targetMIDI: [],
                    guitar: []
                ),
                LessonStep(
                    id: "g7",
                    title: "Greensleeves",
                    instruction: "Greensleeves uses more of the neck. Follow the highlighted frets. If a note is wrong, Cadenza can continue or stop and take you back to the previous note.",
                    spoken: "Now Greensleeves. If a note is wrong, we can stop and go back.",
                    kind: .play,
                    pieceID: "guitar-greensleeves",
                    targetMIDI: [],
                    guitar: []
                ),
                LessonStep(
                    id: "g8",
                    title: "Bach Bourrée",
                    instruction: "This opening line from Bach's Bourrée is a clean study in even notes. Keep the tempo modest until every pitch is reliable.",
                    spoken: "Play the Bach Bourrée slowly and keep every note even.",
                    kind: .play,
                    pieceID: "guitar-bourree",
                    targetMIDI: [],
                    guitar: []
                )
            ]
        )
    ]

    static let pianoLessons: [Lesson] = [
        Lesson(
            id: "piano-first-steps",
            instrument: .piano,
            title: "First steps on piano",
            summary: "Find middle C, play a five-finger pattern, learn the first chords, then play with both hands.",
            steps: [
                LessonStep(
                    id: "p1",
                    title: "Find middle C",
                    instruction: "Sit at the centre of the keyboard. Middle C is the C nearest the lock or brand name. Place your right thumb on middle C. Fingers 2, 3, 4, and 5 sit on D, E, F, and G.",
                    spoken: "Find middle C and place your right thumb on it.",
                    kind: .teach,
                    pieceID: nil,
                    targetMIDI: [60],
                    guitar: [],
                    fingering: "|1"
                ),
                LessonStep(
                    id: "p2",
                    title: "Five-finger pattern",
                    instruction: "Play C D E F G, then come back G F E D C. Use one finger for each key. The number on a key is the finger to use: 1 is the thumb and 5 is the little finger. Keep the wrist quiet.",
                    spoken: "Play C, D, E, F, G, and then come back down.",
                    kind: .play,
                    pieceID: "piano-five-finger",
                    targetMIDI: [60, 62, 64, 65, 67],
                    guitar: [],
                    fingering: "|12345"
                ),
                LessonStep(
                    id: "p3",
                    title: "C, F, and G chords",
                    instruction: "A chord is several notes together. C major is C E G. F major is F A C. G major is G B D. In slow mode, Cadenza waits until it hears the chord.",
                    spoken: "Play a C major chord: C, E, and G together.",
                    kind: .play,
                    pieceID: "piano-first-chords",
                    targetMIDI: [60, 64, 67],
                    guitar: [],
                    fingering: "|135"
                ),
                LessonStep(
                    id: "p3b",
                    title: "Both hands together",
                    instruction: "Place your left little finger on C3, so your left thumb rests on G3, and your right thumb on middle C. Play the five-finger pattern with both hands at the same time. The full keyboard shows every octave, so scroll if you need a lower or higher key.",
                    spoken: "Now both hands together. Left little finger on C3, right thumb on middle C.",
                    kind: .play,
                    pieceID: "piano-both-hands-fifths",
                    targetMIDI: [48, 60],
                    guitar: [],
                    fingering: "5|1"
                )
            ]
        ),
        Lesson(
            id: "piano-classical-pieces",
            instrument: .piano,
            title: "Classical piano pieces",
            summary: "Play both hands in Ode to Joy, the Minuet in G, Für Elise, Bach's Prelude, Canon in D, and Gymnopédie No. 1.",
            steps: [
                LessonStep(
                    id: "p4",
                    title: "Ode to Joy",
                    instruction: "Play the right-hand melody with a left-hand bass note under each step. Start in slow mode. When both hands feel steady, switch to normal mode. Cadenza listens and tells you if a note is wrong.",
                    spoken: "Let's play Ode to Joy with both hands. Start slowly.",
                    kind: .play,
                    pieceID: "piano-ode-to-joy",
                    targetMIDI: [],
                    guitar: []
                ),
                LessonStep(
                    id: "p5",
                    title: "Follow the chords",
                    instruction: "Open Ode to Joy with chords, or Canon in D. The left hand holds the chord while the right hand plays the next melody note. Slow mode waits for both hands. If a chord is wrong, you can continue, or stop and restart from the previous chord.",
                    spoken: "Play the left-hand chord with the right-hand note. If it is wrong, we can go back.",
                    kind: .play,
                    pieceID: "piano-ode-chords",
                    targetMIDI: [],
                    guitar: []
                ),
                LessonStep(
                    id: "p6",
                    title: "Für Elise",
                    instruction: "The right hand alternates E and D sharp while the left hand plays the A minor accompaniment. Keep the neighbour notes light, and use slow mode until both hands are even.",
                    spoken: "Für Elise begins with E and D sharp in the right hand, and A in the left.",
                    kind: .play,
                    pieceID: "piano-fur-elise",
                    targetMIDI: [],
                    guitar: []
                ),
                LessonStep(
                    id: "p7",
                    title: "Bach Prelude in C",
                    instruction: "Each bar starts in the left hand and continues in the right. Play the broken chords evenly across both hands, without rushing the top of the pattern.",
                    spoken: "Play Bach's Prelude in C with both hands, as even broken chords.",
                    kind: .play,
                    pieceID: "piano-prelude-c",
                    targetMIDI: [],
                    guitar: []
                )
            ]
        )
    ]
}
