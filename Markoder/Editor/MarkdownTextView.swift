import SwiftUI
import AppKit

struct MarkdownTextView: NSViewRepresentable {
    @Binding var text: String
    var fontSize: CGFloat
    var lineWrapping: Bool
    var showLineNumbers: Bool
    var syntaxHighlighting: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        guard let textView = scrollView.documentView as? NSTextView else { return scrollView }

        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.allowsUndo = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.font = .monospacedSystemFont(ofSize: fontSize, weight: .regular)
        textView.textContainerInset = NSSize(width: 8, height: 12)
        textView.string = text
        textView.backgroundColor = NSColor.textBackgroundColor
        textView.textColor = NSColor.textColor
        textView.usesFindBar = true
        textView.isIncrementalSearchingEnabled = true

        context.coordinator.textView = textView
        context.coordinator.lineNumberView = LineNumberRulerView(textView: textView)
        if showLineNumbers {
            scrollView.hasVerticalRuler = true
            scrollView.rulersVisible = true
            scrollView.verticalRulerView = context.coordinator.lineNumberView
        }

        applyWrapping(textView, wrapping: lineWrapping)
        if syntaxHighlighting {
            context.coordinator.applySyntaxHighlight()
        }
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        context.coordinator.parent = self

        if textView.string != text {
            let selected = textView.selectedRanges
            textView.string = text
            textView.selectedRanges = selected
            if syntaxHighlighting {
                context.coordinator.applySyntaxHighlight()
            }
        }

        let font = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        if textView.font != font {
            textView.font = font
        }
        applyWrapping(textView, wrapping: lineWrapping)

        scrollView.hasVerticalRuler = showLineNumbers
        scrollView.rulersVisible = showLineNumbers
        if showLineNumbers {
            scrollView.verticalRulerView = context.coordinator.lineNumberView
            context.coordinator.lineNumberView?.needsDisplay = true
        }
    }

    private func applyWrapping(_ textView: NSTextView, wrapping: Bool) {
        textView.isHorizontallyResizable = !wrapping
        textView.textContainer?.widthTracksTextView = wrapping
        if wrapping {
            if let scroll = textView.enclosingScrollView {
                let width = scroll.contentSize.width
                textView.textContainer?.containerSize = NSSize(width: width, height: CGFloat.greatestFiniteMagnitude)
            }
            textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        } else {
            textView.textContainer?.containerSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: MarkdownTextView
        weak var textView: NSTextView?
        var lineNumberView: LineNumberRulerView?

        init(_ parent: MarkdownTextView) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.text = textView.string
            if parent.syntaxHighlighting {
                applySyntaxHighlight()
            }
            lineNumberView?.needsDisplay = true
        }

        func applySyntaxHighlight() {
            guard let textView else { return }
            let full = NSRange(location: 0, length: (textView.string as NSString).length)
            let selected = textView.selectedRanges
            textView.textStorage?.addAttribute(.foregroundColor, value: NSColor.textColor, range: full)
            textView.textStorage?.addAttribute(.font, value: NSFont.monospacedSystemFont(ofSize: parent.fontSize, weight: .regular), range: full)

            let patterns: [(String, NSColor)] = [
                (#"(?m)^#{1,6}\s.*$"#, NSColor.systemBlue),
                (#"`[^`]+`"#, NSColor.systemPurple),
                (#"\*\*[^*]+\*\*"#, NSColor.systemOrange),
                (#"(?m)^>\s.*"#, NSColor.systemGray),
                (#"\[[^\]]+\]\([^)]+\)"#, NSColor.systemTeal),
                (#"(?m)^```.*$"#, NSColor.systemPink)
            ]

            for (pattern, color) in patterns {
                guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
                regex.enumerateMatches(in: textView.string, options: [], range: full) { match, _, _ in
                    guard let match else { return }
                    textView.textStorage?.addAttribute(.foregroundColor, value: color, range: match.range)
                }
            }
            textView.selectedRanges = selected
        }
    }
}

final class LineNumberRulerView: NSRulerView {
    private weak var textView: NSTextView?

    init(textView: NSTextView) {
        self.textView = textView
        super.init(scrollView: textView.enclosingScrollView, orientation: .verticalRuler)
        clientView = textView
        ruleThickness = 36
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func drawHashMarksAndLabels(in rect: NSRect) {
        guard let textView,
              let layoutManager = textView.layoutManager,
              let textContainer = textView.textContainer else { return }

        let relativePoint = self.convert(NSPoint.zero, from: textView)
        let visibleRect = textView.visibleRect
        let glyphRange = layoutManager.glyphRange(forBoundingRect: visibleRect, in: textContainer)
        var lineNumber = 1
        let text = textView.string as NSString
        text.enumerateSubstrings(in: NSRange(location: 0, length: min(glyphRange.location, text.length)), options: [.byLines, .substringNotRequired]) { _, _, _, _ in
            lineNumber += 1
        }

        var glyphIndex = glyphRange.location
        while glyphIndex < NSMaxRange(glyphRange) {
            var lineRange = NSRange()
            let lineRect = layoutManager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: &lineRange)
            let y = lineRect.minY + relativePoint.y + 2
            let label = "\(lineNumber)" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: 10, weight: .regular),
                .foregroundColor: NSColor.secondaryLabelColor
            ]
            let size = label.size(withAttributes: attrs)
            label.draw(at: NSPoint(x: ruleThickness - size.width - 6, y: y), withAttributes: attrs)
            glyphIndex = NSMaxRange(lineRange)
            lineNumber += 1
        }
    }
}
