import Foundation
import SwiftUI

struct MarkoderCommandItem: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let systemImage: String
    let keywords: [String]
    let actionID: String

    func matches(_ query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return true }
        if title.lowercased().contains(q) { return true }
        if subtitle.lowercased().contains(q) { return true }
        if id.lowercased().contains(q) { return true }
        return keywords.contains { $0.lowercased().contains(q) }
    }
}

enum MarkoderCommandCatalog {
    static func items(themes: [PreviewTheme]) -> [MarkoderCommandItem] {
        var list: [MarkoderCommandItem] = [
            .init(id: "outline", title: "Toggle Outline", subtitle: "Show or hide document outline", systemImage: "list.bullet.indent", keywords: ["sidebar", "headings"], actionID: "toggleOutline"),
            .init(id: "find", title: "Find…", subtitle: "Search in document", systemImage: "magnifyingglass", keywords: ["search"], actionID: "find"),
            .init(id: "reload", title: "Reload Preview", subtitle: "Force refresh WKWebView", systemImage: "arrow.clockwise", keywords: ["refresh"], actionID: "reload"),
            .init(id: "export-pdf", title: "Export PDF…", subtitle: "Print-quality PDF (paper size from Settings)", systemImage: "doc.richtext", keywords: ["pdf"], actionID: "exportPDF"),
            .init(id: "export-html", title: "Export HTML…", subtitle: "Self-contained themed HTML", systemImage: "chevron.left.forwardslash.chevron.right", keywords: ["html"], actionID: "exportHTML"),
            .init(id: "copy-html", title: "Copy HTML", subtitle: "Clipboard", systemImage: "doc.on.clipboard", keywords: ["copy"], actionID: "copyHTML"),
            .init(id: "validate-links", title: "Validate Links…", subtitle: "Find empty or broken relative links", systemImage: "link.badge.plus", keywords: ["links", "check"], actionID: "validateLinks"),
            .init(id: "clean", title: "Clean Markdown…", subtitle: "HR / dashes / emoji cleanup", systemImage: "sparkles", keywords: ["ai", "cleanup"], actionID: "clean"),
            .init(id: "settings", title: "Settings…", subtitle: "Preferences", systemImage: "gearshape", keywords: ["prefs"], actionID: "settings"),
            .init(id: "scroll-sync", title: "Toggle Scroll Sync", subtitle: "Editor ↔ preview", systemImage: "arrow.up.arrow.down", keywords: ["sync"], actionID: "toggleScrollSync"),
            .init(id: "layout-editor", title: "Layout: Editor", subtitle: "Editor only", systemImage: "square.and.pencil", keywords: ["layout"], actionID: "layout:Editor"),
            .init(id: "layout-split", title: "Layout: Split", subtitle: "Editor + preview", systemImage: "rectangle.split.2x1", keywords: ["layout"], actionID: "layout:Split"),
            .init(id: "layout-preview", title: "Layout: Preview", subtitle: "Preview only", systemImage: "eye", keywords: ["layout"], actionID: "layout:Preview"),
            .init(id: "layout-html", title: "Layout: HTML Source", subtitle: "Rendered / source", systemImage: "chevron.left.forwardslash.chevron.right", keywords: ["layout", "html"], actionID: "layout:HTML Source")
        ]
        for theme in themes {
            list.append(
                MarkoderCommandItem(
                    id: "theme-\(theme.id)",
                    title: "Theme: \(theme.displayName)",
                    subtitle: theme.id,
                    systemImage: "paintpalette",
                    keywords: ["theme", theme.displayName],
                    actionID: "theme:\(theme.id)"
                )
            )
        }
        return list
    }
}

struct CommandPaletteView: View {
    @Binding var query: String
    let items: [MarkoderCommandItem]
    let onSelect: (MarkoderCommandItem) -> Void
    let onCancel: () -> Void

    private var filtered: [MarkoderCommandItem] {
        items.filter { $0.matches(query) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "command")
                    .foregroundStyle(.secondary)
                TextField("Type a command…", text: $query)
                    .textFieldStyle(.plain)
                    .font(.title3)
                Button("Esc", action: onCancel)
                    .keyboardShortcut(.cancelAction)
            }
            .padding(14)
            Divider()
            List(filtered) { item in
                Button {
                    onSelect(item)
                } label: {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                            Text(item.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: item.systemImage)
                    }
                }
                .buttonStyle(.plain)
            }
            .listStyle(.inset)
        }
        .frame(width: 520, height: 420)
    }
}
