import SwiftUI

struct ContrastExplorer: View {
    typealias Position = OpticalReport.Position
    let maps: [Position: ContrastMap]
    let report: OpticalReport
    @State private var position = Position.center
    @State private var start = 0.0
    @State private var width = 60.0
    @State private var heatmap: CGImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("explorar apertura").font(.title2.weight(.medium))
                Spacer()
                Picker("posición", selection: $position) {
                    ForEach(Position.allCases, id: \.self) { row in
                        Text(row.label).tag(row)
                    }
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
                Button("restablecer", action: restore)
            }

            HStack(spacing: 24) {
                VStack(spacing: 6) {
                    GeometryReader { bounds in
                        if let heatmap {
                            Image(decorative: heatmap, scale: 1)
                                .interpolation(.none).resizable()
                                .overlay {
                                    Circle().stroke(.black, lineWidth: 5)
                                        .overlay(Circle().stroke(.white, lineWidth: 2))
                                        .frame(width: 12, height: 12)
                                        .position(x: bounds.size.width * (start + 0.5) / Double(ContrastMap.starts),
                                                  y: bounds.size.height * (1 - (width - 0.5) / Double(ContrastMap.widths)))
                                }
                                .contentShape(Rectangle())
                                .gesture(DragGesture(minimumDistance: 0).onChanged { gesture in
                                    select(gesture.location, in: bounds.size)
                                })
                        }
                    }
                    .frame(height: 180)
                    .accessibilityHidden(true)
                    HStack {
                        Text("0 ms")
                        Spacer()
                        Text("inicio del ciclo")
                        Spacer()
                        Text("16,67 ms")
                    }
                    .font(.caption).foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 9) {
                    control("inicio", value: $start, range: 0...Double(ContrastMap.starts - 1))
                    control("ancho", value: $width, range: 1...Double(ContrastMap.widths))
                    Divider()
                    ForEach(Position.allCases, id: \.self) { row in
                        let value = maps[row]?.value(start: Int(start), width: Int(width))
                        HStack {
                            Text(row.label)
                            Spacer()
                            Text(value?.formatted(.number.precision(.fractionLength(4))) ?? "sin valor")
                            Text(value.map { $0 >= report.threshold ? "cumple" : "bajo" } ?? "—")
                                .foregroundStyle(.secondary).frame(width: 56, alignment: .trailing)
                        }
                    }
                }
                .frame(width: 254).monospacedDigit()
            }
            Text("amarillo: contraste suficiente en la posición elegida. negro: sin valor. el ancho aumenta hacia arriba. explorar no modifica el informe.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .background(.thinMaterial, in: .rect(cornerRadius: 22))
        .onAppear(perform: restore)
        .onChange(of: position, initial: true) { _, row in
            heatmap = maps[row].flatMap { Self.image($0, threshold: report.threshold) }
        }
    }

    private func control(_ label: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        let ms = value.wrappedValue * ContrastMap.stepMs
        return VStack(spacing: 2) {
            HStack {
                Text(label)
                Spacer()
                Text("\(ms.formatted(.number.precision(.fractionLength(3)))) ms")
            }
            Slider(value: value, in: range, step: 1)
                .accessibilityLabel(label).accessibilityValue("\(ms) ms")
        }
    }

    private func select(_ point: CGPoint, in size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        start = min(399, max(0, floor(point.x / size.width * 400)))
        width = min(200, max(1, 200 - floor(point.y / size.height * 200)))
    }

    private func restore() {
        start = min(399, ((report.selected?.startMs ?? 0) / ContrastMap.stepMs).rounded())
        width = max(1, min(200, ((report.selected?.widthMs ?? report.minWidthMs) / ContrastMap.stepMs).rounded()))
    }

    private static func image(_ map: ContrastMap, threshold: Double) -> CGImage? {
        var pixels = [UInt8]()
        pixels.reserveCapacity(ContrastMap.starts * ContrastMap.widths * 4)
        for w in (1...ContrastMap.widths).reversed() {
            for s in 0..<ContrastMap.starts {
                guard let c = map.value(start: s, width: w) else {
                    pixels += [0, 0, 0, 255]
                    continue
                }
                let strength = UInt8(min(1, abs(c)) * 140)
                if c >= threshold {
                    pixels += [255, 240, 95, 255]
                } else if c < 0 {
                    pixels += [32 + strength, 32, 50 + strength / 3, 255]
                } else {
                    pixels += [32, 48 + strength, 70 + strength, 255]
                }
            }
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(width: ContrastMap.starts, height: ContrastMap.widths, bitsPerComponent: 8,
                       bitsPerPixel: 32, bytesPerRow: ContrastMap.starts * 4, space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue), provider: provider,
                       decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}
