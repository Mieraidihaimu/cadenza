import Foundation

@MainActor
final class NoteReadingSession: ObservableObject {
    enum AnswerMode: String, CaseIterable, Identifiable {
        case name
        case play

        var id: String { rawValue }

        var title: String {
            switch self {
            case .name: "Name the note"
            case .play: "Play the key"
            }
        }
    }

    @Published var clefChoice: NoteReadingClefChoice = .treble
    @Published var answerMode: AnswerMode = .name
    @Published private(set) var current: StaffNote?
    @Published private(set) var score = 0
    @Published private(set) var attempts = 0
    @Published private(set) var feedback = "Read the note on the staff."
    @Published private(set) var lastCorrect = false
    @Published private(set) var lineIndex = 0
    @Published private(set) var lineComplete = false

    private var previousID: String?
    private var line: [StaffNote] = []

    var lineNotes: [StaffNote] { line }

    var currentLineNote: StaffNote? {
        guard line.indices.contains(lineIndex) else { return nil }
        return line[lineIndex]
    }

    func startDrill() {
        score = 0
        attempts = 0
        lastCorrect = false
        feedback = "Read the note on the staff."
        previousID = nil
        nextDrillNote()
    }

    func setClefChoice(_ choice: NoteReadingClefChoice) {
        clefChoice = choice
        startDrill()
    }

    func nextDrillNote() {
        let pool = NoteReadingLibrary.drillNotes(for: clefChoice)
        let choices = pool.filter { $0.id != previousID }
        current = (choices.isEmpty ? pool : choices).randomElement()
        previousID = current?.id
        lastCorrect = false
        if let current {
            feedback = "What note is this? It is on the \(current.clef.spokenName)."
        }
    }

    @discardableResult
    func answerLetter(_ letter: String) -> Bool {
        guard let current else { return false }
        attempts += 1
        let correct = current.letter == letter
        record(correct: correct, expected: current)
        return correct
    }

    @discardableResult
    func answerMIDI(_ midi: Int) -> Bool {
        guard let current else { return false }
        attempts += 1
        let correct = midi == current.midi
        record(correct: correct, expected: current)
        return correct
    }

    func startLine(_ notes: [StaffNote]) {
        line = notes
        lineIndex = 0
        lineComplete = notes.isEmpty
        lastCorrect = false
        feedback = notes.isEmpty ? "No notes in this line." : "Read the highlighted note and play it."
    }

    @discardableResult
    func playLineNote(_ midi: Int) -> Bool {
        guard let expected = currentLineNote else { return false }
        let correct = midi == expected.midi
        lastCorrect = correct
        if correct {
            if lineIndex + 1 >= line.count {
                lineComplete = true
                feedback = "Line complete. You read every note."
            } else {
                lineIndex += 1
                feedback = "Yes. Read the next note."
            }
        } else {
            feedback = "That key is \(Pitch.spokenName(midi: midi)). Read the highlighted note and try again."
        }
        return correct
    }

    private func record(correct: Bool, expected: StaffNote) {
        lastCorrect = correct
        if correct {
            score += 1
            feedback = "Yes. \(expected.spokenName)."
        } else if answerMode == .name {
            feedback = "Not quite. This note is \(expected.letter)."
        } else {
            feedback = "Not quite. Play \(expected.spokenName)."
        }
    }
}
