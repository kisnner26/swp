import Foundation

enum USBChecks {
    static func run(_ port: String, _ destination: URL, _ mode: String) async throws {
        do {
            try await RigUSB.record(port: port, destination: destination, seconds: mode == "ok" ? 60 : 1) { count in
                if mode == "cancel", count == 10 {
                    withUnsafeCurrentTask { $0?.cancel() }
                }
            }
            precondition(mode == "ok")
        } catch is CancellationError {
            precondition(mode == "cancel")
        } catch let error as RigCapture.Invalid {
            let expected = ["corrupt": "dañado", "idle": "agotado", "existing": "ya existe"]
            if mode != "disconnect", !error.reason.contains(expected[mode] ?? "unexpected") {
                throw error
            }
        }
    }
}
