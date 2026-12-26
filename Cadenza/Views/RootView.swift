import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        NavigationSplitView {
            List(selection: $model.selection) {
                Section("Studio") {
                    Label("Home", systemImage: "house").tag(SidebarItem.home)
                    Label("Guitar tuner", systemImage: "tuningfork").tag(SidebarItem.tuner)
                    Label("Note reading", systemImage: "music.note.list").tag(SidebarItem.noteReading)
                    Label("Settings", systemImage: "gearshape").tag(SidebarItem.settings)
                }
                Section("Guitar lessons") {
                    ForEach(Library.lessons(for: .guitar)) { lesson in
                        lessonLabel(lesson, systemImage: "guitars").tag(SidebarItem.lesson(lesson.id))
                    }
                }
                Section("Piano lessons") {
                    ForEach(Library.lessons(for: .piano)) { lesson in
                        lessonLabel(lesson, systemImage: "pianokeys").tag(SidebarItem.lesson(lesson.id))
                    }
                }
                ForEach(Instrument.allCases) { instrument in
                    let piecesByDifficulty = Dictionary(grouping: Library.pieces(for: instrument), by: \.difficulty)
                    ForEach(piecesByDifficulty.keys.sorted(), id: \.self) { difficulty in
                        Section("\(instrument.title) pieces · \(difficulty)") {
                            ForEach(piecesByDifficulty[difficulty, default: []]) { piece in
                                Text(piece.title).tag(SidebarItem.piece(piece.id))
                            }
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 230, ideal: 260)
            .listStyle(.sidebar)
        } detail: {
            detail
                .background(CadenzaTheme.ink)
        }
        .onChange(of: model.selection) { _, newValue in
            if case .piece = newValue {} else { model.stopPractice() }
            switch newValue {
            case .piece(let id):
                if let piece = Library.piece(id: id) {
                    model.openPiece(piece, speakIntro: model.practice.piece?.id != id)
                }
            case .lesson(let id):
                if let lesson = Library.lessons.first(where: { $0.id == id }) {
                    model.instrument = lesson.instrument
                }
            default:
                break
            }
        }
    }

    private func lessonLabel(_ lesson: Lesson, systemImage: String) -> some View {
        Label(lesson.title, systemImage: model.progress.isLessonComplete(lesson.id) ? "checkmark.circle.fill" : systemImage)
    }

    @ViewBuilder
    private var detail: some View {
        switch model.selection {
        case .home:
            HomeView()
        case .tuner:
            TunerView()
        case .noteReading:
            NoteReadingView()
        case .settings:
            SettingsView()
        case .lesson(let id):
            if let lesson = Library.lessons.first(where: { $0.id == id }) {
                LessonView(lesson: lesson)
            } else {
                HomeView()
            }
        case .piece:
            PracticeView()
        }
    }
}
