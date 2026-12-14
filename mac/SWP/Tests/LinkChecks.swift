import Foundation

@MainActor
enum LinkChecks {
    static func run() async throws {
        let link = GlassesLink()
        let previous = link.remembered
        link.simulate(.sun)
        link.stop()
        try await Task.sleep(for: .seconds(1))
        precondition(link.phase == .idle && link.connected == nil)
        for model in Eyewear.allCases {
            link.simulate(model)
            precondition(link.phase == .connecting && link.connected == nil)
            for _ in 0..<100 where link.phase == .connecting {
                try await Task.sleep(for: .milliseconds(30))
            }
            precondition(link.phase == .confirm(model) && link.connected == nil)
            link.confirm()
            precondition(link.connected == model && link.simulated)
            precondition(link.battery == nil && link.remembered == previous)
            link.stop()
            precondition(!link.simulated && link.connected == nil && link.phase == .idle)
        }
        print("vinculación simulada verificada con cuatro modelos")
    }
}
