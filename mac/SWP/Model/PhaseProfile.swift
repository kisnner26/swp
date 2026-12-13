import Foundation

/// Average one optical cycle from repeated rising edges, in units of ADC codes.
struct PhaseProfile: Sendable {
    static let bins = 400
    static let halfUs = 1_000_000.0 / 120
    static let stepUs = 2 * halfUs / Double(bins)
    let levels: [Double]
    let metrics: OpticalReport.Capture

    private static func percentile(_ ordered: [Double], _ q: Double) -> Double {
        let x = q * Double(ordered.count - 1)
        let i = Int(x)
        return ordered[i] + (ordered[min(i + 1, ordered.count - 1)] - ordered[i]) * (x - Double(i))
    }

    init(_ capture: RigCapture, dark: Double) throws {
        let marker = capture.reference
        let values = marker.map(Double.init).sorted()
        let low = Self.percentile(values, 0.1)
        let span = Self.percentile(values, 0.9) - low
        guard span >= 64 else { throw RigCapture.Invalid("marcador demasiado débil.") }
        let mid = low + span / 2
        let period = capture.pairUs
        var previous: Int?
        var lastEdge: Double?
        var rising = [Double]()
        var errors = [Double]()
        for index in marker.indices {
            if index.isMultiple(of: 8192) { try Task.checkCancellation() }
            let level = Double(marker[index])
            guard level <= low + 0.35 * span || level >= low + 0.65 * span else { continue }
            defer { previous = index }
            let high = level >= mid
            guard let start = previous, (Double(marker[start]) >= mid) != high else { continue }
            // Interpolate the first midpoint crossing inside the hysteresis band.
            var before = start
            while before + 1 < index {
                let next = Double(marker[before + 1])
                if high ? next >= mid : next <= mid { break }
                before += 1
            }
            let a = Double(marker[before])
            let fraction = (mid - a) / (Double(marker[before + 1]) - a)
            let edge = (Double(before) + fraction) * period
            if let lastEdge {
                let error = abs(edge - lastEdge - Self.halfUs)
                guard error <= 0.1 * Self.halfUs else { throw RigCapture.Invalid("marcador irregular.") }
                errors.append(error)
            }
            lastEdge = edge
            if high { rising.append(edge) }
        }
        guard rising.count >= 31 else { throw RigCapture.Invalid("faltan ciclos completos del marcador.") }
        let cycles = zip(rising.dropFirst(), rising).map(-).sorted()
        let hz = 2_000_000 / Self.percentile(cycles, 0.5)
        guard abs(hz - 120) <= 2.4 else { throw RigCapture.Invalid("frecuencia fuera de 120 hz ± 2 %.") }

        let signal = capture.signal
        let last = Double(signal.count - 1) * period
        var profile = [Double](repeating: 0, count: Self.bins)
        var count = 0
        for edge in rising {
            try Task.checkCancellation()
            // The signal channel is converted 50 µs after its reference.
            let origin = edge - 50
            guard origin >= 0, origin + Double(Self.bins - 1) * Self.stepUs <= last else { continue }
            for i in profile.indices {
                let x = (origin + Double(i) * Self.stepUs) / period
                let base = min(Int(x), signal.count - 2)
                let a = Double(signal[base])
                profile[i] += a - dark + (x - Double(base)) * (Double(signal[base + 1]) - a)
            }
            count += 1
        }
        guard count >= 30 else { throw RigCapture.Invalid("se necesitan 30 ciclos completos de señal.") }
        levels = profile.map { $0 / Double(count) }
        let rails = signal.lazy.filter { $0 == 0 || $0 == 4095 }.count
        metrics = OpticalReport.Capture(
            durationS: Double(signal.count) * period / 1e6,
            markerRefreshHz: hz,
            markerIntervalErrorP99Us: Self.percentile(errors.sorted(), 0.99),
            pairsPerS: 1e6 / period,
            signalRailFraction: Double(rails) / Double(signal.count)
        )
    }
}
