import AppKit
import Metal
import QuartzCore

private let shader = """
#include <metal_stdlib>
using namespace metal;
vertex float4 triangle(uint i [[vertex_id]]) {
    constexpr float2 p[] = {float2(-1,-1),float2(3,-1),float2(-1,3)};
    return float4(p[i],0,1);
}
fragment float4 pattern(float4 pos [[position]], constant float2 &levels [[buffer(0)]]) {
    float l = pos.x < 1.0f ? levels.y : levels.x;
    return float4(l,l,l,1);
}
"""

final class Pattern: NSWindow, CAMetalDisplayLinkDelegate {
    private let surface = CAMetalLayer()
    private let queue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState
    private let pass = MTLRenderPassDescriptor()
    private let pacing = Pacing()
    private let presented: MTLDrawablePresentedHandler
    private var link: CAMetalDisplayLink?
    private var frameIndex: UInt64 = 0
    private var requested: Float = 0.8
    private var stimulus: Float = 0.8
    override var canBecomeKey: Bool { true }

    init(screen: NSScreen) throws {
        guard let device = MTLCreateSystemDefaultDevice(), let commands = device.makeCommandQueue()
        else { throw NSError(domain: "metal", code: 1) }
        queue = commands
        presented = pacing.record
        let lib = try device.makeLibrary(source: shader, options: nil)
        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = lib.makeFunction(name: "triangle")
        desc.fragmentFunction = lib.makeFunction(name: "pattern")
        desc.colorAttachments[0].pixelFormat = .bgra8Unorm_srgb
        pipeline = try device.makeRenderPipelineState(descriptor: desc)
        if CommandLine.arguments.contains("--check") { print("pipeline ok"); exit(0) }
        super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        setFrame(screen.frame, display: false)
        surface.device = device
        surface.pixelFormat = .bgra8Unorm_srgb
        surface.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        surface.contentsScale = screen.backingScaleFactor
        surface.drawableSize = convertToBacking(contentView!.bounds).size
        surface.displaySyncEnabled = true
        contentView!.layer = surface
        contentView!.wantsLayer = true
        pass.colorAttachments[0].loadAction = .dontCare
        pass.colorAttachments[0].storeAction = .store
        makeKeyAndOrderFront(nil)
        NSCursor.hide()
        let display = CAMetalDisplayLink(metalLayer: surface)
        display.preferredFrameRateRange = CAFrameRateRange(minimum: 120, maximum: 120, preferred: 120)
        display.delegate = self
        display.add(to: .main, forMode: .common)
        link = display
        pacing.start()
    }

    override func keyDown(with event: NSEvent) {
        switch event.charactersIgnoringModifiers {
        case "1": requested = 0.2
        case "2": requested = 0.5
        case "3": requested = 0.8
        case "\u{1b}": NSApp.terminate(nil)
        default: super.keyDown(with: event)
        }
    }

    func metalDisplayLink(_ link: CAMetalDisplayLink, needsUpdate update: CAMetalDisplayLink.Update) {
        let drawable = update.drawable
        pass.colorAttachments[0].texture = drawable.texture
        guard let command = queue.makeCommandBuffer(),
              let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { return }
        let a = frameIndex % 2 == 0
        if a { stimulus = requested }
        var levels = SIMD2<Float>(a ? stimulus : 1 - stimulus, a ? 1 : 0)
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&levels, length: MemoryLayout.size(ofValue: levels), index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        drawable.addPresentedHandler(presented)
        command.present(drawable)
        command.commit()
        frameIndex &+= 1
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
app.finishLaunching()
app.activate()
let warning = NSAlert()
warning.messageText = "riesgo de crisis fotosensibles"
warning.informativeText = "destellos intensos a pantalla completa. aísla la pantalla y evita la exposición visual. esc para salir."
warning.addButton(withTitle: "cancelar")
warning.addButton(withTitle: "iniciar")
guard CommandLine.arguments.contains("--check") || warning.runModal() == .alertSecondButtonReturn else { exit(0) }
app.presentationOptions = [.hideDock, .hideMenuBar]
let window = try Pattern(screen: NSScreen.screens[0])
app.run()
