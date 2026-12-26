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
                    .disabled(model.tuner.isPlayingReference)
                    .foregroundStyle(CadenzaTheme.cream)
            }

            HStack(spacing: 10) {
                ForEach(GuitarString.allCases.reversed()) { string in
                    Button {
                        model.tuner.select(string, a4: settings.concertA)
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

            HStack {
                Button(model.tuner.isPlayingReference ? "Stop MIDI tone" : "Play MIDI tone") {
                    if model.tuner.isPlayingReference {
                        model.tuner.stopReference()
                    } else {
                        model.voice.stop()
                        model.tuner.playReference(a4: settings.concertA)
                    }
                }
                Button("Hear guitar note") {
                    model.voice.stop()
                    model.tuner.playGuitarNote(a4: settings.concertA)
                }
                Button("Speak tuning tip") {
                    model.speak(model.tuner.reading.status)
                }
                .disabled(model.tuner.isPlayingReference)
            }
            .buttonStyle(.borderedProminent)
            .tint(CadenzaTheme.gold)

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
                    Text(displayedPitch)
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

            Text(model.tuner.isPlayingReference
                ? "Match the open string by ear. Stop the tone to check the meter."
                : model.tuner.reading.status)
                .font(.title3)
                .foregroundStyle(CadenzaTheme.cream)

            if let error = model.tuner.referenceError {
                Text(error).foregroundStyle(CadenzaTheme.bad)
            } else if settings.useMicrophone, model.microphone.permissionDenied {
                Text("Enable microphone access to use the meter. You can still tune by ear.")
                    .foregroundStyle(CadenzaTheme.muted)
            } else if settings.useMicrophone, let error = model.microphone.lastError {
                Text(error).foregroundStyle(CadenzaTheme.bad)
            }

            Spacer()
        }
        .padding(32)
        .background(CadenzaTheme.ink)
        .task(id: settings.useMicrophone) {
            if settings.useMicrophone {
                await model.microphone.start()
            } else {
                model.microphone.stop()
                model.tuner.update(estimate: nil, a4: settings.concertA)
            }
        }
        .onChange(of: settings.concertA) { _, a4 in
            if model.tuner.isPlayingReference { model.tuner.playReference(a4: a4) }
        }
        .onDisappear {
            model.tuner.stopReference()
            if model.practice.phase != .listening {
                model.microphone.stop()
            }
        }
    }

    private var displayedPitch: String {
        if model.tuner.isPlayingReference { return Pitch.name(midi: model.tuner.selected.openMIDI) }
        return model.tuner.reading.heardMIDI.map(Pitch.name(midi:)) ?? "—"
    }

    private var centsLabel: String {
        if model.tuner.isPlayingReference { return "Reference pitch" }
        guard settings.useMicrophone else { return "Tune by ear" }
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
