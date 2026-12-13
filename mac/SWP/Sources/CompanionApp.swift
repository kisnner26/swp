import SwiftUI

@main
struct CompanionApp: App {
    @NSApplicationDelegateAdaptor(CompanionDelegate.self) private var delegate

    var body: some Scene {
        Window("swp", id: "swp") {
            Dashboard()
                .preferredColorScheme(.dark)
                .frame(minWidth: 820, minHeight: 620)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 980, height: 720)
    }
}

@MainActor
private final class CompanionDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let url = Bundle.main.url(forResource: "SWP", withExtension: "icns"),
              let icon = NSImage(contentsOf: url), icon.isValid else { return }
        NSApp.applicationIconImage = icon
        NSApp.dockTile.display()
    }
}
