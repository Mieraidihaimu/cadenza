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

                Button {
                    model.openNoteReading()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Note reading")
                                .font(.title3)
                                .foregroundStyle(CadenzaTheme.cream)
                            Text("Learn the staff, treble clef, bass clef, and middle C, then practise naming and playing each note.")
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
                                Image(systemName: "chevron.right").foregroundStyle(CadenzaTheme.gold)
                            }
                            .padding(16)
                            .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Classical pieces")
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
