import Foundation

enum WebResourceProvider {
    static let criticalAssetNames = [
        "mermaid.min.js",
        "katex.min.js",
        "auto-render.min.js",
        "highlight.min.js"
    ]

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

    /// Critical BundledWeb files that are missing from disk.
    static func missingCriticalAssets(in base: URL? = baseURL) -> [String] {
        guard let base else { return criticalAssetNames }
        return criticalAssetNames.filter { name in
            let url = base.appendingPathComponent(name)
            return !FileManager.default.isReadableFile(atPath: url.path)
        }
    }

    static var hasCriticalAssets: Bool {
        missingCriticalAssets().isEmpty
    }

    static func missingAssetsMessage(for missing: [String] = missingCriticalAssets()) -> String? {
        guard !missing.isEmpty else { return nil }
        return "Missing preview assets: \(missing.joined(separator: ", ")). Reinstall Markoder or rebuild so BundledWeb is copied into the app bundle."
    }
}
