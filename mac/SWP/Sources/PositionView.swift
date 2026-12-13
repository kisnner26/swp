import SwiftUI

struct PositionView: View {
    let name: String
    let capture: OpticalReport.Capture
    let contrast: Double?
    let threshold: Double
    @ScaledMetric private var valueSize = 36

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text(name).font(.title3.weight(.medium))
            Text(contrast?.formatted(.number.precision(.fractionLength(3...6))) ?? "sin valor")
                .font(.system(size: valueSize, weight: .light, design: .rounded))
                .minimumScaleFactor(0.6).lineLimit(1)
            if let contrast {
                Label(contrast >= threshold ? "alcanza el contraste" : "bajo el umbral",
                      systemImage: contrast >= threshold ? "checkmark.circle" : "minus.circle")
                    .foregroundStyle(contrast >= threshold ? Color(red: 1, green: 0.95, blue: 0.39) : .white)
            } else {
                Text("sin contraste válido")
            }
            Divider()
            metric("marcador", capture.markerRefreshHz, "hz")
            metric("error p99", capture.markerIntervalErrorP99Us, "µs")
            metric("duración", capture.durationS, "s")
            metric("pares/s", capture.pairsPerS, "")
            metric("en los límites", capture.signalRailFraction * 100, "%")
        }
        .monospacedDigit()
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: .rect(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.16)))
    }

    private func metric(_ label: String, _ value: Double, _ unit: String) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value.formatted(.number.precision(.fractionLength(0...2))) + " " + unit)
        }
        .font(.callout)
    }
}
