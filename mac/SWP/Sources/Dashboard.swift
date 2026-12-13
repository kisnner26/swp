import SwiftUI
import UniformTypeIdentifiers

struct Dashboard: View {
    @State private var report: OpticalReport?
    @State private var maps = [OpticalReport.Position: ContrastMap]()
    @State private var usb = false
    @State private var session = false
    @State private var exporting = false
    @State private var importing = false
    @State private var reportID = UUID()
    @State private var reading = false
    @State private var issue: String?
    @ScaledMetric private var titleSize = 42
    private let lemon = Color(red: 1, green: 0.95, blue: 0.39)

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("swp").font(.title.bold()).tracking(-1)
                Divider().frame(height: 18).padding(.horizontal, 8)
                Text("laboratorio óptico").foregroundStyle(.secondary)
                Spacer()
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
                    cover
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 20)
        }
        .background(Color(white: 0.075))
        .tint(lemon)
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

    private var cover: some View {
        VStack(alignment: .leading, spacing: 20) {
            Image("multiherramienta")
                .resizable()
                .scaledToFit()
                .accessibilityLabel("diseño conceptual de las gafas y el estuche modular")
                .overlay(alignment: .bottomLeading) {
                    Text("cristal 06   /   concepto")
                        .font(.system(.caption, design: .monospaced))
                        .padding(.vertical, 8).padding(.horizontal, 14)
                        .background(.thinMaterial, in: Capsule())
                        .padding(18)
                }
                .frame(maxWidth: .infinity, maxHeight: 365)
                .background(.black.opacity(0.3))
                .clipShape(.rect(cornerRadius: 24))
            HStack {
                VStack(alignment: .leading, spacing: 9) {
                    Text("gate 0   /   sin informe").font(.system(.callout, design: .monospaced)).foregroundStyle(lemon)
                    Text("contraste óptico").font(.system(size: titleSize, weight: .light, design: .rounded))
                    Text("analiza tres capturas del banco o abre un informe guardado.")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("ver ejemplo", action: showExample)
                    .buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.large)
                    .disabled(reading)
                Button("analizar capturas", systemImage: "folder.badge.plus", action: beginSession)
                    .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
                    .foregroundStyle(.black).controlSize(.extraLarge)
                    .disabled(reading)
            }
            Divider()
            Text("criterio de referencia     /     contraste ≥ 0,60     ·     apertura ≥ 2,5 ms     ·     3 de 3 posiciones")
                .font(.callout).foregroundStyle(.secondary)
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
