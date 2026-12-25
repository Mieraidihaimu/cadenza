import Foundation

final class SampleStore: @unchecked Sendable {
    private let lock = NSLock()
    private var ring: [Float] = []
    private var endsAt: Date?
    private let limit: Int

    init(limit: Int = 32768) {
        self.limit = limit
    }

    func append(_ samples: [Float], endsAt: Date? = nil) {
        lock.lock()
        ring.append(contentsOf: samples)
        self.endsAt = endsAt
        if ring.count > limit {
            ring.removeFirst(ring.count - limit)
        }
        lock.unlock()
    }

    func latest(_ count: Int) -> [Float] {
        lock.lock()
        defer { lock.unlock() }
        if ring.count <= count { return ring }
        return Array(ring.suffix(count))
    }

    /// The newest samples with the moment the last one was captured.
    func latestTimed(_ count: Int) -> (samples: [Float], endsAt: Date?) {
        lock.lock()
        defer { lock.unlock() }
        return (Array(ring.suffix(count)), endsAt)
    }

    func clear() {
        lock.lock()
        ring.removeAll(keepingCapacity: true)
        endsAt = nil
        lock.unlock()
    }
}
