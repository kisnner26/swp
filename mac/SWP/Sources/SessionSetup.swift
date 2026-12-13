import SwiftUI

struct SessionSetup: View {
    @Environment(\.dismiss) private var dismiss
    @State private var choosing = false
    @State private var manual = false
    @State private var baseline = ""
    @State private var failure: String?
    @State private var processing: Task<Void, Never>?
    let finish: (NativeAnalysis) -> Void

    private var code: Double? {
        guard let value = Double(baseline.replacingOccurrences(of: ",", with: ".")),
              (0...4095).contains(value) else { return nil }
        return value
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("nuevo ensayo").font(.largeTitle.weight(.light))
            Text("selecciona la carpeta del banco óptico. cada archivo debe corresponder a una toma distinta con el patrón a 0,8.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Grid(alignment: .leading, horizontalSpacing: 26, verticalSpacing: 10) {
                ForEach(OpticalReport.Position.allCases, id: \.self) { position in
                    GridRow {
                        Text(position.rawValue + ".bin").monospaced()
                        Text(position.label)
                        Text("60 s recomendados").foregroundStyle(.secondary)
                    }
                }
                if !manual {
                    GridRow {
                        Text("dark.bin").monospaced()
                        Text("sonda tapada")
                        Text("mediana de señal").foregroundStyle(.secondary)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.thinMaterial, in: .rect(cornerRadius: 16))
            Toggle("usar un nivel oscuro medido manualmente", isOn: $manual)
                .disabled(processing != nil)
            if manual {
                TextField("nivel adc de 0 a 4095", text: $baseline)
                    .disabled(processing != nil)
                    .textFieldStyle(.roundedBorder)
            }
            if let failure {
                Text(failure).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            HStack {
                Button("cancelar", role: .cancel, action: cancel)
                Spacer()
                if processing != nil {
                    ProgressView("analizando…").controlSize(.small)
                } else {
                    Button("elegir carpeta", systemImage: "folder", action: choose)
                        .disabled(manual && code == nil)
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(28)
        .frame(width: 510)
        .interactiveDismissDisabled(processing != nil)
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder], onCompletion: analyze)
    }

    private func choose() { choosing = true }

    private func cancel() {
        processing?.cancel()
        dismiss()
    }

    private func analyze(_ result: Result<URL, Error>) {
        guard case .success(let folder) = result else {
            failure = "no se pudo abrir la carpeta."
            return
        }
        let dark = manual ? code : nil
        failure = nil
        processing = Task {
            let access = folder.startAccessingSecurityScopedResource()
            defer {
                if access { folder.stopAccessingSecurityScopedResource() }
                processing = nil
            }
            do {
                let analysis = try await NativeAnalysis.run(folder: folder, dark: dark)
                try Task.checkCancellation()
                finish(analysis)
                dismiss()
            } catch {
                if !Task.isCancelled { failure = error.localizedDescription }
            }
        }
    }
}
