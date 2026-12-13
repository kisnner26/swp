import Foundation

struct OpticalReport: Codable, Sendable {
    enum Position: String, CaseIterable, Sendable {
        case top, center, bottom

        var label: String {
            switch self {
            case .top: "superior"
            case .center: "centro"
            case .bottom: "inferior"
            }
        }
    }

    struct Capture: Codable, Sendable {
        let durationS: Double
        let markerRefreshHz: Double
        let markerIntervalErrorP99Us: Double
        let pairsPerS: Double
        let signalRailFraction: Double
    }

    struct Aperture: Codable, Sendable {
        let startMs: Double
        let widthMs: Double
        let contrast: [String: Double?]
        let positionsMeetingThreshold: Int

        func value(at position: Position) -> Double? {
            contrast[position.rawValue] ?? nil
        }
    }

    let phaseProfiles: [String: [Double]]?
    let darkAdc: Double?
    let synthetic: Bool?
    let captures: [String: Capture]
    let threshold: Double
    let minWidthMs: Double
    let fraction: Double
    let requiredPositions: Int
    let passed: Bool
    let bestCommonWindow: Aperture?
    let strongestWindowAtMinimumWidthOrMore: Aperture?

    var selected: Aperture? { bestCommonWindow ?? strongestWindowAtMinimumWidthOrMore }
    var standardCriteria: Bool { threshold == 0.6 && minWidthMs == 2.5 && fraction == 0.7 }

    enum ReportError: Error {
        case inconsistent, tooLarge
    }

    static func load(_ url: URL) async throws -> Self {
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let limit = 1_048_576
        let bytes = try file.read(upToCount: limit + 1) ?? Data()
        guard bytes.count <= limit else { throw ReportError.tooLarge }
        return try parse(bytes)
    }

    static func parse(_ data: Data) throws -> Self {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let report = try decoder.decode(Self.self, from: data)
        try report.validate()
        return report
    }

    func jsonData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }

    func validate() throws {
        let names = Set(Position.allCases.map(\.rawValue))
        if let phaseProfiles {
            guard Set(phaseProfiles.keys) == names,
                  phaseProfiles.values.allSatisfy({ profile in
                      profile.count == PhaseProfile.bins && profile.allSatisfy { abs($0) <= 4095 }
                  })
            else { throw ReportError.inconsistent }
        }
        let half = 1000.0 / 120
        guard darkAdc.map({ (0...4095).contains($0) }) ?? true, Set(captures.keys) == names,
              captures.values.allSatisfy({
                  $0.durationS > 0 && $0.markerRefreshHz > 0 && $0.pairsPerS > 0
                  && $0.markerIntervalErrorP99Us >= 0 && (0...1).contains($0.signalRailFraction)
              }),
              (0...1).contains(threshold), fraction > 0, fraction <= 1,
              minWidthMs > 0, minWidthMs <= half,
              requiredPositions == Int(ceil(fraction * Double(names.count)))
        else { throw ReportError.inconsistent }

        for aperture in [bestCommonWindow, strongestWindowAtMinimumWidthOrMore].compactMap({ $0 }) {
            let values = aperture.contrast.values.compactMap { $0 }
            guard aperture.startMs >= 0, aperture.startMs < 2 * half,
                  aperture.widthMs > 0, aperture.widthMs <= half + 1e-9,
                  Set(aperture.contrast.keys) == names,
                  values.allSatisfy({ (-1...1).contains($0) }),
                  values.count >= requiredPositions,
                  values.filter({ $0 >= threshold }).count == aperture.positionsMeetingThreshold
            else { throw ReportError.inconsistent }
        }

        // The widest qualifying aperture can still be shorter than the minimum.
        if let bestCommonWindow, bestCommonWindow.positionsMeetingThreshold < requiredPositions {
            throw ReportError.inconsistent
        }
        if let strongestWindowAtMinimumWidthOrMore,
           strongestWindowAtMinimumWidthOrMore.widthMs + 1e-9 < minWidthMs {
            throw ReportError.inconsistent
        }
        guard passed == ((bestCommonWindow?.widthMs ?? -1) + 1e-9 >= minWidthMs),
              passed == ((strongestWindowAtMinimumWidthOrMore?.positionsMeetingThreshold ?? 0) >= requiredPositions)
        else { throw ReportError.inconsistent }
    }
}
