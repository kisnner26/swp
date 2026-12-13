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

extension ReportComparison {
    var csv: String {
        func number(_ value: Double?) -> String { value.map { String($0) } ?? "" }
        func origin(_ report: OpticalReport) -> String {
            report.synthetic == true ? "sintetico" : "sin_verificar"
        }
        var rows = ["posicion,inicio_ms,ancho_ms,referencia,actual,actual_menos_referencia,origen_referencia,origen_actual,misma_apertura,mismos_criterios"]
        for position in Position.allCases {
            let fields = [
                position.label, number(current.selected?.startMs), number(current.selected?.widthMs),
                number(referenceValue(position)), number(current.selected?.value(at: position)),
                number(difference(position)), origin(reference), origin(current),
                String(aligned), String(sameCriteria)
            ]
            rows.append(fields.joined(separator: ","))
        }
        return rows.joined(separator: "\r\n") + "\r\n"
    }
}
