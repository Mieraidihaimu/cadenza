enum PracticeRepertoire {
    static let guitar: [Piece] = [
        Piece(
            id: "guitar-window-waltz",
            title: "Window Waltz",
            composer: "Cadenza original",
            instrument: .guitar,
            tempoBPM: 66,
            difficulty: "Beginner",
            summary: "A waltz on the three treble strings. Stay in first position and let the last note of each phrase ring for three beats.",
            keyFifths: 1,
            beatsPerBar: 3,
            events: ScoreBuilder.guitarLine([
                (3, 0, 1), (2, 0, 1), (2, 3, 1),
                (1, 0, 1), (2, 3, 2),
                (2, 1, 1), (2, 0, 1), (3, 2, 1),
                (2, 3, 3),
                (1, 3, 1), (1, 2, 1), (1, 0, 1),
                (2, 1, 1), (1, 0, 1), (1, 3, 1),
                (2, 3, 1), (1, 2, 1), (3, 2, 1),
                (3, 0, 3)
            ], fingering: """
                0 0 3
                0 3
                1 0 2
                3
                3 2 0
                1 0 3
                3 2 2
                0
                """)
        ),
        Piece(
            id: "guitar-pebble-path",
            title: "Pebble Path",
            composer: "Cadenza original",
            instrument: .guitar,
            tempoBPM: 64,
            difficulty: "Beginner",
            summary: "Follow a first-position melody in A minor. Count both eighth notes in bar five inside a single beat.",
            events: ScoreBuilder.guitarLine([
                (3, 2, 1), (2, 1, 1), (2, 0, 1), (4, 2, 1),
                (4, 2, 1), (3, 0, 1), (3, 2, 2),
                (2, 1, 1), (1, 0, 1), (2, 3, 1), (2, 1, 1),
                (2, 0, 2), (4, 2, 2),
                (3, 2, 1), (2, 1, 1), (2, 0, 0.5), (2, 1, 0.5), (2, 3, 1),
                (1, 0, 1), (2, 3, 1), (2, 1, 2),
                (2, 0, 1), (3, 0, 1), (2, 0, 1), (4, 2, 1),
                (3, 2, 4)
            ], fingering: """
                2 1 0 2
                2 0 2
                1 0 3 1
                0 2
                2 1 0 1 3
                0 3 1
                0 0 0 2
                2
                """)
        ),
        Piece(
            id: "guitar-copper-strings",
            title: "Copper Strings",
            composer: "Cadenza original",
            instrument: .guitar,
            tempoBPM: 76,
            difficulty: "Intermediate",
            summary: "Pick one string at a time through E minor, C, G, and B7. Use the thumb for strings four to six and keep the eighth notes even.",
            keyFifths: 1,
            events: ScoreBuilder.guitarLine([
                (6, 0, 0.5), (3, 0, 0.5), (2, 0, 0.5), (1, 0, 0.5), (5, 2, 0.5), (2, 0, 0.5), (1, 0, 0.5), (3, 0, 0.5),
                (5, 3, 0.5), (3, 0, 0.5), (2, 1, 0.5), (1, 0, 0.5), (4, 2, 0.5), (2, 1, 0.5), (1, 0, 0.5), (2, 1, 0.5),
                (6, 3, 0.5), (3, 0, 0.5), (2, 0, 0.5), (1, 3, 0.5), (4, 0, 0.5), (2, 0, 0.5), (1, 3, 0.5), (3, 0, 0.5),
                (5, 2, 0.5), (3, 2, 0.5), (2, 0, 0.5), (1, 2, 0.5), (4, 1, 0.5), (2, 0, 0.5), (1, 2, 0.5), (3, 2, 0.5),
                (6, 0, 0.5), (4, 2, 0.5), (3, 0, 0.5), (2, 0, 0.5), (1, 3, 0.5), (1, 0, 0.5), (2, 0, 0.5), (3, 0, 0.5),
                (5, 3, 0.5), (4, 2, 0.5), (3, 0, 0.5), (2, 1, 0.5), (1, 0, 0.5), (2, 1, 0.5), (3, 0, 0.5), (4, 2, 0.5),
                (5, 2, 0.5), (4, 1, 0.5), (3, 2, 0.5), (2, 0, 0.5), (1, 2, 0.5), (3, 2, 0.5), (4, 1, 0.5), (5, 2, 0.5),
                (6, 0, 0.5), (3, 0, 0.5), (2, 0, 0.5), (1, 0, 0.5), (4, 2, 2)
            ], fingering: """
                0 0 0 0 2 0 0 0
                3 0 1 0 2 1 0 1
                2 0 0 4 0 0 4 0
                2 3 0 4 1 0 4 3
                0 2 0 0 4 0 0 0
                3 2 0 1 0 1 0 2
                2 1 3 0 4 3 1 2
                0 0 0 0 2
                """)
        ),
        Piece(
            id: "guitar-hilltop-air",
            title: "Hilltop Air",
            composer: "Cadenza original",
            instrument: .guitar,
            tempoBPM: 72,
            difficulty: "Intermediate",
            summary: "Shift to fifth position in bar three, then return to first position for the cadence in D major.",
            keyFifths: 2,
            beatsPerBar: 3,
            events: ScoreBuilder.guitarLine([
                (2, 3, 1), (1, 2, 0.5), (1, 3, 0.5), (1, 2, 1),
                (1, 0, 1), (2, 3, 1), (2, 0, 1),
                (1, 5, 1), (1, 7, 0.5), (1, 5, 0.5), (2, 7, 1),
                (2, 5, 1), (2, 7, 0.5), (2, 8, 0.5), (1, 5, 1),
                (1, 7, 1), (1, 5, 0.5), (2, 8, 0.5), (2, 7, 1),
                (2, 5, 1), (2, 7, 1), (2, 5, 1),
                (2, 2, 1), (3, 2, 1), (1, 0, 1),
                (2, 3, 3)
            ], fingering: """
                3 2 3 2
                0 3 0
                1 3 1 3
                1 3 4 1
                3 1 4 3
                1 3 1
                2 2 0
                3
                """)
        )
    ]

    static let piano: [Piece] = [
        Piece(
            id: "piano-paper-boats",
            title: "Paper Boats",
            composer: "Cadenza original",
            instrument: .piano,
            tempoBPM: 66,
            difficulty: "Beginner",
            summary: "A right-hand melody in three. Start with your thumb on middle C and keep your hand over the same five keys.",
            beatsPerBar: 3,
            events: ScoreBuilder.chords([
                ("E", [64], 1), ("G", [67], 1), ("F", [65], 1),
                ("D", [62], 1), ("E", [64], 2),
                ("C", [60], 1), ("E", [64], 1), ("G", [67], 1),
                ("F", [65], 1), ("D", [62], 2),
                ("E", [64], 1), ("G", [67], 1), ("E", [64], 1),
                ("D", [62], 1), ("F", [65], 1), ("G", [67], 1),
                ("E", [64], 1), ("F", [65], 1), ("D", [62], 1),
                ("C", [60], 3)
            ], fingering: """
                |3 |5 |4
                |2 |3
                |1 |3 |5
                |4 |2
                |3 |5 |3
                |2 |4 |5
                |3 |4 |2
                |1
                """)
        ),
        Piece(
            id: "piano-morning-post",
            title: "Morning Post",
            composer: "Cadenza original",
            instrument: .piano,
            tempoBPM: 68,
            difficulty: "Beginner",
            summary: "Play one bass note on the first beat of each bar and carry the tune with your right hand.",
            keyFifths: 1,
            events: ScoreBuilder.chords([
                ("G", [55, 71], 1), ("D", [74], 1), ("C", [72], 1), ("B", [71], 1),
                ("Em", [52, 69], 1), ("G", [67], 1), ("B", [71], 2),
                ("C", [48, 72], 2), ("B", [71], 1), ("G", [67], 1),
                ("D", [50, 69], 2), ("D", [74], 2),
                ("G", [55, 71], 1), ("D", [74], 1), ("C", [72], 1), ("B", [71], 1),
                ("Em", [52, 69], 2), ("B", [71], 1), ("D", [74], 1),
                ("D", [50, 72], 1), ("A", [69], 1), ("G", [67], 1), ("A", [69], 1),
                ("G", [55, 67], 4)
            ], fingering: """
                1|3 |5 |4 |3
                3|2 |1 |3
                5|4 |3 |1
                4|2 |5
                1|3 |5 |4 |3
                3|2 |3 |5
                4|4 |2 |1 |2
                1|1
                """)
        ),
        Piece(
            id: "piano-evening-lantern",
            title: "Evening Lantern",
            composer: "Cadenza original",
            instrument: .piano,
            tempoBPM: 72,
            difficulty: "Intermediate",
            summary: "An A minor waltz. Move the left hand from a bass note to a two-note chord while keeping the right-hand melody even.",
            beatsPerBar: 3,
            events: ScoreBuilder.chords([
                ("Am", [45, 76], 1), ("Am", [48, 52, 72], 1), ("B", [71], 1),
                ("Am", [45, 69], 1), ("Am", [48, 52, 72], 1), ("C–E", [48, 52], 1),
                ("Dm", [50, 74], 1), ("Dm", [53, 57, 72], 1), ("A", [69], 1),
                ("E", [52, 71], 1), ("E7", [56, 59, 74], 1), ("B", [71], 1),
                ("C", [48, 72], 1), ("C", [52, 55, 76], 1), ("D", [74], 1),
                ("Dm", [50, 74], 1), ("Dm", [53, 57, 72], 1), ("A", [69], 1),
                ("E", [52, 71], 1), ("E", [56, 59, 76], 1), ("B", [71], 1),
                ("Am", [45, 48, 52, 69], 3)
            ], fingering: """
                5|5 31|3 |2
                5|1 31|3 31|
                4|4 31|3 |1
                5|2 31|4 |2
                5|3 31|5 |4
                4|4 31|3 |1
                5|2 31|5 |2
                531|1
                """)
        ),
        Piece(
            id: "piano-river-glass",
            title: "River Glass",
            composer: "Cadenza original",
            instrument: .piano,
            tempoBPM: 76,
            difficulty: "Intermediate",
            summary: "Fit a D major melody around left-hand broken chords. Practise each hand separately before putting the offbeat notes together.",
            keyFifths: 2,
            events: ScoreBuilder.chords([
                ("D", [50, 66], 1), ("F♯", [54], 0.5), ("A", [57, 69], 0.5), ("F♯", [66], 1), ("E", [54, 64], 0.5), ("D", [57, 62], 0.5),
                ("Bm", [47, 66], 1), ("G", [50, 67], 0.5), ("A", [54, 69], 0.5), ("F♯", [66], 1), ("D", [50, 62], 0.5), ("F♯", [54, 66], 0.5),
                ("G", [43, 67], 1), ("F♯", [47, 66], 0.5), ("E", [50, 64], 0.5), ("D", [62], 1), ("F♯", [47, 66], 0.5), ("G", [50, 67], 0.5),
                ("A", [45, 69], 1), ("C♯", [49], 0.5), ("G", [52, 67], 0.5), ("E", [64], 1), ("F♯", [49, 66], 0.5), ("E", [52, 64], 0.5),
                ("D", [50, 62], 0.5), ("F♯", [54], 0.5), ("F♯", [57, 66], 0.5), ("A", [69], 0.5), ("G", [50, 67], 1), ("F♯", [54, 66], 0.5), ("E", [57, 64], 0.5),
                ("Bm", [47, 62], 1), ("F♯", [50, 66], 0.5), ("G", [54, 67], 0.5), ("A", [69], 1), ("G", [50, 67], 0.5), ("F♯", [54, 66], 0.5),
                ("A", [45, 64], 0.5), ("C♯", [49], 0.5), ("A", [52, 69], 0.5), ("G", [67], 0.5), ("F♯", [45, 66], 1), ("E", [49, 64], 0.5), ("G", [52, 67], 0.5),
                ("D", [50, 66], 1), ("E", [54, 64], 0.5), ("D", [57, 62], 0.5), ("D", [50, 62], 2)
            ], fingering: """
                5|3 3| 1|5 |3 3|2 1|1
                5|3 3|4 1|5 |3 3|1 1|3
                5|4 3|3 1|2 |1 3|3 1|4
                5|5 3| 1|4 |2 3|3 1|2
                5|1 3| 1|3 |5 5|4 3|3 1|2
                5|1 3|3 1|4 |5 3|4 1|3
                5|2 3| 1|5 |4 5|3 3|2 1|4
                5|3 3|2 1|1 5|1
                """)
        )
    ]
}
