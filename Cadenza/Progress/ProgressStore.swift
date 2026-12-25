import Foundation

struct PieceProgress: Codable, Equatable, Sendable {
    var completions = 0
    /// Fastest accurate run in beats per minute, for each choice of hands.
    var bestTempo: [String: Double] = [:]
    /// Event number to how much work it still needs.
    var troubleSpots: [Int: Int] = [:]
    var lastPractised: Date?

    func bestTempo(for hands: HandPractice) -> Double? { bestTempo[hands.rawValue] }

    /// The worst places first.
    var rankedTroubleSpots: [Int] {
        troubleSpots.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.map(\.key)
    }
}

struct LearningProgress: Codable, Equatable, Sendable {
    var completedSteps: Set<String> = []
    var completedLessons: [String: Date] = [:]
    var pieces: [String: PieceProgress] = [:]
    var dailyPlans: [String: DailyPlan] = [:]
}

@MainActor
final class ProgressStore: ObservableObject {
    /// A run counts towards the best tempo when this share of its notes was right first time.
    static let accuracyForBestTempo = 0.9
    /// Below this the piece was mostly silent or not heard, so it was not really played.
    static let accuracyForCompletion = 0.5
    private static let worstTroubleSpot = 5

    @Published private(set) var progress = LearningProgress()
    @Published private(set) var lastError: String?

    private let url: URL?
    private let calendar: Calendar

    static var defaultURL: URL {
        URL.applicationSupportDirectory.appending(path: "Cadenza/progress.json")
    }

    /// Pass nil to keep progress in memory only.
    init(url: URL?, calendar: Calendar = .current) {
        self.url = url
        self.calendar = calendar
        load()
    }

    func piece(_ id: String) -> PieceProgress {
        progress.pieces[id] ?? PieceProgress()
    }

    func isLessonComplete(_ id: String) -> Bool {
        progress.completedLessons[id] != nil
    }

    func isStepComplete(_ id: String) -> Bool {
        progress.completedSteps.contains(id)
    }

    // MARK: Recording

    func completeStep(_ id: String, now: Date = Date()) {
        guard !progress.completedSteps.contains(id) else { return }
        progress.completedSteps.insert(id)
        save()
    }

    func completeLesson(_ id: String, now: Date = Date()) {
        progress.completedLessons[id] = now
        markPlanned(.lesson, target: id, now: now)
        save()
    }

    /// A mistake adds to a trouble spot. Getting it right later works it off.
    func recordEvent(pieceID: String, index: Int, wasClean: Bool) {
        var piece = piece(pieceID)
        let level = piece.troubleSpots[index] ?? 0
        guard !wasClean || level > 0 else { return }
        let next = wasClean ? level - 1 : min(level + 1, Self.worstTroubleSpot)
        piece.troubleSpots[index] = next > 0 ? next : nil
        progress.pieces[pieceID] = piece
        save()
    }

    func recordRun(_ result: PracticeResult, tempoBPM: Double, now: Date = Date()) {
        guard result.accuracy >= Self.accuracyForCompletion else { return }
        var piece = piece(result.pieceID)
        piece.completions += 1
        piece.lastPractised = now
        if result.mode.keepsTime, result.accuracy >= Self.accuracyForBestTempo {
            let bpm = tempoBPM * result.tempoScale
            piece.bestTempo[result.hands.rawValue] = max(piece.bestTempo[result.hands.rawValue] ?? 0, bpm)
        }
        progress.pieces[result.pieceID] = piece
        markPlanned(.piece, target: result.pieceID, now: now)
        save()
    }

    func reset() {
        progress = LearningProgress()
        save()
    }

    // MARK: Daily practice

    /// Today's plan. It stays the same all day, so finishing one item does not reshuffle the rest.
    func refreshDailyPlan(for instrument: Instrument, now: Date = Date()) {
        if let plan = progress.dailyPlans[instrument.rawValue], calendar.isDate(plan.day, inSameDayAs: now) { return }
        progress.dailyPlans[instrument.rawValue] = DailyPractice.plan(for: instrument, progress: progress, now: now)
        save()
    }

    func dailyPlan(for instrument: Instrument) -> DailyPlan? {
        progress.dailyPlans[instrument.rawValue]
    }

    private func markPlanned(_ kind: DailyPlan.Item.Kind, target: String, now: Date) {
        for (key, plan) in progress.dailyPlans where calendar.isDate(plan.day, inSameDayAs: now) {
            var plan = plan
            for index in plan.items.indices where plan.items[index].kind == kind && plan.items[index].targetID == target {
                plan.items[index].isDone = true
            }
            progress.dailyPlans[key] = plan
        }
    }

    // MARK: Disk

    private func load() {
        guard let url, FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            progress = try JSONDecoder().decode(LearningProgress.self, from: Data(contentsOf: url))
        } catch {
            // Keep the unreadable file so nothing is lost when a new one is written.
            let backup = url.deletingPathExtension().appendingPathExtension("unreadable.json")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.moveItem(at: url, to: backup)
            lastError = "Your saved progress could not be read. It was kept as \(backup.lastPathComponent)."
        }
    }

    private func save() {
        guard let url else { return }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(progress).write(to: url, options: .atomic)
            lastError = nil
        } catch {
            lastError = "Progress could not be saved: \(error.localizedDescription)"
        }
    }
}
