import XCTest
@testable import Cadenza

@MainActor
final class ProgressTests: XCTestCase {
    private var url: URL!
    private let today = Date(timeIntervalSinceReferenceDate: 800_000_000)

    override func setUp() async throws {
        url = FileManager.default.temporaryDirectory.appending(path: "cadenza-\(UUID().uuidString)/progress.json")
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    private func result(_ mode: PianoPlayMode, clean: Int, scale: Double, hands: HandPractice = .both) -> PracticeResult {
        PracticeResult(pieceID: "piano-ode-to-joy", mode: mode, hands: hands, tempoScale: scale, cleanEvents: clean, totalEvents: 10, timing: TimingTally())
    }

    func testProgressSurvivesARestart() {
        let store = ProgressStore(url: url)
        store.completeStep("p1")
        store.completeLesson("piano-first-steps", now: today)
        store.recordEvent(pieceID: "piano-ode-to-joy", index: 3, wasClean: false)
        store.recordRun(result(.guide, clean: 10, scale: 0.8), tempoBPM: 88, now: today)

        let reopened = ProgressStore(url: url)
        XCTAssertEqual(reopened.progress, store.progress)
        XCTAssertTrue(reopened.isLessonComplete("piano-first-steps"))
        XCTAssertTrue(reopened.isStepComplete("p1"))
        XCTAssertEqual(reopened.piece("piano-ode-to-joy").troubleSpots, [3: 1])
        XCTAssertEqual(reopened.piece("piano-ode-to-joy").bestTempo(for: .both) ?? 0, 70.4, accuracy: 0.01)
    }

    func testBestTempoNeedsAnAccurateTimedRun() {
        let store = ProgressStore(url: nil)
        store.recordRun(result(.slow, clean: 10, scale: 1.2), tempoBPM: 100)
        store.recordRun(result(.listen, clean: 8, scale: 1.2), tempoBPM: 100)
        XCTAssertNil(store.piece("piano-ode-to-joy").bestTempo(for: .both))
        store.recordRun(result(.listen, clean: 9, scale: 0.7), tempoBPM: 100)
        store.recordRun(result(.listen, clean: 10, scale: 0.6), tempoBPM: 100)
        store.recordRun(result(.listen, clean: 10, scale: 0.9, hands: .left), tempoBPM: 100)
        XCTAssertEqual(store.piece("piano-ode-to-joy").bestTempo(for: .both) ?? 0, 70, accuracy: 0.01)
        XCTAssertEqual(store.piece("piano-ode-to-joy").bestTempo(for: .left) ?? 0, 90, accuracy: 0.01)
        XCTAssertEqual(store.piece("piano-ode-to-joy").completions, 5)
    }

    func testTroubleSpotsAreWorkedOff() {
        let store = ProgressStore(url: nil)
        store.recordEvent(pieceID: "x", index: 1, wasClean: false)
        store.recordEvent(pieceID: "x", index: 4, wasClean: false)
        store.recordEvent(pieceID: "x", index: 4, wasClean: false)
        XCTAssertEqual(store.piece("x").rankedTroubleSpots, [4, 1])
        store.recordEvent(pieceID: "x", index: 1, wasClean: true)
        XCTAssertEqual(store.piece("x").troubleSpots, [4: 2])
    }

    func testDailyPlanStartsWithTheBasics() {
        let plan = DailyPractice.plan(for: .piano, progress: LearningProgress(), now: today)
        XCTAssertEqual(plan.items.map(\.targetID), ["piano-first-steps", "piano-five-finger"])
        XCTAssertLessThanOrEqual(plan.minutes, 15)
    }

    func testDailyPlanRepairsTroubleSpotsFirst() {
        var progress = LearningProgress()
        progress.completedLessons["piano-first-steps"] = today
        progress.pieces["piano-fur-elise"] = PieceProgress(completions: 1, troubleSpots: [1: 2, 9: 1])
        progress.pieces["piano-ode-to-joy"] = PieceProgress(completions: 2, bestTempo: ["both": 60], lastPractised: today)
        let plan = DailyPractice.plan(for: .piano, progress: progress, now: today)
        XCTAssertEqual(plan.items.map(\.targetID), ["piano-fur-elise", "reading-staff", "piano-ode-to-joy"])
        XCTAssertTrue(plan.items[0].detail.contains("D♯ (note 2)"))
        XCTAssertTrue(plan.items[2].detail.contains("60"))
    }

    func testDailyPlanStaysPutUntilTomorrow() {
        let store = ProgressStore(url: url)
        store.refreshDailyPlan(for: .piano, now: today)
        let morning = store.dailyPlan(for: .piano)!
        store.completeLesson("piano-first-steps", now: today)
        store.refreshDailyPlan(for: .piano, now: today.addingTimeInterval(60))
        let later = store.dailyPlan(for: .piano)!
        XCTAssertEqual(later.items.map(\.id), morning.items.map(\.id))
        XCTAssertTrue(later.items[0].isDone)
        store.refreshDailyPlan(for: .piano, now: today.addingTimeInterval(86400))
        XCTAssertNotEqual(store.dailyPlan(for: .piano)?.items.map(\.id), morning.items.map(\.id))
    }

    func testUnreadableProgressIsKept() throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)
        let store = ProgressStore(url: url)
        XCTAssertNotNil(store.lastError)
        store.completeStep("p1")
        let backup = url.deletingPathExtension().appendingPathExtension("unreadable.json")
        XCTAssertEqual(try String(contentsOf: backup, encoding: .utf8), "not json")
    }

    func testWalkingAwayIsNotATroubleSpot() {
        let store = ProgressStore(url: nil)
        let session = PracticeSession()
        let start = Date()
        session.onEventJudged = { store.recordEvent(pieceID: "piano-five-finger", index: $0, wasClean: $1) }
        session.onFinish = { store.recordRun($0, tempoBPM: 72) }
        session.load(Library.piece(id: "piano-five-finger")!, mode: .guide, policy: .continuePlaying)
        session.start(tempoScale: 1, now: start)
        // Plays the first and third notes, then stops.
        let zero = session.date(ofBeat: 0)!
        session.midiNoteOn(60, at: zero, tempoScale: 1)
        session.midiNoteOn(64, at: session.date(ofBeat: 2)!, tempoScale: 1)
        session.tick(samples: [], sampleRate: 44100, a4: 440, tempoScale: 1, now: session.date(ofBeat: 9.5)!, usesMicrophone: false)
        XCTAssertEqual(session.phase, .finished)
        XCTAssertEqual(store.piece("piano-five-finger").troubleSpots, [1: 1])
        XCTAssertEqual(store.piece("piano-five-finger").completions, 0)
    }

    func testPracticeSessionFeedsProgress() {
        let session = PracticeSession()
        var judged: [Int: Bool] = [:]
        session.onEventJudged = { judged[$0] = $1 }
        session.load(Library.piece(id: "piano-five-finger")!, mode: .slow, policy: .continuePlaying)
        session.start()
        session.midiNoteOn(61, at: Date(), tempoScale: 1)
        session.midiNoteOn(60, at: Date(), tempoScale: 1)
        session.midiNoteOn(62, at: Date(), tempoScale: 1)
        XCTAssertEqual(judged, [0: false, 1: true])
    }
}
