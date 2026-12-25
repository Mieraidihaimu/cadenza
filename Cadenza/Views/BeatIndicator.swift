import SwiftUI

/// A light for each beat of the bar, and the count before the music starts.
struct BeatIndicator: View {
    let beat: Double
    let beatsPerBar: Int?
    let countIn: Int?

    private var lights: Int { beatsPerBar ?? 1 }

    private var litIndex: Int {
        let whole = Int((beat + 0.001).rounded(.down))
        return ((whole % lights) + lights) % lights
    }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<lights, id: \.self) { index in
                Circle()
                    .fill(index == litIndex && isOnBeat ? (index == 0 ? CadenzaTheme.gold : CadenzaTheme.cream) : CadenzaTheme.panelRaised)
                    .frame(width: 11, height: 11)
            }
            if let countIn {
                Text("Count-in \(countIn)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(CadenzaTheme.gold)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(countIn.map { "Count-in \($0)" } ?? "Beat \(litIndex + 1)")
    }

    private var isOnBeat: Bool {
        beat - beat.rounded(.down) < 0.6
    }
}
