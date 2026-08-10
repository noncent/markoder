import SwiftUI
import AppKit

enum MarkoderSite {
    static let home = URL(string: "https://noncent.github.io/")!
    static let developerName = "Nono (Noncent)"
    static let licenseName = "Markoder Fair Use License"

    static var versionLabel: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "Version \(short) (\(build))"
    }
}

/// Classic About panel shown from Markoder → About Markoder.
struct AboutMarkoderView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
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
                    .frame(width: 72, height: 72)
                    .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                Image(systemName: "doc.richtext.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .padding(.top, 8)

            VStack(spacing: 4) {
                Text("Markoder")
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                Text(MarkoderSite.versionLabel)
                    .foregroundStyle(.secondary)
                Text("Native Markdown studio for macOS")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Divider()
                .padding(.horizontal, 12)

            VStack(spacing: 8) {
                LabeledContent("Developer") {
                    Text(MarkoderSite.developerName)
                        .fontWeight(.medium)
                }
                LabeledContent("Website") {
                    Link("noncent.github.io", destination: MarkoderSite.home)
                }
                LabeledContent("License") {
                    Text(MarkoderSite.licenseName)
                        .fontWeight(.medium)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text("Free to use for personal and brand/company work. Keep author credit. Commercial redistribution requires a license from the author.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                Button("Website") {
                    NSWorkspace.shared.open(MarkoderSite.home)
                }
                Button("OK") {
                    dismissAbout()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .tint(Color(nsColor: NSColor(calibratedRed: 0.06, green: 0.46, blue: 0.43, alpha: 1)))
            }
            .padding(.top, 4)
        }
        .padding(28)
        .frame(width: 420)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func dismissAbout() {
        if let window = NSApp.keyWindow {
            window.close()
        } else {
            dismiss()
        }
    }
}

/// Help panel with getting started, tips, and links.
struct HelpMarkoderView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                helpCard(
                    title: "Getting started",
                    systemImage: "sparkles",
                    points: [
                        "Open or create a .md file, then edit in Split view.",
                        "Switch Studio themes from the toolbar (Boardroom, Paper, Ink, Warm, Deck…).",
                        "Export PDF (paper size & margins in Settings) or themed HTML from File → Export / Export menu.",
                        "Use Edit → Clean AI Markdown… to tidy AI-generated dashes, HRs, and emoji."
                    ]
                )

                helpCard(
                    title: "Preview & export",
                    systemImage: "eye",
                    points: [
                        "Live preview renders tables, code, Mermaid, and KaTeX math offline.",
                        "PDF keeps theme fills (table headers, code chips, zebra rows).",
                        "HTML export is self-contained with the same Studio look.",
                        "Preferences → Preview controls typography, page width, and Mermaid theme."
                    ]
                )

                helpCard(
                    title: "License & commercial use",
                    systemImage: "building.2",
                    points: [
                        "Anyone (including brands/companies) may use Markoder free of charge.",
                        "Keep author credit: Nono (Noncent).",
                        "Do not redistribute, rebrand, or sell Markoder / forks as software without permission.",
                        "For commercial redistribution or white-label rights, contact the author."
                    ]
                )

                VStack(alignment: .leading, spacing: 10) {
                    Text("Links")
                        .font(.headline)
                    Link(destination: MarkoderSite.home) {
                        Label("Developer website — noncent.github.io", systemImage: "safari")
                    }
                    Button {
                        NSWorkspace.shared.open(MarkoderSite.home)
                    } label: {
                        Label("Commercial licensing / contact author", systemImage: "envelope.open")
                    }
                    .buttonStyle(.link)
                }
            }
            .padding(24)
        }
        .frame(minWidth: 480, idealWidth: 520, minHeight: 420, idealHeight: 520)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "questionmark.circle.fill")
                .font(.system(size: 32))
                .foregroundStyle(Color(nsColor: NSColor(calibratedRed: 0.06, green: 0.46, blue: 0.43, alpha: 1)))
            VStack(alignment: .leading, spacing: 4) {
                Text("Markoder Help")
                    .font(.title2.weight(.semibold))
                Text("Tips for editing, preview, export, and licensing.")
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }

    private func helpCard(title: String, systemImage: String, points: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: systemImage)
                .font(.headline)
            ForEach(points, id: \.self) { point in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .foregroundStyle(.secondary)
                    Text(point)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
}

/// Keyboard shortcuts reference.
struct ShortcutsHelpView: View {
    private let rows: [(String, String)] = [
        ("⌘N", "New document"),
        ("⌘O", "Open…"),
        ("⌘S", "Save"),
        ("⇧⌘S", "Save As…"),
        ("⌘F", "Find…"),
        ("⇧⌘P", "Command palette"),
        ("⇧⌘O", "Toggle outline"),
        ("⇧⌘R", "Reload preview"),
        ("⇧⌘K", "Clean Markdown…"),
        ("⇧⌘E", "Export PDF…"),
        ("⌘B / ⌘I", "Bold / Italic"),
        ("⇧⌘L", "Insert link"),
        ("⌥⌘[ / ]", "Fold section / Unfold all"),
        ("⌘,", "Settings…"),
        ("/", "Slash insert (line start)"),
        ("View menu", "Editor · Split · Preview · HTML Source")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Keyboard Shortcuts")
                .font(.title2.weight(.semibold))
            Text("Common Markoder actions")
                .foregroundStyle(.secondary)

            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    HStack {
                        Text(row.0)
                            .font(.body.monospaced())
                            .frame(width: 100, alignment: .leading)
                        Text(row.1)
                        Spacer()
                    }
                    .padding(.vertical, 8)
                    if index < rows.count - 1 {
                        Divider()
                    }
                }
            }
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
        }
        .padding(24)
        .frame(width: 420)
    }
}
