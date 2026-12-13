import Foundation

enum RigChecks {
    static func run(_ root: URL) throws {
        let data = try Data(contentsOf: root.appending(path: "top.bin"))
        let capture = try RigCapture(data)
        precondition(capture.signal.count == 10_000 && capture.reference.count == 10_000)
        precondition(capture.pairUs == 100)
        precondition(capture.reference[0] == 200 && capture.reference[5] == 3200)
        precondition(capture.signal[0] == 200 && capture.signal[10] == 2200)
        for name in ["corrupt", "clock", "backwards", "adc", "dropped", "header", "short"] {
            let invalid = try Data(contentsOf: root.appending(path: name + ".bin"))
            do {
                _ = try RigCapture(invalid)
                fatalError("se aceptó la captura inválida " + name)
            } catch is RigCapture.Invalid {}
        }
    }
}
