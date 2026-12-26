import Combine
import Foundation
import SwiftUI

enum SidebarItem: Hashable {
    case home
    case tuner
    case noteReading
    case lesson(String)
    case piece(String)
    case settings
}

@MainActor
final class AppModel: ObservableObject {
    let settings = AppSettings()
    let microphone = MicrophoneListener()
    let tones = TonePlayer()
    let timedPlayer = TimedPlayer()
    let midi = MIDIKeyboard()
    let progress: ProgressStore
    var tuner = TunerSession()
    var practice = PracticeSession()
    let voice: VoiceCoach

    @Published var instrument: Instrument = .guitar
    @Published var selection: SidebarItem = .home
    @Published var livePitch: PitchEstimate?
    @Published var liveHarmony: HarmonyEstimate?
    @Published var statusLine = "Ready."
    @Published var commandHint = "Say continue, restart, or slower."

    @Published var noteReadingLessonID = NoteReadingLibrary.lessons[0].id
    /// True once a MIDI key has been played. The microphone is ignored from then on.
    @Published private(set) var isMIDIActive = false
    /// MIDI keys only play piano pieces, so guitar pieces keep listening to the microphone.
    private var readsMIDI: Bool { isMIDIActive && practice.piece?.instrument == .piano }
    /// Key presses for the note-reading lessons, which keep their own score.
    let midiKeyPresses = PassthroughSubject<Int, Never>()

    private var timer: Timer?
    private var soundCursor: BeatCursor?
    private var soundGeneration = -1
    private var lastSpokenFeedback = ""
    private var cancellables: Set<AnyCancellable> = []

    init() {
        voice = VoiceCoach(player: tones)
        // Unit tests run inside the app and must not touch the learner's own progress.
        let isTesting = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        progress = ProgressStore(url: isTesting ? nil : ProgressStore.defaultURL)
        settings.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        microphone.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        tuner.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        practice.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        voice.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        progress.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        midi.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        midi.$sourceNames
            .dropFirst()
            .sink { [weak self] names in if names.isEmpty { self?.stopUsingMIDI() } }
            .store(in: &cancellables)
        midi.onKey = { [weak self] in self?.handleMIDI($0) }
        midi.start()
        practice.onEventJudged = { [weak self] index, wasClean in
            guard let self, let piece = practice.piece else { return }
            progress.recordEvent(pieceID: piece.id, index: index, wasClean: wasClean)
        }
        practice.onFinish = { [weak self] result in
            guard let self, let piece = practice.piece else { return }
            progress.recordRun(result, tempoBPM: piece.tempoBPM)
        }
        practice.onAccompany = { [weak self] notes, duration in
            guard let self else { return }
            timedPlayer.playNotes(notes, duration: duration, instrument: .piano, a4: settings.concertA)
        }
        startTicker()
        Task { await voice.refresh(port: settings.modelServingPort) }
    }

    var currentPiece: Piece? {
        if case .piece(let id) = selection { return Library.piece(id: id) }
        return practice.piece
    }

    func openPiece(_ piece: Piece, speakIntro: Bool = true) {
        instrument = piece.instrument
        selection = .piece(piece.id)
        practice.load(piece, mode: settings.pianoPlayMode, policy: settings.mistakePolicy, hands: practice.piece?.id == piece.id ? practice.hands : .both)
        if speakIntro {
            speak("\(piece.title), by \(piece.composer). \(piece.summary)")
        }
    }

    func openLesson(_ lesson: Lesson) {
        instrument = lesson.instrument
        selection = .lesson(lesson.id)
        speak(lesson.steps.first?.spoken ?? lesson.title)
    }

    func openNoteReading() {
        stopPractice()
        selection = .noteReading
        speak("Note reading. Learn the staff, then name each note or play it.")
    }

    func open(_ item: DailyPlan.Item) {
        switch item.kind {
        case .piece:
            if let piece = Library.piece(id: item.targetID) { openPiece(piece) }
        case .lesson:
            if let lesson = Library.lessons.first(where: { $0.id == item.targetID }) {
                openLesson(lesson)
            } else if let reading = NoteReadingLibrary.lessons.first(where: { $0.progressID == item.targetID }) {
                noteReadingLessonID = reading.id
                openNoteReading()
            }
        }
    }

    func startPractice() async {
        if practice.piece?.instrument == .guitar {
            practice.mode = settings.pianoPlayMode == .slow ? .slow : .listen
        } else {
            practice.mode = settings.pianoPlayMode
        }
        practice.policy = settings.mistakePolicy
        if settings.useMicrophone, !readsMIDI {
            await microphone.start()
        }
        if practice.mode.keepsTime {
            // Talking over the count-in would hide the beat and deafen the microphone.
            voice.stop()
            practice.hearMicrophoneAgain()
            timedPlayer.prepare()
        }
        practice.start(leadInBeats: leadInBeats, tempoScale: settings.tempoScale)
        scheduleSounds()
        lastSpokenFeedback = practice.feedback.spoken
        if practice.mode == .slow {
            speak(practice.feedback.spoken)
        }
    }

    private var leadInBeats: Int {
        guard settings.countIn, practice.mode.keepsTime else { return 0 }
        return practice.piece?.countInBeats ?? 4
    }

    func continueAfterMistake() {
        quietenForTimedPlaying()
        practice.continueAfterMistake(leadInBeats: leadInBeats)
        scheduleSounds()
    }

    func restartFromPreviousChord() {
        quietenForTimedPlaying()
        practice.restartFromPreviousChord(leadInBeats: leadInBeats)
        scheduleSounds()
    }

    private func quietenForTimedPlaying() {
        guard practice.mode.keepsTime else { return }
        voice.stop()
        practice.hearMicrophoneAgain()
    }

    func setHands(_ hands: HandPractice) {
        practice.setHands(hands)
        timedPlayer.stop()
    }

    /// Plays a line of written music in time, with clicks when it has a time signature.
    func playLine(_ notes: [StaffNote], beatsPerBar: Int?) {
        timedPlayer.stop()
        let secondsPerBeat = 60.0 / 80
        let start = Date().addingTimeInterval(0.15)
        var beat = 0.0
        for note in notes {
            timedPlayer.scheduleNotes(
                [note.midi],
                duration: note.durationBeats * secondsPerBeat,
                at: start.addingTimeInterval(beat * secondsPerBeat),
                instrument: .piano,
                a4: settings.concertA
            )
            beat += note.durationBeats
        }
        guard let beatsPerBar else { return }
        for click in BeatCursor.wholeBeats(in: 0..<beat) {
            timedPlayer.scheduleClick(
                at: start.addingTimeInterval(Double(click) * secondsPerBeat),
                isDownbeat: BeatCursor.isDownbeat(click, beatsPerBar: beatsPerBar)
            )
        }
    }

    func stopPractice() {
        practice.stop()
        microphone.stop()
        timedPlayer.stop()
    }

    func hearCurrent() {
        guard let event = practice.currentEvent, !event.notes.isEmpty else { return }
        tones.play(midis: event.notes, duration: 0.9, instrument: instrument, a4: settings.concertA)
        practice.ignoreMicrophone(for: 1.4)
        speak(event.spokenTarget)
    }

    func playOnscreen(_ notes: [Int]) {
        tones.play(midis: notes, duration: 0.55, instrument: instrument, a4: settings.concertA)
        practice.ignoreMicrophone(for: 1.0)
        practice.registerOnscreen(notes, tempoScale: settings.tempoScale)
        handlePracticeSpeech()
    }

    func speak(_ text: String) {
        voice.speak(
            text,
            enabled: settings.voiceCoaching,
            preferModelServing: settings.preferModelServing,
            port: settings.modelServingPort
        )
        statusLine = text
        guard settings.voiceCoaching else { return }
        practice.ignoreMicrophone(for: min(4.0, 0.8 + Double(text.count) * 0.05))
    }

    func listenForCommand() async {
        await microphone.start()
        try? await Task.sleep(for: .milliseconds(1800))
        let samples = microphone.latest(count: Int(microphone.sampleRate * 1.8))
        if let text = await voice.transcribeCommand(samples: samples, sampleRate: microphone.sampleRate, port: settings.modelServingPort) {
            applyCommand(text)
        } else {
            speak("I could not hear a command. You can also use the buttons.")
        }
    }

    func applyCommand(_ raw: String) {
        let text = raw.lowercased()
        commandHint = "Heard: \(raw)"
        if text.contains("continue") {
            speak("Continuing.")
            continueAfterMistake()
        } else if text.contains("restart") || text.contains("back") || text.contains("previous") {
            speak("Back to the previous chord.")
            restartFromPreviousChord()
        } else if text.contains("slow") {
            settings.pianoPlayMode = .slow
            practice.mode = .slow
            speak("Slow mode. I will wait for each chord.")
        } else if text.contains("normal") || text.contains("listen") {
            settings.pianoPlayMode = .listen
            practice.mode = .listen
            speak("Normal mode. I will listen while you play.")
        } else if text.contains("guide") || text.contains("falling") {
            settings.pianoPlayMode = .guide
            practice.mode = practice.piece?.instrument == .piano ? .guide : .listen
            practice.modeDidChange()
            speak("Guide mode. Falling notes show which keys to press, and how long to hold them.")
        } else if text.contains("stop") {
            stopPractice()
            speak("Stopped.")
        } else {
            speak("I heard \(raw). Try continue, restart, slower, or stop.")
        }
    }

    private func startTicker() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
    }

    // MARK: MIDI

    private func handleMIDI(_ event: MIDIKeyEvent) {
        guard settings.useMIDI else { return }
        if event.isDown, !isMIDIActive { isMIDIActive = true }
        if event.isDown, settings.soundMIDIKeys {
            timedPlayer.soundKey(event.midi, a4: settings.concertA)
        }
        if selection == .noteReading {
            if event.isDown { midiKeyPresses.send(event.midi) }
            return
        }
        guard case .piece = selection, practice.piece?.instrument == .piano else { return }
        if event.isDown {
            practice.midiNoteOn(event.midi, at: event.time, tempoScale: settings.tempoScale)
        } else {
            practice.midiNoteOff(event.midi, at: event.time)
        }
        handlePracticeSpeech()
    }

    func stopUsingMIDI() {
        isMIDIActive = false
        practice.midiDisconnected()
        guard practice.phase == .listening, settings.useMicrophone else { return }
        Task { await microphone.start() }
    }

    // MARK: Sounds that follow the clock

    /// Queues clicks and Cadenza's hand a little ahead, so they stay on the beat when the app is busy.
    private func scheduleSounds() {
        if soundGeneration != practice.clockGeneration {
            soundGeneration = practice.clockGeneration
            soundCursor = nil
            // The last chord rings out when a piece ends.
            if practice.phase != .finished { timedPlayer.stop() }
        }
        guard practice.phase == .listening, practice.mode.keepsTime, let piece = practice.piece else { return }
        let now = Date()
        let playhead = practice.playheadBeats(at: now, tempoScale: settings.tempoScale)
        if soundGeneration != practice.clockGeneration {
            // The tempo changed, so everything queued is at the old speed.
            soundGeneration = practice.clockGeneration
            soundCursor = nil
            timedPlayer.stop()
        }
        var cursor = soundCursor ?? BeatCursor(startingAt: playhead - 0.02)
        let due = cursor.advance(to: min(playhead + 0.3 / practice.secondsPerBeat, piece.durationBeats))
        soundCursor = cursor
        for beat in BeatCursor.wholeBeats(in: due) {
            guard settings.metronome || practice.isCountingIn(atBeat: Double(beat)),
                  let date = practice.date(ofBeat: Double(beat)) else { continue }
            timedPlayer.scheduleClick(at: date, isDownbeat: BeatCursor.isDownbeat(beat, beatsPerBar: piece.beatsPerBar))
        }
        for event in practice.accompaniment(in: due) {
            guard let date = practice.date(ofBeat: event.beat) else { continue }
            timedPlayer.scheduleNotes(
                event.notes,
                duration: event.durationBeats * practice.secondsPerBeat,
                at: date,
                instrument: .piano,
                a4: settings.concertA
            )
        }
    }

    private func tick() {
        scheduleSounds()
        let samples = microphone.latest(count: 4096)
        if selection == .tuner {
            guard tuner.canReadMicrophone else { return }
            let estimate = PitchDetector.yin(samples: samples, sampleRate: microphone.sampleRate, minHz: 70, maxHz: 400, a4: settings.concertA)
            livePitch = estimate
            tuner.update(estimate: estimate, a4: settings.concertA)
            return
        }

        livePitch = PitchDetector.yin(samples: samples, sampleRate: microphone.sampleRate, a4: settings.concertA)
        liveHarmony = PitchDetector.harmony(samples: samples, sampleRate: microphone.sampleRate, a4: settings.concertA)

        guard practice.phase == .listening else { return }
        // Checks can run late, so look back far enough that no attack slips between two of them.
        let recent = microphone.latestTimed(count: 24576)
        practice.tick(
            samples: samples,
            sampleRate: microphone.sampleRate,
            a4: settings.concertA,
            tempoScale: settings.tempoScale,
            onsetSamples: recent.samples,
            capturedAt: recent.endsAt,
            usesMicrophone: !readsMIDI
        )
        handlePracticeSpeech()
    }

    private func handlePracticeSpeech() {
        // Speaking while the music runs would cover the beat and stop the microphone from hearing notes.
        if practice.mode.keepsTime, practice.phase == .listening { return }
        let spoken = practice.feedback.spoken
        guard !spoken.isEmpty, spoken != lastSpokenFeedback else { return }
        lastSpokenFeedback = spoken
        if practice.feedback.kind == .wrong || practice.feedback.kind == .missed, let event = practice.currentEvent {
            Task {
                let explanation = await voice.explainMistake(
                    heard: practice.heardNotes,
                    expected: event,
                    instrument: instrument,
                    enabled: settings.voiceCoaching,
                    preferModelServing: settings.preferModelServing,
                    port: settings.modelServingPort
                )
                speak(explanation)
            }
        } else {
            speak(spoken)
        }
    }
}
