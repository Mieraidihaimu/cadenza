import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings

    @State private var isConfirmingReset = false

    private var midiStatus: String {
        if let error = model.midi.lastError { return error }
        guard model.midi.isConnected else { return "No MIDI keyboard found. Plug one in at any time." }
        let names = model.midi.sourceNames.joined(separator: ", ")
        return "Connected: \(names). Cadenza stops using the microphone for piano once you play a MIDI key."
    }

    var body: some View {
        Form {
            Section("Piano and play mode") {
                Picker("Default mode", selection: $settings.pianoPlayModeRaw) {
                    ForEach(PianoPlayMode.allCases) { mode in
                        Text(mode.title).tag(mode.rawValue)
                    }
                }
                Text(settings.pianoPlayMode.detail)
                    .foregroundStyle(.secondary)
                Picker("When a note or chord is wrong", selection: $settings.mistakePolicyRaw) {
                    ForEach(MistakePolicy.allCases) { policy in
                        Text(policy.title).tag(policy.rawValue)
                    }
                }
                Slider(value: $settings.tempoScale, in: 0.5...1.2, step: 0.05) {
                    Text("Tempo")
                }
                Text("Tempo scale \(settings.tempoScale, format: .number.precision(.fractionLength(2)))")
                    .foregroundStyle(.secondary)
            }

            Section("Beat") {
                Toggle("Metronome", isOn: $settings.metronome)
                Toggle("Count-in before playing", isOn: $settings.countIn)
                Text("Both work in Normal and Guide modes. Slow mode waits for you, so it has no beat. Use headphones with the microphone, so it hears only your playing.")
                    .foregroundStyle(.secondary)
            }

            Section("MIDI keyboard") {
                Toggle("Use a MIDI keyboard", isOn: $settings.useMIDI)
                    .onChange(of: settings.useMIDI) { _, isOn in
                        if !isOn { model.stopUsingMIDI() }
                    }
                Toggle("Play a sound for each MIDI key", isOn: $settings.soundMIDIKeys)
                Text(midiStatus)
                    .foregroundStyle(.secondary)
            }

            Section("On screen") {
                Toggle("Sheet music while playing", isOn: $settings.showSheetMusic)
                Toggle("Finger numbers", isOn: $settings.showFingerNumbers)
            }

            Section("Listening") {
                Toggle("Use the microphone", isOn: $settings.useMicrophone)
                Toggle("Voice coaching", isOn: $settings.voiceCoaching)
                Slider(value: $settings.concertA, in: 430...450, step: 1) {
                    Text("Concert A")
                }
                Text("A4 = \(Int(settings.concertA)) Hz")
                    .foregroundStyle(.secondary)
            }

            Section("ModelServing voice") {
                Toggle("Prefer ModelServing for speech", isOn: $settings.preferModelServing)
                Stepper("Port \(settings.modelServingPort)", value: $settings.modelServingPort, in: 1024...65535)
                Text(model.voice.status)
                    .foregroundStyle(.secondary)
                Button("Check ModelServing") {
                    Task { await model.voice.refresh(port: settings.modelServingPort) }
                }
                Text("Start the daemon from your ModelServing checkout with make start. Cadenza uses Kokoro speech to correct you, Whisper to hear short commands, and local chat when it is available. If the daemon is off, the Mac system voice still speaks.")
                    .foregroundStyle(.secondary)
            }

            Section("Progress") {
                Button("Reset saved progress", role: .destructive) { isConfirmingReset = true }
                    .confirmationDialog("Reset saved progress?", isPresented: $isConfirmingReset) {
                        Button("Reset", role: .destructive) {
                            model.progress.reset()
                            model.progress.refreshDailyPlan(for: model.instrument)
                        }
                    } message: {
                        Text("This removes finished lessons, best tempos and trouble spots.")
                    }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .background(CadenzaTheme.ink)
        .padding()
        .navigationTitle("Settings")
        .preferredColorScheme(.dark)
        .task {
            await model.voice.refresh(port: settings.modelServingPort)
        }
    }
}
