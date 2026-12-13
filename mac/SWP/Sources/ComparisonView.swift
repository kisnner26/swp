import SwiftUI
import UniformTypeIdentifiers

struct ComparisonView: View {
    let report: OpticalReport
    @Environment(\.dismiss) private var dismiss
    @State private var exporting = false
    @State private var importing = false
    @State private var loading = false
    @State private var result: ReportComparison?
    @State private var filename = ""
    @State private var errorText: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("comparar informes").font(.largeTitle.weight(.light))
                Spacer()
                Button("cerrar") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            Text("el contraste se compara en la apertura elegida por el informe actual.")
                .foregroundStyle(.secondary)
            HStack {
                Button("abrir referencia", systemImage: "folder") { importing = true }
                Button("usar ejemplo") {
                    if let url = Bundle.main.url(forResource: "Example", withExtension: "json") { load(url) }
                }
                Spacer()
                Button("exportar csv", systemImage: "square.and.arrow.down") {
                    errorText = nil
                    exporting = true
                }
                .disabled(result == nil)
                if loading { ProgressView().controlSize(.small) }
            }
            .disabled(loading)
            if let errorText { Text(errorText).foregroundStyle(.orange) }
            if let result {
                Text("referencia · " + filename).lineLimit(1).truncationMode(.middle)
                Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 12) {
                    GridRow {
                        Text("contraste")
                        Text("referencia")
                        Text("actual")
                        Text("actual − referencia")
                    }.foregroundStyle(.secondary)
                    GridRow {
                        Text("origen")
                        Text(origin(result.reference))
                        Text(origin(report))
                    }
                    ForEach(OpticalReport.Position.allCases, id: \.self) { position in
                        GridRow {
                            Text(position.label)
                            Text(number(result.referenceValue(position)))
                            Text(number(report.selected?.value(at: position)))
                            Text(number(result.difference(position), signed: true)).foregroundStyle(.tint)
                        }
                    }
                }
                .monospacedDigit()
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(.thinMaterial, in: .rect(cornerRadius: 18))
                if let aperture = report.selected {
                    Text("inicio \(number(aperture.startMs)) ms   ·   ancho \(number(aperture.widthMs)) ms")
                }
                if !result.aligned {
                    Text("sin apertura comparable. usa una referencia con perfiles de fase o con el mismo inicio y ancho.").foregroundStyle(.orange)
                }
                if !result.sameCriteria {
                    Text("los criterios de aprobación difieren entre informes.").foregroundStyle(.orange)
                }
                Text("— indica que no hay un valor disponible. el origen sin verificar no acredita una medición física.")
                    .font(.callout).foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(28)
        .frame(width: 600, alignment: .leading)
        .fileExporter(isPresented: $exporting, document: result.map(ComparisonFile.init),
                      contentType: .commaSeparatedText, defaultFilename: "comparacion-swp") { outcome in
            if case .failure = outcome { errorText = "no se pudo guardar el csv." }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { selection in
            switch selection {
            case .success(let url): load(url)
            case .failure: errorText = "no se pudo abrir el archivo."
            }
        }
    }

    private func origin(_ value: OpticalReport) -> String {
        value.synthetic == true ? "sintético" : "sin verificar"
    }

    private func number(_ value: Double?, signed: Bool = false) -> String {
        guard let value else { return "—" }
        return (signed && value > 0 ? "+" : "") + value.formatted(.number.precision(.fractionLength(4)))
    }

    private func load(_ url: URL) {
        loading = true
        result = nil
        errorText = nil
        Task {
            let access = url.startAccessingSecurityScopedResource()
            defer {
                if access { url.stopAccessingSecurityScopedResource() }
                loading = false
            }
            do {
                let other = try await OpticalReport.load(url)
                result = ReportComparison(report, reference: other)
                filename = url.lastPathComponent
            } catch {
                errorText = "selecciona un informe json válido de hasta 1 mib."
            }
        }
    }
}
