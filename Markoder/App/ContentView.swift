import SwiftUI
import WebKit
import Combine
import AppKit

struct ContentView: View {
    @Binding var document: MarkdownDocument
    var fileURL: URL?

    @EnvironmentObject private var preferences: AppPreferences
    @EnvironmentObject private var recentFiles: RecentFilesStore

    @State private var layoutMode: LayoutMode = .split
    @State private var renderedHTML: String = ""
    @State private var bodyHTML: String = ""
    @State private var showFindReplace = false
    @State private var findText = ""
    @State private var replaceText = ""
    @State private var previewWebView: WKWebView?
    @State private var renderTask: Task<Void, Never>?
    @State private var autosaveTask: Task<Void, Never>?
    @State private var isRendering = false
    @State private var showRawHTML = false
    @State private var showCleanAI = false
    @State private var cleanRemoveHR = false
    @State private var cleanNormalizeDashes = false
    @State private var cleanStripEmoji = false
    @State private var previewReloadToken = 0
    @State private var previewErrorMessage: String?
    @State private var documentStats = DocumentStats.compute(from: "")
    @State private var jumpUTF16Offset: Int?
    @State private var showCommandPalette = false
    @State private var paletteQuery = ""
    @State private var slashQuery: String?
    @State private var pendingSnippet: SlashSnippet?
    @State private var editorScrollFraction: Double = 0
    @State private var previewScrollFraction: Double = 0
    @State private var applyPreviewScroll = false
    @State private var applyEditorScroll = false
    @State private var showLinkSheet = false
    @State private var linkProblems: [MarkdownLinkHit] = []
    @State private var pendingFormat: MarkdownFormatAction?
    @Environment(\.openSettings) private var openSettings

    private var webBaseURL: URL? { WebResourceProvider.baseURL }
    private var missingPreviewAssets: [String] { WebResourceProvider.missingCriticalAssets(in: webBaseURL) }
    private var outlineHeadings: [OutlineHeading] { DocumentOutline.headings(in: document.text) }
    private var slashFiltered: [SlashSnippet] {
        guard let slashQuery else { return [] }
        return SlashSnippet.filtered(query: slashQuery)
    }
    private var paletteItems: [MarkoderCommandItem] {
        var items = MarkoderCommandCatalog.items(themes: PreviewTheme.pickerThemes)
        for heading in outlineHeadings {
            let marks = String(repeating: "#", count: heading.level)
            items.append(
                MarkoderCommandItem(
                    id: "goto-\(heading.id)",
                    title: heading.title,
                    subtitle: "Go to heading · \(marks)",
                    systemImage: "text.alignleft",
                    keywords: ["heading", "goto", "symbol", heading.title],
                    actionID: "gotoHeading:\(heading.lineIndex)"
                )
            )
        }
        return items
    }

    private var documentDirectoryURL: URL? {
        fileURL?.deletingLastPathComponent()
    }

    var body: some View {
        decoratedRoot
    }

    private var decoratedRoot: some View {
        rootWithSheets
            .onDrop(of: [.fileURL], isTargeted: nil, perform: handleDrop)
    }

    private var rootWithSheets: some View {
        rootWithNotifications
            .sheet(isPresented: $showCleanAI) { cleanAISheet }
            .sheet(isPresented: $showCommandPalette) { commandPaletteSheet }
            .sheet(isPresented: $showLinkSheet) { linkValidationSheet }
    }

    private var rootWithNotifications: some View {
        rootWithLifecycle
            .onReceive(NotificationCenter.default.publisher(for: .markoderSetLayoutMode), perform: handleLayoutNotification)
            .onReceive(NotificationCenter.default.publisher(for: .markoderExportPDF)) { _ in exportPDF() }
            .onReceive(NotificationCenter.default.publisher(for: .markoderExportHTML)) { _ in exportThemedHTML() }
            .onReceive(NotificationCenter.default.publisher(for: .markoderCopyHTML)) { _ in
                ExportService.copyHTML(buildStandaloneHTML())
            }
            .onReceive(NotificationCenter.default.publisher(for: .markoderShowFind)) { _ in
                showFindReplace = true
            }
            .onReceive(NotificationCenter.default.publisher(for: .markoderShowCleanAI)) { _ in
                presentCleanAI()
            }
            .onReceive(NotificationCenter.default.publisher(for: .markoderShowCommandPalette)) { _ in
                paletteQuery = ""
                showCommandPalette = true
            }
            .onReceive(NotificationCenter.default.publisher(for: .markoderToggleOutline)) { _ in
                preferences.showOutline.toggle()
            }
            .onReceive(NotificationCenter.default.publisher(for: .markoderValidateLinks)) { _ in
                validateLinks()
            }
            .onReceive(NotificationCenter.default.publisher(for: .markoderReloadPreview)) { _ in
                previewErrorMessage = nil
                previewReloadToken += 1
                scheduleRender(immediate: true)
            }
            .onReceive(NotificationCenter.default.publisher(for: .markoderFormatAction)) { note in
                handleFormatNotification(note)
            }
    }

    private var rootWithLifecycle: some View {
        rootContent
            .frame(minWidth: 900, minHeight: 560)
            .toolbar { toolbarContent }
            .onAppear(perform: handleAppear)
            .onChange(of: document.text) { _, newValue in
                documentStats = DocumentStats.compute(from: newValue)
                scheduleRender()
            }
            .onChange(of: preferences.selectedThemeID) { _, _ in scheduleRender(immediate: true) }
            .onChange(of: preferences.previewRenderToken) { _, _ in scheduleRender(immediate: true) }
            .onChange(of: preferences.autosaveToken) { _, _ in startAutosaveIfNeeded() }
            .onChange(of: layoutMode) { _, newValue in preferences.layoutMode = newValue }
    }

    private var cleanAISheet: some View {
        CleanAIMarkdownSheet(
            removeHorizontalRules: $cleanRemoveHR,
            normalizeDashes: $cleanNormalizeDashes,
            stripEmoji: $cleanStripEmoji,
            onApply: {
                let options = AIMarkdownCleanup.Options(
                    removeHorizontalRules: cleanRemoveHR,
                    normalizeDashes: cleanNormalizeDashes,
                    stripEmoji: cleanStripEmoji
                )
                document.text = AIMarkdownCleanup.clean(document.text, options: options)
                showCleanAI = false
            },
            onCancel: { showCleanAI = false }
        )
    }

    private var commandPaletteSheet: some View {
        CommandPaletteView(
            query: $paletteQuery,
            items: paletteItems,
            onSelect: { item in
                showCommandPalette = false
                runCommand(item.actionID)
            },
            onCancel: { showCommandPalette = false }
        )
    }

    private var linkValidationSheet: some View {
        LinkValidationSheet(
            hits: linkProblems,
            onClose: { showLinkSheet = false },
            onJump: { hit in
                jumpToLine(hit.lineIndex)
                showLinkSheet = false
            }
        )
    }

    private func presentCleanAI() {
        cleanRemoveHR = preferences.cleanupRemoveHorizontalRules
        cleanNormalizeDashes = preferences.cleanupNormalizeDashes
        cleanStripEmoji = preferences.cleanupStripEmoji
        if !cleanRemoveHR && !cleanNormalizeDashes && !cleanStripEmoji {
            cleanRemoveHR = true
            cleanNormalizeDashes = true
            cleanStripEmoji = true
        }
        showCleanAI = true
    }

    private func handleFormatNotification(_ note: Notification) {
        if let raw = note.userInfo?["action"] as? String,
           let action = MarkdownFormatAction(rawValue: raw) {
            pendingFormat = action
        }
    }

    @ViewBuilder
    private var rootContent: some View {
        VStack(spacing: 0) {
            if showFindReplace {
                FindReplaceBar(
                    findText: $findText,
                    replaceText: $replaceText,
                    onFind: findNext,
                    onReplace: replaceOne,
                    onReplaceAll: replaceAll,
                    onClose: { showFindReplace = false }
                )
                Divider()
            }
            HStack(spacing: 0) {
                if preferences.showOutline && layoutMode != .previewOnly {
                    OutlineSidebar(headings: outlineHeadings) { heading in
                        jumpUTF16Offset = heading.utf16Offset
                    }
                    Divider()
                }
                mainWorkspace
            }
        }
        .overlay(alignment: .bottomLeading) {
            if slashQuery != nil, !slashFiltered.isEmpty {
                slashMenu
                    .padding(12)
            }
        }
    }

    private var slashMenu: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Insert")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
            Divider()
            ForEach(slashFiltered.prefix(8)) { snippet in
                Button {
                    pendingSnippet = snippet
                } label: {
                    HStack {
                        Text(snippet.title)
                        Spacer()
                        Text(snippet.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(width: 280)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
    }

    @ViewBuilder
    private var mainWorkspace: some View {
        switch layoutMode {
        case .editorOnly:
            editorPane
        case .previewOnly:
            previewPane
        case .split:
            // HStack is more reliable than HSplitView with AppKit representables (avoids zero-width panes).
            HStack(spacing: 0) {
                editorPane
                    .frame(minWidth: 260)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Divider()
                previewPane
                    .frame(minWidth: 260)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        case .htmlSource:
            VStack(spacing: 0) {
                HStack {
                    Picker("HTML view", selection: $showRawHTML) {
                        Text("Rendered").tag(false)
                        Text("Source").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 240)
                    .onAppear { showRawHTML = false }
                    Spacer()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                Divider()
                if showRawHTML {
                    HTMLSourceView(html: renderedHTML)
                } else {
                    previewPane
                }
            }
        }
    }

    private var editorPane: some View {
        MarkdownTextView(
            text: $document.text,
            fontSize: preferences.editorFontSize,
            lineWrapping: preferences.editorLineWrapping,
            showLineNumbers: preferences.showLineNumbers,
            syntaxHighlighting: preferences.syntaxHighlighting,
            spellCheckingEnabled: preferences.spellCheckingEnabled,
            jumpUTF16Offset: jumpUTF16Offset,
            onJumpConsumed: { jumpUTF16Offset = nil },
            onScrollFractionChanged: { fraction in
                guard preferences.scrollSyncEnabled, layoutMode == .split else { return }
                editorScrollFraction = fraction
                previewScrollFraction = fraction
                applyPreviewScroll = true
                DispatchQueue.main.async { applyPreviewScroll = false }
            },
            scrollFractionFromPreview: previewScrollFraction,
            applyExternalScroll: applyEditorScroll,
            onSlashQuery: { query in
                slashQuery = query
            },
            pendingSnippet: pendingSnippet,
            onSnippetInserted: {
                pendingSnippet = nil
                slashQuery = nil
            },
            pendingFormat: pendingFormat,
            onFormatApplied: { pendingFormat = nil }
        )
    }

    private var previewPane: some View {
        let theme = preferences.resolvedTheme()
        let stage = NSColor(hex: theme.stageColor.isEmpty ? theme.backgroundColor : theme.stageColor)
            ?? .windowBackgroundColor
        return VStack(spacing: 0) {
            MarkdownPreviewView(
                html: renderedHTML,
                resourceBaseURL: webBaseURL,
                backgroundColor: stage,
                reloadToken: previewReloadToken,
                scrollFractionFromEditor: previewScrollFraction,
                applyEditorScroll: applyPreviewScroll,
                scrollSyncEnabled: preferences.scrollSyncEnabled && layoutMode == .split,
                onWebViewReady: { previewWebView = $0 },
                onPreviewError: { previewErrorMessage = $0 },
                onScrollFractionChanged: { fraction in
                    guard preferences.scrollSyncEnabled, layoutMode == .split else { return }
                    previewScrollFraction = fraction
                    applyEditorScroll = true
                    DispatchQueue.main.async { applyEditorScroll = false }
                }
            )
            .frame(minWidth: 280, minHeight: 240)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .id("doc-\(preferences.selectedThemeID)-\(preferences.previewRenderToken)-\(renderedHTML.count)")

            Divider()
            HStack(spacing: 10) {
                Text(statusBarText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(statusBarForeground(theme: theme))
                    .lineLimit(1)
                    .help("\(documentStats.paragraphs) paragraphs · \(documentStats.sentences) sentences")
                Spacer(minLength: 8)
                if isRendering {
                    Text("Rendering…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button {
                    previewErrorMessage = nil
                    previewReloadToken += 1
                    scheduleRender(immediate: true)
                } label: {
                    Label("Reload", systemImage: "arrow.clockwise")
                        .labelStyle(.titleAndIcon)
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                .help("Reload Preview")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                Color(nsColor: NSColor(hex: theme.codeBackground) ?? .windowBackgroundColor)
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: stage))
        .border(Color.secondary.opacity(0.2), width: 1)
    }

    private var statusBarText: String {
        let stats = documentStats.statusLine
        if let previewErrorMessage, !previewErrorMessage.isEmpty {
            return "\(stats) · Preview error"
        }
        if !missingPreviewAssets.isEmpty {
            return "\(stats) · Assets missing"
        }
        if renderedHTML.isEmpty {
            return "\(stats) · Preview idle"
        }
        return "\(stats) · Ready"
    }

    private func statusBarForeground(theme: PreviewTheme) -> Color {
        if previewErrorMessage != nil || !missingPreviewAssets.isEmpty {
            return Color.orange
        }
        return theme.isDark ? Color.white.opacity(0.75) : Color.primary
    }
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            Picker("Layout", selection: $layoutMode) {
                ForEach(LayoutMode.allCases) { mode in
                    Image(systemName: mode.systemImage)
                        .tag(mode)
                        .help(mode.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 220)
        }

        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                preferences.showOutline.toggle()
            } label: {
                Label("Outline", systemImage: "list.bullet.indent")
            }
            .help("Toggle Outline")

            Button {
                preferences.scrollSyncEnabled.toggle()
            } label: {
                Label("Sync", systemImage: preferences.scrollSyncEnabled ? "arrow.up.arrow.down.circle.fill" : "arrow.up.arrow.down.circle")
            }
            .help("Toggle Scroll Sync")

            Picker("Theme", selection: $preferences.selectedThemeID) {
                ForEach(PreviewTheme.pickerThemes) { theme in
                    Text(theme.displayName).tag(theme.id)
                }
            }
            .frame(width: 160)

            Button {
                showFindReplace.toggle()
            } label: {
                Label("Find", systemImage: "magnifyingglass")
            }
            .help("Find and Replace")

            Menu {
                Button("Bold") { pendingFormat = .bold }
                Button("Italic") { pendingFormat = .italic }
                Button("Inline Code") { pendingFormat = .code }
                Button("Link…") { pendingFormat = .link }
                Divider()
                Button("Bullet List") { pendingFormat = .bulletList }
                Button("Numbered List") { pendingFormat = .numberedList }
                Divider()
                Button("Fold Section") { pendingFormat = .foldSection }
                Button("Unfold All") { pendingFormat = .unfoldAll }
            } label: {
                Label("Format", systemImage: "bold")
            }
            .help("Markdown formatting")

            Button {
                paletteQuery = ""
                showCommandPalette = true
            } label: {
                Label("Commands", systemImage: "command")
            }
            .help("Command Palette (⇧⌘P)")

            Button {
                NotificationCenter.default.post(name: .markoderShowCleanAI, object: nil)
            } label: {
                Label("Clean", systemImage: "sparkles")
            }
            .help("Clean Markdown…")

            Menu {
                Button("Export PDF…") { exportPDF() }
                Button("Export HTML…") { exportThemedHTML() }
                Button("Copy HTML") { ExportService.copyHTML(buildStandaloneHTML()) }
                Divider()
                Button("Validate Links…") { validateLinks() }
            } label: {
                Label("Export", systemImage: "square.and.arrow.up")
            }
        }
    }

    private var exportBaseName: String {
        ExportNaming.suggestedBaseName(markdown: document.text, fileURL: fileURL)
    }

    private func handleAppear() {
        preferences.reloadFromDefaults()
        layoutMode = preferences.layoutMode
        showRawHTML = false
        documentStats = DocumentStats.compute(from: document.text)
        renderNow()
        startAutosaveIfNeeded()
        if let fileURL {
            recentFiles.add(url: fileURL)
        }
    }

    private func jumpToLine(_ lineIndex: Int) {
        let lines = document.text.split(separator: "\n", omittingEmptySubsequences: false)
        var offset = 0
        for (idx, line) in lines.enumerated() {
            if idx == lineIndex {
                jumpUTF16Offset = offset
                return
            }
            offset += (String(line) as NSString).length + 1
        }
    }

    private func validateLinks() {
        linkProblems = LinkValidator.problems(in: document.text, documentDirectory: documentDirectoryURL)
        showLinkSheet = true
    }

    private func runCommand(_ actionID: String) {
        if actionID.hasPrefix("layout:") {
            let raw = String(actionID.dropFirst("layout:".count))
            if let mode = LayoutMode(rawValue: raw) {
                layoutMode = mode
                preferences.layoutMode = mode
            }
            return
        }
        if actionID.hasPrefix("theme:") {
            preferences.selectedThemeID = String(actionID.dropFirst("theme:".count))
            return
        }
        if actionID.hasPrefix("gotoHeading:") {
            let raw = String(actionID.dropFirst("gotoHeading:".count))
            if let line = Int(raw) {
                jumpToLine(line)
            }
            return
        }
        switch actionID {
        case "toggleOutline":
            preferences.showOutline.toggle()
        case "find":
            showFindReplace = true
        case "reload":
            previewErrorMessage = nil
            previewReloadToken += 1
            scheduleRender(immediate: true)
        case "exportPDF":
            exportPDF()
        case "exportHTML":
            exportThemedHTML()
        case "copyHTML":
            ExportService.copyHTML(buildStandaloneHTML())
        case "validateLinks":
            validateLinks()
        case "clean":
            NotificationCenter.default.post(name: .markoderShowCleanAI, object: nil)
        case "settings":
            openSettings()
        case "toggleScrollSync":
            preferences.scrollSyncEnabled.toggle()
        default:
            break
        }
    }

    private func handleLayoutNotification(_ note: Notification) {
        if let raw = note.userInfo?["mode"] as? String,
           let mode = LayoutMode(rawValue: raw) {
            layoutMode = mode
            if mode == .htmlSource {
                showRawHTML = false
            }
        }
    }

    /// Synchronous first paint so WKWebView is not created against empty HTML.
    private func renderNow() {
        isRendering = true
        let output = MarkdownRenderService.render(
            markdown: document.text,
            theme: preferences.resolvedTheme(),
            showFrontMatter: preferences.showFrontMatter,
            ignoreFrontMatter: preferences.ignoreFrontMatter,
            resourceBaseURL: webBaseURL,
            documentBaseURL: documentDirectoryURL
        )
        renderedHTML = output.fullHTML
        bodyHTML = output.bodyHTML
        isRendering = false
    }

    private func scheduleRender(immediate: Bool = false) {
        renderTask?.cancel()
        let text = document.text
        let theme = preferences.resolvedTheme()
        let showFM = preferences.showFrontMatter
        let ignoreFM = preferences.ignoreFrontMatter
        let base = webBaseURL
        let docBase = documentDirectoryURL

        if immediate {
            renderNow()
            return
        }

        renderTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 200_000_000)
            guard !Task.isCancelled else { return }
            isRendering = true
            let output = MarkdownRenderService.render(
                markdown: text,
                theme: theme,
                showFrontMatter: showFM,
                ignoreFrontMatter: ignoreFM,
                resourceBaseURL: base,
                documentBaseURL: docBase
            )
            guard !Task.isCancelled else { return }
            renderedHTML = output.fullHTML
            bodyHTML = output.bodyHTML
            isRendering = false
        }
    }

    private func exportPDF() {
        let theme = preferences.resolvedTheme()
        let toc = preferences.exportIncludeTOC ? ExportTOC.html(from: document.text) : ""
        let screen = MarkdownRenderService.render(
            markdown: document.text,
            theme: theme,
            showFrontMatter: preferences.showFrontMatter,
            ignoreFrontMatter: preferences.ignoreFrontMatter,
            resourceBaseURL: webBaseURL,
            documentBaseURL: documentDirectoryURL
        )
        let pdfHTML = PreviewHTMLBuilder.build(
            bodyHTML: toc + (screen.frontMatterHTML ?? "") + screen.bodyHTML,
            theme: theme,
            resourceBaseURL: webBaseURL,
            documentBaseURL: documentDirectoryURL,
            exportMode: .pdf
        )

        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        MarkdownPreviewView.injectBundledScripts(into: config, resourceBaseURL: webBaseURL)
        let paper = preferences.exportPaperSize.pointSize
        let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: paper.width, height: 2000), configuration: config)
        previewWebView = webView
        webView.navigationDelegate = PDFExportNavigationRelay.shared
        PDFExportNavigationRelay.shared.resourceBaseURL = webBaseURL
        webView.loadHTMLString(pdfHTML, baseURL: webBaseURL)
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            ExportService.exportPDF(
                from: webView,
                suggestedName: exportBaseName + ".pdf",
                paperSize: preferences.exportPaperSize,
                marginInches: preferences.exportMarginInches
            )
        }
    }

    /// Self-contained HTML matching the themed live preview (stage/paper + runtime scripts).
    private func buildStandaloneHTML() -> String {
        let toc = preferences.exportIncludeTOC ? ExportTOC.html(from: document.text) : ""
        let output = MarkdownRenderService.render(
            markdown: document.text,
            theme: preferences.resolvedTheme(),
            showFrontMatter: preferences.showFrontMatter,
            ignoreFrontMatter: preferences.ignoreFrontMatter,
            resourceBaseURL: webBaseURL,
            documentBaseURL: documentDirectoryURL,
            embedRuntime: true
        )
        if toc.isEmpty {
            return output.fullHTML
        }
        return PreviewHTMLBuilder.build(
            bodyHTML: toc + (output.frontMatterHTML ?? "") + output.bodyHTML,
            theme: preferences.resolvedTheme(),
            resourceBaseURL: webBaseURL,
            documentBaseURL: documentDirectoryURL,
            exportMode: .screen,
            embedRuntime: true
        )
    }

    private func exportThemedHTML() {
        ExportService.exportHTML(html: buildStandaloneHTML(), suggestedName: exportBaseName + ".html")
    }

    private func findNext() {
        guard !findText.isEmpty else { return }
        let range = (document.text as NSString).range(of: findText, options: [.caseInsensitive])
        if range.location == NSNotFound {
            NSSound.beep()
        }
    }

    private func replaceOne() {
        guard !findText.isEmpty, let range = document.text.range(of: findText, options: .caseInsensitive) else { return }
        document.text.replaceSubrange(range, with: replaceText)
    }

    private func replaceAll() {
        guard !findText.isEmpty else { return }
        document.text = document.text.replacingOccurrences(of: findText, with: replaceText, options: .caseInsensitive)
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            guard provider.hasItemConformingToTypeIdentifier("public.file-url") else { continue }
            provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, _ in
                var url: URL?
                if let data = item as? Data {
                    url = URL(dataRepresentation: data, relativeTo: nil)
                } else if let itemURL = item as? URL {
                    url = itemURL
                }
                guard let url, ["md", "markdown"].contains(url.pathExtension.lowercased()) else { return }
                DispatchQueue.main.async {
                    NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { _, _, _ in }
                    recentFiles.add(url: url)
                }
            }
            return true
        }
        return false
    }

    private func startAutosaveIfNeeded() {
        autosaveTask?.cancel()
        guard preferences.autosaveEnabled else { return }
        let interval = UInt64(max(5, preferences.autosaveIntervalSeconds) * 1_000_000_000)
        autosaveTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: interval)
                guard !Task.isCancelled else { break }
                await MainActor.run {
                    NSDocumentController.shared.currentDocument?.save(nil)
                }
            }
        }
    }
}

struct HTMLSourceView: View {
    let html: String

    var body: some View {
        ScrollView {
            Text(html)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .background(Color(nsColor: .textBackgroundColor))
    }
}

struct FindReplaceBar: View {
    @Binding var findText: String
    @Binding var replaceText: String
    var onFind: () -> Void
    var onReplace: () -> Void
    var onReplaceAll: () -> Void
    var onClose: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Find", text: $findText)
                .textFieldStyle(.roundedBorder)
                .frame(minWidth: 140)
            TextField("Replace", text: $replaceText)
                .textFieldStyle(.roundedBorder)
                .frame(minWidth: 140)
            Button("Find", action: onFind)
            Button("Replace", action: onReplace)
            Button("Replace All", action: onReplaceAll)
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.bar)
    }
}

struct CleanAIMarkdownSheet: View {
    @Binding var removeHorizontalRules: Bool
    @Binding var normalizeDashes: Bool
    @Binding var stripEmoji: Bool
    var onApply: () -> Void
    var onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Clean AI Markdown")
                .font(.title2.weight(.semibold))
            Text("Reject common AI markdown noise. Code fences are left alone. Changes rewrite the open document (you can Undo / Save).")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Toggle("Remove horizontal rules (--- / *** / ___)", isOn: $removeHorizontalRules)
            Toggle("Normalize en/em dashes (– —) to hyphen (-)", isOn: $normalizeDashes)
            Toggle("Strip emoji / decorative icons", isOn: $stripEmoji)

            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button("Apply Cleanup", action: onApply)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!removeHorizontalRules && !normalizeDashes && !stripEmoji)
            }
        }
        .padding(24)
        .frame(width: 440)
    }
}

/// Runs Mermaid after offscreen PDF webview finishes loading.
final class PDFExportNavigationRelay: NSObject, WKNavigationDelegate {
    static let shared = PDFExportNavigationRelay()
    var resourceBaseURL: URL?

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        MarkdownPreviewView.runMermaid(in: webView, resourceBaseURL: resourceBaseURL)
    }
}
