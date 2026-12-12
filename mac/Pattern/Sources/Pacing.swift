import Foundation
import Metal

// Only the reporting thread sorts or writes to stderr.
final class Pacing {
    private let lock = NSLock()
    private var samples = [Double](repeating: 0, count: 16384)
    private var count = 0
    private var first = 0.0
    private var previous = 0.0
    private var invalid = 0
    private let reporter = DispatchQueue(label: "swp.pacing")

    func record(_ drawable: MTLDrawable) {
        let t = drawable.presentedTime
        lock.lock()
        defer { lock.unlock() }
        guard t > previous else { invalid += 1; return }
        if previous == 0 { first = t }
        else if count < samples.count {
            samples[count] = t - previous
            count += 1
        } else { invalid += 1 }
        previous = t
    }

    func start() {
        reporter.asyncAfter(deadline: .now() + 1) { [self] in
            report()
            start()
        }
    }

    private func report() {
        lock.lock()
        let duration = previous - first
        guard duration >= 60 else { lock.unlock(); return }
        let intervals = Array(samples.prefix(count))
        let errors = invalid
        first = previous
        count = 0
        invalid = 0
        lock.unlock()
        let sorted = intervals.sorted()
        let drops = sorted.reduce(0) { $0 + max(0, Int(($1 * 120).rounded()) - 1) }
        func percentile(_ p: Double) -> Double {
            sorted[Int(ceil(p * Double(sorted.count))) - 1] * 1000
        }
        let line = String(format: "s=%.3f n=%d p50_ms=%.3f p99_ms=%.3f drops=%d invalid=%d\n",
                          duration, sorted.count, percentile(0.50), percentile(0.99), drops, errors)
        FileHandle.standardError.write(Data(line.utf8))
    }
}
