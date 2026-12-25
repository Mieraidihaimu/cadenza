import SwiftUI

struct PianoKeyboardView: View {
    var highlighted: [Int]
    var heard: [Int] = []
    var startMIDI: Int = 48
    var keyCount: Int = 29
    var onPlay: (Int) -> Void

    var body: some View {
        let whites = whiteKeys
        GeometryReader { geo in
            let whiteWidth = geo.size.width / CGFloat(whites.count)
            ZStack(alignment: .topLeading) {
                HStack(spacing: 2) {
                    ForEach(whites, id: \.self) { midi in
                        Button {
                            onPlay(midi)
                        } label: {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(color(for: midi, black: false))
                                .overlay(alignment: .bottom) {
                                    Text(Pitch.name(midi: midi))
                                        .font(.system(size: 9))
                                        .foregroundStyle(CadenzaTheme.ink.opacity(0.7))
                                        .padding(.bottom, 6)
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                ForEach(blackKeys, id: \.self) { midi in
                    if let index = whites.firstIndex(of: midi - 1) {
                        Button {
                            onPlay(midi)
                        } label: {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(color(for: midi, black: true))
                                .frame(width: whiteWidth * 0.62, height: geo.size.height * 0.62)
                        }
                        .buttonStyle(.plain)
                        .offset(x: CGFloat(index + 1) * whiteWidth - whiteWidth * 0.31)
                    }
                }
            }
        }
        .frame(height: 132)
    }

    private var whiteKeys: [Int] {
        (startMIDI..<(startMIDI + keyCount)).filter { ![1, 3, 6, 8, 10].contains(Pitch.pitchClass($0)) }
    }

    private var blackKeys: [Int] {
        (startMIDI..<(startMIDI + keyCount)).filter { [1, 3, 6, 8, 10].contains(Pitch.pitchClass($0)) }
    }

    private func color(for midi: Int, black: Bool) -> Color {
        if heard.contains(midi) { return CadenzaTheme.bad }
        if highlighted.contains(midi) { return CadenzaTheme.gold }
        return black ? CadenzaTheme.ink : CadenzaTheme.cream
    }
}
