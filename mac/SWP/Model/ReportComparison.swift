import Foundation

struct ReportComparison: Sendable {
    typealias Position = OpticalReport.Position
    let current: OpticalReport
    let reference: OpticalReport
    let sameCriteria: Bool
    let aligned: Bool
    private let baseline: [Position: Double]

    init(_ current: OpticalReport, reference: OpticalReport) {
        self.current = current
        self.reference = reference
        sameCriteria = current.threshold == reference.threshold &&
            current.minWidthMs == reference.minWidthMs && current.fraction == reference.fraction
        var values = [Position: Double]()
        var matched = false
        if let window = current.selected {
            let step = ContrastMap.stepMs
            let start = Int((window.startMs / step).rounded())
            let width = Int((window.widthMs / step).rounded())
            if let other = reference.selected,
               abs(other.startMs - window.startMs) < 1e-9,
               abs(other.widthMs - window.widthMs) < 1e-9 {
                matched = true
                for position in Position.allCases { values[position] = other.value(at: position) }
            } else if let profiles = reference.phaseProfiles,
                      abs(Double(start) * step - window.startMs) < 1e-9,
                      abs(Double(width) * step - window.widthMs) < 1e-9,
                      (0..<ContrastMap.starts).contains(start), (1...ContrastMap.widths).contains(width) {
                matched = true
                for position in Position.allCases {
                    if let levels = profiles[position.rawValue] {
                        values[position] = ContrastMap(levels: levels).value(start: start, width: width)
                    }
                }
            }
        }
        aligned = matched
        baseline = values
    }

    func referenceValue(_ position: Position) -> Double? { baseline[position] }

    func difference(_ position: Position) -> Double? {
        guard let value = current.selected?.value(at: position), let old = baseline[position] else { return nil }
        return value - old
    }
}
