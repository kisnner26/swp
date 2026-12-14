import SwiftUI

struct DevicePanel: View {
    @ObservedObject var link: GlassesLink
    @State private var pairing = false
    @State private var guide = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var charge = DemoBattery()
    @State private var demo = true
    @State private var muted = true
    @AppStorage("swp.eyewear") private var style = Eyewear.sun
    @State private var profile = 0
    @AppStorage("swp.savedProfile") private var savedProfile = ""
    @State private var docked = false
    @State private var folded = true
    @State private var time: CGFloat = 1
    @State private var inside = false
    @State private var component = GlassesScene.overview
    @State private var spread: CGFloat = 0
    @State private var zoom: CGFloat = 1
    @State private var storage = false
    private var target: CGFloat { docked ? 2 : (folded ? 1 : 0) }
    private var moving: Bool { time != target }
    @State private var savedAngle: (CGFloat, CGFloat) = (0, 0.08)
    private var detail: Bool { inside && component != GlassesScene.overview }
    @State private var yaw: CGFloat = 0
    @State private var pitch: CGFloat = 0.08
    @GestureState private var translation = CGSize.zero
    private let profiles = ["lectura", "código", "descanso"]

    var body: some View {
        VStack(spacing: 10) {
            Text(style.name).font(.system(size: 32, weight: .semibold, design: .rounded))
                .frame(maxWidth: .infinity)
                .overlay(alignment: .leading) {
                    Button(link.connected == nil ? "vincular" : "mi vínculo", systemImage: "link") {
                        guide = false
                        pairing = true
                    }.disabled(moving || docked)
                }
                .overlay(alignment: .trailing) {
                    Button("guía", systemImage: "book") { guide = true; pairing = true }
                }
                .sheet(isPresented: $pairing) {
                    LinkAssistant(link: link, current: style, guide: guide)
                }
            HStack(spacing: 18) {
                battery("gafas", charge.glasses)
                battery("estuche", charge.chargingCase)
            }
            .font(.headline).monospacedDigit()
            if !detail {
                Picker("modelo", selection: $style) {
                    ForEach(Eyewear.allCases, id: \.self) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .labelsHidden().pickerStyle(.segmented)
                .frame(maxWidth: 420).disabled(docked || moving || link.connected != nil)
            }
            ZStack {
                Ellipse().fill(.black.opacity(0.16))
                    .frame(width: 375, height: 18).blur(radius: 11).offset(y: 84)
                GlassesViewer(yaw: yaw + translation.width / 120,
                              pitch: min(1, max(-0.65, pitch + translation.height / 160)),
                              time: time, component: inside ? component : nil, spread: spread, zoom: zoom, style: style, tintIndex: profile, activeMic: !muted,
                              charging: docked && !moving && charge.canCharge)
                    .allowsHitTesting(false)
            }
            .frame(height: detail ? 298 : 238)
            .background {
                if detail {
                    RoundedRectangle(cornerRadius: 24).fill(RadialGradient(colors: [Color(white: 0.31), Color(white: 0.075)], center: .center, startRadius: 0, endRadius: 330))
                }
            }
            .clipShape(.rect(cornerRadius: 24))
            .contentShape(Rectangle())
            .gesture(DragGesture().updating($translation) { value, state, _ in
                state = value.translation
            }.onEnded { value in
                yaw += value.translation.width / 120
                pitch = min(1, max(-0.65, pitch + value.translation.height / 160))
            })
            if inside {
                HStack {
                    Label("aumento", systemImage: "magnifyingglass")
                    Slider(value: $zoom, in: 0.75...1.65).frame(width: 160)
                        .accessibilityLabel("aumento del componente")
                    Button("centrar") { centerPart() }
                    Spacer()
                    if component == GlassesScene.overview {
                        Text("separación")
                        Slider(value: $spread, in: 0...1).frame(width: 125)
                            .accessibilityLabel("separación del despiece")
                    } else {
                        Text("patilla derecha · concepto").foregroundStyle(.secondary)
                    }
                }.font(.callout)
            } else {
                HStack(spacing: 18) {
                    Text("arrastra para girar").foregroundStyle(.secondary)
                    Button("frente") { yaw = 0; pitch = 0.08 }
                    Button("lateral") { yaw = -1.22; pitch = 0.28; if !docked { folded = false } }
                    Button("arriba") { yaw = 0; pitch = 1 }
                }
                .buttonStyle(.plain).font(.callout).disabled(moving)
            }
            HStack {
                Button(inside ? "ver exterior" : "componentes", systemImage: "square.3.layers.3d") {
                    inside.toggle()
                    if inside {
                        component = GlassesScene.overview
                        spread = 0
                        zoom = 1
                        if folded { folded = false; yaw = -0.62; pitch = 0.3 }
                    } else if component != GlassesScene.overview {
                        (yaw, pitch) = savedAngle
                        component = GlassesScene.overview
                    }
                }.disabled(docked || moving)
                Button("datos guardados", systemImage: "internaldrive") { storage = true }
            }
            .buttonStyle(.bordered)
            if inside {
                Picker("componente", selection: $component) {
                    Text("vista general").tag(GlassesScene.overview)
                    Text("placa").tag(3)
                    Text("procesador").tag(0)
                    Text("batería").tag(1)
                    Text("micrófono").tag(2)
                }.pickerStyle(.segmented).labelsHidden()
                .onChange(of: component) { previous, next in
                    if previous == GlassesScene.overview { savedAngle = (yaw, pitch) }
                    if next == GlassesScene.overview {
                        (yaw, pitch) = savedAngle
                        zoom = 1
                    } else { centerPart() }
                }
                Text(["u1 · control y sincronización óptica", "b01 · celda, envoltura y conexión flexible", "m1 · puerto acústico y malla protectora", "conjunto · placa de control y alimentación", "despiece conceptual · lentes, frontal, bisagras, placas, micrófonos y baterías"][component])
                    .font(.callout)
            }
            if !inside {
                Grid(horizontalSpacing: 14, verticalSpacing: 12) {
                    GridRow {
                        action("perfil", profiles[profile], "eyeglasses", disabled: !demo || docked) {
                            profile = (profile + 1) % profiles.count
                        }
                        action("micrófono", muted ? "silenciado" : "activo · demo", muted ? "mic.slash" : "mic.fill",
                               disabled: !demo || docked) { muted.toggle() }
                    }
                    GridRow {
                        action("patillas", folded ? "abrir" : "plegar", "arrow.left.and.right", disabled: docked || inside) {
                            folded.toggle()
                            yaw = folded ? 0 : -0.42
                            pitch = folded ? 0.08 : 0.35
                        }
                        action("estuche", docked ? "retirar gafas" : "guardar gafas", "case", disabled: !demo) {
                            inside = false
                            docked.toggle()
                            muted = true
                            folded = docked
                            yaw = docked ? -0.22 : -0.42
                            pitch = docked ? 0.32 : 0.35
                        }
                    }
                }
                .padding(.top, 10)
            }
            HStack {
                Toggle("demo", isOn: $demo).disabled(link.connected != nil).toggleStyle(.switch).controlSize(.small).disabled(moving)
                Text(status).foregroundStyle(.secondary)
            }.font(.callout).padding(.top, 8)
        }
        .frame(maxWidth: 600)
        .frame(maxWidth: .infinity)
        .onAppear { profile = profiles.firstIndex(of: savedProfile) ?? 0 }
        .onChange(of: link.phase, initial: true) {
            if let model = link.connected {
                style = model
                demo = link.simulated
            } else if case .failure = link.phase {
                demo = false
            }
        }
        .sheet(isPresented: $storage) { DeviceMemory(connected: link.connected != nil && !link.simulated, style: style, profile: profiles[profile], demo: demo) }
        .task(id: target) {
            let destination = target
            let start = time
            if reduceMotion || start == destination { time = destination; return }
            let clock = ContinuousClock()
            let origin = clock.now
            while !Task.isCancelled {
                let elapsed = (clock.now - origin).components
                let seconds = CGFloat(elapsed.seconds) + CGFloat(elapsed.attoseconds) / 1e18
                let step = seconds / (start > 1 || destination > 1 ? 2.4 : 1.5)
                time = destination > start ? min(destination, start + step) : max(destination, start - step)
                if time == destination { return }
                do { try await Task.sleep(for: .milliseconds(16)) } catch { return }
            }
        }
        .task(id: demo && docked && !moving) {
            while demo && docked && !moving && charge.canCharge {
                do { try await Task.sleep(for: .seconds(2)) } catch { return }
                guard !Task.isCancelled && demo && docked && !moving else { return }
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

    private func centerPart() {
        yaw = component == GlassesScene.overview ? -0.32 : -0.12
        pitch = component == GlassesScene.overview ? 0.68 : 0.26
        spread = 0
        zoom = 1
    }

    private var status: String {
        if moving { return docked ? "guardando en estuche…" : (time > 1 ? "retirando gafas…" : (folded ? "plegando…" : "abriendo…")) }
        if case .failure(let message) = link.phase { return message }
        if link.connected != nil && !link.simulated { return "bluetooth conectado · solo lectura" }
        guard demo else { return "sin conexión a las gafas" }
        if docked { return charge.canCharge ? "carga simulada en curso" : "carga simulada completa" }
        return "simulación local · sin grabación ni conexión física"
    }

    private func battery(_ name: String, _ value: Int) -> some View {
        let percent: Int? = demo ? value : (name == "gafas" ? link.battery : nil)
        let symbol = demo && docked && !moving && name == "gafas" && charge.canCharge
            ? "battery.100.bolt" : "battery." + String(Int((Double(percent ?? 0) / 25).rounded()) * 25)
        return HStack(spacing: 5) {
            Text(name)
            Image(systemName: symbol)
            Text(percent.map { "\($0) %" } ?? "—")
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
        .buttonStyle(.plain).disabled(disabled || moving).opacity(disabled ? 0.55 : 1)
    }
}
