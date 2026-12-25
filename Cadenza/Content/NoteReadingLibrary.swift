import Foundation

enum NoteReadingKind: String, Sendable {
    case teach
    case readLine
    case practice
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
}

struct NoteReadingLesson: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var summary: String
    var steps: [NoteReadingStep]
}

enum NoteReadingLibrary {
    static let lessons: [NoteReadingLesson] = [
        staffLesson,
        trebleLesson,
        bassLesson,
        middleCLesson,
        readLineLesson,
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
