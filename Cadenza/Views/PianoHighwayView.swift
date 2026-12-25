import SwiftUI

struct PianoHighwayView: View {
    let notes: [HighwayNote]
    let playhead: Double
    var showsFingers = true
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
                // The gap separates repeated notes.
                let rect = CGRect(x: frame.x + 1, y: bar.y + 1, width: max(4, frame.width - 2), height: bar.height - 2)
                guard rect.maxY > 0, rect.minY < size.height else { continue }
                let clipped = rect.intersection(CGRect(origin: .zero, size: size))
                guard !clipped.isNull, clipped.height > 0 else { continue }
                let color = note.isLeftHand ? CadenzaTheme.wait : CadenzaTheme.gold
                context.fill(Path(roundedRect: clipped, cornerRadius: 3), with: .color(color.opacity(note.isAccompaniment ? 0.3 : 0.92)))
                if clipped.height >= (showsFingers ? 28 : 16), clipped.width >= 14 {
                    let label = Text(Pitch.name(midi: note.midi))
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(CadenzaTheme.ink)
                    context.draw(label, at: CGPoint(x: clipped.midX, y: clipped.minY + 8), anchor: .center)
                }
                if showsFingers, !note.isAccompaniment, let finger = note.finger, clipped.height >= 12 {
                    let number = Text("\(finger)")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(CadenzaTheme.ink)
                    context.draw(number, at: CGPoint(x: clipped.midX, y: clipped.maxY - 8), anchor: .center)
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
        .accessibilityLabel("Falling notes. Blue is the left hand, gold is the right hand. Longer bars are held longer. Numbers show which finger to use.")
    }
}
