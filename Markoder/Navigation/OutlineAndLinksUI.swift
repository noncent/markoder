import SwiftUI

struct OutlineSidebar: View {
    let headings: [OutlineHeading]
    let onSelect: (OutlineHeading) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Outline")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            Divider()
            if headings.isEmpty {
                Text("No headings")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(12)
                Spacer()
            } else {
                List(headings) { heading in
                    Button {
                        onSelect(heading)
                    } label: {
                        Text(heading.title)
                            .font(.system(size: 12))
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.leading, CGFloat(max(0, heading.level - 1)) * 10)
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets(top: 2, leading: 6, bottom: 2, trailing: 6))
                }
                .listStyle(.sidebar)
            }
        }
        .frame(minWidth: 160, idealWidth: 200, maxWidth: 260)
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

struct LinkValidationSheet: View {
    let hits: [MarkdownLinkHit]
    let onClose: () -> Void
    let onJump: (MarkdownLinkHit) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(hits.isEmpty ? "No link problems found" : "\(hits.count) link issue(s)")
                    .font(.headline)
                Spacer()
                Button("Done", action: onClose)
                    .keyboardShortcut(.defaultAction)
            }
            .padding()
            Divider()
            if hits.isEmpty {
                Text("Empty targets and missing relative files (checked against the document folder) would appear here. http(s) links are not fetched.")
                    .foregroundStyle(.secondary)
                    .padding()
                Spacer()
            } else {
                List(hits) { hit in
                    Button {
                        onJump(hit)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(hit.isImage ? "Image" : "Link")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(hit.text.isEmpty ? "(no label)" : hit.text)
                                .fontWeight(.medium)
                            Text(hit.url.isEmpty ? "(empty URL)" : hit.url)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(hit.kind == .empty || hit.isBrokenRelative ? Color.orange : Color.secondary)
                            Text("Line \(hit.lineIndex + 1) · \(hit.kind.rawValue)\(hit.isBrokenRelative ? " · missing file" : "")")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(width: 480, height: 360)
    }
}
