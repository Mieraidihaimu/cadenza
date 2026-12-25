import SwiftUI

struct LessonView: View {
    @EnvironmentObject private var model: AppModel
    let lesson: Lesson
    @State private var stepIndex = 0

    private var safeIndex: Int {
        min(max(stepIndex, 0), max(lesson.steps.count - 1, 0))
    }

    private var step: LessonStep {
        lesson.steps[safeIndex]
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
                    Text("Step \(safeIndex + 1) of \(lesson.steps.count)")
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
                                stepIndex = safeIndex + 1
                                model.speak(lesson.steps[stepIndex].spoken)
                            } else {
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
                PianoKeyboardView(highlighted: step.targetMIDI) { midi in
                    model.tones.play(midis: [midi], instrument: .piano)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 16)
            }
        }
        .background(CadenzaTheme.ink)
        .onAppear {
            stepIndex = 0
            model.instrument = lesson.instrument
            model.speak(step.spoken)
        }
        .onChange(of: lesson.id) { _, _ in
            stepIndex = 0
            model.instrument = lesson.instrument
            model.speak(step.spoken)
        }
    }
}
