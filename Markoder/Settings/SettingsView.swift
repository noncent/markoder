import SwiftUI
import AppKit

// MARK: - Settings root

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettingsPane()
                .tabItem { Label("General", systemImage: "gearshape") }

            EditorSettingsPane()
                .tabItem { Label("Editor", systemImage: "square.and.pencil") }

            PreviewSettingsPane()
                .tabItem { Label("Preview", systemImage: "eye") }

            ThemesSettingsPane()
                .tabItem { Label("Themes", systemImage: "paintpalette") }

            ExportSettingsPane()
                .tabItem { Label("Export", systemImage: "square.and.arrow.up") }

            AboutSettingsPane()
                .tabItem { Label("About", systemImage: "info.circle") }
        }
        .frame(width: 680, height: 560)
    }
}

// MARK: - Shared chrome

private struct SettingsPaneHeader: View {
    let title: String
    let subtitle: String
    let systemImage: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(nsColor: NSColor(calibratedRed: 0.06, green: 0.46, blue: 0.43, alpha: 1)),
                                Color(nsColor: NSColor(calibratedRed: 0.08, green: 0.35, blue: 0.45, alpha: 1))
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 40, height: 40)
                Image(systemName: systemImage)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.title3.weight(.semibold))
                Text(subtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.bottom, 4)
    }
}

private struct SettingsSliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let format: (Double) -> String

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 10) {
                Slider(value: $value, in: range, step: step)
                Text(format(value))
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 48, alignment: .trailing)
            }
            .frame(maxWidth: 320)
        }
    }
}

private struct HexColorField: View {
    let title: String
    @Binding var text: String

    init(_ title: String, text: Binding<String>) {
        self.title = title
        self._text = text
    }

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color(hexString: text) ?? .gray.opacity(0.35))
                    .frame(width: 22, height: 22)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
                    )
                TextField("#hex / rgba()", text: $text)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
                    .frame(maxWidth: 260)
            }
        }
    }
}

private extension Color {
    init?(hexString: String) {
        var s = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let value = UInt32(s, radix: 16) else { return nil }
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - General

private struct GeneralSettingsPane: View {
    @EnvironmentObject private var preferences: AppPreferences
    @EnvironmentObject private var recentFiles: RecentFilesStore

    var body: some View {
        Form {
            SettingsPaneHeader(
                title: "General",
                subtitle: "Launch behaviour, autosave, and recent documents.",
                systemImage: "gearshape.fill"
            )

            Section {
                Toggle(
                    "Start with blank document",
                    isOn: Binding(
                        get: { !preferences.reopenLastDocument },
                        set: { preferences.reopenLastDocument = !$0 }
                    )
                )
                Text("When off, Markoder reopens your most recent Markdown file on launch.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Startup")
            }

            Section {
                Toggle("Autosave", isOn: $preferences.autosaveEnabled)
                if preferences.autosaveEnabled {
                    SettingsSliderRow(
                        title: "Interval",
                        value: $preferences.autosaveIntervalSeconds,
                        range: 5...120,
                        step: 5
                    ) { "\(Int($0)) s" }
                }
            } header: {
                Text("Saving")
            }

            Section {
                Toggle("Show front matter in preview", isOn: $preferences.showFrontMatter)
                Toggle("Ignore front matter when rendering body", isOn: $preferences.ignoreFrontMatter)
            } header: {
                Text("Front matter")
            }

            Section {
                Text("Also available from Edit → Clean AI Markdown… for the open document.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle("Remove horizontal rules (---)", isOn: $preferences.cleanupRemoveHorizontalRules)
                Toggle("Normalize en/em dashes to hyphen", isOn: $preferences.cleanupNormalizeDashes)
                Toggle("Strip emoji / decorative icons", isOn: $preferences.cleanupStripEmoji)
            } header: {
                Text("AI Markdown cleanup")
            } footer: {
                Text("Cleanup applies to preview and export when enabled. Fenced code blocks are left untouched.")
            }

            Section {
                if recentFiles.items.isEmpty {
                    Text("No recent files yet")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(recentFiles.items.prefix(8)) { item in
                        HStack(spacing: 10) {
                            Image(systemName: "doc.text")
                                .foregroundStyle(.secondary)
                            Text(item.displayName)
                                .lineLimit(1)
                            Spacer()
                            Button("Open") { recentFiles.open(item) }
                                .buttonStyle(.borderless)
                        }
                    }
                    Button("Clear Recents", role: .destructive) {
                        recentFiles.clear()
                    }
                }
            } header: {
                Text("Recent files")
            }
        }
        .formStyle(.grouped)
        .padding(8)
    }
}

// MARK: - Editor

private struct EditorSettingsPane: View {
    @EnvironmentObject private var preferences: AppPreferences

    var body: some View {
        Form {
            SettingsPaneHeader(
                title: "Editor",
                subtitle: "Comfort controls for the Markdown source pane.",
                systemImage: "square.and.pencil"
            )

            Section {
                SettingsSliderRow(
                    title: "Font size",
                    value: $preferences.editorFontSize,
                    range: 11...22,
                    step: 1
                ) { "\(Int($0)) pt" }

                Toggle("Line wrapping", isOn: $preferences.editorLineWrapping)
                Toggle("Line numbers", isOn: $preferences.showLineNumbers)
                Toggle("Syntax highlighting", isOn: $preferences.syntaxHighlighting)
                Toggle("Spell checking", isOn: $preferences.spellCheckingEnabled)
            } header: {
                Text("Appearance")
            } footer: {
                Text("Syntax colours follow the system appearance. Spell checking uses the macOS dictionary.")
            }

            Section {
                Toggle("Show document outline", isOn: $preferences.showOutline)
                Toggle("Scroll sync (editor ↔ preview)", isOn: $preferences.scrollSyncEnabled)
            } header: {
                Text("Navigation")
            } footer: {
                Text("Scroll sync is approximate and works best on text-heavy documents.")
            }
        }
        .formStyle(.grouped)
        .padding(8)
    }
}

// MARK: - Preview

private struct PreviewSettingsPane: View {
    @EnvironmentObject private var preferences: AppPreferences

    var body: some View {
        Form {
            SettingsPaneHeader(
                title: "Preview",
                subtitle: "Typography and component styling for the live document.",
                systemImage: "eye.fill"
            )

            Section {
                Toggle("Use global preview overrides", isOn: $preferences.useGlobalPreviewOverrides)
            } footer: {
                Text("Off uses the selected theme's own typography, spacing, width, tables, code, and Mermaid defaults. Existing installations retain their previous overrides.")
            }

            Section {
                LabeledContent("Font family") {
                    TextField("CSS font stack", text: $preferences.previewFontFamily)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 360)
                }
                SettingsSliderRow(
                    title: "Font size",
                    value: $preferences.previewFontSize,
                    range: 12...28,
                    step: 1
                ) { "\(Int($0)) pt" }
                SettingsSliderRow(
                    title: "Line height",
                    value: $preferences.previewLineHeight,
                    range: 1.2...2.2,
                    step: 0.1
                ) { String(format: "%.1f", $0) }
                SettingsSliderRow(
                    title: "Paragraph spacing",
                    value: $preferences.previewParagraphSpacing,
                    range: 0.4...2.0,
                    step: 0.1
                ) { String(format: "%.1f", $0) }
                SettingsSliderRow(
                    title: "Page width",
                    value: $preferences.previewPageWidth,
                    range: 560...1100,
                    step: 20
                ) { "\(Int($0)) px" }
            } header: {
                Text("Typography")
            } footer: {
                Text("Page width shapes the paper card in preview. PDF paper size and margins are configured in Export.")
            }
            .disabled(!preferences.useGlobalPreviewOverrides)

            Section {
                Picker("Table border", selection: $preferences.tableBorderStyle) {
                    Text("Solid").tag("solid")
                    Text("Dashed").tag("dashed")
                    Text("Dotted").tag("dotted")
                    Text("None").tag("none")
                }
                .pickerStyle(.segmented)

                Picker("Code blocks", selection: $preferences.codeBlockTheme) {
                    Text("Auto").tag("auto")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }

                Picker("Mermaid", selection: $preferences.mermaidTheme) {
                    Text("Default").tag("default")
                    Text("Dark").tag("dark")
                    Text("Forest").tag("forest")
                    Text("Neutral").tag("neutral")
                    Text("Base").tag("base")
                }
            } header: {
                Text("Components")
            }
            .disabled(!preferences.useGlobalPreviewOverrides)
        }
        .formStyle(.grouped)
        .padding(8)
    }
}

// MARK: - Themes

private struct ThemesSettingsPane: View {
    @EnvironmentObject private var preferences: AppPreferences
    @State private var themesSubpane = ThemesSubpane.studio

    private enum ThemesSubpane: String, CaseIterable, Identifiable {
        case studio = "Studio"
        case custom = "Custom"
        case legacy = "Overrides"

        var id: String { rawValue }
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                SettingsPaneHeader(
                    title: "Themes",
                    subtitle: "Studio document palettes and a full custom builder.",
                    systemImage: "paintpalette.fill"
                )

                Picker("Pane", selection: $themesSubpane) {
                    ForEach(ThemesSubpane.allCases) { pane in
                        Text(pane.rawValue).tag(pane)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 12)

            Divider()

            Group {
                switch themesSubpane {
                case .studio:
                    studioPane
                case .custom:
                    customPane
                case .legacy:
                    legacyPane
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }

    private var studioPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Choose a Studio theme. Changes apply immediately to the open document.")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 152), spacing: 12)],
                    spacing: 12
                ) {
                    ForEach(PreviewTheme.pickerThemes) { theme in
                        ThemeCard(
                            theme: theme,
                            isSelected: preferences.selectedThemeID == theme.id
                        ) {
                            preferences.selectedThemeID = theme.id
                        }
                    }
                }

                Text("Thirteen built-in themes cover reports, technical docs, editorial writing, dark workspaces, and creative portfolios.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var customPane: some View {
        Form {
            Section {
                Text("Tune every document token, then Save. The toolbar switches to Custom.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle("Dark paper", isOn: $preferences.customThemeDraft.isDark)
            } header: {
                Text("Custom theme builder")
            }

            Section("Surfaces") {
                HexColorField("Stage (behind page)", text: $preferences.customThemeDraft.stage)
                HexColorField("Paper (page)", text: $preferences.customThemeDraft.paper)
                HexColorField("Border", text: $preferences.customThemeDraft.border)
            }

            Section("Type & accent") {
                HexColorField("Paragraph text", text: $preferences.customThemeDraft.text)
                HexColorField("Headings", text: $preferences.customThemeDraft.heading)
                HexColorField("Links", text: $preferences.customThemeDraft.link)
                HexColorField("Accent", text: $preferences.customThemeDraft.accent)
            }

            Section("Code & callouts") {
                HexColorField("Code background", text: $preferences.customThemeDraft.codeBg)
                HexColorField("Code text", text: $preferences.customThemeDraft.codeText)
                HexColorField("Blockquote border", text: $preferences.customThemeDraft.quoteBorder)
                HexColorField("Blockquote fill", text: $preferences.customThemeDraft.quoteBg)
            }

            Section("Tables") {
                HexColorField("Header background", text: $preferences.customThemeDraft.theadBg)
                HexColorField("Header text", text: $preferences.customThemeDraft.theadText)
            }

            Section("Fonts") {
                LabeledContent("Heading font") {
                    TextField("CSS", text: $preferences.customThemeDraft.displayFont)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 320)
                }
                LabeledContent("Body font") {
                    TextField("CSS", text: $preferences.customThemeDraft.bodyFont)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 320)
                }
            }

            Section {
                HStack(spacing: 10) {
                    Button("Save Custom Theme") {
                        preferences.saveCustomTheme()
                    }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                    .tint(Color(nsColor: NSColor(calibratedRed: 0.06, green: 0.46, blue: 0.43, alpha: 1)))

                    Button("Load from current built-in") {
                        preferences.loadDraftFromCurrentBuiltIn()
                    }

                    Button("Reset to Boardroom", role: .destructive) {
                        preferences.resetCustomThemeToMono()
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding(.horizontal, 4)
    }

    private var legacyPane: some View {
        Form {
            Section {
                Toggle("Override 3 colors on built-in themes", isOn: $preferences.useCustomColors)
                if preferences.useCustomColors {
                    HexColorField("Background", text: $preferences.customBackground)
                    HexColorField("Text", text: $preferences.customTextColor)
                    HexColorField("Heading", text: $preferences.customHeadingColor)
                }
            } header: {
                Text("Quick overrides")
            } footer: {
                Text("Prefer the Custom builder for full Studio tokens. These three fields are kept for older workflows.")
            }
        }
        .formStyle(.grouped)
        .padding(.horizontal, 4)
    }
}

private struct ThemeCard: View {
    let theme: PreviewTheme
    let isSelected: Bool
    let action: () -> Void

    private var stage: Color { Color(hexString: theme.stageColor.isEmpty ? theme.backgroundColor : theme.stageColor) ?? .gray }
    private var paper: Color { Color(hexString: theme.paperColor.isEmpty ? theme.backgroundColor : theme.paperColor) ?? .white }
    private var accent: Color { Color(hexString: theme.accentColor) ?? .teal }
    private var heading: Color { Color(hexString: theme.headingColor) ?? .primary }
    private var border: Color { Color(hexString: theme.borderColor) ?? .gray.opacity(0.3) }
    private var tableHead: Color { Color(hexString: theme.theadBackground) ?? accent }
    private var fontDesign: Font.Design {
        switch theme.documentStyle {
        case .quietEditorial, .book, .journal, .portfolio: return .serif
        case .developer: return .monospaced
        case .softModern: return .rounded
        default: return .default
        }
    }
    private var previewCornerRadius: CGFloat {
        theme.documentStyle == .softModern ? 9 : (theme.documentStyle == .portfolio ? 2 : 5)
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(stage)
                        .frame(height: 72)
                    RoundedRectangle(cornerRadius: previewCornerRadius, style: .continuous)
                        .fill(paper)
                        .shadow(color: .black.opacity(theme.isDark ? 0.35 : 0.08), radius: 3, y: 1)
                        .padding(10)
                        .overlay(alignment: .topLeading) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Aa")
                                    .font(.system(size: 13, weight: .bold, design: fontDesign))
                                    .foregroundStyle(heading)
                                Rectangle()
                                    .fill(accent)
                                    .frame(width: theme.documentStyle == .magazine ? 58 : 30, height: theme.documentStyle == .softModern ? 4 : 2)
                                HStack(spacing: 1) {
                                    Rectangle().fill(tableHead).frame(width: 20, height: 7)
                                    Rectangle().fill(tableHead.opacity(0.75)).frame(width: 29, height: 7)
                                }
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(border.opacity(0.75))
                                    .frame(width: 50, height: 5)
                            }
                            .padding(16)
                        }
                }

                HStack(spacing: 6) {
                    Text(theme.displayName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color(nsColor: NSColor(calibratedRed: 0.06, green: 0.46, blue: 0.43, alpha: 1)))
                    }
                }

                HStack(spacing: 4) {
                    swatch(stage)
                    swatch(paper)
                    swatch(accent)
                    swatch(Color(hexString: theme.theadBackground) ?? accent)
                }
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        isSelected
                            ? Color(nsColor: NSColor(calibratedRed: 0.06, green: 0.46, blue: 0.43, alpha: 1))
                            : Color.primary.opacity(0.08),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func swatch(_ color: Color) -> some View {
        Circle()
            .fill(color)
            .frame(width: 10, height: 10)
            .overlay(Circle().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
    }
}

// MARK: - Export

private struct ExportSettingsPane: View {
    @EnvironmentObject private var preferences: AppPreferences

    var body: some View {
        Form {
            SettingsPaneHeader(
                title: "Export",
                subtitle: "How PDF and HTML leave Markoder — matching the live Studio preview.",
                systemImage: "square.and.arrow.up"
            )

            Section {
                Picker("Paper size", selection: $preferences.exportPaperSize) {
                    ForEach(PDFPaperSize.allCases) { size in
                        Text(size.displayName).tag(size)
                    }
                }
                SettingsSliderRow(
                    title: "Margins",
                    value: $preferences.exportMarginInches,
                    range: 0.5...1.5,
                    step: 0.25
                ) { String(format: "%.2g in", $0) }
                Toggle("Include table of contents", isOn: $preferences.exportIncludeTOC)
            } header: {
                Text("PDF & HTML options")
            } footer: {
                Text("Paper size and margins apply to PDF. TOC is injected at the top of exported PDF and HTML when enabled.")
            }

            Section {
                ExportFeatureCard(
                    title: "PDF",
                    systemImage: "doc.richtext",
                    detail: "Multipage PDF using your paper size and margins. Theme fills for table headers, code chips, and zebra rows are preserved."
                )
                ExportFeatureCard(
                    title: "HTML",
                    systemImage: "chevron.left.forwardslash.chevron.right",
                    detail: "Self-contained file matching the live preview: stage, paper card, theme colors, plus inlined highlight.js, KaTeX, and Mermaid."
                )
                ExportFeatureCard(
                    title: "Copy HTML",
                    systemImage: "doc.on.clipboard",
                    detail: "Places the same themed standalone HTML on the clipboard for pasting into other tools."
                )
            } header: {
                Text("Formats")
            } footer: {
                Text("Use File → Export, the Export menu, or the toolbar share control while a document is open. Preview can stay screen-fit; PDF flattens the page card and paginates the whole document.")
            }

            Section {
                LabeledContent("Shortcut") {
                    Text("⇧⌘E")
                        .font(.body.monospaced())
                        .foregroundStyle(.secondary)
                }
                Text("Exports PDF from the frontmost document.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Quick actions")
            }
        }
        .formStyle(.grouped)
        .padding(8)
    }
}

private struct ExportFeatureCard: View {
    let title: String
    let systemImage: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.primary.opacity(0.06))
                    .frame(width: 36, height: 36)
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color(nsColor: NSColor(calibratedRed: 0.06, green: 0.46, blue: 0.43, alpha: 1)))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body.weight(.semibold))
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - About

private struct AboutSettingsPane: View {
    var body: some View {
        Form {
            SettingsPaneHeader(
                title: "About Markoder",
                subtitle: "Native Markdown studio for macOS — by \(MarkoderSite.developerName).",
                systemImage: "info.circle.fill"
            )

            Section {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(nsColor: NSColor(calibratedRed: 0.06, green: 0.46, blue: 0.43, alpha: 1)),
                                        Color(nsColor: NSColor(calibratedRed: 0.08, green: 0.35, blue: 0.45, alpha: 1))
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 56, height: 56)
                        Image(systemName: "doc.richtext.fill")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Markoder")
                            .font(.title2.weight(.semibold))
                        Text(MarkoderSite.versionLabel)
                            .foregroundStyle(.secondary)
                        Text("Paper-on-stage preview · Studio themes · PDF & HTML export")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 4)
            }

            Section {
                LabeledContent("Developer") {
                    Text(MarkoderSite.developerName)
                        .fontWeight(.medium)
                }
                LabeledContent("Website") {
                    Link("noncent.github.io", destination: MarkoderSite.home)
                }
                Button {
                    NSWorkspace.shared.open(MarkoderSite.home)
                } label: {
                    Label("Open website", systemImage: "safari")
                }
            } header: {
                Text("Author")
            } footer: {
                Text("Copyright © \(MarkoderSite.developerName). Please keep author credit visible.")
            }

            Section {
                LabeledContent("License") {
                    Text(MarkoderSite.licenseName)
                        .fontWeight(.medium)
                }

                VStack(alignment: .leading, spacing: 8) {
                    licenseBullet("Free to use for personal and brand/company work — no usage fee or feature bar.")
                    licenseBullet("Keep the author name \(MarkoderSite.developerName) and Markoder identity.")
                    licenseBullet("Source is for your own use and study — not a free commercial-product license.")
                    licenseBullet("Do not redistribute, rebrand, rename, or sell Markoder (or modified forks) as software without permission.")
                    licenseBullet("For commercial redistribution, OEM, or white-label rights, contact the author.")
                }
                .padding(.vertical, 2)

                Link(destination: MarkoderSite.home) {
                    Label("Contact author for commercial licensing", systemImage: "envelope.open")
                }
            } header: {
                Text("License")
            } footer: {
                Text("Full terms are in the LICENSE file shipped with the project. Use is free; commercial redistribution of the app or source requires a separate license.")
            }
        }
        .formStyle(.grouped)
        .padding(8)
    }

    private func licenseBullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Color(nsColor: NSColor(calibratedRed: 0.06, green: 0.46, blue: 0.43, alpha: 1)))
                .font(.body)
            Text(text)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
