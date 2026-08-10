import SwiftUI
import AppKit

struct MarkdownTextView: NSViewRepresentable {
    @Binding var text: String
    var fontSize: CGFloat
    var lineWrapping: Bool
    var showLineNumbers: Bool
    var syntaxHighlighting: Bool
    var spellCheckingEnabled: Bool = true
    var jumpUTF16Offset: Int? = nil
    var onJumpConsumed: (() -> Void)? = nil
    var onScrollFractionChanged: ((Double) -> Void)? = nil
    var scrollFractionFromPreview: Double? = nil
    var applyExternalScroll: Bool = false
    var onSlashQuery: ((String?) -> Void)? = nil
    var pendingSnippet: SlashSnippet? = nil
    var onSnippetInserted: (() -> Void)? = nil
    var pendingFormat: MarkdownFormatAction? = nil
    var onFormatApplied: (() -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false

        let textView = MarkoderEditorTextView(frame: .zero)
        textView.minSize = .zero
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.containerSize = NSSize(
            width: scrollView.contentSize.width,
            height: CGFloat.greatestFiniteMagnitude
        )

        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.allowsUndo = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isContinuousSpellCheckingEnabled = spellCheckingEnabled
        textView.isGrammarCheckingEnabled = false
        textView.font = .monospacedSystemFont(ofSize: fontSize, weight: .regular)
        textView.textContainerInset = NSSize(width: 8, height: 12)
        textView.string = text
        textView.backgroundColor = NSColor.textBackgroundColor
        textView.textColor = NSColor.textColor
        textView.usesFindBar = true
        textView.isIncrementalSearchingEnabled = true
        textView.formatHandler = { [weak coordinator = context.coordinator] action in
            coordinator?.handleFormat(action)
        }

        scrollView.documentView = textView
        context.coordinator.textView = textView
        context.coordinator.scrollView = scrollView
        context.coordinator.lineNumberView = LineNumberRulerView(textView: textView)
        if showLineNumbers {
            scrollView.hasVerticalRuler = true
            scrollView.rulersVisible = true
            scrollView.verticalRulerView = context.coordinator.lineNumberView
        }

        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.scrollViewDidScroll(_:)),
            name: NSView.boundsDidChangeNotification,
            object: scrollView.contentView
        )
        scrollView.contentView.postsBoundsChangedNotifications = true

        applyWrapping(textView, wrapping: lineWrapping)
        if syntaxHighlighting {
            context.coordinator.applySyntaxHighlight()
        }
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? MarkoderEditorTextView else { return }
        context.coordinator.parent = self
        context.coordinator.scrollView = scrollView
        textView.formatHandler = { [weak coordinator = context.coordinator] action in
            coordinator?.handleFormat(action)
        }

        if textView.string != text {
            let selected = textView.selectedRanges
            context.coordinator.clearFolds()
            textView.string = text
            textView.selectedRanges = selected
            if syntaxHighlighting {
                context.coordinator.applySyntaxHighlight()
            }
        }

        textView.isContinuousSpellCheckingEnabled = spellCheckingEnabled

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

        if let offset = jumpUTF16Offset {
            context.coordinator.jump(toUTF16Offset: offset)
            DispatchQueue.main.async { onJumpConsumed?() }
        }

        if applyExternalScroll, let fraction = scrollFractionFromPreview {
            context.coordinator.applyScrollFraction(fraction)
        }

        if let snippet = pendingSnippet {
            context.coordinator.insertSnippet(snippet)
            DispatchQueue.main.async { onSnippetInserted?() }
        }

        if let format = pendingFormat {
            context.coordinator.handleFormat(format)
            DispatchQueue.main.async { onFormatApplied?() }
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
        weak var textView: MarkoderEditorTextView?
        weak var scrollView: NSScrollView?
        var lineNumberView: LineNumberRulerView?
        private var suppressScrollReport = false
        private var lastReportedFraction: Double = -1
        private var foldedRanges: [NSRange] = []

        init(_ parent: MarkdownTextView) {
            self.parent = parent
        }

        deinit {
            NotificationCenter.default.removeObserver(self)
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            clearFolds()
            parent.text = textView.string
            if parent.syntaxHighlighting {
                applySyntaxHighlight()
            }
            lineNumberView?.needsDisplay = true
            updateSlashQuery(from: textView)
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            updateSlashQuery(from: textView)
        }

        @objc func scrollViewDidScroll(_ note: Notification) {
            guard !suppressScrollReport else { return }
            guard let scrollView else { return }
            let docHeight = scrollView.documentView?.bounds.height ?? 0
            let visible = scrollView.contentView.bounds.height
            let maxY = max(1, docHeight - visible)
            let fraction = min(1, max(0, Double(scrollView.contentView.bounds.origin.y / maxY)))
            if abs(fraction - lastReportedFraction) < 0.01 { return }
            lastReportedFraction = fraction
            parent.onScrollFractionChanged?(fraction)
        }

        func jump(toUTF16Offset offset: Int) {
            guard let textView else { return }
            let length = (textView.string as NSString).length
            let loc = max(0, min(offset, length))
            let range = NSRange(location: loc, length: 0)
            textView.setSelectedRange(range)
            textView.scrollRangeToVisible(range)
            textView.window?.makeFirstResponder(textView)
        }

        func applyScrollFraction(_ fraction: Double) {
            guard let scrollView else { return }
            let docHeight = scrollView.documentView?.bounds.height ?? 0
            let visible = scrollView.contentView.bounds.height
            let maxY = max(0, docHeight - visible)
            let y = CGFloat(min(1, max(0, fraction))) * maxY
            suppressScrollReport = true
            scrollView.contentView.scroll(to: NSPoint(x: 0, y: y))
            scrollView.reflectScrolledClipView(scrollView.contentView)
            DispatchQueue.main.async { [weak self] in
                self?.suppressScrollReport = false
            }
        }

        func handleFormat(_ action: MarkdownFormatAction) {
            guard let textView else { return }
            switch action {
            case .foldSection:
                toggleFold(at: textView.selectedRange().location)
            case .unfoldAll:
                clearFolds()
            default:
                MarkdownFormatting.apply(action, to: textView)
                parent.text = textView.string
                if parent.syntaxHighlighting {
                    applySyntaxHighlight()
                }
            }
        }

        func toggleFold(at utf16Offset: Int) {
            guard let textView else { return }
            guard let body = MarkdownFormatting.foldableBodyRange(in: textView.string, containingUTF16Offset: utf16Offset) else {
                NSSound.beep()
                return
            }
            if let idx = foldedRanges.firstIndex(where: { NSEqualRanges($0, body) }) {
                foldedRanges.remove(at: idx)
            } else {
                foldedRanges.append(body)
            }
            applyFoldAttributes()
        }

        func clearFolds() {
            guard !foldedRanges.isEmpty else { return }
            foldedRanges.removeAll()
            applyFoldAttributes()
        }

        private func applyFoldAttributes() {
            guard let textView, let layoutManager = textView.layoutManager else { return }
            let fullChar = NSRange(location: 0, length: (textView.string as NSString).length)
            guard fullChar.length > 0 else { return }
            let fullGlyph = layoutManager.glyphRange(forCharacterRange: fullChar, actualCharacterRange: nil)
            if fullGlyph.length > 0 {
                for glyphIndex in fullGlyph.location..<NSMaxRange(fullGlyph) {
                    layoutManager.setNotShownAttribute(false, forGlyphAt: glyphIndex)
                }
            }
            for range in foldedRanges {
                guard range.length > 0, NSMaxRange(range) <= fullChar.length else { continue }
                let glyphRange = layoutManager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
                guard glyphRange.length > 0 else { continue }
                for glyphIndex in glyphRange.location..<NSMaxRange(glyphRange) {
                    layoutManager.setNotShownAttribute(true, forGlyphAt: glyphIndex)
                }
            }
            layoutManager.invalidateLayout(forCharacterRange: fullChar, actualCharacterRange: nil)
            textView.needsDisplay = true
            lineNumberView?.needsDisplay = true
        }

        func insertSnippet(_ snippet: SlashSnippet) {
            guard let textView else { return }
            let selected = textView.selectedRange()
            let ns = textView.string as NSString
            let lineRange = ns.lineRange(for: selected)
            let line = ns.substring(with: lineRange)
            let caretInLine = selected.location - lineRange.location
            let prefix = (line as NSString).substring(to: max(0, caretInLine))
            if let slashIdx = prefix.lastIndex(of: "/") {
                let slashOffsetInLine = prefix.distance(from: prefix.startIndex, to: slashIdx)
                let replaceLocation = lineRange.location + slashOffsetInLine
                let replaceLength = selected.location - replaceLocation
                let replaceRange = NSRange(location: replaceLocation, length: max(0, replaceLength))
                if textView.shouldChangeText(in: replaceRange, replacementString: snippet.insertion) {
                    textView.replaceCharacters(in: replaceRange, with: snippet.insertion)
                    textView.didChangeText()
                    let newLoc = replaceLocation + (snippet.insertion as NSString).length - snippet.cursorBack
                    textView.setSelectedRange(NSRange(location: max(0, newLoc), length: 0))
                    parent.text = textView.string
                    parent.onSlashQuery?(nil)
                }
            }
        }

        private func updateSlashQuery(from textView: NSTextView) {
            let selected = textView.selectedRange()
            guard selected.length == 0 else {
                parent.onSlashQuery?(nil)
                return
            }
            let ns = textView.string as NSString
            let lineRange = ns.lineRange(for: selected)
            let line = ns.substring(with: lineRange)
            let caretInLine = selected.location - lineRange.location
            guard caretInLine >= 0, caretInLine <= (line as NSString).length else {
                parent.onSlashQuery?(nil)
                return
            }
            let prefix = (line as NSString).substring(to: caretInLine)
            if let slashIdx = prefix.lastIndex(of: "/") {
                let before = slashIdx == prefix.startIndex ? "" : String(prefix[..<slashIdx])
                let okBefore = before.isEmpty || before.last?.isWhitespace == true
                let query = String(prefix[prefix.index(after: slashIdx)...])
                if okBefore, !query.contains(" ") {
                    parent.onSlashQuery?(query)
                    return
                }
            }
            parent.onSlashQuery?(nil)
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
            applyFoldAttributes()
        }
    }
}

/// NSTextView with smart paste and Format menu responders.
final class MarkoderEditorTextView: NSTextView {
    var formatHandler: ((MarkdownFormatAction) -> Void)?

    override func paste(_ sender: Any?) {
        let selected = selectedRange()
        let selectedText = (string as NSString).substring(with: selected)
        if let smart = MarkdownFormatting.smartPasteString(from: NSPasteboard.general, selectedText: selectedText) {
            if shouldChangeText(in: selected, replacementString: smart) {
                replaceCharacters(in: selected, with: smart)
                didChangeText()
                setSelectedRange(NSRange(location: selected.location + (smart as NSString).length, length: 0))
            }
            return
        }
        super.paste(sender)
    }

    @objc func markoderBold(_ sender: Any?) { formatHandler?(.bold) }
    @objc func markoderItalic(_ sender: Any?) { formatHandler?(.italic) }
    @objc func markoderInlineCode(_ sender: Any?) { formatHandler?(.code) }
    @objc func markoderLink(_ sender: Any?) { formatHandler?(.link) }
    @objc func markoderBulletList(_ sender: Any?) { formatHandler?(.bulletList) }
    @objc func markoderNumberedList(_ sender: Any?) { formatHandler?(.numberedList) }
    @objc func markoderFoldSection(_ sender: Any?) { formatHandler?(.foldSection) }
    @objc func markoderUnfoldAll(_ sender: Any?) { formatHandler?(.unfoldAll) }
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
