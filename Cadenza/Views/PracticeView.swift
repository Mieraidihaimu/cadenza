import SwiftUI

struct PracticeView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings

    @State private var sheet: SheetMusic?

    private var isRunning: Bool {
        model.practice.phase == .listening && model.practice.mode.keepsTime
    }

    var body: some View {
        Group {
            if let piece = model.practice.piece {
                VStack(spacing: 0) {
                    ScrollView {
                        content(piece)
                    }
                    statusCard
                        .padding(.horizontal, 20)
                    controls
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                    if settings.showSheetMusic, let sheet {
                        sheetMusic(sheet, piece: piece)
                            .padding(.horizontal, 20)
                            .padding(.top, 8)
                    }
                    ScoreStrip(events: model.practice.playerEvents, index: model.practice.index, troubleSpots: troubleSpots(piece), showsHints: !settings.showSheetMusic)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                    instrumentSurface(piece)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 14)
                        .background(CadenzaTheme.ink)
                }
                .onChange(of: piece.id, initial: true) {
                    sheet = SheetMusic(piece: piece)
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
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(piece.title)
                        .font(.system(size: 26, weight: .semibold, design: .serif))
                        .foregroundStyle(CadenzaTheme.cream)
                    Text("\(piece.composer) · \(piece.difficulty)")
                        .foregroundStyle(CadenzaTheme.muted)
                        .lineLimit(1)
                    Spacer()
                    inputBadge(piece)
                }
                // Once the music starts, the room goes to the score and the keys.
                if !isRunning {
                    Text([piece.summary, piece.rhythmNote].compactMap { $0 }.joined(separator: " "))
                        .foregroundStyle(CadenzaTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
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
                if piece.usesBothHands {
                    Picker("Hands", selection: Binding(
                        get: { model.practice.hands },
                        set: { model.setHands($0) }
                    )) {
                        ForEach(HandPractice.allCases) { hands in
                            Text(hands.title).tag(hands)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 330)
                }
                Spacer()
            }

            HStack(spacing: 16) {
                Slider(value: $settings.tempoScale, in: 0.5...1.2, step: 0.05) {
                    Text("Tempo")
                }
                .frame(width: 210)
                Text("\(Int((piece.tempoBPM * settings.tempoScale).rounded())) BPM\(bestTempoText(piece))")
                    .foregroundStyle(CadenzaTheme.muted)
                    .monospacedDigit()
                Toggle("Metronome", isOn: $settings.metronome)
                Toggle("Count-in", isOn: $settings.countIn)
                Toggle("Sheet music", isOn: $settings.showSheetMusic)
                Toggle("Finger numbers", isOn: $settings.showFingerNumbers)
                Spacer()
            }
            .toggleStyle(.checkbox)

            if !isRunning {
                Text(detail(for: piece))
                    .font(.caption)
                    .foregroundStyle(CadenzaTheme.muted)
            }

            ProgressView(value: model.practice.progress)
                .tint(CadenzaTheme.gold)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private func detail(for piece: Piece) -> String {
        let mode = practiceMode(for: piece)
        var parts = [mode.detail]
        if !mode.keepsTime { parts.append("The metronome plays in Normal\(piece.instrument == .piano ? " and Guide" : "").") }
        switch model.practice.hands {
        case .both: break
        case .left: parts.append("Cadenza plays the right hand.")
        case .right: parts.append("Cadenza plays the left hand.")
        }
        return parts.joined(separator: " ")
    }

    private func bestTempoText(_ piece: Piece) -> String {
        guard let best = model.progress.piece(piece.id).bestTempo(for: model.practice.hands) else { return "" }
        return " · best \(Int(best.rounded()))"
    }

    private func troubleSpots(_ piece: Piece) -> Set<Int> {
        Set(model.progress.piece(piece.id).troubleSpots.keys)
    }

    @ViewBuilder
    private func inputBadge(_ piece: Piece) -> some View {
        if piece.instrument == .piano, settings.useMIDI, model.midi.isConnected {
            Label(model.midi.sourceNames.joined(separator: ", "), systemImage: "pianokeys")
                .font(.caption)
                .foregroundStyle(model.isMIDIActive ? CadenzaTheme.good : CadenzaTheme.muted)
                .help(model.isMIDIActive ? "Reading your MIDI keyboard. The microphone is not used." : "MIDI keyboard connected. Play a key to use it.")
        } else if model.microphone.isRunning {
            Label("Microphone", systemImage: "mic")
                .font(.caption)
                .foregroundStyle(CadenzaTheme.muted)
        }
    }

    private func sheetMusic(_ sheet: SheetMusic, piece: Piece) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isRunning)) { context in
            let beat = sheetBeat(at: context.date)
            SheetMusicView(sheet: sheet, playhead: beat, currentEventID: model.practice.index, hands: model.practice.hands)
                .animation(isRunning ? nil : .easeOut(duration: 0.25), value: beat)
        }
    }

    /// The music follows the clock in time, and the learner in Slow mode.
    private func sheetBeat(at date: Date) -> Double {
        guard model.practice.mode.keepsTime, model.practice.phase != .idle else {
            return model.practice.currentEvent?.beat ?? 0
        }
        return model.practice.playheadBeats(at: date, tempoScale: settings.tempoScale)
    }

    @ViewBuilder
    private func instrumentSurface(_ piece: Piece) -> some View {
        if piece.instrument == .piano {
            let showGuide = settings.pianoPlayMode == .guide
            TimelineView(.animation(minimumInterval: showGuide ? 1.0 / 30.0 : 1.0, paused: !showGuide)) { context in
                PianoKeyboardView(
                    highlighted: model.practice.currentEvent?.notes ?? [],
                    heard: model.practice.phase == .idle ? [] : model.practice.heardNotes,
                    fingers: settings.showFingerNumbers ? currentFingers : [:],
                    leftHandKeys: Set(model.practice.currentEvent?.notes(for: .left) ?? []),
                    highwayNotes: showGuide ? PianoHighway.notes(for: piece, practising: model.practice.hands) : [],
                    playheadBeats: showGuide ? model.practice.playheadBeats(at: context.date, tempoScale: settings.tempoScale) : 0,
                    showsHighway: showGuide,
                    showsHighwayFingers: settings.showFingerNumbers
                ) { midi in
                    model.playOnscreen(model.practice.onscreenChord(for: midi))
                }
            }
        } else {
            FretboardView(
                highlighted: model.practice.currentEvent?.guitar ?? [],
                heardMIDI: model.practice.heardNotes.first,
                finger: settings.showFingerNumbers ? model.practice.currentEvent?.parts.first?.finger : nil,
                frets: max(8, piece.events.flatMap(\.guitar).map(\.fret).max() ?? 8)
            ) { position in
                model.playOnscreen([position.midi])
            }
        }
    }

    private var currentFingers: [Int: Int] {
        let parts = model.practice.currentEvent?.parts ?? []
        return Dictionary(parts.compactMap { note in note.finger.map { (note.midi, $0) } }, uniquingKeysWith: { first, _ in first })
    }

    /// Always in view, so the learner sees each verdict without scrolling.
    private var statusCard: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Now play \(model.practice.currentEvent?.label ?? "—")")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(CadenzaTheme.cream)
                Text(model.practice.currentEvent?.hint ?? "")
                    .foregroundStyle(CadenzaTheme.gold)
                Text(model.practice.heardNotes.isEmpty ? "Listening…" : "Heard \(Pitch.names(of: model.practice.heardNotes))")
                    .foregroundStyle(CadenzaTheme.muted)
            }
            .lineLimit(1)
            .frame(width: 250, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(feedbackTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(feedbackColor)
                    Text(model.practice.feedback.message)
                        .font(.title3)
                        .foregroundStyle(CadenzaTheme.cream)
                }
                Text(tally)
                    .foregroundStyle(CadenzaTheme.muted)
                    .monospacedDigit()
                if let hold = model.practice.lastHold {
                    Text(hold.text)
                        .foregroundStyle(hold.verdict == .good ? CadenzaTheme.good : CadenzaTheme.wait)
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(height: 82, alignment: .top)
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 12))
        .help(model.practice.feedback.message)
    }

    private var tally: String {
        let practice = model.practice
        var parts = ["Hits \(practice.hits)", "Corrections \(practice.mistakes)"]
        if practice.timing.total > 0 {
            parts += ["Early \(practice.timing.early)", "On time \(practice.timing.onTime)", "Late \(practice.timing.late)"]
        }
        if practice.shortHolds > 0 { parts.append("Short holds \(practice.shortHolds)") }
        return parts.joined(separator: " · ")
    }

    private var beatIndicator: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isRunning)) { context in
            let beat = model.practice.playheadBeats(at: context.date, tempoScale: settings.tempoScale)
            BeatIndicator(
                beat: beat,
                beatsPerBar: model.practice.piece?.beatsPerBar,
                countIn: model.practice.countInNumber(atBeat: beat)
            )
        }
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
                    model.continueAfterMistake()
                }
                Button("Restart from previous chord") {
                    model.restartFromPreviousChord()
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
            if isRunning { beatIndicator }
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
    let events: [ScoreEvent]
    let index: Int
    var troubleSpots: Set<Int> = []
    var showsHints = true

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(events) { event in
                        VStack(spacing: 4) {
                            Text(event.label)
                                .font(.caption.weight(.semibold))
                            if showsHints {
                                Text(event.hint)
                                    .font(.caption2)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, showsHints ? 8 : 5)
                        .background(event.id == index ? CadenzaTheme.gold : CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(event.id == index ? CadenzaTheme.ink : CadenzaTheme.cream)
                        .overlay(alignment: .topTrailing) {
                            if troubleSpots.contains(event.id) {
                                Circle()
                                    .fill(CadenzaTheme.bad)
                                    .frame(width: 8, height: 8)
                                    .padding(4)
                                    .accessibilityLabel("Trouble spot")
                            }
                        }
                        .help(troubleSpots.contains(event.id) ? "You often miss this one" : "")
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
