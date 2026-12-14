import SwiftUI
import SceneKit

struct GlassesViewer: NSViewRepresentable {
    let yaw: CGFloat
    let pitch: CGFloat
    let folded: Bool
    let tintIndex: Int
    let activeMic: Bool
    let charging: Bool
    let animated: Bool

    func makeCoordinator() -> GlassesScene { GlassesScene() }

    func makeNSView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        view.scene = context.coordinator.scene
        view.pointOfView = context.coordinator.camera
        view.setAccessibilityLabel("modelo tridimensional de cristal 06")
        return view
    }

    func updateNSView(_ view: SCNView, context: Context) {
        let model = context.coordinator
        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? 0.42 : 0
        model.pivot.eulerAngles = SCNVector3(pitch, yaw, 0)
        model.frame.position.z = folded ? 11 : 76
        model.arms[0].eulerAngles.y = folded ? -.pi / 2 : 0
        model.arms[1].eulerAngles.y = folded ? .pi / 2 : 0
        model.camera.camera?.orthographicScale = Double((folded ? 35 : 48) + abs(sin(pitch)) * (folded ? 14 : 66))
        let colors = [NSColor(red: 0.30, green: 0.36, blue: 0.32, alpha: 1),
                      NSColor(red: 0.07, green: 0.21, blue: 0.33, alpha: 1),
                      NSColor(red: 0.39, green: 0.19, blue: 0.07, alpha: 1)]
        model.lenses.diffuse.contents = colors[tintIndex]
        model.lenses.transparency = tintIndex == 0 ? 0.94 : 0.84
        let light: NSColor = charging ? .systemGreen : (activeMic ? .systemOrange : .darkGray)
        model.indicator.diffuse.contents = light
        model.indicator.emission.contents = light
        SCNTransaction.commit()
    }
}
