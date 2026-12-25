import SwiftUI

struct PianoHighwayView: View {
    let notes: [HighwayNote]
    let playhead: Double
    var height: CGFloat = PianoHighway.height

    var body: some View {
        Canvas { context, size in
            let lane = PianoKeyboardLayout.whiteKeyWidth + PianoKeyboardLayout.whiteKeySpacing
            for (index, midi) in PianoKeyboardLayout.whiteKeys.enumerated() where Pitch.pitchClass(midi) == 0 {
                let x = CGFloat(index) * lane
                var line = Path()
                line.move(to: CGPoint(x: x, y: 0))
                line.addLine(to: CGPoint(x: x, y: size.height))
                context.stroke(line, with: .color(CadenzaTheme.gold.opacity(0.18)), lineWidth: 1)
            }

            for note in notes {
                guard let frame = PianoKeyboardLayout.frame(for: note.midi) else { continue }
                let bar = PianoHighway.bar(for: note, playhead: playhead, height: size.height)
                let rect = CGRect(x: frame.x + 1, y: bar.y, width: max(4, frame.width - 2), height: bar.height)
                guard rect.maxY > 0, rect.minY < size.height else { continue }
                let clipped = rect.intersection(CGRect(origin: .zero, size: size))
                guard !clipped.isNull, clipped.height > 0 else { continue }
                let color = note.isLeftHand ? CadenzaTheme.wait : CadenzaTheme.gold
                context.fill(Path(roundedRect: clipped, cornerRadius: 3), with: .color(color.opacity(0.92)))
                if clipped.height >= 16, clipped.width >= 14 {
                    let label = Text(Pitch.name(midi: note.midi))
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(CadenzaTheme.ink)
                    context.draw(label, at: CGPoint(x: clipped.midX, y: clipped.minY + 8), anchor: .center)
                }
            }

            var strike = Path()
            strike.move(to: CGPoint(x: 0, y: size.height - 1))
            strike.addLine(to: CGPoint(x: size.width, y: size.height - 1))
            context.stroke(strike, with: .color(CadenzaTheme.cream.opacity(0.85)), lineWidth: 2)
        }
        .frame(width: PianoKeyboardLayout.width, height: height)
        .background(CadenzaTheme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .accessibilityLabel("Falling notes. Blue is the left hand, gold is the right hand. Longer bars are held longer.")
    }
}
