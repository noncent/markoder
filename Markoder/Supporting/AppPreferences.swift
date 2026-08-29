import Foundation
import Combine
import AppKit

@MainActor
final class AppPreferences: ObservableObject {
    static let shared = AppPreferences()

    @Published var layoutMode: LayoutMode = .split {
        didSet { defaults.set(layoutMode.rawValue, forKey: Keys.layoutMode) }
    }

    @Published var selectedThemeID: String = PreviewTheme.enterpriseClean.id {
        didSet { defaults.set(selectedThemeID, forKey: Keys.themeID) }
    }

    @Published var editorFontSize: Double = 13 {
        didSet { defaults.set(editorFontSize, forKey: Keys.editorFontSize) }
    }

    @Published var editorLineWrapping: Bool = true {
        didSet { defaults.set(editorLineWrapping, forKey: Keys.editorLineWrapping) }
    }

    @Published var showLineNumbers: Bool = true {
        didSet { defaults.set(showLineNumbers, forKey: Keys.showLineNumbers) }
    }

    @Published var syntaxHighlighting: Bool = true {
        didSet { defaults.set(syntaxHighlighting, forKey: Keys.syntaxHighlighting) }
    }

    @Published var autosaveEnabled: Bool = false {
        didSet { defaults.set(autosaveEnabled, forKey: Keys.autosaveEnabled) }
    }

    @Published var autosaveIntervalSeconds: Double = 30 {
        didSet { defaults.set(autosaveIntervalSeconds, forKey: Keys.autosaveInterval) }
    }

    @Published var showFrontMatter: Bool = true {
        didSet { defaults.set(showFrontMatter, forKey: Keys.showFrontMatter) }
    }

    @Published var ignoreFrontMatter: Bool = false {
        didSet { defaults.set(ignoreFrontMatter, forKey: Keys.ignoreFrontMatter) }
    }

    @Published var useGlobalPreviewOverrides: Bool = false {
        didSet { defaults.set(useGlobalPreviewOverrides, forKey: Keys.useGlobalPreviewOverrides) }
    }

    @Published var previewFontFamily: String = "-apple-system, BlinkMacSystemFont, \"Segoe UI\", \"Helvetica Neue\", sans-serif" {
        didSet { defaults.set(previewFontFamily, forKey: Keys.previewFontFamily) }
    }

    @Published var previewFontSize: Double = 16 {
        didSet { defaults.set(previewFontSize, forKey: Keys.previewFontSize) }
    }

    @Published var previewLineHeight: Double = 1.55 {
        didSet { defaults.set(previewLineHeight, forKey: Keys.previewLineHeight) }
    }

    @Published var previewParagraphSpacing: Double = 0.9 {
        didSet { defaults.set(previewParagraphSpacing, forKey: Keys.previewParagraphSpacing) }
    }

    @Published var previewPageWidth: Double = 720 {
        didSet { defaults.set(previewPageWidth, forKey: Keys.previewPageWidth) }
    }

    @Published var customBackground: String = "" {
        didSet { defaults.set(customBackground, forKey: Keys.customBackground) }
    }

    @Published var customTextColor: String = "" {
        didSet { defaults.set(customTextColor, forKey: Keys.customTextColor) }
    }

    @Published var customHeadingColor: String = "" {
        didSet { defaults.set(customHeadingColor, forKey: Keys.customHeadingColor) }
    }

    @Published var tableBorderStyle: String = "solid" {
        didSet { defaults.set(tableBorderStyle, forKey: Keys.tableBorderStyle) }
    }

    @Published var codeBlockTheme: String = "auto" {
        didSet { defaults.set(codeBlockTheme, forKey: Keys.codeBlockTheme) }
    }

    @Published var mermaidTheme: String = "neutral" {
        didSet { defaults.set(mermaidTheme, forKey: Keys.mermaidTheme) }
    }

    @Published var useCustomColors: Bool = false {
        didSet { defaults.set(useCustomColors, forKey: Keys.useCustomColors) }
    }

    /// When true (default), reopen the most recent document on cold launch if no file was opened.
    @Published var reopenLastDocument: Bool = true {
        didSet { defaults.set(reopenLastDocument, forKey: Keys.reopenLastDocument) }
    }

    @Published var cleanupRemoveHorizontalRules: Bool = false {
        didSet { defaults.set(cleanupRemoveHorizontalRules, forKey: Keys.cleanupRemoveHorizontalRules) }
    }

    @Published var cleanupNormalizeDashes: Bool = false {
        didSet { defaults.set(cleanupNormalizeDashes, forKey: Keys.cleanupNormalizeDashes) }
    }

    @Published var cleanupStripEmoji: Bool = false {
        didSet { defaults.set(cleanupStripEmoji, forKey: Keys.cleanupStripEmoji) }
    }

    @Published var spellCheckingEnabled: Bool = true {
        didSet { defaults.set(spellCheckingEnabled, forKey: Keys.spellCheckingEnabled) }
    }

    @Published var showOutline: Bool = true {
        didSet { defaults.set(showOutline, forKey: Keys.showOutline) }
    }

    @Published var scrollSyncEnabled: Bool = true {
        didSet { defaults.set(scrollSyncEnabled, forKey: Keys.scrollSyncEnabled) }
    }

    @Published var exportPaperSize: PDFPaperSize = .a4 {
        didSet { defaults.set(exportPaperSize.rawValue, forKey: Keys.exportPaperSize) }
    }

    /// Margin on each edge, in inches.
    @Published var exportMarginInches: Double = 1.0 {
        didSet { defaults.set(exportMarginInches, forKey: Keys.exportMarginInches) }
    }

    @Published var exportIncludeTOC: Bool = false {
        didSet { defaults.set(exportIncludeTOC, forKey: Keys.exportIncludeTOC) }
    }

    /// Editable custom theme (component colors). Saved via `saveCustomTheme()`.
    @Published var customThemeDraft: CustomThemeTokens = .monoDefaults

    @Published private(set) var customThemeJSON: String = "" {
        didSet { defaults.set(customThemeJSON, forKey: Keys.customThemeJSON) }
    }

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let layoutMode = "layoutMode"
        static let themeID = "themeID"
        static let editorFontSize = "editorFontSize"
        static let editorLineWrapping = "editorLineWrapping"
        static let showLineNumbers = "showLineNumbers"
        static let syntaxHighlighting = "syntaxHighlighting"
        static let autosaveEnabled = "autosaveEnabled"
        static let autosaveInterval = "autosaveInterval"
        static let showFrontMatter = "showFrontMatter"
        static let ignoreFrontMatter = "ignoreFrontMatter"
        static let useGlobalPreviewOverrides = "useGlobalPreviewOverrides"
        static let previewFontFamily = "previewFontFamily"
        static let previewFontSize = "previewFontSize"
        static let previewLineHeight = "previewLineHeight"
        static let previewParagraphSpacing = "previewParagraphSpacing"
        static let previewPageWidth = "previewPageWidth"
        static let customBackground = "customBackground"
        static let customTextColor = "customTextColor"
        static let customHeadingColor = "customHeadingColor"
        static let tableBorderStyle = "tableBorderStyle"
        static let codeBlockTheme = "codeBlockTheme"
        static let mermaidTheme = "mermaidTheme"
        static let useCustomColors = "useCustomColors"
        static let customThemeJSON = "customThemeJSON"
        static let reopenLastDocument = "reopenLastDocument"
        static let cleanupRemoveHorizontalRules = "cleanupRemoveHorizontalRules"
        static let cleanupNormalizeDashes = "cleanupNormalizeDashes"
        static let cleanupStripEmoji = "cleanupStripEmoji"
        static let spellCheckingEnabled = "spellCheckingEnabled"
        static let showOutline = "showOutline"
        static let scrollSyncEnabled = "scrollSyncEnabled"
        static let exportPaperSize = "exportPaperSize"
        static let exportMarginInches = "exportMarginInches"
        static let exportIncludeTOC = "exportIncludeTOC"
    }

    private init() {
        loadFromDefaults()
    }

    func reloadFromDefaults() {
        loadFromDefaults()
    }

    private func loadFromDefaults() {
        defaults.synchronize()
        let hadLegacyPreviewSettings = [
            Keys.previewFontFamily, Keys.previewFontSize, Keys.previewLineHeight,
            Keys.previewParagraphSpacing, Keys.previewPageWidth, Keys.tableBorderStyle,
            Keys.codeBlockTheme, Keys.mermaidTheme
        ].contains { defaults.object(forKey: $0) != nil }
        useGlobalPreviewOverrides = Self.globalOverridesDefault(
            storedValue: defaults.object(forKey: Keys.useGlobalPreviewOverrides) as? Bool,
            hasLegacyPreviewSettings: hadLegacyPreviewSettings
        )
        let storedLayout = defaults.string(forKey: Keys.layoutMode) ?? LayoutMode.split.rawValue
        if storedLayout == "HTML" {
            layoutMode = .htmlSource
        } else {
            layoutMode = LayoutMode(rawValue: storedLayout) ?? .split
        }
        selectedThemeID = defaults.string(forKey: Keys.themeID)
            ?? defaults.string(forKey: "selectedThemeID")
            ?? PreviewTheme.enterpriseClean.id
        // Drop legacy duplicate key so captures / scripts writing themeID always win.
        defaults.removeObject(forKey: "selectedThemeID")
        if selectedThemeID == "custom", (defaults.string(forKey: Keys.customThemeJSON) ?? "").isEmpty {
            selectedThemeID = PreviewTheme.enterpriseClean.id
        }
        editorFontSize = defaults.object(forKey: Keys.editorFontSize) as? Double ?? 13
        editorLineWrapping = defaults.object(forKey: Keys.editorLineWrapping) as? Bool ?? true
        showLineNumbers = defaults.object(forKey: Keys.showLineNumbers) as? Bool ?? true
        syntaxHighlighting = defaults.object(forKey: Keys.syntaxHighlighting) as? Bool ?? true
        autosaveEnabled = defaults.object(forKey: Keys.autosaveEnabled) as? Bool ?? false
        autosaveIntervalSeconds = defaults.object(forKey: Keys.autosaveInterval) as? Double ?? 30
        showFrontMatter = defaults.object(forKey: Keys.showFrontMatter) as? Bool ?? true
        ignoreFrontMatter = defaults.object(forKey: Keys.ignoreFrontMatter) as? Bool ?? false
        previewFontFamily = defaults.string(forKey: Keys.previewFontFamily)
            ?? "-apple-system, BlinkMacSystemFont, \"Segoe UI\", \"Helvetica Neue\", sans-serif"
        previewFontSize = defaults.object(forKey: Keys.previewFontSize) as? Double ?? 16
        previewLineHeight = defaults.object(forKey: Keys.previewLineHeight) as? Double ?? 1.55
        previewParagraphSpacing = defaults.object(forKey: Keys.previewParagraphSpacing) as? Double ?? 0.9
        previewPageWidth = defaults.object(forKey: Keys.previewPageWidth) as? Double ?? 720
        customBackground = defaults.string(forKey: Keys.customBackground) ?? ""
        customTextColor = defaults.string(forKey: Keys.customTextColor) ?? ""
        customHeadingColor = defaults.string(forKey: Keys.customHeadingColor) ?? ""
        tableBorderStyle = defaults.string(forKey: Keys.tableBorderStyle) ?? "solid"
        codeBlockTheme = defaults.string(forKey: Keys.codeBlockTheme) ?? "auto"
        mermaidTheme = defaults.string(forKey: Keys.mermaidTheme) ?? "neutral"
        useCustomColors = defaults.object(forKey: Keys.useCustomColors) as? Bool ?? false
        customThemeJSON = defaults.string(forKey: Keys.customThemeJSON) ?? ""
        customThemeDraft = decodeCustomTheme() ?? .monoDefaults
        reopenLastDocument = defaults.object(forKey: Keys.reopenLastDocument) as? Bool ?? true
        cleanupRemoveHorizontalRules = defaults.object(forKey: Keys.cleanupRemoveHorizontalRules) as? Bool ?? false
        cleanupNormalizeDashes = defaults.object(forKey: Keys.cleanupNormalizeDashes) as? Bool ?? false
        cleanupStripEmoji = defaults.object(forKey: Keys.cleanupStripEmoji) as? Bool ?? false
        spellCheckingEnabled = defaults.object(forKey: Keys.spellCheckingEnabled) as? Bool ?? true
        showOutline = defaults.object(forKey: Keys.showOutline) as? Bool ?? true
        scrollSyncEnabled = defaults.object(forKey: Keys.scrollSyncEnabled) as? Bool ?? true
        if let paper = defaults.string(forKey: Keys.exportPaperSize),
           let size = PDFPaperSize(rawValue: paper) {
            exportPaperSize = size
        } else {
            exportPaperSize = .a4
        }
        exportMarginInches = defaults.object(forKey: Keys.exportMarginInches) as? Double ?? 1.0
        exportIncludeTOC = defaults.object(forKey: Keys.exportIncludeTOC) as? Bool ?? false
    }

    var cleanupOptions: AIMarkdownCleanup.Options {
        AIMarkdownCleanup.Options(
            removeHorizontalRules: cleanupRemoveHorizontalRules,
            normalizeDashes: cleanupNormalizeDashes,
            stripEmoji: cleanupStripEmoji
        )
    }

    var previewRenderToken: String {
        [
            selectedThemeID,
            useGlobalPreviewOverrides.description,
            showFrontMatter.description,
            ignoreFrontMatter.description,
            previewFontFamily,
            String(previewFontSize),
            String(previewLineHeight),
            String(previewParagraphSpacing),
            String(previewPageWidth),
            tableBorderStyle,
            codeBlockTheme,
            mermaidTheme,
            useCustomColors.description,
            customBackground,
            customTextColor,
            customHeadingColor,
            customThemeJSON,
            draftToken,
            cleanupRemoveHorizontalRules.description,
            cleanupNormalizeDashes.description,
            cleanupStripEmoji.description
        ].joined(separator: "|")
    }

    private var draftToken: String {
        guard selectedThemeID == "custom" else { return "" }
        return [
            customThemeDraft.stage, customThemeDraft.paper, customThemeDraft.text,
            customThemeDraft.heading, customThemeDraft.link, customThemeDraft.accent,
            customThemeDraft.codeBg, customThemeDraft.theadBg, customThemeDraft.border
        ].joined(separator: ",")
    }

    var autosaveToken: String {
        "\(autosaveEnabled)|\(autosaveIntervalSeconds)"
    }

    func decodeCustomTheme() -> CustomThemeTokens? {
        guard !customThemeJSON.isEmpty,
              let data = customThemeJSON.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(CustomThemeTokens.self, from: data)
    }

    func saveCustomTheme() {
        guard let data = try? JSONEncoder().encode(customThemeDraft),
              let json = String(data: data, encoding: .utf8) else { return }
        customThemeJSON = json
        selectedThemeID = "custom"
        useCustomColors = false
        objectWillChange.send()
    }

    func resetCustomThemeToMono() {
        customThemeDraft = .monoDefaults
        saveCustomTheme()
    }

    func loadDraftFromCurrentBuiltIn() {
        let base = PreviewTheme.builtIn.first { $0.id == selectedThemeID } ?? .light
        customThemeDraft = CustomThemeTokens.from(theme: base)
    }

    func resolvedTheme() -> PreviewTheme {
        var theme: PreviewTheme
        if selectedThemeID == "custom" {
            theme = (decodeCustomTheme() ?? customThemeDraft).asTheme()
            // Live-edit: prefer draft while on Custom so Settings sliders feel instant.
            theme = customThemeDraft.asTheme()
        } else {
            theme = PreviewTheme.builtIn.first { $0.id == selectedThemeID } ?? .light
        }

        if useGlobalPreviewOverrides {
            theme.bodyFont = previewFontFamily
            theme.fontFamily = previewFontFamily
            theme.fontSize = previewFontSize
            theme.lineHeight = previewLineHeight
            theme.paragraphSpacing = previewParagraphSpacing
            theme.pageWidth = previewPageWidth
            theme.tableBorderStyle = tableBorderStyle
            theme.codeBlockTheme = codeBlockTheme
            theme.mermaidTheme = mermaidTheme
        }

        // Legacy 3-field override (still supported).
        if useCustomColors && selectedThemeID != "custom" {
            if !customBackground.isEmpty {
                theme.backgroundColor = customBackground
                theme.paperColor = customBackground
            }
            if !customTextColor.isEmpty { theme.textColor = customTextColor }
            if !customHeadingColor.isEmpty { theme.headingColor = customHeadingColor }
        }
        return theme
    }

    static func globalOverridesDefault(storedValue: Bool?, hasLegacyPreviewSettings: Bool) -> Bool {
        storedValue ?? hasLegacyPreviewSettings
    }
}
