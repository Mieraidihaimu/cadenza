import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings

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
