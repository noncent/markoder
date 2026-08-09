import Foundation
import Combine
import AppKit

@MainActor
final class RecentFilesStore: ObservableObject {
    static let shared = RecentFilesStore()

    @Published private(set) var items: [RecentFileItem] = []

    private let defaults = UserDefaults.standard
    private let storageKey = "recentFilesBookmarks"
    private let maxCount = 10

    struct RecentFileItem: Identifiable, Equatable {
        let id: String
        let url: URL
        let bookmarkData: Data

        var displayName: String { url.lastPathComponent }
    }

    private init() {
        load()
    }

    func add(url: URL) {
        do {
            let data = try url.bookmarkData(
                options: [.withSecurityScope],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            items.removeAll { $0.url.path == url.path }
            items.insert(RecentFileItem(id: url.path, url: url, bookmarkData: data), at: 0)
            if items.count > maxCount {
                items = Array(items.prefix(maxCount))
            }
            persist()
        } catch {
            // Bookmark creation can fail for untitled docs; ignore.
        }
    }

    func open(_ item: RecentFileItem) {
        openViaDocumentController(item, completion: nil)
    }

    /// Resolve bookmark and open through DocumentGroup's document controller.
    func openViaDocumentController(_ item: RecentFileItem, completion: ((Bool) -> Void)?) {
        var isStale = false
        do {
            let url = try URL(
                resolvingBookmarkData: item.bookmarkData,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            let accessed = url.startAccessingSecurityScopedResource()
            guard accessed else {
                completion?(false)
                return
            }
            NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { _, _, error in
                defer { url.stopAccessingSecurityScopedResource() }
                if let error {
                    NSApp.presentError(error)
                    completion?(false)
                    return
                }
                if isStale {
                    Task { @MainActor in
                        self.add(url: url)
                    }
                }
                completion?(true)
            }
        } catch {
            items.removeAll { $0.id == item.id }
            persist()
            completion?(false)
        }
    }

    /// Most recent item if any.
    var mostRecent: RecentFileItem? { items.first }

    func clear() {
        items.removeAll()
        persist()
    }

    private func persist() {
        let payload = items.map { ["path": $0.url.path, "bookmark": $0.bookmarkData.base64EncodedString()] }
        defaults.set(payload, forKey: storageKey)
    }

    private func load() {
        guard let payload = defaults.array(forKey: storageKey) as? [[String: String]] else { return }
        var loaded: [RecentFileItem] = []
        for entry in payload {
            guard let path = entry["path"],
                  let b64 = entry["bookmark"],
                  let data = Data(base64Encoded: b64) else { continue }
            var isStale = false
            if let url = try? URL(
                resolvingBookmarkData: data,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            ) {
                loaded.append(RecentFileItem(id: path, url: url, bookmarkData: data))
            }
        }
        items = loaded
    }
}
