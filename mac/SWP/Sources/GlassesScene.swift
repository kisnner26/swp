import SceneKit
import SwiftUI

@MainActor
final class GlassesScene {
    let scene = SCNScene()
    let tray = SCNNode()
    let lid = SCNNode()
    let inspection = SCNNode()

    private var boards = [SCNNode]()
    private var guides = [SCNNode]()
    static let overview = 4

    func inspect(_ index: Int?, zoom: CGFloat, spread: CGFloat = 0.6) {
        let overview = index == Self.overview
        let detail = index != nil && !overview
        inspection.isHidden = !detail
        frame.isHidden = detail
        if index != nil && inspection.childNodes.isEmpty {
            let module = TempleDetail().root.flattenedClone()
            inspection.addChildNode(module)
            for arm in arms {
                let board = module.clone()
                board.eulerAngles = .init(-CGFloat.pi / 2, CGFloat.pi / 2, 0)
                arm.addChildNode(board)
                boards.append(board)
                for depth: CGFloat in [-10, -96] {
                    let line = SCNNode(geometry: SCNCylinder(radius: 0.16, height: 1))
                    line.geometry?.firstMaterial?.diffuse.contents = NSColor.systemTeal
                    line.position.z = depth
                    arm.addChildNode(line)
                    guides.append(line)
                }
            }
        }
        for (i, board) in boards.enumerated() {
            board.isHidden = !overview
            board.position = .init((i == 0 ? -1 : 1) * 46 * spread, 15 + 29 * spread, -5)
        }
        for (i, guide) in guides.enumerated() {
            guide.isHidden = !overview || spread < 0.25
            let x: CGFloat = (i < 2 ? -1 : 1) * 46 * spread
            let rise = 29 * spread
            guide.scale.y = hypot(x, rise)
            guide.eulerAngles.z = -atan2(x, rise)
            guide.position.x = x / 2
            guide.position.y = 15 + rise / 2
        }
        for front in fronts.values {
            for node in front.childNodes where node.geometry?.firstMaterial === lenses {
                node.position.z = overview ? 36 * spread : 0
            }
        }
        guard let index else { return }
        if overview {
            frame.position = .init(0, -10 * spread, 74 - 9 * spread)
            for arm in arms { arm.eulerAngles.y = 0 }
            shell.diffuse.contents = NSColor(srgbRed: 0.65, green: 0.77, blue: 0.84, alpha: 1)
            shell.transparency = 0.52
            lenses.transparency = 0.86
            lenses.diffuse.contents = NSColor(srgbRed: 0.28, green: 0.78, blue: 0.98, alpha: 1)
            camera.camera?.orthographicScale = Double((78 + 20 * spread) / zoom)
        } else {
            inspection.position.x = -CGFloat([19, 76, 43, 49][index])
            camera.camera?.orthographicScale = Double([9.5, 13, 8.8, 25][index] / zoom)
        }
    }
    let pivot = SCNNode()
    let frame = SCNNode()
    var fronts = [Eyewear: SCNNode]()
    let lenses = SCNMaterial()
    let indicator = SCNMaterial()
    let shell = SCNMaterial()
    let metal = SCNMaterial()
    var temples = [SCNNode]()
    var arms = [SCNNode]()
    let camera = SCNNode()

    init() {
        scene.rootNode.addChildNode(pivot)
        pivot.addChildNode(frame)
        frame.position.z = 38
        scene.rootNode.addChildNode(camera)
        let optics = SCNCamera()
        optics.usesOrthographicProjection = true
        optics.orthographicScale = 92
        optics.zFar = 1000
        camera.camera = optics
        camera.position.z = 350
        for (direction, brightness) in [(SCNVector3(-0.7, -0.6, 0), 900), (SCNVector3(0.4, 1.2, 0), 520), (SCNVector3(1, 3, 0), 950)] {
            let light = SCNNode()
            light.light = SCNLight()
            light.light?.type = .directional
            light.light?.intensity = CGFloat(brightness)
            light.eulerAngles = direction
            scene.rootNode.addChildNode(light)
        }
        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .ambient
        fill.light?.intensity = 480
        scene.rootNode.addChildNode(fill)
        for material in [shell, lenses, metal, indicator] {
            material.lightingModel = .blinn
            material.specular.contents = NSColor(white: 0.72, alpha: 1)
            material.shininess = 0.65
            material.isDoubleSided = true
        }
        shell.diffuse.contents = NSColor(srgbRed: 0.115, green: 0.125, blue: 0.14, alpha: 1)
        metal.diffuse.contents = NSColor(white: 0.61, alpha: 1)
        let studio = NSImage(size: NSSize(width: 512, height: 256))
        studio.lockFocus()
        NSColor(white: 0.055, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: 512, height: 256).fill()
        for x in stride(from: 0, to: 512, by: 128) {
            NSColor(white: 0.82, alpha: 1).setFill()
            NSRect(x: x, y: 145, width: 40, height: 90).fill()
            NSRect(x: x + 46, y: 145, width: 5, height: 90).fill()
        }
        studio.unlockFocus()
        for material in [lenses, shell, metal] {
            material.reflective.contents = studio
            material.reflective.intensity = material === shell ? 0.12 : 0.32
        }
        let coating = NSImage(size: NSSize(width: 512, height: 512))
        coating.lockFocus()
        let tones: [CGFloat] = [0.46, 0.18, 0.32, 0.6, 0.95]
        NSGradient(colors: tones.map { NSColor(white: $0, alpha: 1) })?
            .draw(in: NSRect(x: 0, y: 0, width: 512, height: 512), angle: 68)
        NSGraphicsContext.current?.cgContext.concatenate(CGAffineTransform(a: 1, b: 0, c: 0.42, d: 1, tx: -210, ty: 0))
        NSColor(white: 1, alpha: 0.21).setFill()
        NSRect(x: 270, y: 0, width: 72, height: 512).fill()
        NSRect(x: 355, y: 0, width: 12, height: 512).fill()
        coating.unlockFocus()
        lenses.multiply.contents = coating
        construct()
        buildCase()
        pivot.addChildNode(inspection)
        inspection.isHidden = true
    }

    func extrude(_ path: NSBezierPath, depth: CGFloat, bevel: CGFloat, material: SCNMaterial) -> SCNNode {
        path.flatness = 0.08
        let shape = SCNShape(path: path, extrusionDepth: depth)
        shape.chamferRadius = bevel
        shape.materials = [material]
        return SCNNode(geometry: shape)
    }

    private func construct() {
        // Contours from cristal 06, in millimetres with Y pointing up.
        let f01 = NSBezierPath()
        f01.move(to: NSPoint(x: -72, y: 17.5))
        f01.quadCurve(to: NSPoint(x: -67, y: 20.5), controlPoint: NSPoint(x: -72, y: 20.5))
        f01.line(to: NSPoint(x: -23, y: 20.5))
        f01.quadCurve(to: NSPoint(x: -6, y: 17.5), controlPoint: NSPoint(x: -14, y: 20.5))
        f01.quadCurve(to: NSPoint(x: 6, y: 17.5), controlPoint: NSPoint(x: 0, y: 15.5))
        f01.quadCurve(to: NSPoint(x: 23, y: 20.5), controlPoint: NSPoint(x: 14, y: 20.5))
        f01.line(to: NSPoint(x: 67, y: 20.5))
        f01.quadCurve(to: NSPoint(x: 72, y: 17.5), controlPoint: NSPoint(x: 72, y: 20.5))
        f01.line(to: NSPoint(x: 72, y: 9.5))
        f01.line(to: NSPoint(x: 68, y: 6.5))
        f01.line(to: NSPoint(x: 65, y: -11.5))
        f01.quadCurve(to: NSPoint(x: 54, y: -20.5), controlPoint: NSPoint(x: 63, y: -20.5))
        f01.line(to: NSPoint(x: 26, y: -20.5))
        f01.quadCurve(to: NSPoint(x: 10, y: -9.5), controlPoint: NSPoint(x: 14, y: -20.5))
        f01.line(to: NSPoint(x: 5, y: 4.5))
        f01.quadCurve(to: NSPoint(x: -5, y: 4.5), controlPoint: NSPoint(x: 0, y: 11.5))
        f01.line(to: NSPoint(x: -10, y: -9.5))
        f01.quadCurve(to: NSPoint(x: -26, y: -20.5), controlPoint: NSPoint(x: -14, y: -20.5))
        f01.line(to: NSPoint(x: -54, y: -20.5))
        f01.quadCurve(to: NSPoint(x: -65, y: -11.5), controlPoint: NSPoint(x: -63, y: -20.5))
        f01.line(to: NSPoint(x: -68, y: 6.5))
        f01.line(to: NSPoint(x: -72, y: 9.5))
        f01.close()
        let v01 = NSBezierPath()
        v01.move(to: NSPoint(x: -63, y: 10.5))
        v01.quadCurve(to: NSPoint(x: -57, y: 15.5), controlPoint: NSPoint(x: -63, y: 15.5))
        v01.line(to: NSPoint(x: -20, y: 15.5))
        v01.quadCurve(to: NSPoint(x: -11, y: 8.5), controlPoint: NSPoint(x: -11, y: 15.5))
        v01.line(to: NSPoint(x: -17, y: -8.5))
        v01.quadCurve(to: NSPoint(x: -28, y: -15.5), controlPoint: NSPoint(x: -19, y: -15.5))
        v01.line(to: NSPoint(x: -51, y: -15.5))
        v01.quadCurve(to: NSPoint(x: -60, y: -7.5), controlPoint: NSPoint(x: -59, y: -15.5))
        v01.close()
        let v02 = NSBezierPath()
        v02.move(to: NSPoint(x: 63, y: 10.5))
        v02.quadCurve(to: NSPoint(x: 57, y: 15.5), controlPoint: NSPoint(x: 63, y: 15.5))
        v02.line(to: NSPoint(x: 20, y: 15.5))
        v02.quadCurve(to: NSPoint(x: 11, y: 8.5), controlPoint: NSPoint(x: 11, y: 15.5))
        v02.line(to: NSPoint(x: 17, y: -8.5))
        v02.quadCurve(to: NSPoint(x: 28, y: -15.5), controlPoint: NSPoint(x: 19, y: -15.5))
        v02.line(to: NSPoint(x: 51, y: -15.5))
        v02.quadCurve(to: NSPoint(x: 60, y: -7.5), controlPoint: NSPoint(x: 59, y: -15.5))
        v02.close()
        let p01 = NSBezierPath()
        p01.move(to: NSPoint(x: 0, y: 18.5))
        p01.quadCurve(to: NSPoint(x: 2, y: 20.5), controlPoint: NSPoint(x: 0, y: 20.5))
        p01.line(to: NSPoint(x: 60, y: 20.5))
        p01.line(to: NSPoint(x: 95, y: 17.5))
        p01.quadCurve(to: NSPoint(x: 123, y: 8.5), controlPoint: NSPoint(x: 111, y: 17.5))
        p01.line(to: NSPoint(x: 138, y: -2.5))
        p01.quadCurve(to: NSPoint(x: 140, y: -5.5), controlPoint: NSPoint(x: 140, y: -3.5))
        p01.quadCurve(to: NSPoint(x: 137, y: -8.5), controlPoint: NSPoint(x: 140, y: -8.5))
        p01.line(to: NSPoint(x: 119, y: 1.5))
        p01.quadCurve(to: NSPoint(x: 95, y: 6.5), controlPoint: NSPoint(x: 109, y: 6.5))
        p01.line(to: NSPoint(x: 2, y: 6.5))
        p01.quadCurve(to: NSPoint(x: 0, y: 8.5), controlPoint: NSPoint(x: 0, y: 6.5))
        p01.close()
        let original = SCNNode()
        fronts[.sun] = original
        frame.addChildNode(original)
        f01.windingRule = .evenOdd
        for opening in [v01, v02] {
            f01.append(opening)
            original.addChildNode(extrude(opening, depth: 1.8, bevel: 0.55, material: lenses))
        }
        original.addChildNode(extrude(f01, depth: 5, bevel: 1.1, material: shell))
        for side: CGFloat in [-1, 1] {
            let hinge = SCNNode()
            hinge.position = SCNVector3(side * 69, 0, side < 0 ? -7 : -14)
            frame.addChildNode(hinge)
            arms.append(hinge)
            let arm = extrude(p01, depth: 5, bevel: 1, material: shell)
            arm.eulerAngles.y = .pi / 2
            temples.append(arm)
            hinge.addChildNode(arm)
            let pin = SCNNode(geometry: SCNCylinder(radius: 2.8, height: 11))
            pin.geometry?.firstMaterial = metal
            pin.position = SCNVector3(0, 14, 0)
            hinge.addChildNode(pin)
            let mount = SCNNode(geometry: SCNBox(width: 5, height: 10, length: -hinge.position.z, chamferRadius: 1))
            mount.geometry?.firstMaterial = shell
            mount.position = SCNVector3(side * 69, 14, hinge.position.z / 2)
            frame.addChildNode(mount)
            let badge = SCNNode(geometry: SCNBox(width: 5, height: 1.8, length: 1, chamferRadius: 0.45))
            badge.geometry?.firstMaterial = side > 0 ? indicator : metal
            badge.position = SCNVector3(side * 67.4, 14.5, 2.6)
            frame.addChildNode(badge)
            let trim = SCNNode(geometry: SCNBox(width: 1, height: 2, length: 16, chamferRadius: 0.5))
            trim.geometry?.firstMaterial = metal
            trim.position = SCNVector3(side * 2.5, 14, -14)
            hinge.addChildNode(trim)
        }
    }
}

private extension NSBezierPath {
    func quadCurve(to end: NSPoint, controlPoint q: NSPoint) {
        func cubic(_ point: NSPoint) -> NSPoint {
            NSPoint(x: (point.x + 2 * q.x) / 3, y: (point.y + 2 * q.y) / 3)
        }
        curve(to: end, controlPoint1: cubic(currentPoint), controlPoint2: cubic(end))
    }
}
