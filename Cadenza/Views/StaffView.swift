import SwiftUI

struct StaffView: View {
    var notes: [StaffNote]
    var highlightID: String? = nil
    var showNames: Bool = false
    var grandStaff: Bool = false
    var keyFifths: Int = 0
    var beatsPerBar: Int? = nil
    /// VoiceOver describes what is drawn instead of naming it, so it does not answer a question.
    var hidesAnswer: Bool = false

    private let lineSpacing: CGFloat = 12
    private let noteSpacing: CGFloat = 36

    var body: some View {
        let hasTwoStaves = grandStaff || usesBothClefs
        Canvas { context, size in
            let painter = StaffPainter(context: context, lineSpacing: lineSpacing)
            if hasTwoStaves {
                drawStaff(painter, size: size, clef: .treble, originY: 16)
                drawStaff(painter, size: size, clef: .bass, originY: 108)
                painter.brace(x: 12, top: 16, bottom: 108 + lineSpacing * 4)
            } else {
                drawStaff(painter, size: size, clef: notes.first?.clef ?? .treble, originY: 28)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: hasTwoStaves ? 188 : 112)
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityLabel(accessibilityText)
    }

    private var usesBothClefs: Bool {
        Set(notes.map(\.clef)).count > 1
    }

    private var accessibilityText: String {
        if hidesAnswer { return drawnDescription }
        let key = keyFifths == 0 ? "" : ", key signature of \(KeySignature.majorKeyName(fifths: keyFifths))"
        if notes.isEmpty { return "Empty music staff\(key)" }
        let names = notes.map { "\($0.spokenName) \(NoteValue(beats: $0.durationBeats).name)" }.joined(separator: ", ")
        return "Staff showing \(names)\(key)"
    }

    var drawnDescription: String {
        var parts = notes.map { note in
            let value = NoteValue(beats: note.durationBeats)
            var look = value.isFilled ? "filled note" : "open note"
            look += value.hasStem ? " with a stem" : " without a stem"
            if value.flags > 0 { look += " and \(value.flags == 1 ? "a flag" : "two flags")" }
            if value.isDotted { look += " and a dot" }
            if note.written.alteration != 0 { look += ", \(note.written.alteration > 0 ? "sharp" : "flat") sign in front" }
            let step = note.written.staffStep(clef: note.clef)
            let place = switch step {
            case 0...8: step.isMultiple(of: 2) ? "on line \(step / 2 + 1)" : "in space \((step + 1) / 2)"
            case ..<0: "\(-step) steps below the bottom line"
            default: "\(step - 8) steps above the top line"
            }
            return "\(look), \(place), \(note.clef.title) clef"
        }
        if keyFifths != 0 {
            let count = abs(keyFifths)
            parts.append("\(count) \(keyFifths > 0 ? "sharp" : "flat")\(count == 1 ? "" : "s") after the clef")
        }
        return "Staff showing " + (parts.isEmpty ? "no notes and no sharps or flats" : parts.joined(separator: ", "))
    }

    private func drawStaff(_ painter: StaffPainter, size: CGSize, clef: Clef, originY: CGFloat) {
        let left: CGFloat = 58
        painter.staffLines(from: left, to: size.width - 18, originY: originY)
        painter.clef(clef, x: 30, originY: originY)
        var x = painter.keySignature(fifths: keyFifths, clef: clef, x: left + 12, originY: originY)
        if let beatsPerBar {
            x += 6
            painter.timeSignature(beatsPerBar: beatsPerBar, x: x, originY: originY)
            x += 6
        }
        // On a grand staff, keep each clef's notes in their own column so middle C can be read on both staves.
        x += (grandStaff || usesBothClefs) && clef == .bass ? noteSpacing + 24 : 24

        var tracker = AccidentalTracker(keyFifths: keyFifths)
        var beat = 0.0
        for note in notes where note.clef == clef {
            if let beatsPerBar, beat > 0, beat.truncatingRemainder(dividingBy: Double(beatsPerBar)) < 0.001 {
                painter.barLine(x: x - noteSpacing * 0.25, originY: originY)
                x += noteSpacing * 0.5
                tracker.startBar()
            }
            draw(note, accidental: tracker.mark(for: note.written), painter: painter, x: x, originY: originY)
            beat += note.durationBeats
            x += noteSpacing * (note.durationBeats >= 2 ? 1.4 : 1)
        }
    }

    private func draw(_ note: StaffNote, accidental: Accidental?, painter: StaffPainter, x: CGFloat, originY: CGFloat) {
        let step = note.written.staffStep(clef: note.clef)
        let color = note.id == highlightID ? CadenzaTheme.gold : CadenzaTheme.cream
        painter.notes(
            [StaffPainter.Head(step: step, accidental: accidental, color: color)],
            value: NoteValue(beats: note.durationBeats),
            x: x,
            originY: originY,
            stemUp: StaffLayout.stemUp(step: step),
            stemColor: color
        )
        guard showNames else { return }
        let label = Text(note.name)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(CadenzaTheme.gold)
        // Ledger notes sit outside the staff, so a name under the staff lands on the notehead.
        if step < 0 || step > 8 {
            painter.context.draw(label, at: CGPoint(x: x + 14, y: painter.y(step: step, originY: originY)), anchor: .leading)
        } else {
            let isBelow = note.clef == .bass || !(grandStaff || usesBothClefs)
            painter.context.draw(label, at: CGPoint(x: x, y: isBelow ? originY + lineSpacing * 4 + 18 : originY - 12), anchor: .center)
        }
    }
}
