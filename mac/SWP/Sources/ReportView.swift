import SwiftUI

struct ReportView: View {
    let report: OpticalReport
    let maps: [OpticalReport.Position: ContrastMap]
    let export: () -> Void
    @State private var exploring = false
    @State private var comparing = false
    let close: () -> Void
    @ScaledMetric private var titleSize = 38

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 10) {
                    if report.synthetic == true {
                        Text("datos sintéticos  /  sin mediciones físicas")
                            .font(.headline).foregroundStyle(.tint)
                    }
                    Text(report.standardCriteria ? "gate 0   /   criterio estándar" : "exploración   /   criterio personalizado")
                        .font(.system(.callout, design: .monospaced)).foregroundStyle(.tint)
                    Text(report.passed ? "cumple el criterio del informe" : "no cumple el criterio del informe")
                        .font(.system(size: titleSize, weight: .light, design: .rounded))
                }
                Spacer()
                Button("guardar", systemImage: "square.and.arrow.down", action: export)
                    .buttonStyle(.bordered).controlSize(.large)
                Button("cerrar informe", systemImage: "xmark", action: close)
                    .buttonStyle(.bordered).controlSize(.large)
            }
            HStack {
                Text("contraste ≥ \(decimal(report.threshold))   ·   apertura ≥ \(decimal(report.minWidthMs)) ms   ·   mínimo \(report.requiredPositions) de 3")
                Spacer()
                Button("comparar", systemImage: "rectangle.split.2x1") { comparing = true }
                    .disabled(report.selected == nil)
            }
            .sheet(isPresented: $comparing) {
                ComparisonView(report: report).preferredColorScheme(.dark)
            }
            if !maps.isEmpty {
                Picker("vista", selection: $exploring) {
                    Text("resumen").tag(false)
                    Text("mapa de contraste").tag(true)
                }
                .pickerStyle(.segmented).labelsHidden().frame(width: 310)
            }
            if exploring {
                ContrastExplorer(maps: maps, report: report)
            } else {
                if let window = report.selected {
                    HStack(spacing: 26) {
                        Text(report.bestCommonWindow == nil ? "mejor contraste a ancho suficiente" : "ventana común más ancha")
                        Spacer()
                        Text("inicio   \(decimal(window.startMs)) ms")
                        Text("ancho   \(decimal(window.widthMs)) ms")
                    }
                    .font(.headline).monospacedDigit()
                    if window.widthMs < report.minWidthMs - 1e-9 {
                        Text("la ventana común es demasiado corta.").foregroundStyle(.tint)
                    }
                } else {
                    Text("no hay una ventana evaluable con los datos disponibles.")
                }
                HStack(spacing: 14) {
                    ForEach(OpticalReport.Position.allCases, id: \.self) { position in
                        if let sample = report.captures[position.rawValue] {
                            PositionView(name: position.label, capture: sample,
                                         contrast: report.selected?.value(at: position), threshold: report.threshold)
                        }
                    }
                }
            }
            Text("verifica el origen de las capturas, la calibración y los tiempos de presentación antes de validar el prototipo. el informe puede proceder de datos sintéticos.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 12)
    }

    private func decimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(2...4)))
    }
}
