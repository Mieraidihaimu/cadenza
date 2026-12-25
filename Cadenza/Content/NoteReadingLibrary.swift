import Foundation

enum NoteReadingKind: String, Sendable {
    case teach
    case readLine
    case practice
    case quiz
}

struct NoteReadingStep: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var instruction: String
    var spoken: String
    var kind: NoteReadingKind
    var clef: Clef?
    var notes: [StaffNote]
    var showNames: Bool
    var keyFifths = 0
    var beatsPerBar: Int? = nil
    var quiz: TheoryTopic? = nil
}

struct NoteReadingLesson: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var summary: String
    var steps: [NoteReadingStep]

    /// Keeps note-reading lessons apart from the instrument lessons in saved progress.
    var progressID: String { "reading-\(id)" }
}

enum NoteReadingLibrary {
    static let lessons: [NoteReadingLesson] = [
        staffLesson,
        trebleLesson,
        bassLesson,
        middleCLesson,
        readLineLesson,
        rhythmLesson,
        accidentalsLesson,
        keySignaturesLesson,
        practiceLesson
    ]

    static func lesson(id: String) -> NoteReadingLesson? {
        lessons.first { $0.id == id }
    }

    static let trebleDrillMIDIs = [60, 62, 64, 65, 67, 69, 71, 72, 74, 76, 77]
    static let bassDrillMIDIs = [40, 41, 43, 45, 47, 48, 50, 52, 53, 55, 57, 59, 60]

    static func drillNotes(for choice: NoteReadingClefChoice) -> [StaffNote] {
        switch choice {
        case .treble:
            return trebleDrillMIDIs.map { StaffNote(id: "t-\($0)", midi: $0, clef: .treble) }
        case .bass:
            return bassDrillMIDIs.map { StaffNote(id: "b-\($0)", midi: $0, clef: .bass) }
        case .both:
            return trebleDrillMIDIs.map { StaffNote(id: "t-\($0)", midi: $0, clef: .treble) }
                + bassDrillMIDIs.filter { $0 < 60 }.map { StaffNote(id: "b-\($0)", midi: $0, clef: .bass) }
        }
    }

    private static func notes(_ midis: [Int], clef: Clef, prefix: String) -> [StaffNote] {
        midis.enumerated().map { index, midi in
            StaffNote(id: "\(prefix)-\(index)-\(midi)", midi: midi, clef: clef)
        }
    }

    private static let staffLesson = NoteReadingLesson(
        id: "staff",
        title: "The staff",
        summary: "Five lines and four spaces. Higher on the staff means a higher sound.",
        steps: [
            NoteReadingStep(
                id: "staff-1",
                title: "Lines and spaces",
                instruction: "Music is written on a staff: five lines and four spaces. A note sits on a line or in a space. Count from the bottom. The first line is the lowest, and each step up is the next letter.",
                spoken: "The staff has five lines and four spaces. Higher on the staff means a higher note.",
                kind: .teach,
                clef: .treble,
                notes: notes([64, 65], clef: .treble, prefix: "staff"),
                showNames: true
            ),
            NoteReadingStep(
                id: "staff-2",
                title: "Notes climb by letter",
                instruction: "The musical alphabet uses seven letters: A B C D E F G, then it starts again at A. Moving up one line or space moves to the next letter. E on a line, F in the space above, G on the next line.",
                spoken: "Notes climb by letter. E, then F, then G.",
                kind: .teach,
                clef: .treble,
                notes: notes([64, 65, 67], clef: .treble, prefix: "climb"),
                showNames: true
            )
        ]
    )

    private static let trebleLesson = NoteReadingLesson(
        id: "treble",
        title: "Treble clef",
        summary: "Right-hand piano notes and guitar music. Lines are E G B D F. Spaces are F A C E.",
        steps: [
            NoteReadingStep(
                id: "treble-1",
                title: "The treble clef",
                instruction: "The treble clef curls around the second line and marks that line as G. Piano right-hand music and guitar music use this clef. Guitar music is written one octave higher than it sounds.",
                spoken: "The treble clef marks the second line as G.",
                kind: .teach,
                clef: .treble,
                notes: notes([67], clef: .treble, prefix: "treble-g"),
                showNames: true
            ),
            NoteReadingStep(
                id: "treble-2",
                title: "Line notes",
                instruction: "From the bottom line upward, the treble lines are E, G, B, D, F. A common reminder is Every Good Boy Does Fine.",
                spoken: "Treble lines are E, G, B, D, and F.",
                kind: .teach,
                clef: .treble,
                notes: notes([64, 67, 71, 74, 77], clef: .treble, prefix: "treble-lines"),
                showNames: true
            ),
            NoteReadingStep(
                id: "treble-3",
                title: "Space notes",
                instruction: "The treble spaces spell FACE: F, A, C, E. Read from the bottom space to the top space.",
                spoken: "Treble spaces spell FACE. F, A, C, E.",
                kind: .teach,
                clef: .treble,
                notes: notes([65, 69, 72, 76], clef: .treble, prefix: "treble-spaces"),
                showNames: true
            ),
            NoteReadingStep(
                id: "treble-4",
                title: "Name them yourself",
                instruction: "The names are hidden. Read each note from left to right, then press Hear this step to check. The notes are middle C, then the treble line and space notes around it.",
                spoken: "Read the notes from left to right, then listen.",
                kind: .teach,
                clef: .treble,
                notes: notes([60, 62, 64, 65, 67], clef: .treble, prefix: "treble-read"),
                showNames: false
            )
        ]
    )

    private static let bassLesson = NoteReadingLesson(
        id: "bass",
        title: "Bass clef",
        summary: "Left-hand piano notes. Lines are G B D F A. Spaces are A C E G.",
        steps: [
            NoteReadingStep(
                id: "bass-1",
                title: "The bass clef",
                instruction: "The bass clef has two dots around the second line from the top, and that line is F. Piano left-hand music uses this clef.",
                spoken: "The bass clef marks F on the second line from the top.",
                kind: .teach,
                clef: .bass,
                notes: notes([53], clef: .bass, prefix: "bass-f"),
                showNames: true
            ),
            NoteReadingStep(
                id: "bass-2",
                title: "Line notes",
                instruction: "From the bottom line upward, the bass lines are G, B, D, F, A. A common reminder is Good Boys Do Fine Always.",
                spoken: "Bass lines are G, B, D, F, and A.",
                kind: .teach,
                clef: .bass,
                notes: notes([43, 47, 50, 53, 57], clef: .bass, prefix: "bass-lines"),
                showNames: true
            ),
            NoteReadingStep(
                id: "bass-3",
                title: "Space notes",
                instruction: "The bass spaces are A, C, E, G. A common reminder is All Cows Eat Grass.",
                spoken: "Bass spaces are A, C, E, and G.",
                kind: .teach,
                clef: .bass,
                notes: notes([45, 48, 52, 55], clef: .bass, prefix: "bass-spaces"),
                showNames: true
            ),
            NoteReadingStep(
                id: "bass-4",
                title: "Name them yourself",
                instruction: "The names are hidden. Read each bass note from left to right, then press Hear this step to check.",
                spoken: "Read the bass notes from left to right, then listen.",
                kind: .teach,
                clef: .bass,
                notes: notes([48, 50, 52, 53, 55], clef: .bass, prefix: "bass-read"),
                showNames: false
            )
        ]
    )

    private static let middleCLesson = NoteReadingLesson(
        id: "middle-c",
        title: "Middle C",
        summary: "Middle C sits on a ledger line between the treble and bass staves.",
        steps: [
            NoteReadingStep(
                id: "middle-1",
                title: "One key, two staves",
                instruction: "Middle C is the C nearest the centre of the piano. Treble writes it on a ledger line below the staff. Bass writes it on a ledger line above the staff. Both notes are the same key.",
                spoken: "Middle C sits on a ledger line between the treble and bass staves.",
                kind: .teach,
                clef: nil,
                notes: [
                    StaffNote(id: "middle-bass", midi: 60, clef: .bass),
                    StaffNote(id: "middle-treble", midi: 60, clef: .treble)
                ],
                showNames: true
            ),
            NoteReadingStep(
                id: "middle-2",
                title: "Find it on the keyboard",
                instruction: "Look at middle C on the staff, then find the same key on the keyboard. C is the white key just left of the two black keys.",
                spoken: "Find middle C on the keyboard. It is the white key just left of the two black keys.",
                kind: .teach,
                clef: .treble,
                notes: notes([60], clef: .treble, prefix: "middle-find"),
                showNames: true
            )
        ]
    )

    private static let readLineLesson = NoteReadingLesson(
        id: "read-line",
        title: "Read a short line",
        summary: "Read the notes in order and play them on the keyboard.",
        steps: [
            NoteReadingStep(
                id: "line-1",
                title: "Treble line",
                instruction: "Read from left to right. Play each highlighted note on the keyboard. The staff is the only clue.",
                spoken: "Read the treble line and play each highlighted note.",
                kind: .readLine,
                clef: .treble,
                notes: notes([60, 62, 64, 65, 67, 65, 64, 62, 60], clef: .treble, prefix: "line-treble"),
                showNames: false
            ),
            NoteReadingStep(
                id: "line-2",
                title: "Bass line",
                instruction: "Now read the bass staff from left to right. Play each highlighted note. The staff is the only clue.",
                spoken: "Read the bass line and play each highlighted note.",
                kind: .readLine,
                clef: .bass,
                notes: notes([48, 50, 52, 53, 55, 53, 52, 50, 48], clef: .bass, prefix: "line-bass"),
                showNames: false
            )
        ]
    )

    /// Notes with their lengths. Black keys are written as flats when asked.
    private static func line(_ items: [(Int, Double)], clef: Clef = .treble, flats: Bool = false, prefix: String) -> [StaffNote] {
        items.enumerated().map { index, item in
            StaffNote(id: "\(prefix)-\(index)-\(item.0)", midi: item.0, clef: clef, durationBeats: item.1, prefersFlat: flats)
        }
    }

    private static let rhythmLesson = NoteReadingLesson(
        id: "rhythm",
        title: "Rhythm",
        summary: "The shape of a note tells you how long to hold it. The time signature tells you how to count.",
        steps: [
            NoteReadingStep(
                id: "rhythm-1",
                title: "Whole, half and quarter notes",
                instruction: "An open note with no stem is a whole note: hold it for 4 beats. An open note with a stem is a half note: 2 beats. A filled note with a stem is a quarter note: 1 beat. Press Hear this step and count along with the clicks.",
                spoken: "A whole note lasts four beats, a half note two, and a quarter note one.",
                kind: .teach,
                clef: .treble,
                notes: line([(67, 4), (67, 2), (67, 2), (67, 1), (67, 1), (67, 1), (67, 1)], prefix: "values"),
                showNames: false,
                beatsPerBar: 4
            ),
            NoteReadingStep(
                id: "rhythm-2",
                title: "Eighth notes",
                instruction: "A flag on the stem halves a quarter note. Two eighth notes fit in one beat. Count one-and, two-and.",
                spoken: "Two eighth notes fit in one beat. Count one and, two and.",
                kind: .teach,
                clef: .treble,
                notes: line([(67, 1), (67, 1), (67, 0.5), (67, 0.5), (67, 1), (67, 0.5), (67, 0.5), (67, 0.5), (67, 0.5), (67, 2)], prefix: "eighths"),
                showNames: false,
                beatsPerBar: 4
            ),
            NoteReadingStep(
                id: "rhythm-3",
                title: "Dots and three in a bar",
                instruction: "A dot after a note adds half its length again, so a dotted half note lasts 3 beats. The time signature 3/4 means three quarter-note beats in each bar. The vertical bar lines show where each group of three ends.",
                spoken: "A dot adds half the length again. In three four time, count one, two, three.",
                kind: .teach,
                clef: .treble,
                notes: line([(64, 1), (65, 1), (67, 1), (67, 3), (67, 2), (65, 1), (64, 3)], prefix: "dots"),
                showNames: false,
                beatsPerBar: 3
            ),
            NoteReadingStep(
                id: "rhythm-4",
                title: "Read a rhythm",
                instruction: "Play each highlighted note. Hear the line first, then say the count aloud as you play: long notes wait for their beats.",
                spoken: "Hear the line, then play each note and count its beats.",
                kind: .readLine,
                clef: .treble,
                notes: line([(60, 1), (62, 1), (64, 2), (65, 0.5), (64, 0.5), (62, 1), (60, 2)], prefix: "rhythm-line"),
                showNames: false,
                beatsPerBar: 4
            ),
            NoteReadingStep(
                id: "rhythm-5",
                title: "How long is it?",
                instruction: "Look at the shape of the note, then choose how many beats it lasts.",
                spoken: "How many beats does this note last?",
                kind: .quiz,
                clef: .treble,
                notes: [],
                showNames: false,
                quiz: .rhythm
            )
        ]
    )

    private static let accidentalsLesson = NoteReadingLesson(
        id: "accidentals",
        title: "Sharps and flats",
        summary: "A sharp moves a note up to the very next key. A flat moves it down. A natural cancels both.",
        steps: [
            NoteReadingStep(
                id: "accidentals-1",
                title: "Sharps",
                instruction: "A sharp sign ♯ in front of a note means play the very next key to the right. F sharp is the black key just right of F. The note keeps its place on the staff.",
                spoken: "A sharp means play the very next key to the right.",
                kind: .teach,
                clef: .treble,
                notes: line([(65, 1), (66, 1), (67, 1), (68, 1)], prefix: "sharps"),
                showNames: true
            ),
            NoteReadingStep(
                id: "accidentals-2",
                title: "Flats",
                instruction: "A flat sign ♭ means play the very next key to the left. B flat is the black key just left of B. The same black key can have two names: A sharp and B flat are one key.",
                spoken: "A flat means play the very next key to the left.",
                kind: .teach,
                clef: .treble,
                notes: line([(71, 1), (70, 1), (69, 1), (68, 1)], flats: true, prefix: "flats"),
                showNames: true
            ),
            NoteReadingStep(
                id: "accidentals-3",
                title: "How long a sharp lasts",
                instruction: "A sharp or flat stays in force until the bar line. The second F in this bar is also F sharp, with no new sign. A natural sign ♮ cancels it. After the bar line, everything goes back to normal.",
                spoken: "A sharp lasts until the bar line, unless a natural sign cancels it.",
                kind: .teach,
                clef: .treble,
                notes: line([(66, 1), (67, 1), (66, 1), (65, 1), (65, 2), (67, 2)], prefix: "natural"),
                showNames: true,
                beatsPerBar: 4
            ),
            NoteReadingStep(
                id: "accidentals-4",
                title: "Read sharps and flats",
                instruction: "Name each note with its sharp or flat, or play it on the keyboard.",
                spoken: "Name the note, or play it.",
                kind: .quiz,
                clef: .treble,
                notes: [],
                showNames: false,
                quiz: .accidentals
            )
        ]
    )

    private static let keySignaturesLesson = NoteReadingLesson(
        id: "key-signatures",
        title: "Key signatures",
        summary: "Sharps or flats after the clef apply to every matching note in the piece.",
        steps: [
            NoteReadingStep(
                id: "keys-1",
                title: "One sharp: G major",
                instruction: "One sharp after the clef sits on the F line. It turns every F in the piece into F sharp, in every octave. No sign is printed beside the note itself. This is the key of G major.",
                spoken: "One sharp means every F is F sharp. This is G major.",
                kind: .teach,
                clef: .treble,
                notes: line([(67, 1), (69, 1), (71, 1), (72, 1), (74, 1), (76, 1), (78, 1), (79, 1)], prefix: "g-major"),
                showNames: true,
                keyFifths: 1,
                beatsPerBar: 4
            ),
            NoteReadingStep(
                id: "keys-2",
                title: "One flat: F major",
                instruction: "One flat after the clef sits on the B line. It turns every B into B flat. This is the key of F major.",
                spoken: "One flat means every B is B flat. This is F major.",
                kind: .teach,
                clef: .treble,
                notes: line([(65, 1), (67, 1), (69, 1), (70, 1), (72, 1), (74, 1), (76, 1), (77, 1)], flats: true, prefix: "f-major"),
                showNames: true,
                keyFifths: -1,
                beatsPerBar: 4
            ),
            NoteReadingStep(
                id: "keys-3",
                title: "Name the key",
                instruction: "Sharps always arrive in the same order: F C G D A E B. The major key is the note just above the last sharp. Flats arrive in the opposite order. With one flat the key is F, and with more, the second-last flat names it.",
                spoken: "The major key is the note just above the last sharp.",
                kind: .teach,
                clef: .treble,
                notes: line([(74, 1), (76, 1), (78, 1), (79, 1), (81, 1), (79, 1), (78, 1), (74, 1)], prefix: "d-major"),
                showNames: true,
                keyFifths: 2,
                beatsPerBar: 4
            ),
            NoteReadingStep(
                id: "keys-4",
                title: "Read in G major",
                instruction: "Play each highlighted note. Check the key signature before you play an F.",
                spoken: "Read the line in G major. Remember the sharp.",
                kind: .readLine,
                clef: .treble,
                notes: line([(67, 1), (66, 1), (67, 1), (69, 1), (71, 2), (66, 1), (67, 1)], prefix: "g-line"),
                showNames: false,
                keyFifths: 1,
                beatsPerBar: 4
            ),
            NoteReadingStep(
                id: "keys-5",
                title: "Which key is it?",
                instruction: "Read the key signature, then choose the major key.",
                spoken: "Which major key has this key signature?",
                kind: .quiz,
                clef: .treble,
                notes: [],
                showNames: false,
                quiz: .keySignatures
            )
        ]
    )

    private static let practiceLesson = NoteReadingLesson(
        id: "practice",
        title: "Practice reading",
        summary: "A note appears on the staff. Name it, or play the matching piano key.",
        steps: [
            NoteReadingStep(
                id: "practice-1",
                title: "Name it or play it",
                instruction: "Choose treble, bass, or both. Name the note with the letter buttons, or play the matching key. Cadenza tells you when the reading is right.",
                spoken: "A note will appear on the staff. Name it, or play the matching key.",
                kind: .practice,
                clef: nil,
                notes: [],
                showNames: false
            )
        ]
    )
}

enum NoteReadingClefChoice: String, CaseIterable, Identifiable, Sendable {
    case treble
    case bass
    case both

    var id: String { rawValue }

    var title: String {
        switch self {
        case .treble: "Treble"
        case .bass: "Bass"
        case .both: "Both"
        }
    }
}
