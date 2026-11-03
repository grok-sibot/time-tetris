import Foundation

/// Marketing + build version from the running bundle — never hardcode.
enum AppVersion {
    static var shortVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    static var build: String {
        Bundle.main.object(forInfoDictionaryKey: kCFBundleVersionKey as String) as? String
            ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
            ?? "—"
    }

    /// e.g. `1.0 (3)`
    static var displayString: String {
        "\(shortVersion) (\(build))"
    }
}
