import SwiftUI

/// Draws the parts of a staff. The note-reading lessons and the scrolling score share it.
struct StaffPainter {
    var context: GraphicsContext
    var lineSpacing: CGFloat = 12

    /// Room taken by one sharp or flat in a key signature.
    static let signatureSpacing: CGFloat = 10

    func y(step: Int, originY: CGFloat) -> CGFloat {
        originY + lineSpacing * 4 - CGFloat(step) * (lineSpacing / 2)
    }

    func staffLines(from left: CGFloat, to right: CGFloat, originY: CGFloat) {
        for line in 0..<5 {
            let y = originY + CGFloat(line) * lineSpacing
            stroke(from: CGPoint(x: left, y: y), to: CGPoint(x: right, y: y), color: CadenzaTheme.cream.opacity(0.85), width: 1.2)
        }
    }

    func clef(_ clef: Clef, x: CGFloat, originY: CGFloat, octaveLower: Bool = false) {
        let scale = lineSpacing / 12
        let label = Text(clef == .treble ? "𝄞" : "𝄢")
            .font(.system(size: (clef == .treble ? 46 : 40) * scale))
            .foregroundStyle(CadenzaTheme.gold)
        context.draw(label, at: CGPoint(x: x, y: originY + lineSpacing * (clef == .treble ? 1.7 : 1.5)), anchor: .center)
        if octaveLower {
            let eight = Text("8").font(.system(size: 10, weight: .bold)).foregroundStyle(CadenzaTheme.gold)
            context.draw(eight, at: CGPoint(x: x, y: originY + lineSpacing * 5.6), anchor: .center)
        }
    }

    /// Returns the x position after the signature.
    @discardableResult
    func keySignature(fifths: Int, clef: Clef, x: CGFloat, originY: CGFloat) -> CGFloat {
        var cursor = x
        for step in KeySignature.staffSteps(fifths: fifths, clef: clef) {
            accidental(fifths > 0 ? .sharp : .flat, at: CGPoint(x: cursor, y: y(step: step, originY: originY)), color: CadenzaTheme.gold)
            cursor += Self.signatureSpacing
        }
        return cursor
    }

    func timeSignature(beatsPerBar: Int, x: CGFloat, originY: CGFloat) {
        for (text, line) in [("\(beatsPerBar)", 1.0), ("4", 3.0)] {
            let label = Text(text).font(.system(size: lineSpacing * 1.9, weight: .heavy, design: .serif)).foregroundStyle(CadenzaTheme.cream)
            context.draw(label, at: CGPoint(x: x, y: originY + lineSpacing * line), anchor: .center)
        }
    }

    func barLine(x: CGFloat, originY: CGFloat, height: CGFloat? = nil) {
        stroke(
            from: CGPoint(x: x, y: originY),
            to: CGPoint(x: x, y: originY + (height ?? lineSpacing * 4)),
            color: CadenzaTheme.cream.opacity(0.7),
            width: 1.2
        )
    }

    func accidental(_ accidental: Accidental, at point: CGPoint, color: Color) {
        let mark = Text(accidental.symbol).font(.system(size: lineSpacing * 1.4, weight: .semibold)).foregroundStyle(color)
        context.draw(mark, at: CGPoint(x: point.x, y: point.y - (accidental == .flat ? lineSpacing * 0.2 : 0)), anchor: .center)
    }

    struct Head {
        var step: Int
        var accidental: Accidental?
        var color: Color
    }

    /// One or more note heads on a shared stem.
    func notes(_ heads: [Head], value: NoteValue, x: CGFloat, originY: CGFloat, stemUp: Bool, stemColor: Color) {
        guard let low = heads.map(\.step).min(), let high = heads.map(\.step).max() else { return }
        let halfWidth = lineSpacing * 0.58
        let halfHeight = lineSpacing * 0.42
        for ledger in Set(StaffLayout.ledgerSteps(for: low) + StaffLayout.ledgerSteps(for: high)) {
            let y = y(step: ledger, originY: originY)
            stroke(from: CGPoint(x: x - lineSpacing, y: y), to: CGPoint(x: x + lineSpacing, y: y), color: CadenzaTheme.cream.opacity(0.9), width: 1.2)
        }
        for head in heads {
            let y = y(step: head.step, originY: originY)
            let shape = Path(ellipseIn: CGRect(x: x - halfWidth, y: y - halfHeight, width: halfWidth * 2, height: halfHeight * 2))
            if value.isFilled {
                context.fill(shape, with: .color(head.color))
            } else {
                context.stroke(shape, with: .color(head.color), lineWidth: 2)
            }
            if value.isDotted {
                // A dot beside a line note moves up into the space.
                let dotY = head.step.isMultiple(of: 2) ? y - lineSpacing / 2 : y
                context.fill(Path(ellipseIn: CGRect(x: x + halfWidth + 4, y: dotY - 1.8, width: 3.6, height: 3.6)), with: .color(head.color))
            }
            if let mark = head.accidental {
                accidental(mark, at: CGPoint(x: x - lineSpacing * 1.3, y: y), color: head.color)
            }
        }
        guard value.hasStem else { return }
        let length = lineSpacing * 2.8
        let stemX = stemUp ? x + halfWidth - 0.6 : x - halfWidth + 0.6
        let start = CGPoint(x: stemX, y: y(step: stemUp ? low : high, originY: originY))
        let end = CGPoint(x: stemX, y: y(step: stemUp ? high : low, originY: originY) + (stemUp ? -length : length))
        stroke(from: start, to: end, color: stemColor, width: 1.4)
        for flag in 0..<value.flags {
            let direction: CGFloat = stemUp ? 1 : -1
            let top = CGPoint(x: end.x, y: end.y + direction * CGFloat(flag) * lineSpacing * 0.6)
            var path = Path()
            path.move(to: top)
            path.addQuadCurve(
                to: CGPoint(x: top.x + lineSpacing * 0.7, y: top.y + direction * lineSpacing * 1.6),
                control: CGPoint(x: top.x + lineSpacing * 0.9, y: top.y + direction * lineSpacing * 0.7)
            )
            context.stroke(path, with: .color(stemColor), lineWidth: 2)
        }
    }

    func tie(from start: CGPoint, to end: CGPoint, below: Bool, color: Color) {
        var path = Path()
        path.move(to: start)
        path.addQuadCurve(to: end, control: CGPoint(x: (start.x + end.x) / 2, y: start.y + (below ? 12 : -12)))
        context.stroke(path, with: .color(color), lineWidth: 1.6)
    }

    func rest(_ value: NoteValue, x: CGFloat, originY: CGFloat, color: Color) {
        let width = lineSpacing * 1.1
        switch value.base {
        case 4:
            context.fill(Path(CGRect(x: x - width / 2, y: originY + lineSpacing, width: width, height: lineSpacing / 2)), with: .color(color))
        case 2:
            context.fill(Path(CGRect(x: x - width / 2, y: originY + lineSpacing * 1.5, width: width, height: lineSpacing / 2)), with: .color(color))
        default:
            let symbol = value.base == 1 ? "𝄽" : value.base == 0.5 ? "𝄾" : "𝄿"
            let label = Text(symbol).font(.system(size: lineSpacing * 2.6)).foregroundStyle(color)
            context.draw(label, at: CGPoint(x: x, y: originY + lineSpacing * 2), anchor: .center)
        }
        if value.isDotted {
            context.fill(Path(ellipseIn: CGRect(x: x + width / 2 + 3, y: originY + lineSpacing * 1.35, width: 3.6, height: 3.6)), with: .color(color))
        }
    }

    func brace(x: CGFloat, top: CGFloat, bottom: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: x, y: top))
        path.addQuadCurve(to: CGPoint(x: x, y: (top + bottom) / 2), control: CGPoint(x: x - 10, y: top + 18))
        path.addQuadCurve(to: CGPoint(x: x, y: bottom), control: CGPoint(x: x - 10, y: bottom - 18))
        context.stroke(path, with: .color(CadenzaTheme.gold.opacity(0.8)), lineWidth: 2)
    }

    private func stroke(from start: CGPoint, to end: CGPoint, color: Color, width: CGFloat) {
        var path = Path()
        path.move(to: start)
        path.addLine(to: end)
        context.stroke(path, with: .color(color), lineWidth: width)
    }
}
