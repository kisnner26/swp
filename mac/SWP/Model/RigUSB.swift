import Darwin
import Foundation

enum RigUSB {
    typealias Invalid = RigCapture.Invalid

    static func ports() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: "/dev")
            .filter { $0.hasPrefix("cu.usbmodem") }
            .sorted().map { "/dev/" + $0 }
    }

    static func record(port: String, destination: URL, seconds: Int,
                       progress: @Sendable (Int) async -> Void) async throws {
        guard (1...60).contains(seconds) else { throw Invalid("duración inválida.") }
        let files = FileManager.default
        guard !files.fileExists(atPath: destination.path) else {
            throw Invalid("ya existe " + destination.lastPathComponent + ". elige otra carpeta.")
        }
        try Task.checkCancellation()
        let data = try await receive(port, seconds: seconds, progress: progress)
        _ = try RigCapture(data)
        try Task.checkCancellation()
        // Publish only a complete file. A competing writer must never be replaced.
        let temporary = destination.deletingLastPathComponent().appending(path: "." + UUID().uuidString)
        try data.write(to: temporary, options: .withoutOverwriting)
        defer { try? files.removeItem(at: temporary) }
        try Task.checkCancellation()
        try files.linkItem(at: temporary, to: destination)
    }

    private static func receive(_ port: String, seconds: Int,
                                progress: @Sendable (Int) async -> Void) async throws -> Data {
        let fd = open(port, O_RDWR | O_NOCTTY | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW)
        guard fd >= 0 else { throw Invalid("puerto ocupado o desconectado. actualiza la lista.") }
        defer { close(fd) }
        var original = termios()
        guard ioctl(fd, TIOCEXCL) == 0, tcgetattr(fd, &original) == 0 else {
            throw Invalid("no se pudo reservar el puerto serie.")
        }
        var config = original
        cfmakeraw(&config)
        config.c_cflag = tcflag_t(CS8 | CLOCAL | CREAD)
        guard cfsetspeed(&config, speed_t(115200)) == 0, tcsetattr(fd, TCSANOW, &config) == 0 else {
            throw Invalid("no se pudo configurar el puerto.")
        }
        defer { tcsetattr(fd, TCSANOW, &original) }
        func command(_ byte: UInt8) -> Bool {
            var value = byte
            return write(fd, &value, 1) == 1
        }
        try Task.checkCancellation()
        guard tcflush(fd, TCIFLUSH) == 0, command(83) else { throw Invalid("falló el inicio usb.") }
        var stopped = false
        defer { if !stopped { _ = command(88) } }
        let clock = ContinuousClock()
        let deadline = clock.now + .seconds(seconds + 5)
        var idle = clock.now + .seconds(3)
        let size = RigCapture.blockSize
        let target = seconds * 100 * size
        var data = Data()
        data.reserveCapacity(target)
        var buffer = [UInt8](repeating: 0, count: 8192)
        var descriptor = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
        var synchronized = false
        var checked = 0
        let magic = Data("SWP0".utf8)
        while checked < target {
            try Task.checkCancellation()
            guard clock.now < min(idle, deadline) else { throw Invalid("tiempo de espera usb agotado.") }
            let ready = poll(&descriptor, 1, 50)
            if ready == 0 || (ready < 0 && errno == EINTR) { continue }
            guard ready > 0, descriptor.revents & Int16(POLLIN) != 0 else {
                throw Invalid("se perdió la conexión usb.")
            }
            let count = read(fd, &buffer, buffer.count)
            if count < 0 && (errno == EAGAIN || errno == EINTR) { continue }
            guard count > 0 else { throw Invalid("lectura usb interrumpida.") }
            idle = clock.now + .seconds(3)
            data.append(contentsOf: buffer.prefix(count))
            while !synchronized && data.count >= size {
                guard let start = data.range(of: magic)?.lowerBound else {
                    data = Data(data.suffix(3))
                    break
                }
                if start > 0 { data = Data(data.dropFirst(start)) }
                if data.count < size { break }
                synchronized = data.withUnsafeBytes { raw in
                    raw.loadUnaligned(fromByteOffset: 4, as: UInt32.self) == 0 &&
                    raw.loadUnaligned(fromByteOffset: 16, as: UInt16.self) == 100 &&
                    RigCapture.validCRC(raw, offset: 0)
                }
                if !synchronized { data = Data(data.dropFirst()) }
            }
            guard synchronized else { continue }
            while checked + size <= min(data.count, target) {
                let valid = data.withUnsafeBytes { raw in
                    raw.loadUnaligned(fromByteOffset: checked + 4, as: UInt32.self) == UInt32(checked / size) &&
                    RigCapture.validCRC(raw, offset: checked)
                }
                guard valid else { throw Invalid("bloque usb perdido o dañado. repite la toma.") }
                checked += size
                if (checked / size).isMultiple(of: 10) { await progress(checked / size) }
            }
        }
        stopped = command(88)
        guard stopped else { throw Invalid("el puerto no aceptó la orden de parada.") }
        return Data(data.prefix(target))
    }
}
