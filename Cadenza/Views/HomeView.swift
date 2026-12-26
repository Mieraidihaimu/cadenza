import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Cadenza")
                        .font(.system(size: 42, weight: .semibold, design: .serif))
                        .foregroundStyle(CadenzaTheme.cream)
                    Text("Step-by-step guitar and piano, with a tuner, classical pieces, and a coach that listens while you play.")
                        .font(.title3)
                        .foregroundStyle(CadenzaTheme.muted)
                        .frame(maxWidth: 720, alignment: .leading)
                }

                HStack(spacing: 16) {
                    instrumentCard(.guitar, detail: "Tune the six strings, then learn classical melodies.")
                    instrumentCard(.piano, detail: "Use the full 88-key keyboard, both hands, and falling-note Guide mode.")
                }

                dailyPractice

                Button {
                    model.openNoteReading()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Note reading")
                                .font(.title3)
                                .foregroundStyle(CadenzaTheme.cream)
                            Text("Learn the staff, both clefs, rhythm, sharps and flats, and key signatures, then practise naming and playing each note.")
                                .foregroundStyle(CadenzaTheme.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(CadenzaTheme.gold)
                    }
                    .padding(16)
                    .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Start here")
                        .font(.headline)
                        .foregroundStyle(CadenzaTheme.gold)
                    ForEach(Library.lessons(for: model.instrument)) { lesson in
                        Button {
                            model.openLesson(lesson)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(lesson.title).font(.title3).foregroundStyle(CadenzaTheme.cream)
                                    Text(lesson.summary).foregroundStyle(CadenzaTheme.muted)
                                }
                                Spacer()
                                lessonStatus(lesson)
                                Image(systemName: "chevron.right").foregroundStyle(CadenzaTheme.gold)
                            }
                            .padding(16)
                            .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Pieces to practise")
                        .font(.headline)
                        .foregroundStyle(CadenzaTheme.gold)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 12)], spacing: 12) {
                        ForEach(Library.pieces(for: model.instrument)) { piece in
                            Button {
                                model.openPiece(piece)
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(piece.title).font(.headline).foregroundStyle(CadenzaTheme.cream)
                                    Text(piece.composer).foregroundStyle(CadenzaTheme.muted)
                                    Text(piece.difficulty).font(.caption).foregroundStyle(CadenzaTheme.gold)
                                    Text(progressText(piece)).font(.caption).foregroundStyle(CadenzaTheme.good)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                                .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(32)
        }
        .background(CadenzaTheme.ink)
        .onAppear { model.progress.refreshDailyPlan(for: model.instrument) }
        .onChange(of: model.instrument) { _, instrument in
            model.progress.refreshDailyPlan(for: instrument)
        }
    }

    @ViewBuilder
    private var dailyPractice: some View {
        if let plan = model.progress.dailyPlan(for: model.instrument), !plan.items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Today's practice")
                        .font(.headline)
                        .foregroundStyle(CadenzaTheme.gold)
                    Text(plan.isDone ? "Done for today" : "About \(plan.minutes) minutes")
                        .foregroundStyle(plan.isDone ? CadenzaTheme.good : CadenzaTheme.muted)
                }
                ForEach(plan.items) { item in
                    Button {
                        model.open(item)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(item.isDone ? CadenzaTheme.good : CadenzaTheme.gold)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title).font(.title3).foregroundStyle(CadenzaTheme.cream)
                                Text(item.detail).foregroundStyle(CadenzaTheme.muted)
                            }
                            Spacer()
                            Text("\(item.minutes) min").foregroundStyle(CadenzaTheme.muted)
                        }
                        .padding(16)
                        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        if let error = model.progress.lastError {
            Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(CadenzaTheme.bad)
        }
    }

    @ViewBuilder
    private func lessonStatus(_ lesson: Lesson) -> some View {
        let done = lesson.steps.filter { model.progress.isStepComplete($0.id) }.count
        if model.progress.isLessonComplete(lesson.id) {
            Label("Done", systemImage: "checkmark.circle.fill").foregroundStyle(CadenzaTheme.good)
        } else if done > 0 {
            Text("\(done) of \(lesson.steps.count) steps").foregroundStyle(CadenzaTheme.muted)
        }
    }

    private func progressText(_ piece: Piece) -> String {
        let progress = model.progress.piece(piece.id)
        guard progress.completions > 0 else { return " " }
        let played = "Played \(progress.completions)×"
        guard let best = progress.bestTempo.values.max() else { return played }
        return "\(played) · best \(Int(best.rounded())) BPM"
    }

    private func instrumentCard(_ instrument: Instrument, detail: String) -> some View {
        Button {
            model.instrument = instrument
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: instrument.symbol)
                    .font(.largeTitle)
                    .foregroundStyle(model.instrument == instrument ? CadenzaTheme.ink : CadenzaTheme.gold)
                Text(instrument.title)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(model.instrument == instrument ? CadenzaTheme.ink : CadenzaTheme.cream)
                Text(detail)
                    .foregroundStyle(model.instrument == instrument ? CadenzaTheme.ink.opacity(0.8) : CadenzaTheme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(model.instrument == instrument ? CadenzaTheme.gold : CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}
