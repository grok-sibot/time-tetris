import SwiftUI
import SwiftData

@main
struct OverlapApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: SavedCity.self)
        #if os(macOS)
        .defaultSize(width: 420, height: 720)
        #endif
    }
}
