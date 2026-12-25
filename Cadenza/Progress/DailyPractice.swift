import Foundation

struct DailyPlan: Codable, Equatable, Sendable {
    struct Item: Codable, Equatable, Identifiable, Sendable {
        enum Kind: String, Codable, Sendable {
            case lesson
            case piece
        }

        var kind: Kind
        var targetID: String
        var title: String
        var detail: String
        var minutes: Int
        var isDone = false

        var id: String { "\(kind.rawValue)-\(targetID)" }
    }

    var day: Date
    var items: [Item]

    var minutes: Int { items.map(\.minutes).reduce(0, +) }
    var isDone: Bool { items.allSatisfy(\.isDone) }
}

/// Builds a short session: repair a weak passage, take the next lesson, then play a piece.
enum DailyPractice {
    static func plan(for instrument: Instrument, progress: LearningProgress, now: Date) -> DailyPlan {
        let pieces = Library.pieces(for: instrument)
        var items: [DailyPlan.Item] = []

        if let repair = pieces.max(by: { trouble($0, progress) < trouble($1, progress) }), trouble(repair, progress) > 0 {
            let spots = progress.pieces[repair.id]?.rankedTroubleSpots.prefix(3).sorted() ?? []
            let names = spots.filter(repair.events.indices.contains).map { "\(repair.events[$0].label) (note \($0 + 1))" }
            items.append(item(for: repair, detail: "Slow down for your trouble spots: \(names.joined(separator: ", ")).", minutes: 5))
        }

        if let lesson = nextLesson(for: instrument, progress: progress) {
            items.append(lesson)
        }

        let remaining = pieces.filter { piece in !items.contains { $0.targetID == piece.id } }
        let played = remaining.filter { (progress.pieces[$0.id]?.completions ?? 0) > 0 }
        let isMastered: (Piece) -> Bool = { (progress.pieces[$0.id]?.bestTempo(for: .both) ?? 0) >= $0.tempoBPM - 0.5 }
        if let review = played.filter({ !isMastered($0) }).min(by: { lastPlayed($0, progress) < lastPlayed($1, progress) }) {
            let detail: String
            if let best = progress.pieces[review.id]?.bestTempo(for: .both) {
                detail = "Your best is \(Int(best.rounded())) beats a minute. The full tempo is \(Int(review.tempoBPM))."
            } else {
                detail = "Play it in time to set your first best tempo."
            }
            items.append(item(for: review, detail: detail, minutes: 5))
        } else if let new = remaining.first(where: { (progress.pieces[$0.id]?.completions ?? 0) == 0 }) {
            items.append(item(for: new, detail: "A new piece. Start in Slow mode.", minutes: 5))
        } else if let review = played.min(by: { lastPlayed($0, progress) < lastPlayed($1, progress) }) {
            items.append(item(for: review, detail: "You know this one. Play it to keep it fresh.", minutes: 3))
        }
        return DailyPlan(day: now, items: items)
    }

    private static func item(for piece: Piece, detail: String, minutes: Int) -> DailyPlan.Item {
        DailyPlan.Item(kind: .piece, targetID: piece.id, title: piece.title, detail: detail, minutes: minutes)
    }

    private static func nextLesson(for instrument: Instrument, progress: LearningProgress) -> DailyPlan.Item? {
        let isOpen: (String) -> Bool = { progress.completedLessons[$0] == nil }
        let lessons = Library.lessons(for: instrument)
        // Playing comes first, then reading, then the classical lessons.
        if let first = lessons.first, isOpen(first.id) {
            return DailyPlan.Item(kind: .lesson, targetID: first.id, title: first.title, detail: first.summary, minutes: 5)
        }
        let treble = instrument == .guitar ? NoteReadingLibrary.lessons.filter { !["bass", "middle-c"].contains($0.id) } : NoteReadingLibrary.lessons
        if let reading = treble.first(where: { isOpen($0.progressID) }) {
            return DailyPlan.Item(kind: .lesson, targetID: reading.progressID, title: "Note reading: \(reading.title)", detail: reading.summary, minutes: 3)
        }
        guard let next = lessons.first(where: { isOpen($0.id) }) else { return nil }
        return DailyPlan.Item(kind: .lesson, targetID: next.id, title: next.title, detail: next.summary, minutes: 5)
    }

    private static func trouble(_ piece: Piece, _ progress: LearningProgress) -> Int {
        progress.pieces[piece.id]?.troubleSpots.values.reduce(0, +) ?? 0
    }

    private static func lastPlayed(_ piece: Piece, _ progress: LearningProgress) -> Date {
        progress.pieces[piece.id]?.lastPractised ?? .distantPast
    }
}
