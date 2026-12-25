import SwiftUI

struct NoteReadingView: View {
    @EnvironmentObject private var model: AppModel
    @StateObject private var session = NoteReadingSession()
    @StateObject private var quiz = TheoryQuizSession()
    @State private var stepIndex = 0
    @State private var namesVisible = true

    private var lessonID: String { model.noteReadingLessonID }

    private var lesson: NoteReadingLesson {
        NoteReadingLibrary.lesson(id: lessonID) ?? NoteReadingLibrary.lessons[0]
    }

    private var step: NoteReadingStep {
        lesson.steps[min(max(stepIndex, 0), lesson.steps.count - 1)]
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                header
                lessonPicker
            }
            .padding(.horizontal, 24)
            .padding(.top, 10)
            .padding(.bottom, 4)

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if step.kind == .practice {
                        practiceInstruction
                    } else {
                        instructionCard
                    }
                    staff
                    if step.kind == .practice {
                        practicePanel
                    }
                    if step.kind == .readLine {
                        linePanel
                    }
                    if step.kind == .quiz {
                        quizPanel
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            controls
                .padding(.horizontal, 24)
                .padding(.bottom, 8)

            PianoKeyboardView(highlighted: highlightedKeys, keyHeight: 104, scrollsToHighlight: false) { midi in
                play(midi, sounds: true)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .background(CadenzaTheme.ink)
        .onAppear {
            model.speak(step.spoken)
            prepareStep()
        }
        .onReceive(model.midiKeyPresses) { midi in
            play(midi, sounds: false)
        }
        .onChange(of: lessonID) { _, _ in
            stepIndex = 0
            prepareStep()
            model.speak(step.spoken)
        }
        .onChange(of: stepIndex) { _, _ in
            prepareStep()
            model.speak(step.spoken)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("NOTE READING")
                .font(.caption.weight(.semibold))
                .foregroundStyle(CadenzaTheme.gold)
            Text("Learn to read notes")
                .font(.system(size: 24, weight: .semibold, design: .serif))
                .foregroundStyle(CadenzaTheme.cream)
            Text("Read the staff, then name the note or play it on the keyboard.")
                .foregroundStyle(CadenzaTheme.muted)
                .lineLimit(1)
        }
    }

    private var lessonPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(NoteReadingLibrary.lessons) { item in
                    Button {
                        model.noteReadingLessonID = item.id
                    } label: {
                        if model.progress.isLessonComplete(item.progressID) {
                            Label(item.title, systemImage: "checkmark")
                        } else {
                            Text(item.title)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(item.id == lessonID ? CadenzaTheme.gold : CadenzaTheme.panelRaised)
                    .foregroundStyle(item.id == lessonID ? CadenzaTheme.ink : CadenzaTheme.cream)
                }
            }
        }
    }

    private var practiceInstruction: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(step.title)
                .font(.title3)
                .foregroundStyle(CadenzaTheme.cream)
            Text(step.instruction)
                .foregroundStyle(CadenzaTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    private var instructionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Step \(stepIndex + 1) of \(lesson.steps.count)")
                .font(.caption)
                .foregroundStyle(CadenzaTheme.muted)
            Text(step.title)
                .font(.title2)
                .foregroundStyle(CadenzaTheme.cream)
            Text(step.instruction)
                .font(.body)
                .foregroundStyle(CadenzaTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private var staff: some View {
        if step.kind == .practice, let current = session.current {
            StaffView(notes: [current], highlightID: current.id, showNames: session.lastCorrect, hidesAnswer: !session.lastCorrect)
        } else if step.kind == .quiz, let question = quiz.question {
            StaffView(notes: question.notes, showNames: quiz.isAnswered, keyFifths: question.keyFifths, hidesAnswer: !quiz.isAnswered)
        } else {
            StaffView(
                notes: step.notes,
                highlightID: step.kind == .readLine ? session.currentLineNote?.id : nil,
                showNames: namesVisible,
                grandStaff: step.clef == nil && step.kind != .practice,
                keyFifths: step.keyFifths,
                beatsPerBar: step.beatsPerBar
            )
        }
    }

    private var controls: some View {
        HStack {
            Button("Hear this step") {
                hearStep()
            }
            if step.kind == .teach {
                Button(namesVisible ? "Hide names" : "Show names") {
                    namesVisible.toggle()
                }
            }
            Spacer()
            Button("Back") {
                stepIndex = max(0, stepIndex - 1)
            }
            .disabled(stepIndex == 0)
            Button(stepIndex == lesson.steps.count - 1 ? "Next lesson" : "Next step") {
                advance()
            }
            .keyboardShortcut(.defaultAction)
        }
        .buttonStyle(.borderedProminent)
        .tint(CadenzaTheme.gold)
    }

    private var practicePanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Picker("Clef", selection: Binding(
                    get: { session.clefChoice },
                    set: { session.setClefChoice($0) }
                )) {
                    ForEach(NoteReadingClefChoice.allCases) { choice in
                        Text(choice.title).tag(choice)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 240)

                Picker("Answer", selection: $session.answerMode) {
                    ForEach(NoteReadingSession.AnswerMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 260)
                Spacer()
                Text("Score \(session.score) / \(session.attempts)")
                    .foregroundStyle(CadenzaTheme.muted)
            }

            Text(session.feedback)
                .font(.body.weight(.semibold))
                .foregroundStyle(session.lastCorrect ? CadenzaTheme.good : CadenzaTheme.cream)
                .lineLimit(2)

            HStack(spacing: 8) {
                if session.answerMode == .name {
                    ForEach(["C", "D", "E", "F", "G", "A", "B"], id: \.self) { letter in
                        Button(letter) {
                            answerLetter(letter)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(CadenzaTheme.gold)
                    }
                } else {
                    Text("Play the matching key on the keyboard.")
                        .foregroundStyle(CadenzaTheme.muted)
                }
                Spacer()
                Button("Next note") {
                    session.nextDrillNote()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(12)
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 16))
    }

    private var linePanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(session.feedback)
                .font(.title3)
                .foregroundStyle(session.lineComplete ? CadenzaTheme.good : CadenzaTheme.cream)
            Text(session.lineComplete ? "You can hear the line again, or go to the next step." : "Play the highlighted note.")
                .foregroundStyle(CadenzaTheme.muted)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 16))
    }

    private var quizPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(quiz.feedback)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(quiz.isAnswered ? CadenzaTheme.good : CadenzaTheme.cream)
                Spacer()
                Text("Score \(quiz.score) / \(quiz.attempts)")
                    .foregroundStyle(CadenzaTheme.muted)
            }
            HStack(spacing: 8) {
                ForEach(quiz.question?.choices ?? [], id: \.self) { choice in
                    Button(choice) { finishQuestion(quiz.answer(choice)) }
                        .buttonStyle(.borderedProminent)
                        .tint(CadenzaTheme.gold)
                }
                Spacer()
                Button("Next question") { quiz.next() }
                    .buttonStyle(.bordered)
            }
        }
        .padding(12)
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 16))
    }

    private var highlightedKeys: [Int] {
        if step.kind == .practice, session.answerMode == .play, let current = session.current, session.lastCorrect {
            return [current.midi]
        }
        if step.kind == .teach, namesVisible {
            return step.notes.map(\.midi)
        }
        return []
    }

    private func prepareStep() {
        namesVisible = step.showNames
        if step.kind == .practice {
            session.startDrill()
        } else if step.kind == .readLine {
            session.startLine(step.notes)
        } else if let topic = step.quiz {
            quiz.start(topic)
        }
    }

    private func hearStep() {
        if step.kind == .quiz, let question = quiz.question, !question.notes.isEmpty {
            // The length is part of the question, and speech would cut the note off.
            model.voice.stop()
            model.playLine(question.notes, beatsPerBar: nil)
            return
        }
        if step.notes.count > 1 {
            // Read from left to right, with each note as long as it is written.
            model.voice.stop()
            model.playLine(step.notes, beatsPerBar: step.beatsPerBar)
            return
        }
        let midis: [Int]
        if step.kind == .practice, let current = session.current {
            midis = [current.midi]
        } else {
            midis = step.notes.map(\.midi)
        }
        if !midis.isEmpty {
            model.tones.play(midis: midis, instrument: .piano)
        }
        model.speak(step.spoken)
    }

    /// A MIDI keyboard makes its own sound.
    private func play(_ midi: Int, sounds: Bool) {
        if sounds { model.tones.play(midis: [midi], instrument: .piano) }
        if step.kind == .readLine {
            let correct = session.playLineNote(midi)
            if correct {
                model.speak(session.lineComplete ? "Line complete." : "Yes.")
            } else {
                model.speak(session.feedback)
            }
        } else if step.kind == .practice, session.answerMode == .play {
            answerMIDI(midi)
        } else if step.kind == .quiz, quiz.question?.midi != nil {
            finishQuestion(quiz.answer(midi: midi))
        }
    }

    private func finishQuestion(_ isCorrect: Bool) {
        model.speak(quiz.feedback)
        guard isCorrect else { return }
        let answered = quiz.question?.id
        Task {
            try? await Task.sleep(for: .milliseconds(1000))
            if quiz.question?.id == answered, quiz.isAnswered { quiz.next() }
        }
    }

    private func answerLetter(_ letter: String) {
        let correct = session.answerLetter(letter)
        model.speak(correct ? "Yes. \(session.current?.spokenName ?? letter)." : session.feedback)
        if correct {
            advanceDrillSoon()
        }
    }

    private func answerMIDI(_ midi: Int) {
        let correct = session.answerMIDI(midi)
        model.speak(session.feedback)
        if correct {
            advanceDrillSoon()
        }
    }

    private func advanceDrillSoon() {
        let answered = session.current?.id
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            if session.current?.id == answered, session.lastCorrect {
                session.nextDrillNote()
            }
        }
    }

    private func advance() {
        model.progress.completeStep(step.id)
        if stepIndex < lesson.steps.count - 1 {
            stepIndex += 1
            return
        }
        model.progress.completeLesson(lesson.progressID)
        guard let index = NoteReadingLibrary.lessons.firstIndex(where: { $0.id == lessonID }),
              index + 1 < NoteReadingLibrary.lessons.count else {
            model.selection = .home
            return
        }
        model.noteReadingLessonID = NoteReadingLibrary.lessons[index + 1].id
    }
}
