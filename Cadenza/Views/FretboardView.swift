import SwiftUI

struct FretboardView: View {
    var highlighted: [GuitarPosition]
    var heardMIDI: Int?
    var onPlay: (GuitarPosition) -> Void

    private let frets = 8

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
                                            .frame(width: 12, height: 12)
                                    }
                                }
                                .frame(height: 22)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(8)
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 14))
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
