import SwiftUI
import UniformTypeIdentifiers

struct Dashboard: View {
    @StateObject private var link = GlassesLink()
    @State private var report: OpticalReport?
    @State private var maps = [OpticalReport.Position: ContrastMap]()
    @State private var usb = false
    @State private var session = false
    @State private var exporting = false
    @State private var importing = false
    @State private var reportID = UUID()
    @State private var reading = false
    @State private var issue: String?
    private let lemon = Color(red: 1, green: 0.95, blue: 0.39)

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("swp").font(.title.bold()).tracking(-1)
                Divider().frame(height: 18).padding(.horizontal, 8)
                Text(report == nil ? "mis gafas" : "laboratorio óptico").foregroundStyle(.secondary)
                Spacer()
                if report == nil { Button("ver ejemplo", action: showExample).disabled(reading) }
                Button("usb", systemImage: "cable.connector") { usb = true }
                    .keyboardShortcut("u").disabled(reading)
                    .help("capturar o simular un ensayo usb")
                Button("nuevo ensayo", systemImage: "waveform.path.ecg", action: beginSession)
                    .keyboardShortcut("n").disabled(reading)
                Button("planos", systemImage: "square.3.layers.3d", action: openPlans)
                Button("abrir informe", systemImage: "folder", action: chooseReport)
                    .keyboardShortcut("o")
                    .disabled(reading)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .padding(.horizontal, 28)
            .padding(.vertical, 16)

            ScrollView {
                if let report {
                    ReportView(report: report, maps: maps, export: export, close: clear)
                        .id(reportID)
                } else {
                    DevicePanel(link: link)
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 20)
        }
        .background(Color(white: report == nil ? 0.965 : 0.075))
        .environment(\.colorScheme, report == nil ? .light : .dark)
        .tint(report == nil ? .black : lemon)
        .overlay { if reading { ProgressView("leyendo informe…").padding().background(.regularMaterial, in: Capsule()) } }
        .sheet(isPresented: $usb) {
            USBCaptureView { result in
                present(result.report, maps: result.maps)
            }
            .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $session) {
            SessionSetup { result in
                present(result.report, maps: result.maps)
            }
            .preferredColorScheme(.dark)
        }
        .fileExporter(isPresented: $exporting, document: report.map(ReportFile.init),
                      contentType: .json, defaultFilename: report?.synthetic == true ? "simulacion" : "summary") { result in
            if case .failure = result { issue = "no se pudo guardar el archivo." }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json], onCompletion: receive)
        .alert("operación incompleta", isPresented: Binding(
            get: { issue != nil }, set: { if !$0 { issue = nil } }
        )) {
            Button("cerrar", role: .cancel) {}
        } message: {
            Text(issue ?? "")
        }
    }

    private func showExample() {
        guard let url = Bundle.main.url(forResource: "Example", withExtension: "json") else {
            issue = "no se encontró el ejemplo incluido."
            return
        }
        receive(.success(url))
    }

    private func present(_ result: OpticalReport, maps: [OpticalReport.Position: ContrastMap]) {
        reportID = UUID()
        report = result
        self.maps = maps
    }

    private func beginSession() { session = true }
    private func export() { exporting = true }
    private func clear() {
        report = nil
        maps = [:]
    }
    private func chooseReport() { importing = true }
    private func openPlans() {
        guard let url = Bundle.main.url(forResource: "cristal-06", withExtension: "pdf"),
              NSWorkspace.shared.open(url) else {
            issue = "no se pudo abrir el dossier de construcción."
            return
        }
    }

    private func receive(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else {
            issue = "no se pudo seleccionar el archivo."
            return
        }
        reading = true
        Task {
            let access = url.startAccessingSecurityScopedResource()
            defer {
                if access { url.stopAccessingSecurityScopedResource() }
                reading = false
            }
            do {
                let result = try await OpticalReport.load(url)
                var loaded = [OpticalReport.Position: ContrastMap]()
                for position in OpticalReport.Position.allCases {
                    if let levels = result.phaseProfiles?[position.rawValue] {
                        loaded[position] = ContrastMap(levels: levels)
                    }
                }
                present(result, maps: loaded)
            } catch {
                issue = "selecciona un summary.json válido del analizador con las tres posiciones. tamaño máximo de 1 mib."
            }
        }
    }
}
