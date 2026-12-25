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
    var tuner = TunerSession()
    var practice = PracticeSession()
    let voice: VoiceCoach

    @Published var instrument: Instrument = .guitar
    @Published var selection: SidebarItem = .home
    @Published var livePitch: PitchEstimate?
    @Published var liveHarmony: HarmonyEstimate?
    @Published var statusLine = "Ready."
    @Published var commandHint = "Say continue, restart, or slower."

    private var timer: Timer?
    private var lastSpokenFeedback = ""
    private var cancellables: Set<AnyCancellable> = []

    init() {
        voice = VoiceCoach(player: tones)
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
        practice.load(piece, mode: settings.pianoPlayMode, policy: settings.mistakePolicy)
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
        practice.stop()
        selection = .noteReading
        speak("Note reading. Learn the staff, then name each note or play it.")
    }

    func startPractice() async {
        if practice.piece?.instrument == .guitar {
            practice.mode = settings.pianoPlayMode == .slow ? .slow : .listen
        } else {
            practice.mode = settings.pianoPlayMode
        }
        practice.policy = settings.mistakePolicy
        if settings.useMicrophone {
            await microphone.start()
        }
        practice.start()
        speak(practice.feedback.spoken)
        lastSpokenFeedback = practice.feedback.spoken
    }

    func stopPractice() {
        practice.stop()
        microphone.stop()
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
            practice.continueAfterMistake()
            speak("Continuing.")
        } else if text.contains("restart") || text.contains("back") || text.contains("previous") {
            practice.restartFromPreviousChord()
            speak("Back to the previous chord.")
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

    private func tick() {
        let samples = microphone.latest(count: 4096)
        if selection == .tuner {
            let estimate = PitchDetector.yin(samples: samples, sampleRate: microphone.sampleRate, minHz: 70, maxHz: 400, a4: settings.concertA)
            livePitch = estimate
            tuner.update(estimate: estimate, a4: settings.concertA)
            return
        }

        livePitch = PitchDetector.yin(samples: samples, sampleRate: microphone.sampleRate, a4: settings.concertA)
        liveHarmony = PitchDetector.harmony(samples: samples, sampleRate: microphone.sampleRate, a4: settings.concertA)

        guard practice.phase == .listening else { return }
        practice.tick(
            samples: samples,
            sampleRate: microphone.sampleRate,
            a4: settings.concertA,
            tempoScale: settings.tempoScale
        )
        handlePracticeSpeech()
    }

    private func handlePracticeSpeech() {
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
