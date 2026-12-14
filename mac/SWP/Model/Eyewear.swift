import Foundation

enum Eyewear: String, CaseIterable, Sendable {
    case sun = "sol"
    case clear = "transparentes"
    case round = "redondas"
    case pilot = "aviador"

    var name: String {
        switch self {
        case .sun: "cristal 06"
        case .clear: "aire 01"
        case .round: "órbita 02"
        case .pilot: "horizonte 03"
        }
    }

    var code: String {
        switch self {
        case .sun: "SWP-C06"
        case .clear: "SWP-A01"
        case .round: "SWP-O02"
        case .pilot: "SWP-H03"
        }
    }

    init?(identity: Data) {
        guard let match = Self.allCases.first(where: { Data($0.code.utf8) == identity }) else { return nil }
        self = match
    }
}
