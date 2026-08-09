import SwiftUI
import AppKit

/// Emergency AppKit HTML fallback (limited CSS). Live preview uses WKWebView + full document HTML.
struct NativeHTMLPreview: NSViewRepresentable {
    let html: String
    let theme: PreviewTheme

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 480, height: 600))
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = false
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        scroll.drawsBackground = true

        let textView = NSTextView(frame: scroll.bounds)
        textView.isEditable = false
        textView.isSelectable = true
        textView.drawsBackground = true
        textView.textContainerInset = NSSize(width: 8, height: 12)
        textView.isHorizontallyResizable = false
        textView.isVerticallyResizable = true
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.containerSize = NSSize(
            width: scroll.contentSize.width,
            height: CGFloat.greatestFiniteMagnitude
        )

        scroll.documentView = textView
        context.coordinator.textView = textView
        context.coordinator.apply(html: html, theme: theme, to: textView, scroll: scroll)
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let textView = context.coordinator.textView else { return }
        let width = max(scroll.contentSize.width, 320)
        textView.textContainer?.containerSize = NSSize(
            width: width,
            height: CGFloat.greatestFiniteMagnitude
        )
        context.coordinator.apply(html: html, theme: theme, to: textView, scroll: scroll)
    }

    final class Coordinator {
        weak var textView: NSTextView?
        var lastKey: String = "\u{0}"

        func apply(html: String, theme: PreviewTheme, to textView: NSTextView, scroll: NSScrollView) {
            let key = theme.styleToken + "||" + html
            guard lastKey != key else { return }
            lastKey = key

            let bg = NSColor(hex: theme.backgroundColor) ?? .textBackgroundColor
            scroll.backgroundColor = bg
            textView.backgroundColor = bg

            let source = html.isEmpty
                ? "<p style='opacity:0.65'>Preview will appear here</p>"
                : html

            let bodyContent: String
            if source.localizedCaseInsensitiveContains("<html") {
                // Extract body if present; otherwise use full source as body.
                if let start = source.range(of: "<body", options: .caseInsensitive),
                   let open = source.range(of: ">", range: start.upperBound..<source.endIndex),
                   let end = source.range(of: "</body>", options: .caseInsensitive) {
                    bodyContent = String(source[open.upperBound..<end.lowerBound])
                } else {
                    bodyContent = source
                }
            } else {
                bodyContent = source
            }

            let document = """
            <!DOCTYPE html>
            <html><head><meta charset="utf-8" />
            <style>
            \(theme.previewStylesheet())
            </style>
            </head>
            <body>
            <article class="page">
            \(bodyContent)
            </article>
            </body></html>
            """

            guard let data = document.data(using: .utf8) else { return }
            let options: [NSAttributedString.DocumentReadingOptionKey: Any] = [
                .documentType: NSAttributedString.DocumentType.html,
                .characterEncoding: String.Encoding.utf8.rawValue,
                .textSizeMultiplier: 1.0
            ]
            let paper = NSColor(hex: theme.paperColor.isEmpty ? theme.backgroundColor : theme.paperColor) ?? bg
            if let attributed = try? NSAttributedString(
                data: data,
                options: options,
                documentAttributes: nil
            ) {
                textView.textStorage?.setAttributedString(attributed)
                textView.typingAttributes = [
                    .foregroundColor: NSColor(hex: theme.textColor) ?? .labelColor,
                    .backgroundColor: paper
                ]
                textView.backgroundColor = paper
                scroll.backgroundColor = NSColor(hex: theme.stageColor.isEmpty ? theme.backgroundColor : theme.stageColor) ?? bg
            } else {
                textView.string = "Unable to render preview."
                textView.textColor = NSColor(hex: theme.textColor) ?? .labelColor
            }
        }
    }
}
