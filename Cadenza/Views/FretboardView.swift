import SwiftUI

struct FretboardView: View {
    var highlighted: [GuitarPosition]
    var heardMIDI: Int?
    /// Left-hand finger for the highlighted note. 0 is an open string.
    var finger: Int?
    var frets = 8
    var onPlay: (GuitarPosition) -> Void


    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(" ")
                    .frame(width: 36)
                ForEach(0...frets, id: \.self) { fret in
                    Text(fret == 0 ? "open" : "\(fret)")
                        .font(.caption2)
                        .foregroundStyle(CadenzaTheme.muted)
                        .frame(maxWidth: .infinity)
                }
            }
            ForEach(GuitarString.allCases) { string in
                HStack(spacing: 4) {
                    Text(string.label)
                        .font(.headline)
                        .foregroundStyle(CadenzaTheme.gold)
                        .frame(width: 36)
                    ForEach(0...frets, id: \.self) { fret in
                        let position = GuitarPosition(string: string.rawValue, fret: fret)
                        Button {
                            onPlay(position)
                        } label: {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(color(for: position))
                                .overlay {
                                    if highlighted.contains(position) {
                                        Circle()
                                            .fill(CadenzaTheme.ink)
                                            .frame(width: finger == nil ? 12 : 18, height: finger == nil ? 12 : 18)
                                        if let finger {
                                            Text("\(finger)")
                                                .font(.system(size: 12, weight: .heavy))
                                                .foregroundStyle(CadenzaTheme.gold)
                                        }
                                    }
                                }
                                .frame(height: 22)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(accessibilityLabel(for: position))
                    }
                }
            }
        }
        .padding(8)
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 14))
    }

    private func accessibilityLabel(for position: GuitarPosition) -> String {
        guard highlighted.contains(position), let finger else { return position.label }
        return finger == 0 ? "\(position.label), open string" : "\(position.label), finger \(finger)"
    }

    private func color(for position: GuitarPosition) -> Color {
        if let heardMIDI, heardMIDI == position.midi, highlighted.contains(where: { $0.midi == heardMIDI }) {
            return CadenzaTheme.good
        }
        if highlighted.contains(position) { return CadenzaTheme.gold }
        if let heardMIDI, heardMIDI == position.midi { return CadenzaTheme.bad.opacity(0.8) }
        return CadenzaTheme.panelRaised
    }
}
