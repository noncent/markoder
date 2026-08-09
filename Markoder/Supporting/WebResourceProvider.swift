import Foundation

enum WebResourceProvider {
    /// Base URL for bundled preview assets (js/css/fonts).
    static var baseURL: URL? {
        if let url = Bundle.main.resourceURL?.appendingPathComponent("BundledWeb", isDirectory: true),
           FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        if let url = Bundle.main.url(forResource: "BundledWeb", withExtension: nil) {
            return url
        }
        // Legacy layouts
        if let url = Bundle.main.resourceURL?.appendingPathComponent("Web", isDirectory: true),
           FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        return Bundle.main.resourceURL
    }
}
