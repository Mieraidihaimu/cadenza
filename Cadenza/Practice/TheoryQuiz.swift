import Foundation

enum TheoryTopic: String, Sendable {
    case rhythm
    case accidentals
    case keySignatures
}

struct TheoryQuestion: Equatable, Identifiable, Sendable {
    var id: String
    var prompt: String
    var notes: [StaffNote]
    var keyFifths: Int = 0
    var choices: [String]
    var answer: String
    /// The key that also answers the question.
    var midi: Int? = nil
}

enum TheoryQuiz {
    static func questions(for topic: TheoryTopic) -> [TheoryQuestion] {
        switch topic {
        case .rhythm:
            let choices = ["½ beat", "1 beat", "1½ beats", "2 beats", "3 beats", "4 beats"]
            return zip([0.5, 1, 1.5, 2, 3, 4], choices).map { beats, answer in
                TheoryQuestion(
                    id: "rhythm-\(beats)",
                    prompt: "How many beats does this note last?",
                    notes: [StaffNote(id: "rhythm-\(beats)", midi: 67, clef: .treble, durationBeats: beats)],
                    choices: choices,
                    answer: answer
                )
            }
        case .accidentals:
            let sharps = [61, 63, 66, 68, 70, 73].map { StaffNote(id: "sharp-\($0)", midi: $0, clef: .treble) }
            let flats = [61, 63, 66, 68, 70, 73].map { StaffNote(id: "flat-\($0)", midi: $0, clef: .treble, prefersFlat: true) }
            return (sharps + flats).map { note in
                let letter = note.written.letter
                return TheoryQuestion(
                    id: note.id,
                    prompt: "What note is this?",
                    notes: [note],
                    choices: ["\(letter)♭", letter, "\(letter)♯"],
                    answer: note.written.letterWithAccidental,
                    midi: note.midi
                )
            }
        case .keySignatures:
            let keys = Array(-4...4)
            return keys.map { fifths in
                TheoryQuestion(
                    id: "key-\(fifths)",
                    prompt: "Which major key has this key signature?",
                    notes: [],
                    keyFifths: fifths,
                    choices: keys.map(KeySignature.majorKeyName),
                    answer: KeySignature.majorKeyName(fifths: fifths)
                )
            }
        }
    }
}

@MainActor
final class TheoryQuizSession: ObservableObject {
    @Published private(set) var question: TheoryQuestion?
    @Published private(set) var score = 0
    @Published private(set) var attempts = 0
    @Published private(set) var feedback = ""
    @Published private(set) var isAnswered = false

    private var topic: TheoryTopic = .rhythm

    func start(_ topic: TheoryTopic) {
        self.topic = topic
        score = 0
        attempts = 0
        question = nil
        next()
    }

    func next() {
        question = TheoryQuiz.questions(for: topic).filter { $0.id != question?.id }.randomElement()
        isAnswered = false
        feedback = question?.prompt ?? ""
    }

    @discardableResult
    func answer(_ choice: String) -> Bool {
        guard let question, !isAnswered else { return false }
        return record(choice == question.answer, question: question)
    }

    @discardableResult
    func answer(midi: Int) -> Bool {
        guard let question, let expected = question.midi, !isAnswered else { return false }
        return record(midi == expected, question: question)
    }

    private func record(_ isCorrect: Bool, question: TheoryQuestion) -> Bool {
        attempts += 1
        if isCorrect {
            score += 1
            isAnswered = true
            feedback = "Yes. \(question.answer)."
        } else {
            feedback = "Not quite. Look again."
        }
        return isCorrect
    }
}
