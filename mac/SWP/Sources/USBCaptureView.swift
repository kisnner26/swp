import SwiftUI
import UniformTypeIdentifiers

struct USBCaptureView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var simulating = false
    @State private var simulator: VirtualRig?
    @State private var scenario = VirtualRig.Scenario.normal
    @State private var realtime = false
    @State private var simulated = [String: VirtualRig.Scenario]()
    @State private var ports = [String]()
    @State private var port = ""
    @State private var folder: URL?
    @State private var choosing = false
    @State private var saved = Set<String>()
    @State private var active: String?
    @State private var job: Task<Void, Never>?
    @State private var blocks = 0
    @State private var issue: String?
    let finish: (NativeAnalysis) -> Void

    private let names = ["dark"] + OpticalReport.Position.allCases.map(\.rawValue)

    private var completed: Set<String> { simulating ? Set(simulated.keys) : saved }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("captura usb").font(.largeTitle.weight(.light))
                Spacer()
                Text("\(completed.count) / 4 tomas").monospacedDigit().foregroundStyle(.secondary)
            }
            Picker("origen", selection: $simulating) {
                Text("dispositivo usb").tag(false)
                Text("simulación").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .disabled(job != nil)
            .onChange(of: simulating) {
                issue = nil
                if simulating && simulator == nil { resetSimulation() }
                if !simulating { refresh() }
            }
            if simulating { simulationControls } else { hardwareControls }
            VStack(spacing: 12) {
                ForEach(names, id: \.self) { name in
                    row(name)
                }
            }
            .padding(16)
            .background(.thinMaterial, in: .rect(cornerRadius: 18))
            if active != nil {
                ProgressView(value: Double(blocks), total: 6000) {
                    Text("\(blocks) / 6000 bloques").monospacedDigit()
                }
            } else if job != nil {
                ProgressView("analizando…").controlSize(.small)
            }
            if simulating && job == nil && completed.count < names.count {
                Button(simulated.isEmpty ? "simular las cuatro tomas" : "simular tomas pendientes",
                       systemImage: "play.fill") {
                    simulate(names.filter { !completed.contains($0) })
                }
                .buttonStyle(.borderedProminent)
                .disabled(simulator == nil)
            }
            if let issue {
                Text(issue).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            HStack {
                if job == nil {
                    Button("cerrar", role: .cancel) { dismiss() }
                } else {
                    Button("cancelar", role: .cancel) { job?.cancel() }
                }
                Spacer()
                Button("analizar ensayo", systemImage: "waveform.path.ecg", action: analyze)
                    .buttonStyle(.borderedProminent)
                    .disabled(job != nil || completed.count != names.count)
            }
        }
        .padding(28)
        .frame(width: 540)
        .interactiveDismissDisabled(job != nil)
        .onAppear(perform: refresh)
        .onDisappear { job?.cancel() }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder]) { result in
            do {
                folder = try result.get()
                refresh()
            } catch { issue = error.localizedDescription }
        }
    }

    private var hardwareControls: some View {
        Group {
                Text("conecta el esp32-s3 del banco y elige su puerto. aísla el patrón de destellos y usa el nivel 0,8. mueve la sonda solo entre tomas.")
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Picker("puerto", selection: $port) {
                        Text(ports.isEmpty ? "sin dispositivo usb" : "seleccionar puerto").tag("")
                        ForEach(ports, id: \.self) { Text($0).tag($0) }
                    }
                    .disabled(ports.isEmpty)
                    Button("actualizar", systemImage: "arrow.clockwise", action: refresh)
                }
                .disabled(job != nil)
                HStack {
                    Button("carpeta", systemImage: "folder", action: choose).disabled(job != nil)
                    Text(folder?.path ?? "elige dónde guardar las tomas")
                        .lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                }
        }
    }

    private var simulationControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("datos sintéticos · sin hardware ni destellos").foregroundStyle(.tint)
            Picker("escenario", selection: $scenario) {
                ForEach(VirtualRig.Scenario.allCases, id: \.self) { value in
                    Text(value.rawValue).tag(value)
                }
            }
            HStack {
                Picker("ritmo", selection: $realtime) {
                    Text("rápido · 10×").tag(false)
                    Text("tiempo real").tag(true)
                }
                Button("reiniciar", systemImage: "arrow.counterclockwise", action: resetSimulation)
            }
            Text("cada toma representa 60 s. al cerrar o reiniciar se borran los binarios temporales.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .disabled(job != nil)
    }

    private func resetSimulation() {
        issue = nil
        do {
            simulator = try VirtualRig()
            simulated.removeAll()
        } catch { issue = error.localizedDescription }
    }

    private func simulate(_ pending: [String]) {
        guard job == nil, let simulator else { return }
        let mode = scenario
        issue = nil
        job = Task {
            defer {
                active = nil
                job = nil
            }
            do {
                for name in pending {
                    try Task.checkCancellation()
                    active = name
                    blocks = 0
                    try await simulator.record(name, scenario: mode, realtime: realtime) { count in
                        await MainActor.run { blocks = count }
                    }
                    simulated[name] = mode
                }
            } catch is CancellationError {
                issue = "simulación cancelada. se conservan las tomas completas."
            } catch { issue = error.localizedDescription }
        }
    }

    private func row(_ name: String) -> some View {
        HStack {
            Text(name + ".bin").monospaced().frame(width: 108, alignment: .leading)
            Text(OpticalReport.Position(rawValue: name)?.label ?? "sonda tapada")
            Spacer()
            if simulating, let mode = simulated[name] {
                Label(name == "dark" ? "oscuridad" : mode.rawValue, systemImage: "checkmark.circle")
            } else if !simulating && saved.contains(name) {
                Label("en carpeta", systemImage: "checkmark.circle")
            } else if active == name {
                Text("recibiendo…")
            } else if simulating {
                Button("simular") { simulate([name]) }
                    .accessibilityLabel("simular " + name)
                    .disabled(job != nil || simulator == nil)
            } else {
                Button("capturar 60 s") { record(name) }
                    .accessibilityLabel("capturar \(name) durante 60 segundos")
                    .disabled(job != nil || port.isEmpty || folder == nil)
            }
        }
        .frame(minHeight: 26)
    }

    private func choose() { choosing = true }

    private func refresh() {
        issue = nil
        if let folder {
            let access = folder.startAccessingSecurityScopedResource()
            defer { if access { folder.stopAccessingSecurityScopedResource() } }
            saved = Set(names.filter { FileManager.default.fileExists(atPath: folder.appending(path: $0 + ".bin").path) })
        }
        do { ports = try RigUSB.ports() }
        catch {
            ports = []
            issue = "no se pudieron consultar los puertos serie."
        }
        if !ports.contains(port) { port = "" }
    }

    private func record(_ name: String) {
        guard let folder, job == nil, ports.contains(port) else { return }
        let device = port
        active = name
        issue = nil
        blocks = 0
        job = Task {
            let access = folder.startAccessingSecurityScopedResource()
            defer {
                if access { folder.stopAccessingSecurityScopedResource() }
                active = nil
                job = nil
            }
            do {
                let file = folder.appending(path: name + ".bin")
                try await RigUSB.record(port: device, destination: file, seconds: 60) { count in
                    await MainActor.run { blocks = count }
                }
                saved.insert(name)
            } catch is CancellationError {
                issue = "toma cancelada."
            } catch { issue = error.localizedDescription }
        }
    }

    private func analyze() {
        guard job == nil else { return }
        let virtual = simulating ? simulator : nil
        let source = simulating ? nil : folder
        issue = nil
        job = Task {
            let access = source?.startAccessingSecurityScopedResource() == true
            defer {
                if access { source?.stopAccessingSecurityScopedResource() }
                job = nil
            }
            do {
                let result: NativeAnalysis
                if let virtual { result = try await virtual.analyze() }
                else if let source { result = try await NativeAnalysis.run(folder: source, dark: nil) }
                else { return }
                try Task.checkCancellation()
                finish(result)
                dismiss()
            } catch {
                if !Task.isCancelled { issue = error.localizedDescription }
            }
        }
    }
}
