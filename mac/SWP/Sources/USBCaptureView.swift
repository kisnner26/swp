import SwiftUI
import UniformTypeIdentifiers

struct USBCaptureView: View {
    @Environment(\.dismiss) private var dismiss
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

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("captura usb").font(.largeTitle.weight(.light))
                Spacer()
                Text("\(saved.count) / 4 tomas").monospacedDigit().foregroundStyle(.secondary)
            }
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
                    .disabled(job != nil || saved.count != names.count)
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

    private func row(_ name: String) -> some View {
        HStack {
            Text(name + ".bin").monospaced().frame(width: 108, alignment: .leading)
            Text(OpticalReport.Position(rawValue: name)?.label ?? "sonda tapada")
            Spacer()
            if saved.contains(name) {
                Label("en carpeta", systemImage: "checkmark.circle")
            } else if active == name {
                Text("recibiendo…")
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
        guard let folder, job == nil else { return }
        issue = nil
        job = Task {
            let access = folder.startAccessingSecurityScopedResource()
            defer {
                if access { folder.stopAccessingSecurityScopedResource() }
                job = nil
            }
            do {
                let result = try await NativeAnalysis.run(folder: folder, dark: nil)
                try Task.checkCancellation()
                finish(result)
                dismiss()
            } catch {
                if !Task.isCancelled { issue = error.localizedDescription }
            }
        }
    }
}
