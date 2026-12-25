import SwiftUI

struct PianoKeyboardView: View {
    var highlighted: [Int]
    var heard: [Int] = []
    var highwayNotes: [HighwayNote] = []
    var playheadBeats: Double = 0
    var showsHighway: Bool = false
    var keyHeight: CGFloat? = nil
    var scrollsToHighlight: Bool = true
    var onPlay: (Int) -> Void

    private var keyboardHeight: CGFloat { keyHeight ?? (showsHighway ? 96 : 132) }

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
                if showsHighway {
                    Text("Blue left hand · Gold right hand · Longer bar, longer hold")
                        .font(.caption)
                        .foregroundStyle(CadenzaTheme.muted)
                } else {
                    Text("Scroll to reach every octave")
                        .font(.caption)
                        .foregroundStyle(CadenzaTheme.muted)
                }
            }

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 0) {
                        if showsHighway {
                            PianoHighwayView(notes: highwayNotes, playhead: playheadBeats)
                        }
                        keyboard
                            .padding(.vertical, 4)
                    }
                }
                .onAppear { scroll(proxy, animated: false) }
                .onChange(of: highlighted) { _, keys in
                    // Note reading keeps the keyboard still so a played key does not slide away.
                    // An empty highlight means the learner hid the answer.
                    guard scrollsToHighlight, !keys.isEmpty else { return }
                    scroll(proxy, animated: true)
                }
            }
        }
    }

    private var keyboard: some View {
        let whites = PianoKeyboardLayout.whiteKeys
        return ZStack(alignment: .topLeading) {
            HStack(spacing: PianoKeyboardLayout.whiteKeySpacing) {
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
                    .frame(width: PianoKeyboardLayout.whiteKeyWidth, height: keyboardHeight)
                    .id(midi)
                    .accessibilityLabel(Pitch.spokenName(midi: midi))
                }
            }

            ForEach(PianoKeyboardLayout.blackKeys, id: \.self) { midi in
                if let frame = PianoKeyboardLayout.frame(for: midi) {
                    Button {
                        onPlay(midi)
                    } label: {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(color(for: midi, black: true))
                            .frame(width: frame.width, height: keyboardHeight * 0.62)
                    }
                    .buttonStyle(.plain)
                    .offset(x: frame.x)
                    .id(midi)
                    .accessibilityLabel(Pitch.spokenName(midi: midi))
                }
            }
        }
        .frame(width: PianoKeyboardLayout.width, height: keyboardHeight, alignment: .topLeading)
    }

    private func color(for midi: Int, black: Bool) -> Color {
        if heard.contains(midi), !highlighted.contains(midi) { return CadenzaTheme.bad }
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
