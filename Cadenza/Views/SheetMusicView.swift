import SwiftUI

/// The score of a piece, scrolling past a fixed line that marks the current beat.
struct SheetMusicView: View, Animatable {
    let sheet: SheetMusic
    nonisolated var playhead: Double
    var currentEventID: Int
    var hands: HandPractice

    nonisolated var animatableData: Double {
        get { playhead }
        set { playhead = newValue }
    }

    private static let pixelsPerBeat: CGFloat = 72
    private static let lineSpacing: CGFloat = 9
    private static let trebleY: CGFloat = 38
    private static let bassY: CGFloat = 122

    static func height(for sheet: SheetMusic) -> CGFloat {
        sheet.clefs.count == 2 ? 190 : 112
    }

    var body: some View {
        Canvas { context, size in
            draw(in: context, size: size)
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.height(for: sheet))
        .background(CadenzaTheme.panel, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement()
        .accessibilityLabel("Sheet music\(sheet.keyFifths == 0 ? "" : ", key signature of \(KeySignature.majorKeyName(fifths: sheet.keyFifths))")")
    }

    private func originY(_ clef: Clef) -> CGFloat {
        clef == .treble ? Self.trebleY : Self.bassY
    }

    /// Clef, key and time signature stay put while the notes move.
    private var headerWidth: CGFloat {
        48 + CGFloat(abs(sheet.keyFifths)) * StaffPainter.signatureSpacing + (sheet.beatsPerBar == nil ? 0 : 22)
    }

    private func draw(in context: GraphicsContext, size: CGSize) {
        let painter = StaffPainter(context: context, lineSpacing: Self.lineSpacing)
        let bottom = originY(sheet.clefs.last ?? .treble) + Self.lineSpacing * 4
        for clef in sheet.clefs {
            painter.staffLines(from: 14, to: size.width - 10, originY: originY(clef))
            painter.clef(clef, x: 28, originY: originY(clef), octaveLower: sheet.soundsOctaveLower)
            let x = painter.keySignature(fifths: sheet.keyFifths, clef: clef, x: 48, originY: originY(clef))
            if let beatsPerBar = sheet.beatsPerBar {
                painter.timeSignature(beatsPerBar: beatsPerBar, x: x + 6, originY: originY(clef))
            }
        }
        if sheet.clefs.count == 2 {
            painter.brace(x: 12, top: Self.trebleY, bottom: bottom)
        }

        var clipped = context
        clipped.clip(to: Path(CGRect(x: headerWidth, y: 0, width: size.width - headerWidth, height: size.height)))
        drawMusic(StaffPainter(context: clipped, lineSpacing: Self.lineSpacing), size: size, bottom: bottom)
    }

    private func drawMusic(_ painter: StaffPainter, size: CGSize, bottom: CGFloat) {
        let playheadX = headerWidth + 70
        func x(_ beat: Double) -> CGFloat { playheadX + CGFloat(beat - playhead) * Self.pixelsPerBeat }
        let visible = (headerWidth - 90)...(size.width + 40)

        let band = CGRect(x: playheadX - 14, y: 6, width: 28, height: size.height - 12)
        painter.context.fill(Path(roundedRect: band, cornerRadius: 6), with: .color(CadenzaTheme.gold.opacity(0.16)))

        for beat in sheet.barLines where visible.contains(x(beat)) {
            painter.barLine(x: x(beat) - 24, originY: Self.trebleY, height: bottom - Self.trebleY)
        }
        for rest in sheet.rests where visible.contains(x(rest.beat)) {
            painter.rest(rest.value, x: x(rest.beat), originY: originY(rest.clef), color: CadenzaTheme.muted.opacity(0.7))
        }
        for chord in sheet.chords where visible.contains(x(chord.beat)) {
            let color = color(for: chord)
            let origin = originY(chord.clef)
            let stemUp = stemUp(chord)
            painter.notes(
                chord.heads.map { StaffPainter.Head(step: $0.step, accidental: $0.accidental, color: color) },
                value: chord.value,
                x: x(chord.beat),
                originY: origin,
                stemUp: stemUp,
                stemColor: color
            )
            guard chord.tiesToNext else { continue }
            for head in chord.heads {
                let y = painter.y(step: head.step, originY: origin) + (stemUp ? 6 : -6)
                painter.tie(from: CGPoint(x: x(chord.beat) + 4, y: y), to: CGPoint(x: x(chord.nextBeat) - 4, y: y), below: stemUp, color: color)
            }
        }
    }

    /// Two hands can meet on one staff, where stems point away from each other.
    private func stemUp(_ chord: SheetChord) -> Bool {
        switch (chord.hand, chord.clef) {
        case (.left, .treble): return false
        case (.right, .bass): return true
        default:
            let steps = chord.heads.map(\.step)
            return ((steps.min() ?? 0) + (steps.max() ?? 0)) / 2 < 4
        }
    }

    private func color(for chord: SheetChord) -> Color {
        let isMine = hands == .both || chord.hand?.rawValue == hands.rawValue
        guard isMine else { return CadenzaTheme.muted.opacity(0.45) }
        if chord.eventID == currentEventID {
            return chord.hand == .left ? CadenzaTheme.wait : CadenzaTheme.gold
        }
        return chord.eventID < currentEventID ? CadenzaTheme.cream.opacity(0.45) : CadenzaTheme.cream
    }
}
