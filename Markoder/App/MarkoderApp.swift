import SwiftUI
import UniformTypeIdentifiers
import AppKit

@main
struct MarkoderApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appPreferences = AppPreferences.shared
    @StateObject private var recentFilesStore = RecentFilesStore.shared

    var body: some Scene {
        DocumentGroup(newDocument: MarkdownDocument()) { file in
            ContentView(document: file.$document, fileURL: file.fileURL)
                .environmentObject(appPreferences)
                .environmentObject(recentFilesStore)
                .onAppear {
                    if let url = file.fileURL {
                        recentFilesStore.add(url: url)
                    }
                }
        }
        .commands {
            MarkoderCommands()
        }

        Settings {
            SettingsView()
                .environmentObject(appPreferences)
                .environmentObject(recentFilesStore)
        }

        Window("About Markoder", id: "about") {
            AboutMarkoderView()
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        Window("Markoder Help", id: "help") {
            HelpMarkoderView()
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        Window("Keyboard Shortcuts", id: "shortcuts") {
            ShortcutsHelpView()
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var didAttemptRestore = false
    private var launchedWithDocumentURLs = false

    // DocumentGroup can otherwise present the system Open panel on a cold launch.
    // Markoder should start in its editor with a new untitled document instead.
    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool {
        true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        if !urls.isEmpty {
            launchedWithDocumentURLs = true
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        MarkdownTransformPipeline.ensureDefaultTransforms()
        // Wait for DocumentGroup's initial untitled window, then restore MRU if needed.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.restoreLastDocumentIfNeeded()
        }
    }

    private func restoreLastDocumentIfNeeded() {
        guard !didAttemptRestore else { return }
        didAttemptRestore = true

        guard AppPreferences.shared.reopenLastDocument else { return }
        guard !launchedWithDocumentURLs else { return }

        let controller = NSDocumentController.shared
        // Finder / Open With already produced a file-backed document.
        if controller.documents.contains(where: { $0.fileURL != nil }) {
            return
        }

        guard let recent = RecentFilesStore.shared.mostRecent else { return }

        RecentFilesStore.shared.openViaDocumentController(recent) { success in
            guard success else { return }
            DispatchQueue.main.async {
                for doc in NSDocumentController.shared.documents where doc.fileURL == nil {
                    doc.close()
                }
            }
        }
    }
}

enum LayoutMode: String, CaseIterable, Identifiable {
    case editorOnly = "Editor"
    case split = "Split"
    case previewOnly = "Preview"
    case htmlSource = "HTML Source"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .editorOnly: return "square.and.pencil"
        case .split: return "rectangle.split.2x1"
        case .previewOnly: return "eye"
        case .htmlSource: return "chevron.left.forwardslash.chevron.right"
        }
    }
}

struct MarkoderCommands: Commands {
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button("About Markoder") {
                openWindow(id: "about")
            }
        }

        CommandGroup(replacing: .newItem) {
            Button("New Document") {
                NSDocumentController.shared.newDocument(nil)
            }
            .keyboardShortcut("n", modifiers: .command)

            Button("Open…") {
                MarkoderFileOpen.presentOpenPanel()
            }
            .keyboardShortcut("o", modifiers: .command)
        }

        CommandGroup(after: .textEditing) {
            Button("Find…") {
                NotificationCenter.default.post(name: .markoderShowFind, object: nil)
            }
            .keyboardShortcut("f", modifiers: .command)

            Button("Clean Markdown…") {
                NotificationCenter.default.post(name: .markoderShowCleanAI, object: nil)
            }
            .keyboardShortcut("k", modifiers: [.command, .shift])

            Button("Command Palette…") {
                NotificationCenter.default.post(name: .markoderShowCommandPalette, object: nil)
            }
            .keyboardShortcut("p", modifiers: [.command, .shift])

            Button("Toggle Outline") {
                NotificationCenter.default.post(name: .markoderToggleOutline, object: nil)
            }
            .keyboardShortcut("o", modifiers: [.command, .shift])

            Button("Validate Links…") {
                NotificationCenter.default.post(name: .markoderValidateLinks, object: nil)
            }

            Button("Reload Preview") {
                NotificationCenter.default.post(name: .markoderReloadPreview, object: nil)
            }
            .keyboardShortcut("r", modifiers: [.command, .shift])
        }

        CommandMenu("Format") {
            Button("Bold") {
                NotificationCenter.default.post(
                    name: .markoderFormatAction,
                    object: nil,
                    userInfo: ["action": MarkdownFormatAction.bold.rawValue]
                )
            }
            .keyboardShortcut("b", modifiers: .command)

            Button("Italic") {
                NotificationCenter.default.post(
                    name: .markoderFormatAction,
                    object: nil,
                    userInfo: ["action": MarkdownFormatAction.italic.rawValue]
                )
            }
            .keyboardShortcut("i", modifiers: .command)

            Button("Inline Code") {
                NotificationCenter.default.post(
                    name: .markoderFormatAction,
                    object: nil,
                    userInfo: ["action": MarkdownFormatAction.code.rawValue]
                )
            }

            Button("Link…") {
                NotificationCenter.default.post(
                    name: .markoderFormatAction,
                    object: nil,
                    userInfo: ["action": MarkdownFormatAction.link.rawValue]
                )
            }
            .keyboardShortcut("l", modifiers: [.command, .shift])

            Divider()

            Button("Bullet List") {
                NotificationCenter.default.post(
                    name: .markoderFormatAction,
                    object: nil,
                    userInfo: ["action": MarkdownFormatAction.bulletList.rawValue]
                )
            }

            Button("Numbered List") {
                NotificationCenter.default.post(
                    name: .markoderFormatAction,
                    object: nil,
                    userInfo: ["action": MarkdownFormatAction.numberedList.rawValue]
                )
            }

            Divider()

            Button("Fold Section") {
                NotificationCenter.default.post(
                    name: .markoderFormatAction,
                    object: nil,
                    userInfo: ["action": MarkdownFormatAction.foldSection.rawValue]
                )
            }
            .keyboardShortcut("[", modifiers: [.command, .option])

            Button("Unfold All") {
                NotificationCenter.default.post(
                    name: .markoderFormatAction,
                    object: nil,
                    userInfo: ["action": MarkdownFormatAction.unfoldAll.rawValue]
                )
            }
            .keyboardShortcut("]", modifiers: [.command, .option])
        }

        CommandMenu("View") {
            ForEach(LayoutMode.allCases) { mode in
                Button(mode.rawValue) {
                    NotificationCenter.default.post(
                        name: .markoderSetLayoutMode,
                        object: nil,
                        userInfo: ["mode": mode.rawValue]
                    )
                }
            }
        }

        CommandMenu("Export") {
            Button("Export PDF…") {
                NotificationCenter.default.post(name: .markoderExportPDF, object: nil)
            }
            .keyboardShortcut("e", modifiers: [.command, .shift])

            Button("Export HTML…") {
                NotificationCenter.default.post(name: .markoderExportHTML, object: nil)
            }

            Button("Copy HTML") {
                NotificationCenter.default.post(name: .markoderCopyHTML, object: nil)
            }
        }

        CommandGroup(replacing: .help) {
            Button("Markoder Help") {
                openWindow(id: "help")
            }
            .keyboardShortcut("?", modifiers: [.command, .shift])

            Button("Keyboard Shortcuts") {
                openWindow(id: "shortcuts")
            }

            Divider()

            Button("Visit Website…") {
                NSWorkspace.shared.open(MarkoderSite.home)
            }

            Button("Commercial Licensing…") {
                NSWorkspace.shared.open(MarkoderSite.home)
            }

            Divider()

            Button("Markoder Settings…") {
                openSettings()
            }

            Button("About Markoder") {
                openWindow(id: "about")
            }
        }
    }
}

/// Reliable File → Open for DocumentGroup (user-picked files via NSOpenPanel).
enum MarkoderFileOpen {
    @MainActor
    static func presentOpenPanel() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.canCreateDirectories = false
        panel.title = "Open Markdown"
        panel.prompt = "Open"
        panel.allowedContentTypes = [.markdown, .plainText, .text]
        panel.allowsOtherFileTypes = true
        panel.begin { response in
            guard response == .OK else { return }
            let controller = NSDocumentController.shared
            for url in panel.urls {
                controller.openDocument(withContentsOf: url, display: true) { _, _, error in
                    if let error {
                        NSApp.presentError(error)
                    }
                }
            }
        }
    }
}

extension Notification.Name {
    static let markoderSetLayoutMode = Notification.Name("markoder.setLayoutMode")
    static let markoderExportPDF = Notification.Name("markoder.exportPDF")
    static let markoderExportHTML = Notification.Name("markoder.exportHTML")
    static let markoderCopyHTML = Notification.Name("markoder.copyHTML")
    static let markoderShowFind = Notification.Name("markoder.showFind")
    static let markoderShowCleanAI = Notification.Name("markoder.showCleanAI")
    static let markoderShowCommandPalette = Notification.Name("markoder.showCommandPalette")
    static let markoderToggleOutline = Notification.Name("markoder.toggleOutline")
    static let markoderValidateLinks = Notification.Name("markoder.validateLinks")
    static let markoderReloadPreview = Notification.Name("markoder.reloadPreview")
    static let markoderFormatAction = Notification.Name("markoder.formatAction")
}
