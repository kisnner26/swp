import Foundation
import CoreBluetooth

@MainActor
final class GlassesLink: NSObject, ObservableObject, @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    enum Phase: Equatable {
        case idle, searching, connecting, confirm(Eyewear), linked(Eyewear), failure(String)
    }

    @Published private(set) var phase = Phase.idle
    @Published private(set) var candidates = [UUID]()
    @Published private(set) var battery: Int?
    @Published private(set) var simulated = false
    private var manager: CBCentralManager?
    private var devices = [UUID: CBPeripheral]()
    private var peripheral: CBPeripheral?
    private var timeout: Task<Void, Never>?
    private let service = CBUUID(string: "6AA8A64F-70D3-4848-8182-38DD7EAC0100")
    private let identity = CBUUID(string: "6AA8A64F-70D3-4848-8182-38DD7EAC0101")
    private let power = CBUUID(string: "2A19")
    private let key = "swp.linkedPeripheral"

    var remembered: String? { UserDefaults.standard.string(forKey: key) }
    var connected: Eyewear? {
        if case .linked(let model) = phase { return model }
        return nil
    }

    func search() {
        stop()
        phase = .searching
        if let manager { centralManagerDidUpdateState(manager) }
        else { manager = CBCentralManager(delegate: self, queue: .main) }
    }

    func simulate(_ model: Eyewear) {
        stop()
        simulated = true
        phase = .connecting
        timeout = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(850)) } catch { return }
            self?.identify(Data(model.code.utf8))
        }
    }

    func connect(_ id: UUID) {
        guard phase == .searching, let device = devices[id] else { return }
        manager?.stopScan()
        phase = .connecting
        peripheral = device
        device.delegate = self
        manager?.connect(device)
        expire(after: 30, reason: "no se pudo leer el modelo. verifica la vinculación en macos.")
    }

    func confirm() {
        guard case .confirm(let model) = phase else { return }
        if let peripheral {
            UserDefaults.standard.set(peripheral.identifier.uuidString, forKey: key)
            peripheral.discoverServices([CBUUID(string: "180F")])
        } else if !simulated { return }
        phase = .linked(model)
    }

    func forget() {
        stop()
        UserDefaults.standard.removeObject(forKey: key)
    }

    func stop() {
        timeout?.cancel()
        if manager?.state == .poweredOn { manager?.stopScan() }
        if let device = peripheral {
            peripheral = nil
            device.delegate = nil
            if manager?.state == .poweredOn { manager?.cancelPeripheralConnection(device) }
        }
        devices.removeAll()
        candidates = []
        battery = nil
        simulated = false
        phase = .idle
    }

    private func fail(_ message: String) {
        stop()
        phase = .failure(message)
    }

    private func expire(after seconds: Int, reason: String) {
        timeout?.cancel()
        timeout = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(seconds)) } catch { return }
            guard let self else { return }
            if phase == .searching && !candidates.isEmpty { manager?.stopScan(); return }
            fail(reason)
        }
    }

    private func identify(_ data: Data) {
        timeout?.cancel()
        guard let model = Eyewear(identity: data) else { fail("modelo swp desconocido."); return }
        phase = .confirm(model)
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard !simulated, phase != .idle else { return }
        switch central.state {
        case .poweredOn:
            guard phase == .searching else { return }
            central.scanForPeripherals(withServices: [service])
            expire(after: 15, reason: "no se encontraron gafas compatibles. activa la vinculación e inténtalo de nuevo.")
        case .unauthorized: fail("permite bluetooth para swp en privacidad y seguridad.")
        case .poweredOff: fail("activa bluetooth en el mac.")
        case .unsupported: fail("este mac no admite bluetooth le.")
        case .resetting: fail("bluetooth se está reiniciando.")
        case .unknown: break
        @unknown default: fail("bluetooth no disponible.")
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover device: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard phase == .searching, devices[device.identifier] == nil else { return }
        devices[device.identifier] = device
        candidates.append(device.identifier)
    }

    func centralManager(_ central: CBCentralManager, didConnect device: CBPeripheral) {
        guard device === peripheral else { return }
        device.discoverServices([service])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect device: CBPeripheral, error: Error?) {
        if device === peripheral { fail("no se pudo conectar con las gafas.") }
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral device: CBPeripheral, error: Error?) {
        if device === peripheral { fail("se perdió la conexión con las gafas.") }
    }

    func peripheral(_ device: CBPeripheral, didDiscoverServices error: Error?) {
        guard device === peripheral else { return }
        let readingModel = phase == .connecting
        let uuid = readingModel ? service : CBUUID(string: "180F")
        guard error == nil, let found = device.services?.first(where: { $0.uuid == uuid }) else {
            if readingModel { fail("servicio swp no disponible.") }
            return
        }
        device.discoverCharacteristics([readingModel ? identity : power], for: found)
    }

    func peripheral(_ device: CBPeripheral, didDiscoverCharacteristicsFor item: CBService, error: Error?) {
        guard device === peripheral else { return }
        let readingModel = item.uuid == service
        let uuid = readingModel ? identity : power
        guard error == nil, let value = item.characteristics?.first(where: { $0.uuid == uuid }) else {
            if readingModel { fail("falta el identificador de modelo.") }
            return
        }
        if value.properties.contains(.read) { device.readValue(for: value) }
        if !readingModel && value.properties.contains(.notify) { device.setNotifyValue(true, for: value) }
    }

    func peripheral(_ device: CBPeripheral, didUpdateValueFor value: CBCharacteristic, error: Error?) {
        guard device === peripheral else { return }
        if value.uuid == identity && phase == .connecting {
            guard error == nil, let data = value.value else { fail("no se pudo verificar el modelo."); return }
            identify(data)
        } else if value.uuid == power, connected != nil {
            guard error == nil, let data = value.value, data.count == 1, let percent = data.first, percent <= 100
            else { battery = nil; return }
            battery = Int(percent)
        }
    }
}
