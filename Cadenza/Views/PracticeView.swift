import SwiftUI

struct PracticeView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Group {
            if let piece = model.practice.piece {
                VStack(spacing: 0) {
                    ScrollView {
                        content(piece)
                    }
                    controls
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                    ScoreStrip(piece: piece, index: model.practice.index)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                    instrumentSurface(piece)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 14)
                        .background(CadenzaTheme.ink)
                }
            } else {
                Text("Choose a piece from the sidebar.")
                    .foregroundStyle(CadenzaTheme.muted)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(CadenzaTheme.ink)
        .onAppear {
            if model.practice.piece == nil, case .piece(let id) = model.selection, let piece = Library.piece(id: id) {
                model.openPiece(piece, speakIntro: false)
            }
        }
    }

    private func content(_ piece: Piece) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(piece.instrument.title.uppercased())
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CadenzaTheme.gold)
                Text(piece.title)
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundStyle(CadenzaTheme.cream)
                Text("\(piece.composer) · \(piece.difficulty)")
                    .foregroundStyle(CadenzaTheme.muted)
                Text(piece.summary)
                    .foregroundStyle(CadenzaTheme.muted)
            }

            HStack(spacing: 12) {
                Picker("Mode", selection: modeSelection(for: piece)) {
                    Text("Slow").tag(PianoPlayMode.slow.rawValue)
                    Text("Normal").tag(PianoPlayMode.listen.rawValue)
                    if piece.instrument == .piano {
                        Text("Guide").tag(PianoPlayMode.guide.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: piece.instrument == .piano ? 280 : 220)
                .onChange(of: settings.pianoPlayModeRaw) { _, _ in
                    model.practice.mode = practiceMode(for: piece)
                    model.practice.modeDidChange()
                }
                Text(practiceMode(for: piece).detail)
                    .font(.caption)
                    .foregroundStyle(CadenzaTheme.muted)
                Spacer()
            }

            ProgressView(value: model.practice.progress)
                .tint(CadenzaTheme.gold)

            HStack(alignment: .top, spacing: 16) {
                targetCard
                feedbackCard
            }

        }
        .padding(20)
        .padding(.bottom, 4)
    }

    @ViewBuilder
    private func instrumentSurface(_ piece: Piece) -> some View {
        if piece.instrument == .piano {
            let showGuide = settings.pianoPlayMode == .guide
            TimelineView(.animation(minimumInterval: showGuide ? 1.0 / 30.0 : 1.0, paused: !showGuide)) { context in
                PianoKeyboardView(
                    highlighted: model.practice.currentEvent?.notes ?? [],
                    heard: model.practice.heardNotes,
                    highwayNotes: showGuide ? PianoHighway.notes(for: piece) : [],
                    playheadBeats: showGuide ? model.practice.playheadBeats(at: context.date, tempoScale: settings.tempoScale) : 0,
                    showsHighway: showGuide
                ) { midi in
                    if let event = model.practice.currentEvent, event.isChord {
                        model.playOnscreen(event.notes.contains(midi) ? event.notes : [midi])
                    } else {
                        model.playOnscreen([midi])
                    }
                }
            }
        } else {
            FretboardView(
                highlighted: model.practice.currentEvent?.guitar ?? [],
                heardMIDI: model.practice.heardNotes.first
            ) { position in
                model.playOnscreen([position.midi])
            }
        }
    }

    private var targetCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Now play")
                .font(.caption)
                .foregroundStyle(CadenzaTheme.muted)
            Text(model.practice.currentEvent?.label ?? "—")
                .font(.system(size: 36, weight: .semibold, design: .serif))
                .foregroundStyle(CadenzaTheme.cream)
            Text(model.practice.currentEvent?.hint ?? "")
                .foregroundStyle(CadenzaTheme.gold)
            Text(model.practice.heardNotes.isEmpty ? "Listening…" : "Heard \(Pitch.names(of: model.practice.heardNotes))")
                .foregroundStyle(CadenzaTheme.muted)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 16))
    }

    private var feedbackCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(feedbackTitle)
                .font(.caption)
                .foregroundStyle(feedbackColor)
            Text(model.practice.feedback.message)
                .font(.title3)
                .foregroundStyle(CadenzaTheme.cream)
            Text("Hits \(model.practice.hits) · Corrections \(model.practice.mistakes)")
                .foregroundStyle(CadenzaTheme.muted)
            if model.practice.phase == .pausedOnMistake {
                HStack {
                    Button("Continue") {
                        model.practice.continueAfterMistake()
                    }
                    Button("Restart from previous chord") {
                        model.practice.restartFromPreviousChord()
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 16))
    }

    private var controls: some View {
        HStack {
            if model.practice.phase == .listening {
                Button("Stop") { model.stopPractice() }
            } else {
                Button(model.practice.phase == .finished ? "Play again" : "Start") {
                    Task { await model.startPractice() }
                }
                .keyboardShortcut(.defaultAction)
            }
            if model.practice.phase == .pausedOnMistake {
                Button("Continue") {
                    model.practice.continueAfterMistake()
                }
                Button("Restart from previous chord") {
                    model.practice.restartFromPreviousChord()
                }
            }
            Button("Hear this step") { model.hearCurrent() }
            Button("Speak correction") {
                model.speak(model.practice.feedback.message)
            }
            Button("Voice command") {
                Task { await model.listenForCommand() }
            }
            Spacer()
            Text(settings.mistakePolicy == .continuePlaying ? "Mistakes: continue" : "Mistakes: stop and go back")
                .font(.caption)
                .foregroundStyle(CadenzaTheme.muted)
        }
        .buttonStyle(.borderedProminent)
        .tint(CadenzaTheme.gold)
    }

    private func practiceMode(for piece: Piece) -> PianoPlayMode {
        if piece.instrument == .piano { return settings.pianoPlayMode }
        return settings.pianoPlayMode == .slow ? .slow : .listen
    }

    private func modeSelection(for piece: Piece) -> Binding<String> {
        Binding(
            get: { practiceMode(for: piece).rawValue },
            set: { settings.pianoPlayModeRaw = $0 }
        )
    }

    private var feedbackTitle: String {
        switch model.practice.feedback.kind {
        case .waiting: "Listening"
        case .correct: "Correct"
        case .wrong: "Not quite"
        case .missed: "Missed"
        case .info: "Ready"
        }
    }

    private var feedbackColor: Color {
        switch model.practice.feedback.kind {
        case .correct: CadenzaTheme.good
        case .wrong, .missed: CadenzaTheme.bad
        default: CadenzaTheme.wait
        }
    }
}

struct ScoreStrip: View {
    let piece: Piece
    let index: Int

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(piece.events) { event in
                        VStack(spacing: 4) {
                            Text(event.label)
                                .font(.caption.weight(.semibold))
                            Text(event.hint)
                                .font(.caption2)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(event.id == index ? CadenzaTheme.gold : CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(event.id == index ? CadenzaTheme.ink : CadenzaTheme.cream)
                        .id(event.id)
                    }
                }
            }
            .onChange(of: index) { _, newValue in
                withAnimation { proxy.scrollTo(newValue, anchor: .center) }
            }
        }
    }
}
