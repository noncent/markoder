import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var preferences: AppPreferences
    @EnvironmentObject private var recentFiles: RecentFilesStore

    var body: some View {
        TabView {
            generalTab.tabItem { Label("General", systemImage: "gearshape") }
            editorTab.tabItem { Label("Editor", systemImage: "square.and.pencil") }
            previewTab.tabItem { Label("Preview", systemImage: "eye") }
            themesTab.tabItem { Label("Themes", systemImage: "paintpalette") }
            exportTab.tabItem { Label("Export", systemImage: "square.and.arrow.up") }
        }
        .padding(20)
        .frame(minWidth: 560, minHeight: 480)
    }

    private var generalTab: some View {
        Form {
            Toggle(
                "Start with blank document",
                isOn: Binding(
                    get: { !preferences.reopenLastDocument },
                    set: { preferences.reopenLastDocument = !$0 }
                )
            )
            Text("When off (default), Markoder reopens your most recent Markdown file on launch.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Toggle("Autosave", isOn: $preferences.autosaveEnabled)
            if preferences.autosaveEnabled {
                HStack {
                    Text("Interval (seconds)")
                    Slider(value: $preferences.autosaveIntervalSeconds, in: 5...120, step: 5)
                    Text("\(Int(preferences.autosaveIntervalSeconds))")
                        .monospacedDigit()
                        .frame(width: 36, alignment: .trailing)
                }
            }
            Toggle("Show front matter in preview", isOn: $preferences.showFrontMatter)
            Toggle("Ignore front matter when rendering body", isOn: $preferences.ignoreFrontMatter)

            Section("AI Markdown Cleanup (preview & export)") {
                Text("Also use Edit → Clean AI Markdown… to rewrite the open document.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle("Remove horizontal rules (---)", isOn: $preferences.cleanupRemoveHorizontalRules)
                Toggle("Normalize en/em dashes to hyphen", isOn: $preferences.cleanupNormalizeDashes)
                Toggle("Strip emoji / decorative icons", isOn: $preferences.cleanupStripEmoji)
            }

            Section("Recent Files") {
                if recentFiles.items.isEmpty {
                    Text("No recent files")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(recentFiles.items) { item in
                        HStack {
                            Text(item.displayName)
                            Spacer()
                            Button("Open") { recentFiles.open(item) }
                        }
                    }
                    Button("Clear Recents", role: .destructive) {
                        recentFiles.clear()
                    }
                }
            }
        }
    }

    private var editorTab: some View {
        Form {
            HStack {
                Text("Font size")
                Slider(value: $preferences.editorFontSize, in: 11...22, step: 1)
                Text("\(Int(preferences.editorFontSize))")
                    .monospacedDigit()
                    .frame(width: 28, alignment: .trailing)
            }
            Toggle("Line wrapping", isOn: $preferences.editorLineWrapping)
            Toggle("Line numbers", isOn: $preferences.showLineNumbers)
            Toggle("Syntax highlighting", isOn: $preferences.syntaxHighlighting)
        }
    }

    private var previewTab: some View {
        Form {
            TextField("Font family (CSS)", text: $preferences.previewFontFamily)
            HStack {
                Text("Font size")
                Slider(value: $preferences.previewFontSize, in: 12...28, step: 1)
                Text("\(Int(preferences.previewFontSize))pt")
                    .frame(width: 44, alignment: .trailing)
            }
            HStack {
                Text("Line height")
                Slider(value: $preferences.previewLineHeight, in: 1.2...2.2, step: 0.1)
                Text(String(format: "%.1f", preferences.previewLineHeight))
                    .frame(width: 36, alignment: .trailing)
            }
            HStack {
                Text("Paragraph spacing")
                Slider(value: $preferences.previewParagraphSpacing, in: 0.4...2.0, step: 0.1)
                Text(String(format: "%.1f", preferences.previewParagraphSpacing))
                    .frame(width: 36, alignment: .trailing)
            }
            HStack {
                Text("Page width (preview)")
                Slider(value: $preferences.previewPageWidth, in: 560...1100, step: 20)
                Text("\(Int(preferences.previewPageWidth))px")
                    .frame(width: 56, alignment: .trailing)
            }
            Picker("Table border", selection: $preferences.tableBorderStyle) {
                Text("Solid").tag("solid")
                Text("Dashed").tag("dashed")
                Text("Dotted").tag("dotted")
                Text("None").tag("none")
            }
            Picker("Code block theme", selection: $preferences.codeBlockTheme) {
                Text("Auto").tag("auto")
                Text("Light").tag("light")
                Text("Dark").tag("dark")
            }
            Picker("Mermaid theme", selection: $preferences.mermaidTheme) {
                Text("Default").tag("default")
                Text("Dark").tag("dark")
                Text("Forest").tag("forest")
                Text("Neutral").tag("neutral")
                Text("Base").tag("base")
            }
        }
    }

    private var themesTab: some View {
        Form {
            Section("Ready-made") {
                Picker("Theme", selection: $preferences.selectedThemeID) {
                    ForEach(PreviewTheme.pickerThemes) { theme in
                        Text(theme.displayName).tag(theme.id)
                    }
                }
                Text("Studio Boardroom / Paper / Cool use serif headings on a paper page; accents are teal or amber (no purple).")
                    .foregroundStyle(.secondary)
                    .font(.caption)
            }

            Section("Custom theme builder") {
                Text("Set colors for each document component, then Save.")
                    .foregroundStyle(.secondary)
                    .font(.caption)

                Toggle("Dark paper", isOn: $preferences.customThemeDraft.isDark)

                Group {
                    hexField("Stage (behind page)", text: $preferences.customThemeDraft.stage)
                    hexField("Paper (page)", text: $preferences.customThemeDraft.paper)
                    hexField("Paragraph text", text: $preferences.customThemeDraft.text)
                    hexField("Headings", text: $preferences.customThemeDraft.heading)
                    hexField("Links", text: $preferences.customThemeDraft.link)
                    hexField("Accent (lists / HR / marks)", text: $preferences.customThemeDraft.accent)
                    hexField("Border", text: $preferences.customThemeDraft.border)
                    hexField("Code background", text: $preferences.customThemeDraft.codeBg)
                    hexField("Code text", text: $preferences.customThemeDraft.codeText)
                    hexField("Blockquote border", text: $preferences.customThemeDraft.quoteBorder)
                    hexField("Blockquote fill", text: $preferences.customThemeDraft.quoteBg)
                    hexField("Table header bg", text: $preferences.customThemeDraft.theadBg)
                    hexField("Table header text", text: $preferences.customThemeDraft.theadText)
                }

                TextField("Heading font (CSS)", text: $preferences.customThemeDraft.displayFont)
                TextField("Body font (CSS)", text: $preferences.customThemeDraft.bodyFont)

                HStack {
                    Button("Save Custom Theme") {
                        preferences.saveCustomTheme()
                    }
                    .keyboardShortcut(.defaultAction)

                    Button("Load from current built-in") {
                        preferences.loadDraftFromCurrentBuiltIn()
                    }

                    Button("Reset to Studio Boardroom", role: .destructive) {
                        preferences.resetCustomThemeToMono()
                    }
                }

                Text("After Save, toolbar theme becomes Custom and preview updates.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Legacy quick override") {
                Toggle("Override 3 colors on built-in themes", isOn: $preferences.useCustomColors)
                if preferences.useCustomColors {
                    TextField("Background (#hex)", text: $preferences.customBackground)
                    TextField("Text (#hex)", text: $preferences.customTextColor)
                    TextField("Heading (#hex)", text: $preferences.customHeadingColor)
                }
            }
        }
    }

    private var exportTab: some View {
        Form {
            Text("PDF export uses full multipage A4 (210 × 297 mm) with 1 inch (25.4 mm) margins on all sides, and preserves theme backgrounds (table headers, code chips, zebra rows).")
                .foregroundStyle(.secondary)
            Text("Preview can stay screen-fit; PDF flattens the page card and paginates the whole document (content is not cropped to a single slice).")
                .foregroundStyle(.secondary)
            Text("HTML export writes a self-contained file matching the live preview: same stage background, paper card, theme colors, plus inlined highlight / KaTeX / Mermaid so it looks correct in any browser.")
                .foregroundStyle(.secondary)
            Text("Use File → Export or the toolbar export menu while a document is open.")
                .foregroundStyle(.secondary)
        }
    }

    private func hexField(_ title: String, text: Binding<String>) -> some View {
        HStack {
            Text(title)
                .frame(width: 180, alignment: .leading)
            TextField("#hex / rgba()", text: text)
                .textFieldStyle(.roundedBorder)
                .font(.system(.body, design: .monospaced))
        }
    }
}
