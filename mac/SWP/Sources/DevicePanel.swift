import SwiftUI

struct DevicePanel: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var charge = DemoBattery()
    @State private var demo = true
    @State private var muted = true
    @State private var profile = 0
    @State private var docked = false
    @State private var folded = true
    @State private var yaw: CGFloat = 0
    @State private var pitch: CGFloat = 0.08
    @GestureState private var translation = CGSize.zero
    private let profiles = ["lectura", "código", "descanso"]

    var body: some View {
        VStack(spacing: 10) {
            Text("cristal 06").font(.system(size: 32, weight: .semibold, design: .rounded))
            HStack(spacing: 18) {
                battery("gafas", charge.glasses)
                battery("estuche", charge.chargingCase)
            }
            .font(.headline).monospacedDigit()
            ZStack {
                Ellipse().fill(.black.opacity(0.16))
                    .frame(width: 375, height: 18).blur(radius: 11).offset(y: 84)
                GlassesViewer(yaw: yaw + translation.width / 120,
                              pitch: min(1, max(-0.65, pitch + translation.height / 160)),
                              folded: folded, tintIndex: profile, activeMic: !muted,
                              charging: docked && charge.canCharge, animated: !reduceMotion && translation == .zero)
                    .allowsHitTesting(false)
            }
            .frame(height: 258)
            .contentShape(Rectangle())
            .gesture(DragGesture().updating($translation) { value, state, _ in
                state = value.translation
            }.onEnded { value in
                yaw += value.translation.width / 120
                pitch = min(1, max(-0.65, pitch + value.translation.height / 160))
            })
            HStack(spacing: 18) {
                Text("arrastra para girar").foregroundStyle(.secondary)
                Button("frente") { yaw = 0; pitch = 0.08 }
                Button("lateral") { yaw = -1.22; pitch = 0.28; if !docked { folded = false } }
                Button("arriba") { yaw = 0; pitch = 1 }
            }
            .buttonStyle(.plain).font(.callout)
            Grid(horizontalSpacing: 14, verticalSpacing: 12) {
                GridRow {
                    action("perfil", profiles[profile], "eyeglasses", disabled: !demo || docked) {
                        profile = (profile + 1) % profiles.count
                    }
                    action("micrófono", muted ? "silenciado" : "activo · demo", muted ? "mic.slash" : "mic.fill",
                           disabled: !demo || docked) { muted.toggle() }
                }
                GridRow {
                    action("patillas", folded ? "abrir" : "plegar", "arrow.left.and.right", disabled: docked) {
                        folded.toggle()
                        yaw = folded ? 0 : -0.42
                        pitch = folded ? 0.08 : 0.35
                    }
                    action("estuche", docked ? "retirar gafas" : "guardar gafas", "case", disabled: !demo) {
                        docked.toggle()
                        muted = true
                        folded = docked
                        yaw = docked ? 0 : -0.42
                        pitch = docked ? 0.08 : 0.35
                    }
                }
            }
            .padding(.top, 10)
            HStack {
                Toggle("demo", isOn: $demo).toggleStyle(.switch).controlSize(.small)
                Text(status).foregroundStyle(.secondary)
            }.font(.callout).padding(.top, 8)
        }
        .frame(maxWidth: 600)
        .frame(maxWidth: .infinity)
        .task(id: demo && docked) {
            while demo && docked && charge.canCharge {
                do { try await Task.sleep(for: .seconds(2)) } catch { return }
                guard !Task.isCancelled && demo && docked else { return }
                charge.advance()
            }
        }
        .onChange(of: demo) {
            charge = DemoBattery()
            docked = false
            muted = true
            profile = 0
        }
    }

    private var status: String {
        guard demo else { return "sin conexión a las gafas" }
        if docked { return charge.canCharge ? "carga simulada en curso" : "carga simulada completa" }
        return "simulación local · sin grabación ni conexión física"
    }

    private func battery(_ name: String, _ value: Int) -> some View {
        HStack(spacing: 5) {
            Text(name)
            Image(systemName: demo ? (docked && name == "gafas" && charge.canCharge ? "battery.100.bolt" : (value < 88 ? "battery.75" : "battery.100")) : "battery.0")
            Text(demo ? "\(value) %" : "—")
        }
    }

    private func action(_ title: String, _ state: String, _ icon: String, disabled: Bool,
                        perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            HStack(spacing: 15) {
                Image(systemName: icon).font(.title2).frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(state).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 24).frame(maxWidth: .infinity, minHeight: 66)
            .background(.white, in: Capsule())
            .shadow(color: .black.opacity(0.07), radius: 8, y: 4)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain).disabled(disabled).opacity(disabled ? 0.55 : 1)
    }
}
