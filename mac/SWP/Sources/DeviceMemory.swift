import SwiftUI
import UniformTypeIdentifiers

struct DeviceMemory: View {
    let connected: Bool
    let style: Eyewear
    let profile: String
    let demo: Bool
    @Environment(\.dismiss) private var dismiss
    @AppStorage("swp.savedProfile") private var saved = ""
    @State private var choose = false
    @State private var report: OpticalReport?
    @State private var filename = ""
    @State private var errorMessage = ""
    @State private var reading = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("datos guardados").font(.title.weight(.semibold))
                Spacer()
                Button("cerrar") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            Label(connected ? "memoria de las gafas · lectura no disponible" : "memoria de las gafas · sin conexión", systemImage: "eyeglasses")
            Text("solo puedes consultar datos de este mac. la demo no registra voz ni crea transcripciones.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Divider()
            LabeledContent("modelo local", value: style.name + " · " + style.rawValue)
            Text("perfil local").font(.headline)
            LabeledContent("guardado", value: saved.isEmpty ? "ninguno" : saved)
            HStack {
                Button("guardar perfil de " + profile) { saved = profile }
                    .disabled(!demo || saved == profile)
                Button("olvidar perfil", role: .destructive) { saved = "" }.disabled(saved.isEmpty)
            }
            Divider()
            HStack {
                Text("informes del mac").font(.headline)
                Spacer()
                Button("consultar json", systemImage: "folder") { choose = true }.disabled(reading)
            }
            if let report {
                Text(filename).lineLimit(1).truncationMode(.middle)
                LabeledContent("origen", value: report.synthetic == true ? "sintético" : "sin verificar")
                LabeledContent("resultado", value: report.passed ? "cumple" : "no cumple")
                ForEach(OpticalReport.Position.allCases, id: \.self) { position in
                    LabeledContent(position.label, value: report.selected?.value(at: position)?.formatted(.number.precision(.fractionLength(4))) ?? "—")
                }
            } else {
                Text(errorMessage.isEmpty ? "elige un informe exportado para consultar sus valores sin copiarlo." : errorMessage)
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(26).frame(width: 490)
        .preferredColorScheme(.light)
        .fileImporter(isPresented: $choose, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            reading = true
            Task {
                let access = url.startAccessingSecurityScopedResource()
                defer {
                    if access { url.stopAccessingSecurityScopedResource() }
                    reading = false
                }
                do {
                    report = try await OpticalReport.load(url)
                    filename = url.lastPathComponent
                } catch {
                    report = nil
                    errorMessage = "no se pudo validar el informe."
                }
            }
        }
    }
}
