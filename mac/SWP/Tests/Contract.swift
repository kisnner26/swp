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
        var battery = DemoBattery()
        battery.advance()
        precondition(battery.glasses == 79 && battery.chargingCase == 92)
        for _ in 0..<100 { battery.advance() }
        precondition(!battery.canCharge && battery.glasses == 100 && battery.chargingCase == 81)
        for model in Eyewear.allCases {
            precondition(Eyewear(identity: Data(model.code.utf8)) == model)
        }
        for invalid in ["", "SWP-C06x", "SWP0", "SWP-X99"] {
            precondition(Eyewear(identity: Data(invalid.utf8)) == nil)
        }
        PoseChecks.run()
        try await LinkChecks.run()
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
        let identical = ReportComparison(good, reference: good)
        precondition(identical.sameCriteria && identical.difference(.center) == 0)
        precondition(!ReportComparison(bad, reference: custom).sameCriteria)
        let aligned = ReportComparison(good, reference: example)
        precondition(aligned.aligned && aligned.difference(.center) != nil)
        let unavailable = ReportComparison(example, reference: good)
        precondition(!unavailable.aligned && unavailable.difference(.center) == nil)
        let rows = identical.csv.split(whereSeparator: { $0.isNewline })
        precondition(rows.count == 4 && rows[1].contains(",0.0,sin_verificar,sin_verificar,true,true"))
        let fields = unavailable.csv.split(whereSeparator: { $0.isNewline })[1].split(separator: ",", omittingEmptySubsequences: false)
        precondition(fields.count == 10 && fields[3].isEmpty && fields[5].isEmpty && fields[7] == "sintetico")
        for name in ["missing", "invalid", "contradiction", "oversize"] {
            do {
                _ = try await load(name)
                fatalError("se aceptó un informe inválido: " + name)
            } catch {}
        }
        print("contrato del analizador verificado")
    }
}
