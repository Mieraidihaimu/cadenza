import SwiftUI

struct StaffView: View {
    var notes: [StaffNote]
    var highlightID: String? = nil
    var showNames: Bool = false
    var grandStaff: Bool = false

    private let lineSpacing: CGFloat = 12
    private let noteSpacing: CGFloat = 36

    var body: some View {
        let staffCount = grandStaff || usesBothClefs ? 2 : 1
        let height = staffCount == 2 ? 188.0 : 112.0
        Canvas { context, size in
            if staffCount == 2 {
                drawStaff(context: context, size: size, clef: .treble, originY: 16)
                drawStaff(context: context, size: size, clef: .bass, originY: 108)
                drawBrace(context: context, top: 16, bottom: 108 + lineSpacing * 4)
            } else {
                let clef = notes.first?.clef ?? .treble
                drawStaff(context: context, size: size, clef: clef, originY: 28)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityLabel(accessibilityText)
    }

    private var usesBothClefs: Bool {
        Set(notes.map(\.clef)).count > 1
    }

    private var accessibilityText: String {
        if notes.isEmpty { return "Empty music staff" }
        let names = notes.map { Pitch.spokenName(midi: $0.midi) }.joined(separator: ", ")
        return "Staff showing \(names)"
    }

    private func drawStaff(context: GraphicsContext, size: CGSize, clef: Clef, originY: CGFloat) {
        let left: CGFloat = 58
        let right = size.width - 18
        for line in 0..<5 {
            let y = originY + CGFloat(line) * lineSpacing
            var path = Path()
            path.move(to: CGPoint(x: left, y: y))
            path.addLine(to: CGPoint(x: right, y: y))
            context.stroke(path, with: .color(CadenzaTheme.cream.opacity(0.85)), lineWidth: 1.2)
        }

        let clefLabel = Text(clef == .treble ? "𝄞" : "𝄢")
            .font(.system(size: clef == .treble ? 46 : 40))
            .foregroundStyle(CadenzaTheme.gold)
        let clefY = clef == .treble ? originY + lineSpacing * 1.7 : originY + lineSpacing * 1.5
        context.draw(clefLabel, at: CGPoint(x: 30, y: clefY), anchor: .center)

        let visible = notes.enumerated().filter { $0.element.clef == clef }
        // On a grand staff, keep each clef's notes in their own column so middle C can be read on both staves.
        let columnOffset: CGFloat = (grandStaff || usesBothClefs) && clef == .bass ? noteSpacing : 0
        for (drawIndex, item) in visible.enumerated() {
            let x = left + 36 + columnOffset + CGFloat(drawIndex) * noteSpacing
            drawNote(
                context: context,
                note: item.element,
                x: x,
                originY: originY,
                highlighted: item.element.id == highlightID
            )
        }
    }

    private func drawNote(context: GraphicsContext, note: StaffNote, x: CGFloat, originY: CGFloat, highlighted: Bool) {
        let step = StaffLayout.staffStep(midi: note.midi, clef: note.clef)
        let bottomLineY = originY + lineSpacing * 4
        let y = bottomLineY - CGFloat(step) * (lineSpacing / 2)
        let color = highlighted ? CadenzaTheme.gold : CadenzaTheme.cream

        for ledger in StaffLayout.ledgerSteps(for: step) {
            let ledgerY = bottomLineY - CGFloat(ledger) * (lineSpacing / 2)
            var path = Path()
            path.move(to: CGPoint(x: x - 12, y: ledgerY))
            path.addLine(to: CGPoint(x: x + 12, y: ledgerY))
            context.stroke(path, with: .color(CadenzaTheme.cream.opacity(0.9)), lineWidth: 1.2)
        }

        if let accidental = StaffLayout.accidental(midi: note.midi) {
            let mark = Text(accidental.symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(color)
            context.draw(mark, at: CGPoint(x: x - 16, y: y), anchor: .center)
        }

        let head = CGRect(x: x - 7, y: y - 5, width: 14, height: 10)
        context.fill(Path(ellipseIn: head), with: .color(color))

        var stem = Path()
        if StaffLayout.stemUp(step: step) {
            stem.move(to: CGPoint(x: x + 6.5, y: y))
            stem.addLine(to: CGPoint(x: x + 6.5, y: y - 32))
        } else {
            stem.move(to: CGPoint(x: x - 6.5, y: y))
            stem.addLine(to: CGPoint(x: x - 6.5, y: y + 32))
        }
        context.stroke(stem, with: .color(color), lineWidth: 1.4)

        if showNames {
            let label = Text(Pitch.name(midi: note.midi))
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(CadenzaTheme.gold)
            // Ledger notes sit outside the staff, so a name under the staff lands on the notehead.
            if step < 0 || step > 8 {
                context.draw(label, at: CGPoint(x: x + 14, y: y), anchor: .leading)
            } else {
                let labelY = note.clef == .bass || !(grandStaff || usesBothClefs)
                    ? originY + lineSpacing * 4 + 18
                    : originY - 12
                context.draw(label, at: CGPoint(x: x, y: labelY), anchor: .center)
            }
        }
    }

    private func drawBrace(context: GraphicsContext, top: CGFloat, bottom: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: 12, y: top))
        path.addQuadCurve(to: CGPoint(x: 12, y: (top + bottom) / 2), control: CGPoint(x: 2, y: top + 18))
        path.addQuadCurve(to: CGPoint(x: 12, y: bottom), control: CGPoint(x: 2, y: bottom - 18))
        context.stroke(path, with: .color(CadenzaTheme.gold.opacity(0.8)), lineWidth: 2)
    }
}
