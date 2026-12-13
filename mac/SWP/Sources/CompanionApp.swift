import SwiftUI

@main
struct CompanionApp: App {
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
