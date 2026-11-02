import SwiftUI
import SwiftData

@main
struct TimeTetrisWatchApp: App {
    var body: some Scene {
        WindowGroup {
            WatchContentView()
        }
        .modelContainer(for: SavedCity.self)
    }
}
