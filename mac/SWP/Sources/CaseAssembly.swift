import SceneKit

extension GlassesScene {
    @discardableResult
    private func block(_ parent: SCNNode, _ size: SCNVector3, _ center: SCNVector3,
                       _ color: NSColor, _ radius: CGFloat = 0.5) -> SCNNode {
        let geometry = SCNBox(width: size.x, height: size.y, length: size.z, chamferRadius: radius)
        let surface = SCNMaterial()
        surface.diffuse.contents = color
        surface.specular.contents = NSColor(white: 0.35, alpha: 1)
        geometry.firstMaterial = surface
        let node = SCNNode(geometry: geometry)
        node.position = center
        parent.addChildNode(node)
        return node
    }

    func buildCase() {
        let graphite = NSColor(white: 0.15, alpha: 1)
        pivot.addChildNode(tray)
        block(tray, .init(164, 6, 62), .init(0, -15, 0), graphite, 3)
        for side: CGFloat in [-1, 1] {
            block(tray, .init(164, 26, 6), .init(0, -2, side * 28), graphite, 2.9)
            block(tray, .init(6, 26, 56), .init(side * 79, -2, 0), graphite, 2.9)
            block(tray, .init(12, 4, 36), .init(side * 52, -10, 0), .darkGray, 2)
        }
        tray.addChildNode(lid)
        lid.position = .init(0, 11, -30)
        block(lid, .init(164, 9, 62), .init(0, 4.5, 30), graphite, 4)
        block(lid, .init(150, 1, 49), .init(0, 0, 30), .darkGray)
        let strip = block(tray, .init(20, 2, 1), .init(0, 1, 31), .black)
        strip.geometry?.firstMaterial = indicator
    }

}
