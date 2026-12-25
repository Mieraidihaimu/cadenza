import Foundation

final class SampleStore: @unchecked Sendable {
    private let lock = NSLock()
    private var ring: [Float] = []
    private let limit: Int

    init(limit: Int = 8192) {
        self.limit = limit
    }

    func append(_ samples: [Float]) {
        lock.lock()
        ring.append(contentsOf: samples)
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

    func clear() {
        lock.lock()
        ring.removeAll(keepingCapacity: true)
        lock.unlock()
    }
}
