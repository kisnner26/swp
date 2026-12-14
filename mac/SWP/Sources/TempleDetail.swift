import SceneKit

/// Conceptual cutaway of the right temple. Coordinates are millimetres along the arm.
@MainActor
final class TempleDetail {
    let root = SCNNode()
    private let ink = 0x13181e
    private let graphite = 0x323940
    private let steel = 0xaab5be
    private let gold = 0xe4aa52
    private let copper = 0xad652d
    private let mask = 0x103b38
    private let trace = 0x3d7667
    private var surfaces = [Int: SCNMaterial]()

    private func color(_ hex: Int) -> NSColor {
        NSColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255,
                blue: CGFloat(hex & 255) / 255, alpha: 1)
    }

    @discardableResult
    private func place(_ shape: SCNGeometry, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat, _ finish: Int) -> SCNNode {
        if surfaces[finish] == nil {
            let m = SCNMaterial()
            let shiny = [steel, gold, copper].contains(finish)
            m.lightingModel = .blinn
            m.diffuse.contents = color(finish)
            m.specular.contents = NSColor(white: shiny ? 0.84 : 0.19, alpha: 1)
            m.shininess = shiny ? 0.52 : 0.26
            surfaces[finish] = m
        }
        shape.firstMaterial = surfaces[finish]
        let node = SCNNode(geometry: shape)
        node.position = .init(x, y, z)
        root.addChildNode(node)
        return node
    }

    @discardableResult
    private func box(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat, _ w: CGFloat, _ h: CGFloat,
                     _ d: CGFloat, _ finish: Int, _ radius: CGFloat = 0) -> SCNNode {
        let g = SCNBox(width: w, height: h, length: d, chamferRadius: radius)
        g.chamferSegmentCount = 3
        return place(g, x, y, z, finish)
    }

    private func disc(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat, _ radius: CGFloat, _ depth: CGFloat, _ finish: Int) {
        let g = SCNCylinder(radius: radius, height: depth)
        g.radialSegmentCount = 32
        place(g, x, y, z, finish).eulerAngles.x = .pi / 2
    }

    private func line(_ x: CGFloat, _ y: CGFloat, _ u: CGFloat, _ v: CGFloat, _ z: CGFloat, _ width: CGFloat, _ finish: Int) {
        box((x+u)/2, (y+v)/2, z, hypot(u-x, v-y), width, 0.024, finish).eulerAngles.z = atan2(v-y, u-x)
    }

    private func printMark(_ text: String, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat, _ size: CGFloat, _ finish: Int) {
        let letters = SCNText(string: text, extrusionDepth: 0)
        letters.font = NSFont.monospacedSystemFont(ofSize: 10, weight: .medium)
        letters.flatness = 0.18
        let node = place(letters, x, y, z, finish)
        let (lo, hi) = node.boundingBox
        node.pivot = SCNMatrix4MakeTranslation((lo.x+hi.x)/2, (lo.y+hi.y)/2, 0)
        node.scale = .init(size/10, size/10, size/10)
    }

    private func brushedFoil() -> SCNMaterial {
        let texture = NSImage(size: NSSize(width: 1024, height: 320))
        texture.lockFocus()
        let stops: [CGFloat] = [0.46, 0.72, 0.64, 0.84, 0.57, 0.49, 0.66, 0.82, 0.49]
        NSGradient(colors: stops.map { NSColor(white: $0, alpha: 1) })?
            .draw(in: NSRect(x: 0, y: 0, width: 1024, height: 320), angle: 63)
        for i in 0..<320 {
            NSColor(white: i.isMultiple(of: 3) ? 0 : 1, alpha: 0.038).setFill()
            NSRect(x: (i * 31) % 270, y: i, width: 790, height: 1).fill()
        }
        texture.unlockFocus()
        let m = SCNMaterial()
        m.diffuse.contents = texture
        m.specular.contents = NSColor(white: 0.48, alpha: 1)
        m.shininess = 0.75
        return m
    }

    private func fastener(_ x: CGFloat, _ y: CGFloat) {
        disc(x,y,0.06,1.04,0.1,ink)
        disc(x,y,0.19,0.87,0.24,steel)
        disc(x,y,0.32,0.68,0.04,0x77808b)
        for i in 0..<3 {
            box(x,y,0.36,0.88,0.18,0.03,ink).eulerAngles.z = CGFloat(i) * .pi/3
        }
    }

    private func passive(_ x: CGFloat, _ y: CGFloat, _ ceramic: Bool) {
        box(x + 0.03,y - 0.08,0.035,1.47,0.76,0.05,0x092421)
        box(x,y,0.19,1.12,0.54,0.32,ceramic ? 0xc49b6b : ink,0.06)
        for dx: CGFloat in [-0.48, 0.48] {
            box(x+dx,y,0.18,0.24,0.59,0.36,steel,0.05)
        }
    }

    init() {
        // Milled graphite carrier and gasket around the cavity.
        box(49,0,-1.8,98,14,1.2,ink,0.56)
        for side: CGFloat in [-1,1] {
            box(49,side*6.22,-0.28,98,1.52,4.05,graphite,0.56)
            box(49,side*5.78,1.70,97,0.19,0.12,steel,0.05)
            box(49,side*6.48,1.74,97,0.30,0.12,ink,0.04)
        }
        box(30,0,-0.63,55,10.4,1.16,mask,0.44)
        for x: CGFloat in [4, 55.9, 94] {
            for y: CGFloat in [-3.6,3.6] { fastener(x,y) }
        }
        for i in 0..<12 {
            let y = CGFloat(i) * 0.35 - 1.92
            let v = y + (i < 6 ? -1.4 : 1.4)
            for x: CGFloat in [8,22,34,45] {
                line(x,y,x+3,y,0,0.105,trace)
                line(x+3,y,x+4.4,v,0,0.105,trace)
                line(x+4.4,v,x+9,v,0,0.105,trace)
                disc(x+9,v,0,0.13,0.045,gold)
                disc(x+9,v,0.03,0.064,0.02,ink)
            }
        }
        for i in 0..<35 {
            let x = 6.6 + CGFloat(i)*1.39
            for y: CGFloat in [-4.48,4.48] {
                disc(x,y,0,0.14,0.05,gold)
                disc(x,y,0.04,0.075,0.04,ink)
            }
        }
        for x: CGFloat in [10,12,25,27,35,37,39,47,49,51] {
            for j in 0..<4 { passive(x,CGFloat(j)*0.85-1.2,j % 3 == 0) }
        }
        reverseSide()
        processor()
        microphone()
        battery()
    }

    private func reverseSide() {
        box(31,0,-2.44,54,10.4,0.12,mask)
        for i in 0..<10 {
            let y = CGFloat(i) * 0.52 - 3.94
            let bend: CGFloat = 1.4
            line(7,y,25,y,-2.53,0.15,trace)
            line(25,y,28,y+bend,-2.53,0.15,trace)
            line(28,y+bend,53,y+bend,-2.53,0.15,trace)
            for x: CGFloat in [7, 24, 51] {
                disc(x,x == 51 ? y+bend : y,-2.55,0.27,0.06,gold)
                disc(x,x == 51 ? y+bend : y,-2.59,0.12,0.04,ink)
            }
        }
        box(15,0,-2.62,9,7,0.18,steel,0.08)
        box(15,0,-2.75,8,6,0.14,graphite,0.06)
        box(59,0,-2.51,12,4,0.12,copper)
        box(76,0,-2.48,31,9.6,0.28,steel,0.13).geometry?.firstMaterial = brushedFoil()
        for x: CGFloat in [62,90] { box(x,0,-2.67,2,9.5,0.1,gold) }
    }

    private func processor() {
        box(19.12,-0.16,0.06,8.65,8.1,0.08,0x07201e)
        box(19,0,0.12,8.4,7.8,0.22,0x080e10,0.1)
        for i in 0..<14 {
            let offset = CGFloat(i)*0.48-3.12
            for sign: CGFloat in [-1,1] {
                box(19+offset,sign*3.68,0.23,0.23,0.76,0.21,steel,0.05)
                box(19+sign*3.94,offset,0.23,0.72,0.23,0.21,steel,0.05)
            }
        }
        box(19,0,0.65,7.6,7,1,0x232529,0.18)
        disc(16.05,2.64,1.16,0.21,0.02,0x090b0e)
        printMark("swp",19,0.7,1.17,1.65,steel)
        printMark("c06  /  u1",19,-0.85,1.17,0.62,0x92989c)
        box(31,0,0.48,4.5,5.2,1,graphite,0.2)
        printMark("u2",31,0,1.01,0.8,steel)
        for sign: CGFloat in [-1, 1] {
            for i in 0..<6 {
                let x = 29.25 + CGFloat(i) * 0.68
                box(x,sign * 2.72,0.18,0.32,0.65,0.28,steel,0.065)
            }
        }
        printMark("rev 06",10.7,3.26,0.05,0.76,steel)
        for i in 0..<5 { disc(7,CGFloat(i)-2,0.05,0.34,0.1,gold) }
    }

    private func microphone() {
        box(43,0,0.17,5.3,4.8,0.38,ink,0.14)
        box(43,0,0.86,4.8,4.1,1.12,steel,0.24)
        box(43,0,1.42,4.25,3.55,0.06,0x838d94,0.02)
        disc(42.2,0,1.48,1.12,0.1,graphite)
        disc(42.2,0,1.55,0.88,0.1,ink)
        for i in -4...4 {
            let y = CGFloat(i)*0.17
            let span = sqrt(0.64-y*y)
            line(42.2-span,y,42.2+span,y,1.61,0.045,steel)
            line(42.2+y,-span,42.2+y,span,1.61,0.04,steel)
        }
        printMark("m1",44.15,0,1.48,0.68,ink)
        box(42.5,-3.58,0.06,4,1.05,0.036,mask)
        printMark("mic 01",42.5,-3.58,0.09,0.76,steel)
    }

    private func battery() {
        box(59,0,0.08,13,4.2,0.16,copper,0.07)
        for i in 0..<9 {
            box(59,CGFloat(i)*0.4-1.6,0.18,12,0.12,0.04,gold)
        }
        box(54,0,0.56,2.45,5.7,0.88,ink,0.14)
        for i in 0..<10 { box(54,CGFloat(i)*0.48-2.16,1,1.7,0.19,0.15,gold) }
        box(76,0,-0.35,32,9.9,1.65,graphite,0.6)
        box(76,0,0.22,31.5,9.4,2.5,steel,0.92)
        box(76,0,1.46,26,8.2,0.08,0x929ca5,0.035).geometry?.firstMaterial = brushedFoil()
        for x: CGFloat in [61.8,90.2] {
            box(x,0,0.3,2.45,9.62,2.67,0xc4862c,0.38)
            box(x,0,1.63,0.45,8.7,0.04,gold)
        }
        printMark("swp   /   cristal 06",72,1.24,1.55,1.04,ink)
        printMark("b01   ·   prototipo",72,-1.18,1.55,0.82,ink)
        for n in 0..<17 {
            box(81.6+CGFloat(n)*0.35,0,1.55,n%3 == 0 ? 0.26 : 0.11,3.85,0.04,ink)
        }
    }
}
