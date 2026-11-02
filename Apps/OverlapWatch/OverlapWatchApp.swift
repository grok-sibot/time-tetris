import SwiftUI
import SwiftData

@main
struct OverlapWatchApp: App {
    var body: some Scene {
        WindowGroup {
            WatchContentView()
        }
        .modelContainer(for: SavedCity.self)
    }
}
