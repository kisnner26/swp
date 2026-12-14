import SwiftUI
import SceneKit

struct GlassesViewer: NSViewRepresentable {
    let yaw: CGFloat
    let pitch: CGFloat
    let time: CGFloat
    let component: Int?
    let tintIndex: Int
    let activeMic: Bool
    let charging: Bool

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
        SCNTransaction.disableActions = true
        model.pivot.eulerAngles = SCNVector3(pitch, yaw, 0)
        let pose = DevicePose(time)
        let raised = pose.tray - pose.insert
        model.frame.position = .init(0, raised * 32, 76 - 65 * pose.right - 11 * pose.layFlat)
        model.frame.eulerAngles.x = -pose.layFlat * .pi / 2
        model.arms[0].eulerAngles.y = -pose.left * .pi / 2
        model.arms[1].eulerAngles.y = pose.right * .pi / 2
        model.tray.opacity = pose.tray
        model.tray.position.y = -80 * (1 - pose.tray) - 23 * (pose.tray - pose.lid)
        model.lid.eulerAngles.x = -1.72 * (1 - pose.lid)
        let opened = 1 - pose.right
        let scale = 35 + opened * 13 + abs(sin(pitch)) * (14 + opened * 52)
        model.camera.camera?.orthographicScale = Double(scale + 35 * (pose.tray - pose.lid) + 10 * pose.lid)
        model.shell.transparency = component == nil ? 1 : 0.14
        for assembly in model.internals { assembly.opacity = component == nil ? 0 : 1 }
        for part in model.parts {
            let selected = part.name == component.map { String($0) }
            part.geometry?.firstMaterial?.emission.contents = selected ? NSColor.systemOrange : NSColor.black
            let factor: CGFloat = selected ? 1.45 : 1
            part.scale = .init(factor, factor, factor)
        }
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
