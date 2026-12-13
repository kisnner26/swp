import Foundation

enum AnalysisChecks {
    static func run(_ root: URL) async throws {
        let files = FileManager.default
        let folder = root.appending(path: "session")
        let result = try await NativeAnalysis.run(folder: folder, dark: nil)
        precondition(result.report.passed && result.report.darkAdc == 200)
        for position in OpticalReport.Position.allCases {
            let expected = try Data(contentsOf: root.appending(path: position.rawValue + ".f64"))
            guard let map = result.maps[position] else { fatalError() }
            precondition(expected.count == map.values.count * 8)
            try expected.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) throws in
                for (i, value) in map.values.enumerated() {
                    let other = bytes.loadUnaligned(fromByteOffset: i * 8, as: Double.self)
                    if !(value.isNaN && other.isNaN) && !(abs(value - other) < 1e-8) {
                        throw RigCapture.Invalid("diferencia en \(position) índice \(i): \(value) y \(other)")
                    }
                }
            }
        }
        let bottom = folder.appending(path: "bottom.bin")
        try files.removeItem(at: bottom)
        try files.copyItem(at: root.appending(path: "bottom.bin"), to: bottom)
        let failed = try await NativeAnalysis.run(folder: folder, dark: 200)
        precondition(!failed.report.passed && failed.report.selected?.positionsMeetingThreshold == 2)
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let stored = try OpticalReport.parse(encoder.encode(failed.report))
        precondition(stored.selected?.widthMs == failed.report.selected?.widthMs)
        for name in ["top", "corrupt", "slow", "weak"] {
            try files.removeItem(at: bottom)
            try files.copyItem(at: root.appending(path: name + ".bin"), to: bottom)
            do {
                _ = try await NativeAnalysis.run(folder: folder, dark: 200)
                fatalError("se aceptó la toma inválida " + name)
            } catch is RigCapture.Invalid {}
        }
        print("240 000 celdas comparadas con numpy")
    }
}
