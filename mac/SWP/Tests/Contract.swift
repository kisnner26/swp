import Foundation

@main
enum Contract {
    static func main() async throws {
        let args = CommandLine.arguments
        if args.count == 5 && args[1] == "--usb" {
            try await USBChecks.run(args[2], URL(fileURLWithPath: args[3]), args[4])
            return
        }
        let directory = URL(fileURLWithPath: CommandLine.arguments[1])
        try await VirtualRigChecks.run()
        try RigChecks.run(directory)
        try await AnalysisChecks.run(directory)
        func load(_ name: String) async throws -> OpticalReport {
            try await OpticalReport.load(directory.appending(path: name + "/summary.json"))
        }
        let example = try await OpticalReport.load(URL(fileURLWithPath: CommandLine.arguments[2]))
        precondition(example.synthetic == true && !example.passed && example.selected != nil)
        let good = try await load("pass")
        let bad = try await load("fail")
        let custom = try await load("custom")
        precondition(good.passed && good.standardCriteria && good.requiredPositions == 3)
        precondition(!bad.passed && bad.selected?.positionsMeetingThreshold == 2)
        precondition(custom.passed && !custom.standardCriteria && custom.requiredPositions == 2)
        precondition(custom.selected?.value(at: .bottom) != nil)
        for name in ["missing", "invalid", "contradiction", "oversize"] {
            do {
                _ = try await load(name)
                fatalError("se aceptó un informe inválido: " + name)
            } catch {}
        }
        print("contrato del analizador verificado")
    }
}
