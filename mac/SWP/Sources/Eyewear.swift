import SceneKit

enum Eyewear: String, CaseIterable {
    case sun = "sol"
    case clear = "transparentes"
    case round = "redondas"
    case pilot = "aviador"

    var name: String {
        switch self {
        case .sun: "cristal 06"
        case .clear: "aire 01"
        case .round: "órbita 02"
        case .pilot: "horizonte 03"
        }
    }

    var finish: NSColor {
        switch self {
        case .sun: .init(white: 0.115, alpha: 1)
        case .clear: .init(srgbRed: 0.46, green: 0.54, blue: 0.61, alpha: 1)
        case .round: .init(srgbRed: 0.53, green: 0.32, blue: 0.14, alpha: 1)
        case .pilot: .init(white: 0.31, alpha: 1)
        }
    }
}

extension GlassesScene {
    func select(_ style: Eyewear, profile: Int) {
        if fronts[style] == nil {
            let front = SCNNode()
            buildFront(style, front)
            frame.addChildNode(front)
            fronts[style] = front
        }
        for (key, node) in fronts { node.isHidden = key != style }
        let thickness: CGFloat = switch style {
        case .sun: 1
        case .clear: 0.44
        case .round: 0.23
        case .pilot: 0.32
        }
        for temple in temples {
            temple.scale.y = thickness
            temple.position.y = 14 * (1 - thickness)
        }
        shell.diffuse.contents = style.finish
        shell.transparency = style == .clear ? 0.64 : 1
        shell.reflective.intensity = style == .sun ? 0.12 : 0.4
        let base: NSColor
        let opacity: CGFloat
        switch style {
        case .sun: (base, opacity) = (.init(srgbRed: 0.30, green: 0.36, blue: 0.32, alpha: 1), 0.94)
        case .clear: (base, opacity) = (.white, 0.12)
        case .round: (base, opacity) = (.init(srgbRed: 0.58, green: 0.31, blue: 0.14, alpha: 1), 0.56)
        case .pilot: (base, opacity) = (.init(srgbRed: 0.12, green: 0.53, blue: 0.82, alpha: 1), 0.91)
        }
        let accent: NSColor = profile == 1 ? .systemBlue : .systemOrange
        lenses.diffuse.contents = base.blended(withFraction: profile == 0 ? 0 : 0.42, of: accent) ?? base
        lenses.transparency = opacity
        lenses.writesToDepthBuffer = false
    }

    private func buildFront(_ style: Eyewear, _ front: SCNNode) {
        func bar(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) {
            let shape = SCNBox(width: width, height: height, length: 4.6, chamferRadius: 0.8)
            shape.firstMaterial = shell
            let node = SCNNode(geometry: shape)
            node.position = .init(x,y,0)
            front.addChildNode(node)
        }
        bar(0, 6, style == .round ? 24 : 19, style == .clear ? 4 : 2.2)
        if style == .pilot { bar(0, 16, 34, 1.9) }
        for side: CGFloat in [-1,1] {
            let rim: NSBezierPath
            let glass: NSBezierPath
            switch style {
            case .clear:
                let bounds = NSRect(x: 7, y: -17, width: 59, height: 36)
                rim = NSBezierPath(roundedRect: bounds, xRadius: 9, yRadius: 9)
                glass = NSBezierPath(roundedRect: bounds.insetBy(dx: 3, dy: 3), xRadius: 6, yRadius: 6)
                bar(side*66, 14, 12, 7)
            case .round:
                let bounds = NSRect(x: 9, y: -22, width: 51, height: 44)
                rim = NSBezierPath(ovalIn: bounds)
                glass = NSBezierPath(ovalIn: bounds.insetBy(dx: 2, dy: 2))
                bar(side*62, 14, 20, 4)
            case .pilot:
                rim = NSBezierPath()
                rim.move(to: .init(x: 7, y: 9))
                rim.curve(to: .init(x: 39, y: 20), controlPoint1: .init(x: 7, y: 19), controlPoint2: .init(x: 24, y: 20))
                rim.curve(to: .init(x: 66, y: 3), controlPoint1: .init(x: 61, y: 20), controlPoint2: .init(x: 66, y: 17))
                rim.curve(to: .init(x: 44, y: -22), controlPoint1: .init(x: 66, y: -14), controlPoint2: .init(x: 58, y: -22))
                rim.curve(to: .init(x: 7, y: 9), controlPoint1: .init(x: 27, y: -22), controlPoint2: .init(x: 7, y: -2))
                rim.close()
                glass = rim.copy() as! NSBezierPath
                glass.transform(using: AffineTransform(m11: 0.935, m12: 0, m21: 0, m22: 0.91, tX: 2.45, tY: 0))
                bar(side*66, 14, 12, 4)
            case .sun: return
            }
            rim.windingRule = .evenOdd
            rim.append(glass)
            let ring = extrude(rim, depth: 4, bevel: 0.42, material: shell)
            let lens = extrude(glass, depth: 1.5, bevel: 0.3, material: lenses)
            for node in [ring, lens] {
                node.scale.x = side
                front.addChildNode(node)
            }
        }
    }
}
