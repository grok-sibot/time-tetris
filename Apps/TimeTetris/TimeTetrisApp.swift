import SwiftUI
import SwiftData

@main
struct TimeTetrisApp: App {
    @StateObject private var model = TimeTetrisViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
        }
        .modelContainer(for: SavedCity.self)
        #if os(macOS)
        .defaultSize(width: 420, height: 720)
        .windowToolbarStyle(.unified(showsTitle: false))
        #endif

        #if os(macOS)
        // Native Settings window (⌘,) — a sheet-only Settings on macOS 15
        // often opens with no usable size because Form/NavigationStack
        // does not report an intrinsic size.
        Settings {
            SettingsView(model: model, showsDoneButton: false)
        }
        #endif
    }
}
