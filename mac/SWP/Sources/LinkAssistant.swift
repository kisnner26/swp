import SwiftUI

struct LinkAssistant: View {
    @ObservedObject var link: GlassesLink
    let current: Eyewear
    @Environment(\.dismiss) private var dismiss
    @State private var sample: Eyewear
    @State private var step = 0
    @State private var action = false
    @State private var guide = false
    @State private var simulate = false

    init(link: GlassesLink, current: Eyewear, guide: Bool) {
        self.link = link
        self.current = current
        _sample = State(initialValue: current)
        _guide = State(initialValue: guide)
    }

    private var model: Eyewear {
        switch link.phase {
        case .confirm(let found), .linked(let found): found
        default: simulate ? sample : current
        }
    }

    private var instruction: String {
        switch model {
        case .sun: "reconoce el frontal negro y los cristales oscuros."
        case .clear: "busca las esquinas redondeadas y el acetato translúcido."
        case .round: "identifica el aro fino de bronce y las lentes redondas."
        case .pilot: "comprueba el doble puente y las lentes azules en forma de gota."
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text(guide ? "guía visual" : "mis gafas").font(.headline)
                Spacer()
                if guide { Text("\(step + 1) de 5").monospacedDigit() }
                Button("cerrar", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly).keyboardShortcut(.cancelAction)
            }
            Text(model.name).font(.largeTitle.weight(.semibold))
            Text(model.code + "   ·   " + model.rawValue).font(.callout.monospaced()).foregroundStyle(.secondary)
            GlassesViewer(yaw: guide && action && step == 0 ? -0.9 : -0.2,
                          pitch: guide && action && step == 0 ? 0.32 : 0.13,
                          time: guide && action && step == 3 ? 2 : (guide && action && [0,4].contains(step) ? 0 : 1),
                          component: guide && action && step == 4 ? GlassesScene.overview : nil,
                          spread: 0.5, zoom: 1, style: model,
                          tintIndex: guide && action && step == 1 ? 1 : 0,
                          activeMic: guide && action && step == 2, charging: guide && action && step == 3)
                .frame(height: 185)
                .allowsHitTesting(false)
            if guide { tour } else { pairing }
        }
        .multilineTextAlignment(.center)
        .padding(26).frame(width: 530)
        .preferredColorScheme(.light).tint(.black)
        .onDisappear { if link.connected == nil { link.stop() } }
    }

    @ViewBuilder private var pairing: some View {
        switch link.phase {
        case .idle:
            Picker("modo", selection: $simulate) {
                Text("bluetooth").tag(false)
                Text("simular").tag(true)
            }.pickerStyle(.segmented).labelsHidden()
            if simulate {
                Picker("modelo de prueba", selection: $sample) {
                    ForEach(Eyewear.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                Text("prueba local sin usar bluetooth.").foregroundStyle(.secondary)
                Button("simular detección") { link.simulate(sample) }.buttonStyle(.borderedProminent)
            } else {
                Text("activa la vinculación en las gafas compatibles y acércalas al mac. el modelo se identifica al conectar.")
                    .fixedSize(horizontal: false, vertical: true)
                Button("buscar gafas", systemImage: "antenna.radiowaves.left.and.right") { link.search() }
                    .buttonStyle(.borderedProminent)
                if link.remembered != nil {
                    Button("olvidar referencia local") { link.forget() }
                }
            }
            Button("explorar funciones sin vincular") { guide = true }
        case .searching:
            if link.candidates.isEmpty {
                ProgressView().controlSize(.small)
                Text("buscando gafas swp…")
            } else {
                Text("elige tus gafas para leer el modelo")
                ScrollView {
                    ForEach(link.candidates, id: \.self) { id in
                        Button("swp · " + id.uuidString.suffix(6) + (link.remembered == id.uuidString ? " · guardado" : "")) {
                            link.connect(id)
                        }
                    }
                }.frame(height: 85)
            }
            Button("cancelar búsqueda") { link.stop() }
        case .connecting:
            ProgressView().controlSize(.small)
            Text(link.simulated ? "leyendo modelo simulado…" : "identificando gafas… confirma en macos si aparece una solicitud.")
            Button("cancelar") { link.stop() }
        case .confirm:
            Text(link.simulated ? "modelo detectado · simulación" : "¿son tus gafas?").font(.title2)
            Text(instruction)
            HStack {
                Button("volver") { link.stop() }
                Button(link.simulated ? "confirmar demo" : "vincular con este mac") {
                    link.confirm()
                    if link.connected != nil { guide = true }
                }.buttonStyle(.borderedProminent)
            }
        case .linked:
            Label(link.simulated ? "vínculo simulado" : "conexión bluetooth activa", systemImage: "checkmark.circle")
            Button("ver guía interactiva") { guide = true }
            HStack {
                Button("desconectar") { link.stop() }
                if !link.simulated { Button("olvidar referencia local") { link.forget() } }
            }
        case .failure(let message):
            Text(message).fixedSize(horizontal: false, vertical: true)
            Button("volver a vinculación") { link.stop() }
        }
    }

    private var tour: some View {
        VStack(spacing: 14) {
            ProgressView(value: Double(step + 1), total: 5)
            Text(["tu montura", "perfiles", "micrófono", "carga", "componentes"][step]).font(.title2.bold())
            Text([instruction + " arrastra el modelo en el inicio para girarlo.",
                  "pulsa perfil en la demo para alternar lectura, código y descanso. observa el tinte.",
                  "el indicador naranja representa el micrófono activo. esta demostración no graba.",
                  "guardar las gafas pliega las patillas y muestra el estado de carga simulado.",
                  "abre componentes en el inicio para separar las piezas y ampliar la placa."][step])
                .fixedSize(horizontal: false, vertical: true)
            Button(action ? "restablecer vista" : ["abrir patillas", "probar código", "mostrar indicador", "ver estuche", "ver despiece"][step]) {
                action.toggle()
            }
            Text("demostración visual · sin órdenes al hardware").font(.caption).foregroundStyle(.secondary)
            HStack {
                Button("atrás") {
                    action = false
                    if step == 0 { guide = false } else { step -= 1 }
                }
                Spacer()
                Button(step == 4 ? "finalizar" : "siguiente") {
                    action = false
                    if step == 4 { dismiss() } else { step += 1 }
                }.buttonStyle(.borderedProminent)
            }
        }
    }
}
