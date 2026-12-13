import Darwin
import Foundation

/// Each virtual session owns its temporary binaries and never opens a hardware port.
final class VirtualRig: Sendable {
    enum Scenario: String, CaseIterable, Sendable {
        case normal = "contraste suficiente"
        case weak = "contraste bajo"
        case corrupt = "bloque corrupto"
        case disconnect = "desconexión"
        case idle = "sin respuesta"
    }

    private let folder: URL
    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "swp-sim-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    }

    deinit { try? FileManager.default.removeItem(at: folder) }

    func analyze() async throws -> NativeAnalysis {
        try await NativeAnalysis.run(folder: folder, dark: nil, synthetic: true)
    }

    func record(_ name: String, scenario: Scenario, realtime: Bool,
                progress: @Sendable (Int) async -> Void) async throws {
        guard let index = ["dark", "top", "center", "bottom"].firstIndex(of: name) else {
            throw RigCapture.Invalid("posición desconocida.")
        }
        var master: Int32 = -1
        var slave: Int32 = -1
        var path = [CChar](repeating: 0, count: 1024)
        guard openpty(&master, &slave, &path, nil, nil) == 0 else {
            throw RigCapture.Invalid("no se pudo crear el puerto virtual.")
        }
        defer { close(slave) }
        let port = String(decoding: path.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
        guard fcntl(master, F_SETFL, O_NONBLOCK) == 0 else {
            close(master)
            throw RigCapture.Invalid("no se pudo configurar el puerto virtual.")
        }
        let device = Task.detached { [master] in
            defer { close(master) }
            return await Self.stream(master, index: index, scenario: scenario, realtime: realtime)
        }
        let destination = folder.appending(path: name + ".bin")
        do {
            try await RigUSB.record(port: port, destination: destination, seconds: 60, progress: progress)
        } catch {
            device.cancel()
            _ = await device.value
            throw error
        }
        guard await device.value else {
            try? FileManager.default.removeItem(at: destination)
            throw RigCapture.Invalid("el banco virtual no recibió la orden de parada.")
        }
    }

    private static func stream(_ fd: Int32, index: Int, scenario: Scenario, realtime: Bool) async -> Bool {
        var command: UInt8 = 0
        let clock = ContinuousClock()
        let limit = clock.now + .seconds(68)
        while !Task.isCancelled && clock.now < limit {
            if read(fd, &command, 1) == 1 { break }
            try? await Task.sleep(for: .milliseconds(2))
        }
        guard command == 83 else { return false }
        let start = clock.now
        for sequence in 0..<6000 {
            if sequence.isMultiple(of: 10) {
                let delay = Duration.milliseconds(sequence * (realtime ? 10 : 1))
                try? await clock.sleep(until: start + delay)
            }
            if Task.isCancelled || clock.now >= limit { return false }
            if scenario == .idle { break }
            if sequence == 1000 && scenario == .disconnect { return false }
            var bytes = packet(sequence, index: index, weak: scenario == .weak)
            if sequence == 1000 && scenario == .corrupt { bytes[40] ^= 1 }
            var offset = 0
            while offset < bytes.count {
                if Task.isCancelled || clock.now >= limit { return false }
                let count = bytes.withUnsafeBytes { raw in
                    write(fd, raw.baseAddress! + offset, raw.count - offset)
                }
                if count > 0 { offset += count }
                else if errno == EAGAIN || errno == EINTR { try? await Task.sleep(for: .milliseconds(1)) }
                else { return false }
            }
        }
        let stopDeadline = clock.now + .seconds(scenario == .idle ? 5 : 2)
        while !Task.isCancelled && clock.now < stopDeadline {
            if read(fd, &command, 1) == 1 { return command == 88 }
            try? await Task.sleep(for: .milliseconds(2))
        }
        return false
    }

    private static func packet(_ sequence: Int, index: Int, weak: Bool) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: RigCapture.blockSize)
        bytes.withUnsafeMutableBytes { raw in
            raw.storeBytes(of: UInt32(0x30505753), as: UInt32.self)
            raw.storeBytes(of: UInt32(sequence), toByteOffset: 4, as: UInt32.self)
            raw.storeBytes(of: UInt64(100000 + sequence * 10000), toByteOffset: 8, as: UInt64.self)
            raw.storeBytes(of: UInt16(100), toByteOffset: 16, as: UInt16.self)
            // Integer thirds of a microsecond keep the 60 Hz cycle exact.
            let delay = [0, 500, 1500, 2500][index]
            let swing = weak ? 350 : 850
            for i in 0..<100 {
                let t = (sequence * 100 + i) * 100 + 50000 - 500
                let reference = (3 * t) % 50000 < 25000 ? 3200 : 200
                let light = (3 * (t + 50 - delay)) % 50000 < 25000
                let signal = index == 0 ? 200 : 1200 + (light ? swing : -swing)
                raw.storeBytes(of: UInt16(reference), toByteOffset: 18 + i * 4, as: UInt16.self)
                raw.storeBytes(of: UInt16(signal), toByteOffset: 20 + i * 4, as: UInt16.self)
            }
            let crc = RigCapture.checksum(UnsafeRawBufferPointer(raw), offset: 0)
            raw[418] = crc
        }
        return bytes
    }
}
