import Foundation

/// One two-channel SWP0 stream. Sample times are relative to the first reference sample.
struct RigCapture: Sendable {
    struct Invalid: LocalizedError {
        let reason: String
        init(_ reason: String) { self.reason = reason }
        var errorDescription: String? { reason }
    }

    private static let crcTable: [UInt8] = (0...255).map { index in
        var crc = UInt8(index)
        for _ in 0..<8 {
            crc = (crc << 1) ^ (crc & 0x80 == 0 ? 0 : 7)
        }
        return crc
    }

    static let blockSize = 419

    static func validCRC(_ raw: UnsafeRawBufferPointer, offset: Int) -> Bool {
        checksum(raw, offset: offset) == raw[offset + blockSize - 1]
    }

    static func checksum(_ raw: UnsafeRawBufferPointer, offset: Int) -> UInt8 {
        var crc: UInt8 = 0
        let end = offset + blockSize - 1
        for index in offset..<end {
            crc = crcTable[Int(crc ^ raw[index])]
        }
        return crc
    }

    let reference: [UInt16]
    let signal: [UInt16]
    let pairUs: Double

    init(_ data: Data) throws {
        let size = Self.blockSize
        guard data.count >= 2 * size, data.count.isMultiple(of: size) else {
            throw Invalid("archivo demasiado corto o bloque final incompleto.")
        }
        var reference = [UInt16]()
        var signal = [UInt16]()
        var times = [Double]()
        reference.reserveCapacity(data.count / size * 100)
        signal.reserveCapacity(data.count / size * 100)
        try data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
            var first: UInt64 = 0
            var previous: UInt64 = 0
            var expected: UInt32 = 0
            for offset in stride(from: 0, to: raw.count, by: size) {
                try Task.checkCancellation()
                let block = offset / size + 1
                func invalid(_ detail: String) -> Invalid { Invalid("bloque \(block) · \(detail)") }
                func read<T: FixedWidthInteger>(_ index: Int) -> T {
                    T(littleEndian: raw.loadUnaligned(fromByteOffset: offset + index, as: T.self))
                }
                guard read(0) == UInt32(0x30505753), read(16) == UInt16(100) else {
                    throw invalid("cabecera swp0 incorrecta.")
                }
                guard Self.validCRC(raw, offset: offset) else { throw invalid("crc8 incorrecto.") }
                let sequence: UInt32 = read(4)
                let timestamp: UInt64 = read(8)
                if offset == 0 {
                    first = timestamp
                } else {
                    guard sequence == expected else { throw invalid("secuencia discontinua.") }
                    guard timestamp > previous, (8000...12000).contains(timestamp - previous) else {
                        throw invalid("intervalo dma fuera de rango.")
                    }
                }
                expected = sequence &+ 1
                previous = timestamp
                times.append(Double(timestamp - first))
                for i in stride(from: 18, to: 418, by: 4) {
                    let marker: UInt16 = read(i)
                    let level: UInt16 = read(i + 2)
                    guard marker < 4096, level < 4096 else { throw invalid("código adc fuera de rango.") }
                    reference.append(marker)
                    signal.append(level)
                }
            }
        }

        // Fit the clock to all block timestamps instead of accumulating USB jitter.
        let mid = Double(times.count - 1) / 2
        let mean = times.reduce(0, +) / Double(times.count)
        var covariance = 0.0
        var variance = 0.0
        for (index, time) in times.enumerated() {
            let distance = Double(index) - mid
            covariance += distance * (time - mean)
            variance += distance * distance
        }
        let slope = covariance / variance
        guard (9800...10200).contains(slope) else { throw Invalid("cadencia adc fuera de rango.") }
        for (index, time) in times.enumerated() {
            let predicted = mean + (Double(index) - mid) * slope
            guard abs(time - predicted) <= 2000 else { throw Invalid("deriva en el reloj dma.") }
        }
        self.pairUs = slope / 100
        self.reference = reference
        self.signal = signal
    }

    var darkCode: Double {
        let ordered = signal.sorted()
        let center = ordered.count / 2
        return (Double(ordered[center - 1] + ordered[center]) / 2).rounded(.toNearestOrEven)
    }
}
