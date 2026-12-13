import Foundation

enum VirtualRigChecks {
    static func run() async throws {
        let rig = try VirtualRig()
        for scenario in [VirtualRig.Scenario.corrupt, .disconnect, .idle] {
            do {
                try await rig.record("dark", scenario: scenario, realtime: false) { _ in }
                fatalError("se guardó una toma fallida")
            } catch let error as RigCapture.Invalid {
                switch scenario {
                case .corrupt: precondition(error.reason.contains("dañado"))
                case .idle: precondition(error.reason.contains("agotado"))
                case .disconnect: precondition(error.reason.contains("conexión") || error.reason.contains("interrumpida"))
                default: fatalError()
                }
            }
        }
        let cancelled = Task {
            try await rig.record("dark", scenario: .normal, realtime: true) { count in
                if count == 20 { withUnsafeCurrentTask { $0?.cancel() } }
            }
        }
        do {
            try await cancelled.value
            fatalError("no se canceló la toma")
        } catch is CancellationError {}
        async let normal: Void = verify(rig, .normal)
        async let weak: Void = verify(VirtualRig(), .weak)
        _ = try await (normal, weak)
        print("simulador verificado con cinco escenarios, cancelación, reintento y exportación")
    }

    private static func verify(_ rig: VirtualRig, _ scenario: VirtualRig.Scenario) async throws {
        for name in ["dark", "top", "center", "bottom"] {
            try await rig.record(name, scenario: scenario, realtime: false) { _ in }
        }
        let analysis = try await rig.analyze()
        let report = try OpticalReport.parse(analysis.report.jsonData())
        precondition(report.passed == (scenario == .normal))
        precondition(report.synthetic == true && report.darkAdc == 200)
        precondition(report.captures.values.allSatisfy { abs($0.durationS - 60) < 1e-6 })
        precondition(analysis.maps.count == 3 && report.phaseProfiles?.count == 3)
    }
}
