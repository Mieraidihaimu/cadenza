import SwiftUI

struct TunerView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        VStack(spacing: 28) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Guitar tuner")
                        .font(.system(size: 34, weight: .semibold, design: .serif))
                        .foregroundStyle(CadenzaTheme.cream)
                    Text("Standard tuning, low E to high E. Play one string at a time.")
                        .foregroundStyle(CadenzaTheme.muted)
                }
                Spacer()
                Toggle("Find string automatically", isOn: $model.tuner.autoDetect)
                    .toggleStyle(.switch)
                    .foregroundStyle(CadenzaTheme.cream)
            }

            HStack(spacing: 10) {
                ForEach(GuitarString.allCases.reversed()) { string in
                    Button {
                        model.tuner.autoDetect = false
                        model.tuner.selected = string
                        model.tuner.update(estimate: nil, a4: settings.concertA)
                        model.objectWillChange.send()
                    } label: {
                        VStack(spacing: 6) {
                            Text(string.label)
                                .font(.title.weight(.semibold))
                            Text(Pitch.name(midi: string.openMIDI))
                                .font(.caption)
                        }
                        .frame(width: 72, height: 72)
                        .background(model.tuner.selected == string ? CadenzaTheme.gold : CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(model.tuner.selected == string ? CadenzaTheme.ink : CadenzaTheme.cream)
                    }
                    .buttonStyle(.plain)
                }
            }

            ZStack {
                Circle()
                    .stroke(CadenzaTheme.panelRaised, lineWidth: 18)
                    .frame(width: 260, height: 260)
                Circle()
                    .trim(from: 0, to: 0.5)
                    .stroke(model.tuner.reading.locked ? CadenzaTheme.good : CadenzaTheme.gold, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                    .rotationEffect(.degrees(180))
                    .frame(width: 260, height: 260)
                VStack(spacing: 6) {
                    Text(model.tuner.selected.spokenName.uppercased())
                        .font(.caption)
                        .foregroundStyle(CadenzaTheme.muted)
                    Text(model.livePitch.map { Pitch.name(midi: $0.midi) } ?? "—")
                        .font(.system(size: 48, weight: .semibold, design: .serif))
                        .foregroundStyle(CadenzaTheme.cream)
                    Text(centsLabel)
                        .font(.title3)
                        .foregroundStyle(model.tuner.reading.locked ? CadenzaTheme.good : CadenzaTheme.gold)
                }
            }

            NeedleView(cents: model.tuner.reading.cents, locked: model.tuner.reading.locked)
                .frame(height: 36)
                .padding(.horizontal, 80)

            Text(model.tuner.reading.status)
                .font(.title3)
                .foregroundStyle(CadenzaTheme.cream)

            if let error = model.microphone.lastError {
                Text(error).foregroundStyle(CadenzaTheme.bad)
            } else if model.microphone.permissionDenied {
                Text("Microphone access is required to tune a real guitar.")
                    .foregroundStyle(CadenzaTheme.bad)
            }

            HStack {
                Button("Hear target pitch") {
                    model.tones.play(midis: [model.tuner.selected.openMIDI], duration: 1.1, instrument: .guitar, a4: settings.concertA)
                    model.speak("This is \(model.tuner.selected.spokenName).")
                }
                Button("Speak tuning tip") {
                    model.speak(model.tuner.reading.status)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(CadenzaTheme.gold)

            Spacer()
        }
        .padding(32)
        .background(CadenzaTheme.ink)
        .task {
            await model.microphone.start()
        }
        .onDisappear {
            if model.practice.phase != .listening {
                model.microphone.stop()
            }
        }
    }

    private var centsLabel: String {
        guard model.tuner.reading.frequency != nil else { return "Waiting for a string" }
        let cents = model.tuner.reading.cents
        if abs(cents) < 0.5 { return "In tune" }
        return String(format: "%+.0f cents", cents)
    }
}

struct NeedleView: View {
    var cents: Double
    var locked: Bool

    var body: some View {
        GeometryReader { geo in
            let clamped = max(-50, min(50, cents))
            let x = geo.size.width * (0.5 + clamped / 100)
            ZStack(alignment: .leading) {
                Capsule().fill(CadenzaTheme.panelRaised)
                Capsule()
                    .fill(locked ? CadenzaTheme.good : CadenzaTheme.gold)
                    .frame(width: 6)
                    .offset(x: x - 3)
                Text("♭").position(x: 16, y: geo.size.height / 2).foregroundStyle(CadenzaTheme.muted)
                Text("♯").position(x: geo.size.width - 16, y: geo.size.height / 2).foregroundStyle(CadenzaTheme.muted)
            }
        }
    }
}
