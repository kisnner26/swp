import Foundation
import CryptoKit

struct NativeAnalysis: Sendable {
    typealias Position = OpticalReport.Position
    let report: OpticalReport
    let maps: [Position: ContrastMap]

    static func run(folder: URL, dark: Double?, synthetic: Bool = false) async throws -> Self {
        var fingerprints = Set<SHA256.Digest>()
        func read(_ name: String) throws -> RigCapture {
            let file = folder.appending(path: name + ".bin")
            do {
                let attributes = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
                let limit = 8 * 1024 * 1024
                guard attributes.isRegularFile == true, attributes.isSymbolicLink != true,
                      let size = attributes.fileSize, size <= limit else {
                    throw RigCapture.Invalid("se requiere un archivo local de hasta 8 mib.")
                }
                let handle = try FileHandle(forReadingFrom: file)
                defer { try? handle.close() }
                let data = try handle.read(upToCount: limit + 1) ?? Data()
                guard data.count == size else { throw RigCapture.Invalid("el archivo cambió durante la lectura.") }
                guard fingerprints.insert(SHA256.hash(data: data)).inserted else {
                    throw RigCapture.Invalid("captura duplicada.")
                }
                return try RigCapture(data)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                throw RigCapture.Invalid("\(file.lastPathComponent) · \(error.localizedDescription)")
            }
        }
        let baseline = try dark ?? read("dark").darkCode
        guard (0...4095).contains(baseline) else { throw RigCapture.Invalid("nivel oscuro fuera de rango.") }
        var profiles = [Position: PhaseProfile]()
        for position in Position.allCases {
            let capture = try read(position.rawValue)
            do {
                profiles[position] = try PhaseProfile(capture, dark: baseline)
            } catch let error as RigCapture.Invalid {
                throw RigCapture.Invalid("\(position.label) · \(error.reason)")
            }
        }
        return try Self(profiles: profiles, dark: baseline, synthetic: synthetic)
    }

    private init(profiles: [Position: PhaseProfile], dark: Double, synthetic: Bool) throws {
        let threshold = 0.6
        let minimum = 2.5
        let maps = profiles.mapValues { ContrastMap(levels: $0.levels) }
        self.maps = maps
        // All three rows must meet the threshold at the same instant.
        var weakest = [Double](repeating: .infinity, count: ContrastMap.starts * ContrastMap.widths)
        for map in maps.values {
            for i in weakest.indices {
                let value = map.values[i]
                weakest[i] = value.isFinite ? min(weakest[i], value) : -.infinity
            }
        }
        func width(_ i: Int) -> Int { i % ContrastMap.widths + 1 }
        func start(_ i: Int) -> Int { i / ContrastMap.widths }
        var widest: Int?
        var strongest: Int?
        for i in weakest.indices where weakest[i].isFinite {
            if i.isMultiple(of: 200) { try Task.checkCancellation() }
            if weakest[i] >= threshold {
                if let current = widest {
                    if width(i) > width(current) || (width(i) == width(current) && weakest[i] > weakest[current]) {
                        widest = i
                    }
                } else { widest = i }
            }
            if Double(width(i)) * ContrastMap.stepMs >= minimum,
               weakest[i] > (strongest.map { weakest[$0] } ?? -.infinity) {
                strongest = i
            }
        }
        func describe(_ i: Int) -> OpticalReport.Aperture {
            let values: [String: Double?] = Dictionary(uniqueKeysWithValues: maps.map {
                ($0.key.rawValue, $0.value.value(start: start(i), width: width(i)))
            })
            return .init(startMs: Double(start(i)) * ContrastMap.stepMs,
                         widthMs: Double(width(i)) * ContrastMap.stepMs, contrast: values,
                         positionsMeetingThreshold: values.values.compactMap { $0 }.filter { $0 >= threshold }.count)
        }
        let common = widest.map(describe)
        report = OpticalReport(
            phaseProfiles: Dictionary(uniqueKeysWithValues: profiles.map { ($0.key.rawValue, $0.value.levels) }),
            darkAdc: dark, synthetic: synthetic ? true : nil,
            captures: Dictionary(uniqueKeysWithValues: profiles.map { ($0.key.rawValue, $0.value.metrics) }),
            threshold: threshold, minWidthMs: minimum, fraction: 0.7, requiredPositions: 3,
            passed: (common?.widthMs ?? 0) >= minimum, bestCommonWindow: common,
            strongestWindowAtMinimumWidthOrMore: strongest.map(describe))
        try report.validate()
    }
}
