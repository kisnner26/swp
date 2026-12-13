/// Illustrative steps only. These are not measured capacities or charge rates.
struct DemoBattery {
    private(set) var glasses = 78
    private(set) var chargingCase = 92
    private var transferred = 0

    var canCharge: Bool { glasses < 100 && chargingCase > 0 }

    mutating func advance() {
        guard canCharge else { return }
        glasses += 1
        transferred += 1
        if transferred.isMultiple(of: 2) { chargingCase -= 1 }
    }
}
