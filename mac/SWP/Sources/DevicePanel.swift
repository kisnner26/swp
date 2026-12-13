import SwiftUI

struct DevicePanel: View {
    @State private var charge = DemoBattery()
    @State private var demo = false
    @State private var muted = true
    @State private var profile = "lectura"
    @State private var docked = false
    @State private var enlarged = false
    private static let product = Bundle.main.url(forResource: "multiherramienta", withExtension: "png")
        .flatMap { NSImage(contentsOf: $0) }

    var body: some View {
        HStack(spacing: 18) {
            product
                .frame(maxWidth: .infinity)
                .overlay(alignment: .bottomTrailing) {
                    Button("ampliar", systemImage: "arrow.up.left.and.arrow.down.right") { enlarged = true }
                        .labelStyle(.iconOnly).buttonStyle(.borderless)
                        .padding(12).background(.ultraThinMaterial, in: Circle()).padding(14)
                        .accessibilityLabel("ampliar vista de las gafas")
                }
                .clipShape(.rect(cornerRadius: 26))
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("cristal 06").font(.largeTitle.weight(.light))
                    Spacer()
                    Toggle("demo", isOn: $demo).toggleStyle(.switch)
                }
                Label(status,
                      systemImage: demo ? "play.circle" : "antenna.radiowaves.left.and.right.slash")
                    .foregroundStyle(demo ? Color.yellow : .secondary)
                HStack(spacing: 10) {
                    battery("gafas", symbol: "eyeglasses", level: charge.glasses)
                    battery("estuche", symbol: "case", level: charge.chargingCase)
                }
                Picker("perfil", selection: $profile) {
                    ForEach(["lectura", "código", "descanso"], id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented).labelsHidden().disabled(!demo || docked)
                HStack {
                    Button(muted ? "silenciado" : "micrófono", systemImage: muted ? "mic.slash" : "mic") {
                        muted.toggle()
                    }.disabled(!demo || docked)
                    Spacer()
                    Button(docked ? "retirar gafas" : "en estuche", systemImage: "case.fill") {
                        docked.toggle()
                        muted = true
                    }.disabled(!demo)
                }
                .controlSize(.large)
                Text(demo ? "valores de ejemplo. sin grabación ni control físico." : "activa demo para probar perfiles, micrófono y carga.")
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .padding(22)
            .frame(width: 350)
            .background(.regularMaterial, in: .rect(cornerRadius: 26))
            .overlay { RoundedRectangle(cornerRadius: 26).stroke(.white.opacity(0.13)) }
        }
        .task(id: demo && docked) {
            while demo && docked && charge.canCharge {
                do { try await Task.sleep(for: .seconds(2)) }
                catch { return }
                guard !Task.isCancelled && demo && docked else { return }
                charge.advance()
            }
        }
        .onChange(of: demo) {
            charge = DemoBattery()
            docked = false
            muted = true
            profile = "lectura"
        }
        .sheet(isPresented: $enlarged) {
            product.frame(width: 720, height: 480)
                .overlay(alignment: .topTrailing) {
                    Button("cerrar") { enlarged = false }.keyboardShortcut(.cancelAction).padding()
                }
        }
    }

    private var status: String {
        guard demo else { return "sin conexión a las gafas" }
        guard docked else { return "simulación local" }
        return charge.canCharge ? "simulación · cargando en estuche" : "simulación · carga completa"
    }

    @ViewBuilder private var product: some View {
        if let image = Self.product {
            Image(nsImage: image).resizable().scaledToFit()
                .accessibilityLabel("concepto de gafas cristal 06 y estuche modular")
        } else {
            ContentUnavailableView("vista no disponible", systemImage: "eyeglasses")
        }
    }

    private func battery(_ name: String, symbol: String, level: Int) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Label(name, systemImage: symbol).foregroundStyle(.secondary)
            HStack {
                Text(demo ? "\(level) %" : "—").font(.title.weight(.medium)).monospacedDigit()
                if demo && docked && charge.canCharge && name == "gafas" {
                    Image(systemName: "bolt.fill").foregroundStyle(.tint).accessibilityLabel("carga simulada")
                }
            }
            ProgressView(value: demo ? Double(level) : 0, total: 100)
                .accessibilityHidden(true)
        }
        .padding(14)
        .background(.white.opacity(0.06), in: .rect(cornerRadius: 16))
    }
}
