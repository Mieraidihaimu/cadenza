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
            ])
        ),
        Piece(
            id: "guitar-romance",
            title: "Romance",
            composer: "Anonymous, teaching arrangement",
            instrument: .guitar,
            tempoBPM: 76,
            difficulty: "Beginner",
            summary: "The well-known Spanish Romance melody, written as a single-line study.",
            events: ScoreBuilder.guitarLine([
                (2, 0, 1), (2, 0, 1), (2, 0, 1), (2, 1, 1), (2, 0, 1), (1, 0, 1),
                (1, 0, 1), (1, 0, 1), (1, 0, 1), (2, 0, 1), (1, 0, 1), (2, 4, 1),
                (2, 4, 1), (2, 4, 1), (2, 4, 1), (2, 5, 1), (2, 4, 1), (2, 2, 1),
                (2, 0, 1), (2, 0, 1), (2, 0, 1), (2, 1, 1), (2, 0, 1), (2, 0, 2)
            ])
        ),
        Piece(
            id: "guitar-greensleeves",
            title: "Greensleeves",
            composer: "Traditional, teaching arrangement",
            instrument: .guitar,
            tempoBPM: 84,
            difficulty: "Beginner",
            summary: "A short classical guitar setting of the Greensleeves melody.",
            events: ScoreBuilder.melody(
                [69, 72, 74, 76, 77, 76, 74, 71, 67, 69, 71, 72, 69, 69, 68, 69, 71, 68, 64],
                guitarMap: true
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
            events: ScoreBuilder.guitarLine([
                (2, 0, 1), (1, 0, 1), (2, 0, 1), (1, 0, 1),
                (2, 1, 1), (1, 0, 1), (2, 0, 1), (1, 0, 1),
                (2, 0, 1), (1, 3, 1), (2, 0, 1), (1, 2, 1),
                (2, 0, 1), (1, 0, 1), (2, 1, 1), (1, 0, 2)
            ])
        ),
        Piece(
            id: "guitar-bourree",
            title: "Bourrée in E minor, opening",
            composer: "J. S. Bach, teaching arrangement",
            instrument: .guitar,
            tempoBPM: 92,
            difficulty: "Intermediate",
            summary: "The opening of Bach's Bourrée, arranged for first-position guitar.",
            events: ScoreBuilder.melody(
                [71, 76, 75, 76, 78, 76, 74, 72, 71, 72, 74, 71, 67, 69, 71, 64],
                guitarMap: true
            )
        )
    ]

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
            events: ScoreBuilder.melody([60, 62, 64, 65, 67, 65, 64, 62, 60])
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
            ])
        ),
        Piece(
            id: "piano-ode-to-joy",
            title: "Ode to Joy",
            composer: "Ludwig van Beethoven",
            instrument: .piano,
            tempoBPM: 96,
            difficulty: "Beginner",
            summary: "The famous theme from the Ninth Symphony, in C major for the right hand.",
            events: ScoreBuilder.melody([
                64, 64, 65, 67, 67, 65, 64, 62,
                60, 60, 62, 64, 64, 62, 62, nil,
                64, 64, 65, 67, 67, 65, 64, 62,
                60, 60, 62, 64, 62, 60, 60
            ])
        ),
        Piece(
            id: "piano-ode-chords",
            title: "Ode to Joy, with chords",
            composer: "Ludwig van Beethoven, teaching arrangement",
            instrument: .piano,
            tempoBPM: 72,
            difficulty: "Beginner",
            summary: "Left-hand chords under the Ode to Joy theme, one chord at a time.",
            events: ScoreBuilder.chords([
                ("C", [48, 52, 55], 2),
                ("C", [48, 52, 55], 2),
                ("G", [43, 47, 50], 2),
                ("C", [48, 52, 55], 2),
                ("C", [48, 52, 55], 2),
                ("G", [43, 47, 50], 2),
                ("C", [48, 52, 55], 2),
                ("G", [43, 47, 50], 2),
                ("C", [48, 52, 55], 4)
            ])
        ),
        Piece(
            id: "piano-minuet-g",
            title: "Minuet in G, opening",
            composer: "Christian Petzold, teaching arrangement",
            instrument: .piano,
            tempoBPM: 100,
            difficulty: "Beginner",
            summary: "The first phrases of the Minuet in G often taught from the Notebook for Anna Magdalena Bach.",
            events: ScoreBuilder.melody([
                74, 67, 69, 71, 72, 74, 67, 67,
                76, 72, 74, 76, 78, 79, 67, 67,
                72, 74, 72, 71, 69, 71, 69, 67, 66, 67, 69, 67, 66, 64, 62
            ])
        ),
        Piece(
            id: "piano-fur-elise",
            title: "Für Elise, opening",
            composer: "Ludwig van Beethoven",
            instrument: .piano,
            tempoBPM: 84,
            difficulty: "Intermediate",
            summary: "The opening right-hand figure of Für Elise, including the D-sharp neighbour notes.",
            events: ScoreBuilder.melody([
                76, 75, 76, 75, 76, 71, 74, 72, 69, nil,
                60, 64, 69, 71, nil,
                64, 68, 71, 72, nil,
                64, 76, 75, 76, 75, 76, 71, 74, 72, 69
            ])
        ),
        Piece(
            id: "piano-prelude-c",
            title: "Prelude in C, first bars",
            composer: "J. S. Bach",
            instrument: .piano,
            tempoBPM: 66,
            difficulty: "Intermediate",
            summary: "The first four bars of Bach's Prelude in C major from The Well-Tempered Clavier, Book I.",
            events: ScoreBuilder.melody([
                60, 64, 67, 72, 76, 67, 72, 76,
                60, 64, 67, 72, 76, 67, 72, 76,
                60, 62, 69, 74, 77, 69, 74, 77,
                60, 62, 69, 74, 77, 69, 74, 77
            ], beat: 0.5)
        ),
        Piece(
            id: "piano-canon-d",
            title: "Canon in D, chords",
            composer: "Johann Pachelbel, teaching arrangement",
            instrument: .piano,
            tempoBPM: 68,
            difficulty: "Beginner",
            summary: "The repeating Canon in D progression as slow piano chords.",
            events: ScoreBuilder.chords([
                ("D", [50, 54, 57], 2),
                ("A", [45, 49, 52], 2),
                ("Bm", [47, 50, 54], 2),
                ("F♯m", [42, 45, 49], 2),
                ("G", [43, 47, 50], 2),
                ("D", [50, 54, 57], 2),
                ("G", [43, 47, 50], 2),
                ("A", [45, 49, 52], 2)
            ])
        ),
        Piece(
            id: "piano-gymnopedie",
            title: "Gymnopédie No. 1, opening",
            composer: "Erik Satie, teaching arrangement",
            instrument: .piano,
            tempoBPM: 60,
            difficulty: "Intermediate",
            summary: "The opening left-hand chords and right-hand notes of Satie's Gymnopédie No. 1.",
            events: ScoreBuilder.chords([
                ("Gmaj7", [43, 59, 62, 66], 3),
                ("Dmaj7", [38, 57, 61, 66], 3),
                ("Gmaj7", [43, 59, 62, 66], 3),
                ("Dmaj7", [38, 57, 61, 66], 3),
                ("Gmaj7", [43, 59, 62, 66], 3),
                ("Cmaj7", [36, 55, 59, 64], 3)
            ])
        )
    ]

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
                    instruction: "Count frets from the nut. Fret 1 is the first space. Use finger 1 for fret 1, finger 2 for fret 2, and so on. Press just behind the fret wire, not on top of it.",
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
            summary: "Find middle C, play a five-finger pattern, and learn the first chords.",
            steps: [
                LessonStep(
                    id: "p1",
                    title: "Find middle C",
                    instruction: "Sit at the centre of the keyboard. Middle C is the C nearest the lock or brand name. Place your right thumb on middle C. Fingers 2, 3, 4, and 5 sit on D, E, F, and G.",
                    spoken: "Find middle C and place your right thumb on it.",
                    kind: .teach,
                    pieceID: nil,
                    targetMIDI: [60],
                    guitar: []
                ),
                LessonStep(
                    id: "p2",
                    title: "Five-finger pattern",
                    instruction: "Play C D E F G, then come back G F E D C. Use one finger for each key. Keep the wrist quiet.",
                    spoken: "Play C, D, E, F, G, and then come back down.",
                    kind: .play,
                    pieceID: "piano-five-finger",
                    targetMIDI: [60, 62, 64, 65, 67],
                    guitar: []
                ),
                LessonStep(
                    id: "p3",
                    title: "C, F, and G chords",
                    instruction: "A chord is several notes together. C major is C E G. F major is F A C. G major is G B D. In slow mode, Cadenza waits until it hears the chord.",
                    spoken: "Play a C major chord: C, E, and G together.",
                    kind: .play,
                    pieceID: "piano-first-chords",
                    targetMIDI: [60, 64, 67],
                    guitar: []
                )
            ]
        ),
        Lesson(
            id: "piano-classical-pieces",
            instrument: .piano,
            title: "Classical piano pieces",
            summary: "Study Ode to Joy, the Minuet in G, Für Elise, Bach's Prelude, and Canon in D.",
            steps: [
                LessonStep(
                    id: "p4",
                    title: "Ode to Joy",
                    instruction: "Start in slow mode and follow each note. When the melody feels steady, switch to normal mode. Cadenza will listen while you play and tell you if a note is wrong.",
                    spoken: "Let's play Ode to Joy. Start slowly, one note at a time.",
                    kind: .play,
                    pieceID: "piano-ode-to-joy",
                    targetMIDI: [],
                    guitar: []
                ),
                LessonStep(
                    id: "p5",
                    title: "Follow the chords",
                    instruction: "Open Ode to Joy with chords, or Canon in D. Slow mode waits for each chord. Normal mode keeps time and listens. If a chord is wrong, you can continue, or stop and restart from the previous chord.",
                    spoken: "Play each chord and wait for me to follow. If a chord is wrong, we can go back.",
                    kind: .play,
                    pieceID: "piano-ode-chords",
                    targetMIDI: [],
                    guitar: []
                ),
                LessonStep(
                    id: "p6",
                    title: "Für Elise",
                    instruction: "The opening alternates E and D sharp. Keep the neighbour notes light. Use slow mode until the pattern is even.",
                    spoken: "Für Elise begins with E and D sharp. Keep those neighbour notes light.",
                    kind: .play,
                    pieceID: "piano-fur-elise",
                    targetMIDI: [],
                    guitar: []
                ),
                LessonStep(
                    id: "p7",
                    title: "Bach Prelude in C",
                    instruction: "Each bar is a broken chord. Play the notes evenly, without rushing the top of the pattern.",
                    spoken: "Play Bach's Prelude in C as even broken chords.",
                    kind: .play,
                    pieceID: "piano-prelude-c",
                    targetMIDI: [],
                    guitar: []
                )
            ]
        )
    ]
}
