import SwiftUI

struct LessonView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings
    let lesson: Lesson
    @State private var stepIndex = 0

    private var safeIndex: Int {
        min(max(stepIndex, 0), max(lesson.steps.count - 1, 0))
    }

    private var step: LessonStep {
        lesson.steps[safeIndex]
    }

    private var fingers: [Int: Int] {
        Dictionary(step.targets.compactMap { note in note.finger.map { (note.midi, $0) } }, uniquingKeysWith: { first, _ in first })
    }

    /// Where the learner left off, or the start once every step is done.
    private var firstOpenStep: Int {
        lesson.steps.firstIndex { !model.progress.isStepComplete($0.id) } ?? 0
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(lesson.instrument.title.uppercased())
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CadenzaTheme.gold)
                    Text(lesson.title)
                        .font(.system(size: 34, weight: .semibold, design: .serif))
                        .foregroundStyle(CadenzaTheme.cream)
                    HStack(spacing: 8) {
                        Text("Step \(safeIndex + 1) of \(lesson.steps.count)")
                        if model.progress.isLessonComplete(lesson.id) {
                            Label("Lesson done", systemImage: "checkmark.circle.fill").foregroundStyle(CadenzaTheme.good)
                        } else if model.progress.isStepComplete(step.id) {
                            Label("Step done", systemImage: "checkmark.circle").foregroundStyle(CadenzaTheme.good)
                        }
                    }
                        .foregroundStyle(CadenzaTheme.muted)

                    VStack(alignment: .leading, spacing: 12) {
                        Text(step.title)
                            .font(.title2)
                            .foregroundStyle(CadenzaTheme.cream)
                        Text(step.instruction)
                            .font(.title3)
                            .foregroundStyle(CadenzaTheme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(22)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 16))

                    if !step.targetMIDI.isEmpty {
                        Text("Target: \(Pitch.names(of: step.targetMIDI))")
                            .foregroundStyle(CadenzaTheme.gold)
                    }

                    HStack {
                        Button("Hear this step") {
                            if !step.targetMIDI.isEmpty {
                                model.tones.play(midis: step.targetMIDI, instrument: lesson.instrument)
                            }
                            model.speak(step.spoken)
                        }
                        if step.kind == .tune {
                            Button("Open tuner") { model.selection = .tuner }
                        }
                        if let pieceID = step.pieceID, let piece = Library.piece(id: pieceID) {
                            Button("Practise \(piece.title)") {
                                model.openPiece(piece)
                            }
                        }
                        Spacer()
                        Button("Back") { stepIndex = max(0, stepIndex - 1) }
                            .disabled(stepIndex == 0)
                        Button(safeIndex == lesson.steps.count - 1 ? "Done" : "Next step") {
                            if safeIndex < lesson.steps.count - 1 {
                                model.progress.completeStep(step.id)
                                stepIndex = safeIndex + 1
                                model.speak(lesson.steps[stepIndex].spoken)
                            } else {
                                model.progress.completeStep(step.id)
                                model.progress.completeLesson(lesson.id)
                                model.selection = .home
                            }
                        }
                        .keyboardShortcut(.defaultAction)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(CadenzaTheme.gold)
                }
                .padding(32)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if lesson.instrument == .piano, !step.targetMIDI.isEmpty {
                PianoKeyboardView(
                    highlighted: step.targetMIDI,
                    fingers: settings.showFingerNumbers ? fingers : [:],
                    leftHandKeys: Set(step.targets.filter { $0.hand == .left }.map(\.midi))
                ) { midi in
                    model.tones.play(midis: [midi], instrument: .piano)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 16)
            }
        }
        .background(CadenzaTheme.ink)
        .onAppear {
            stepIndex = firstOpenStep
            model.instrument = lesson.instrument
            model.speak(step.spoken)
        }
        .onChange(of: lesson.id) { _, _ in
            stepIndex = firstOpenStep
            model.instrument = lesson.instrument
            model.speak(step.spoken)
        }
    }
}
