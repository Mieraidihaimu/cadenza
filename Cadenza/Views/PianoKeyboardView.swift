import SwiftUI

struct PianoKeyboardView: View {
    var highlighted: [Int]
    var heard: [Int] = []
    var onPlay: (Int) -> Void

    private let whiteKeyWidth: CGFloat = 26
    private let whiteKeySpacing: CGFloat = 1
    private let keyboardHeight: CGFloat = 132

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Full keyboard")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CadenzaTheme.gold)
                Text("88 keys · A0 to C8")
                    .font(.caption)
                    .foregroundStyle(CadenzaTheme.muted)
                Spacer()
                Text("Scroll to reach every octave")
                    .font(.caption)
                    .foregroundStyle(CadenzaTheme.muted)
            }

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: true) {
                    keyboard
                        .padding(.vertical, 4)
                }
                .onAppear { scroll(proxy, animated: false) }
                .onChange(of: highlighted) { _, _ in
                    scroll(proxy, animated: true)
                }
            }
        }
    }

    private var keyboard: some View {
        let whites = whiteKeys
        let width = CGFloat(whites.count) * whiteKeyWidth + CGFloat(max(whites.count - 1, 0)) * whiteKeySpacing
        return ZStack(alignment: .topLeading) {
            HStack(spacing: whiteKeySpacing) {
                ForEach(whites, id: \.self) { midi in
                    Button {
                        onPlay(midi)
                    } label: {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(color(for: midi, black: false))
                            .overlay(alignment: .bottom) {
                                if Pitch.pitchClass(midi) == 0 || midi == PianoKeyboard.lowestMIDI || midi == PianoKeyboard.highestMIDI {
                                    Text(Pitch.name(midi: midi))
                                        .font(.system(size: 8, weight: midi == 60 ? .bold : .regular))
                                        .foregroundStyle(CadenzaTheme.ink.opacity(midi == 60 ? 0.95 : 0.7))
                                        .padding(.bottom, 6)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .frame(width: whiteKeyWidth, height: keyboardHeight)
                    .id(midi)
                    .accessibilityLabel(Pitch.spokenName(midi: midi))
                }
            }

            ForEach(blackKeys, id: \.self) { midi in
                if let index = whites.firstIndex(of: midi - 1) {
                    Button {
                        onPlay(midi)
                    } label: {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(color(for: midi, black: true))
                            .frame(width: whiteKeyWidth * 0.62, height: keyboardHeight * 0.62)
                    }
                    .buttonStyle(.plain)
                    .offset(x: CGFloat(index + 1) * (whiteKeyWidth + whiteKeySpacing) - whiteKeyWidth * 0.31)
                    .id(midi)
                    .accessibilityLabel(Pitch.spokenName(midi: midi))
                }
            }
        }
        .frame(width: width, height: keyboardHeight, alignment: .topLeading)
    }

    private var whiteKeys: [Int] {
        (PianoKeyboard.lowestMIDI...PianoKeyboard.highestMIDI).filter { ![1, 3, 6, 8, 10].contains(Pitch.pitchClass($0)) }
    }

    private var blackKeys: [Int] {
        (PianoKeyboard.lowestMIDI...PianoKeyboard.highestMIDI).filter { [1, 3, 6, 8, 10].contains(Pitch.pitchClass($0)) }
    }

    private func color(for midi: Int, black: Bool) -> Color {
        if heard.contains(midi) { return CadenzaTheme.bad }
        if highlighted.contains(midi) { return CadenzaTheme.gold }
        return black ? CadenzaTheme.ink : CadenzaTheme.cream
    }

    private func scroll(_ proxy: ScrollViewProxy, animated: Bool) {
        let target = scrollTarget
        if animated {
            withAnimation(.easeInOut(duration: 0.25)) {
                proxy.scrollTo(target, anchor: .center)
            }
        } else {
            proxy.scrollTo(target, anchor: .center)
        }
    }

    /// Centre the span of both hands so the left-hand and right-hand notes stay on screen together.
    private var scrollTarget: Int {
        guard let low = highlighted.min(), let high = highlighted.max() else { return 60 }
        let middle = (low + high) / 2
        return highlighted.min(by: { abs($0 - middle) < abs($1 - middle) }) ?? middle
    }
}
