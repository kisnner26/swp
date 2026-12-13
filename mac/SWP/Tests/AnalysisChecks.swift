import Foundation

enum AnalysisChecks {
    static func run(_ root: URL) async throws {
        let files = FileManager.default
        let folder = root.appending(path: "session")
        let result = try await NativeAnalysis.run(folder: folder, dark: nil)
        precondition(result.report.passed && result.report.darkAdc == 200)
        try compare(result, root)
        let session = root.appending(path: "session60")
        let full = try await NativeAnalysis.run(folder: session, dark: 200)
        precondition(!full.report.passed)
        for capture in full.report.captures.values {
            precondition(abs(capture.durationS - 60) < 1e-6)
        }
        try compare(full, session)
        let bottom = folder.appending(path: "bottom.bin")
        try files.removeItem(at: bottom)
        try files.copyItem(at: root.appending(path: "bottom.bin"), to: bottom)
        let failed = try await NativeAnalysis.run(folder: folder, dark: 200)
        precondition(!failed.report.passed && failed.report.selected?.positionsMeetingThreshold == 2)
        let stored = try OpticalReport.parse(failed.report.jsonData())
        precondition(stored.phaseProfiles == failed.report.phaseProfiles)
        precondition(stored.selected?.widthMs == failed.report.selected?.widthMs)
        for name in ["top", "corrupt", "slow", "weak"] {
            try files.removeItem(at: bottom)
            try files.copyItem(at: root.appending(path: name + ".bin"), to: bottom)
            do {
                _ = try await NativeAnalysis.run(folder: folder, dark: 200)
                fatalError("se aceptó la toma inválida " + name)
            } catch is RigCapture.Invalid {}
        }
        print("480 000 celdas comparadas con numpy")
    }

    private static func compare(_ result: NativeAnalysis, _ root: URL) throws {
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
    }
}
