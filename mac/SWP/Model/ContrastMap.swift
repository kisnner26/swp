import Foundation

struct ContrastMap: Sendable {
    static let starts = PhaseProfile.bins
    static let widths = starts / 2
    static let stepMs = PhaseProfile.stepUs / 1000
    let values: [Double]

    init(levels: [Double]) {
        precondition(levels.count == Self.starts)
        let repeated = levels + levels
        var integral = [Double](repeating: 0, count: repeated.count)
        for i in 1..<repeated.count {
            integral[i] = integral[i - 1] + (repeated[i - 1] + repeated[i]) / 2
        }
        var output = [Double]()
        output.reserveCapacity(Self.starts * Self.widths)
        for start in 0..<Self.starts {
            for width in 1...Self.widths {
                let opposite = start + Self.widths
                var a = (integral[start + width] - integral[start]) / Double(width)
                var b = (integral[opposite + width] - integral[opposite]) / Double(width)
                if abs(a) < 1e-9 { a = 0 }
                if abs(b) < 1e-9 { b = 0 }
                output.append(a >= 0 && b >= 0 && a + b > 0 ? (a - b) / (a + b) : .nan)
            }
        }
        values = output
    }

    func value(start: Int, width: Int) -> Double? {
        guard (0..<Self.starts).contains(start), (1...Self.widths).contains(width) else { return nil }
        let value = values[start * Self.widths + width - 1]
        return value.isFinite ? value : nil
    }
}
