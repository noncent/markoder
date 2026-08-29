import Foundation

protocol ThemeProviding {
    var id: String { get }
    var displayName: String { get }
    func cssVariables() -> String
}

protocol MarkdownTransform {
    func transform(_ markdown: String) -> String
}

enum HTMLExportMode: String {
    case screen
    case pdf
}

/// Controls the document's visual hierarchy independently from its color palette.
enum DocumentStyleProfile: String, Codable {
    case executive
    case quietEditorial
    case technical
    case darkEditorial
    case book
    case presentation
    case accessible
    case minimal
    case journal
    case developer
    case softModern
    case magazine
    case portfolio
}

/// Per-component tokens for the Custom theme (persisted as JSON).
struct CustomThemeTokens: Codable, Equatable {
    var stage: String = "#E7ECF1"
    var paper: String = "#FFFFFF"
    var text: String = "#0F172A"
    var heading: String = "#020617"
    var link: String = "#0F766E"
    var accent: String = "#0F766E"
    var codeBg: String = "#F1F5F9"
    var codeText: String = "#0F172A"
    var border: String = "#CBD5E1"
    var quoteBorder: String = "#B45309"
    var quoteBg: String = "rgba(15,118,110,0.08)"
    var theadBg: String = "#0F172A"
    var theadText: String = "#F8FAFC"
    var displayFont: String = "Iowan Old Style, Palatino, Palatino Linotype, \"Book Antiqua\", Georgia, serif"
    var bodyFont: String = "-apple-system, BlinkMacSystemFont, \"Segoe UI\", \"Helvetica Neue\", Arial, sans-serif"
    var isDark: Bool = false

    /// Defaults aligned with Studio Boardroom.
    static let monoDefaults = CustomThemeTokens()

    func asTheme(id: String = "custom", displayName: String = "Custom") -> PreviewTheme {
        PreviewTheme(
            id: id,
            displayName: displayName,
            backgroundColor: stage,
            textColor: text,
            headingColor: heading,
            linkColor: link,
            codeBackground: codeBg,
            codeTextColor: codeText,
            borderColor: border,
            blockquoteBorder: quoteBorder,
            isDark: isDark,
            accentColor: accent,
            paperColor: paper,
            stageColor: stage,
            theadBackground: theadBg,
            theadTextColor: theadText,
            quoteBackground: quoteBg,
            displayFont: displayFont,
            bodyFont: bodyFont
        )
    }

    static func from(theme: PreviewTheme) -> CustomThemeTokens {
        CustomThemeTokens(
            stage: theme.stageColor.isEmpty ? theme.backgroundColor : theme.stageColor,
            paper: theme.paperColor.isEmpty ? theme.backgroundColor : theme.paperColor,
            text: theme.textColor,
            heading: theme.headingColor,
            link: theme.linkColor,
            accent: theme.accentColor,
            codeBg: theme.codeBackground,
            codeText: theme.codeTextColor,
            border: theme.borderColor,
            quoteBorder: theme.blockquoteBorder,
            quoteBg: theme.quoteBackground,
            theadBg: theme.theadBackground,
            theadText: theme.theadTextColor,
            displayFont: theme.displayFont,
            bodyFont: theme.bodyFont.isEmpty ? theme.fontFamily : theme.bodyFont,
            isDark: theme.isDark
        )
    }
}

/// Editorial HTML document themes — paper on stage, serif display + sans body (Stimulated Editorial).
struct PreviewTheme: Identifiable, Equatable, ThemeProviding {
    let id: String
    let displayName: String
    var backgroundColor: String
    var textColor: String
    var headingColor: String
    var linkColor: String
    var codeBackground: String
    var codeTextColor: String
    var borderColor: String
    var blockquoteBorder: String
    var isDark: Bool

    var accentColor: String = "#0F766E"
    var paperColor: String = "#FFFEFB"
    var stageColor: String = "#E8EEF0"
    var theadBackground: String = "#0F172A"
    var theadTextColor: String = "#F8FAFC"
    var quoteBackground: String = "rgba(15,118,110,0.08)"
    var displayFont: String = "Iowan Old Style, Palatino, Palatino Linotype, \"Book Antiqua\", Georgia, serif"
    var bodyFont: String = "-apple-system, BlinkMacSystemFont, \"Segoe UI\", \"Helvetica Neue\", Arial, sans-serif"

    var fontFamily: String = "-apple-system, BlinkMacSystemFont, \"Segoe UI\", \"Helvetica Neue\", Arial, sans-serif"
    var fontSize: Double = 16
    var lineHeight: Double = 1.6
    var paragraphSpacing: Double = 0.95
    var pageWidth: Double = 720
    var tableBorderStyle: String = "solid"
    var codeBlockTheme: String = "auto"
    var mermaidTheme: String = "neutral"
    var documentStyle: DocumentStyleProfile = .executive

    private static let editorialSerif =
        "Iowan Old Style, Palatino, Palatino Linotype, \"Book Antiqua\", Georgia, \"Times New Roman\", serif"
    private static let editorialSans =
        "-apple-system, BlinkMacSystemFont, \"Segoe UI\", \"Helvetica Neue\", Arial, sans-serif"

    func cssVariables() -> String {
        let zebra = isDark ? "rgba(255,255,255,0.04)" : "rgba(24,24,27,0.03)"
        let stage = stageColor.isEmpty ? backgroundColor : stageColor
        let paper = paperColor.isEmpty ? backgroundColor : paperColor
        return """
        :root {
          --stage: \(stage);
          --paper: \(paper);
          --bg: \(stage);
          --text: \(textColor);
          --heading: \(headingColor);
          --link: \(linkColor);
          --accent: \(accentColor);
          --code-bg: \(codeBackground);
          --code-text: \(codeTextColor);
          --border: \(borderColor);
          --quote-border: \(blockquoteBorder);
          --quote-bg: \(quoteBackground);
          --thead-bg: \(theadBackground);
          --thead-text: \(theadTextColor);
          --display-font: \(displayFont);
          --body-font: \(bodyFont.isEmpty ? fontFamily : bodyFont);
          --font-family: \(bodyFont.isEmpty ? fontFamily : bodyFont);
          --font-size: \(fontSize)px;
          --line-height: \(lineHeight);
          --paragraph-spacing: \(paragraphSpacing)em;
          --page-width: \(Int(pageWidth))px;
          --table-border-style: \(tableBorderStyle);
          --zebra: \(zebra);
        }
        """
    }

    var styleToken: String {
        [
            id, backgroundColor, stageColor, paperColor, textColor, headingColor,
            linkColor, accentColor, codeBackground, borderColor, theadBackground,
            tableBorderStyle, String(fontSize), String(lineHeight), String(pageWidth),
            String(paragraphSpacing), displayFont, bodyFont, documentStyle.rawValue
        ].joined(separator: "|")
    }

    /// Screen preview stylesheet — editorial paper page on stage.
    func documentStylesheet() -> String {
        screenStylesheet() + "\n" + sharedElementStyles(forPDF: false)
    }

    /// PDF / print overrides — true A4 multipage (no card chrome).
    func pdfPrintStylesheet() -> String {
        let paper = paperColor.isEmpty ? backgroundColor : paperColor
        // Solid zebra for print (rgba washes out / gets dropped more easily).
        let zebraPrint = isDark ? "#27272A" : "#F4F4F5"
        return screenStylesheet() + "\n" + sharedElementStyles(forPDF: true) + "\n" + """
        /* Force WebKit/print to keep fills (thead, code chips, zebra) like on-screen preview */
        html[data-export="pdf"],
        html[data-export="pdf"] *,
        html[data-export="pdf"] *::before,
        html[data-export="pdf"] *::after {
          -webkit-print-color-adjust: exact !important;
          print-color-adjust: exact !important;
          color-adjust: exact !important;
        }
        html[data-export="pdf"], html[data-export="pdf"] body {
          background: \(paper) !important;
          padding: 0 !important;
          margin: 0 !important;
          font-size: 11pt !important;
          line-height: 1.45 !important;
        }
        html[data-export="pdf"] article.page,
        html[data-export="pdf"] .page {
          max-width: none !important;
          width: 100% !important;
          margin: 0 !important;
          padding: 0 !important;
          border: none !important;
          border-radius: 0 !important;
          box-shadow: none !important;
          overflow-x: hidden !important;
          background: \(paper) !important;
        }
        html[data-export="pdf"] table {
          width: 100% !important;
          max-width: 100% !important;
          table-layout: fixed !important;
        }
        html[data-export="pdf"] .table-scroll {
          overflow: visible !important;
          border-radius: 0 !important;
        }
        html[data-export="pdf"] .table-scroll table {
          min-width: 0 !important;
          table-layout: fixed !important;
        }
        html[data-export="pdf"] th,
        html[data-export="pdf"] td {
          overflow-wrap: anywhere !important;
          word-break: break-word !important;
        }
        html[data-export="pdf"] thead th {
          background: \(theadBackground) !important;
          color: \(theadTextColor) !important;
        }
        html[data-export="pdf"] tbody tr:nth-child(even) td {
          background: \(zebraPrint) !important;
        }
        html[data-export="pdf"] tbody tr:hover td {
          background: inherit;
        }
        html[data-export="pdf"] tbody tr:nth-child(even):hover td {
          background: \(zebraPrint) !important;
        }
        html[data-export="pdf"] code {
          background: \(codeBackground) !important;
          color: \(codeTextColor) !important;
          border: 1px solid \(borderColor) !important;
        }
        html[data-export="pdf"] pre,
        html[data-export="pdf"] blockquote,
        html[data-export="pdf"] .front-matter,
        html[data-export="pdf"] .mermaid {
          background: \(codeBackground) !important;
          -webkit-print-color-adjust: exact !important;
          print-color-adjust: exact !important;
        }
        @page { size: A4; margin: 25.4mm; }
        @media print {
          *, *::before, *::after {
            -webkit-print-color-adjust: exact !important;
            print-color-adjust: exact !important;
            color-adjust: exact !important;
          }
          html, body {
            background: \(paper) !important;
            padding: 0 !important;
          }
          article.page, .page {
            box-shadow: none !important;
            border: none !important;
            border-radius: 0 !important;
            max-width: none !important;
            padding: 0 !important;
            margin: 0 !important;
            background: \(paper) !important;
          }
          thead th {
            background: \(theadBackground) !important;
            color: \(theadTextColor) !important;
          }
          tbody tr:nth-child(even) td {
            background: \(zebraPrint) !important;
          }
          code {
            background: \(codeBackground) !important;
            color: \(codeTextColor) !important;
          }
        }
        """
    }

    func previewStylesheet() -> String { documentStylesheet() }

    private func screenStylesheet() -> String {
        let stage = stageColor.isEmpty ? backgroundColor : stageColor
        let paper = paperColor.isEmpty ? backgroundColor : paperColor
        let bodyStack = bodyFont.isEmpty ? fontFamily : bodyFont
        return """
        \(cssVariables())
        * { box-sizing: border-box; }
        html, body {
          margin: 0;
          padding: 0;
          min-height: 100%;
          background: \(stage);
          color: \(textColor);
          font-family: \(bodyStack);
          font-size: \(fontSize)px;
          line-height: \(lineHeight);
          -webkit-font-smoothing: antialiased;
          text-rendering: optimizeLegibility;
        }
        body { padding: clamp(16px, 3vw, 34px) clamp(10px, 2vw, 22px) 52px; }
        article.page, .page {
          max-width: \(Int(pageWidth))px;
          margin: 0 auto;
          padding: clamp(1.45rem, 5vw, 3rem) clamp(1.2rem, 5.5vw, 3.25rem) clamp(2rem, 6vw, 3.75rem);
          background: \(paper);
          color: \(textColor);
          border: 1px solid \(borderColor);
          border-radius: 6px;
          box-shadow:
            0 1px 2px rgba(15, 23, 42, 0.04),
            0 16px 40px rgba(15, 23, 42, 0.08);
          overflow-x: hidden; /* keep wide tables inside the page card */
        }
        @media (max-width: 620px) {
          body { padding-left: 0; padding-right: 0; padding-top: 0; }
          article.page, .page {
            border-left: none;
            border-right: none;
            border-radius: 0;
            min-height: 100vh;
          }
        }
        """
    }

    private func sharedElementStyles(forPDF: Bool) -> String {
        let bodyStack = bodyFont.isEmpty ? fontFamily : bodyFont
        let zebra = isDark ? "rgba(255,255,255,0.045)" : "rgba(24,24,27,0.035)"
        let hover = isDark ? "rgba(255,255,255,0.07)" : "rgba(37,99,235,0.06)"
        let codeBorder = isDark ? "rgba(255,255,255,0.1)" : "rgba(24,24,27,0.08)"
        let h1Size = forPDF ? "1.7em" : "2em"
        let h2Size = forPDF ? "1.32em" : "1.42em"
        let radius = forPDF ? "3px" : "6px"

        return """
        h1, h2, h3, h4, h5, h6 {
          color: \(headingColor);
          font-family: \(displayFont);
          font-weight: 650;
          line-height: 1.22;
          margin: 1.6em 0 0.55em;
          letter-spacing: -0.015em;
          orphans: 3;
          widows: 3;
        }
        h1 {
          font-size: \(h1Size);
          margin-top: 0.15em;
          padding-bottom: 0;
          border-bottom: none;
        }
        h1::after {
          content: "";
          display: block;
          width: 3.25rem;
          height: 3px;
          margin-top: 0.55em;
          background: \(accentColor);
          border-radius: 2px;
        }
        h2 {
          font-size: \(h2Size);
          padding-bottom: 0.35em;
          border-bottom: 1px solid \(borderColor);
        }
        h3 { font-size: 1.14em; letter-spacing: -0.01em; font-family: \(bodyStack); font-weight: 700; }
        h4 { font-size: 1.02em; text-transform: uppercase; letter-spacing: 0.05em; font-weight: 650; font-family: \(bodyStack); opacity: 0.92; }
        h5 { font-size: 0.95em; font-family: \(bodyStack); }
        h6 { font-size: 0.85em; letter-spacing: 0.06em; text-transform: uppercase; opacity: 0.75; font-family: \(bodyStack); }
        h1 + p, h2 + p, h3 + p { margin-top: 0; }
        h2:not(:first-child) { margin-top: 2.15em; }
        p {
          margin: 0 0 \(paragraphSpacing)em;
          color: \(textColor);
          max-width: 68ch;
        }
        th p, td p { max-width: none; }
        a {
          color: \(linkColor);
          text-decoration: none;
          border-bottom: 1px solid \(borderColor);
        }
        a:hover { border-bottom-color: \(accentColor); color: \(accentColor); }
        a:focus-visible {
          outline: 3px solid \(accentColor);
          outline-offset: 3px;
          border-radius: 2px;
        }
        strong { font-weight: 700; color: \(headingColor); }
        em { font-style: italic; }
        del, s { text-decoration: line-through; opacity: 0.75; }
        hr {
          border: none;
          height: 1px;
          margin: 2.25em 0;
          background: linear-gradient(90deg, \(accentColor), \(borderColor) 55%, transparent);
        }
        blockquote,
        .callout {
          margin: 1.35em 0;
          padding: 0.85rem 1.1rem 0.85rem 1.15rem;
          border-left: 4px solid \(blockquoteBorder);
          background: \(quoteBackground);
          color: \(textColor);
          border-radius: 0 \(radius) \(radius) 0;
          box-shadow: inset 0 0 0 1px \(codeBorder);
          break-inside: avoid;
        }
        blockquote p:last-child,
        .callout p:last-child { margin-bottom: 0; }
        .callout-title {
          font-family: \(bodyStack);
          font-size: 0.78rem;
          font-weight: 700;
          letter-spacing: 0.08em;
          text-transform: uppercase;
          color: \(accentColor);
          margin: 0 0 0.35rem;
        }
        .callout {
          --callout-color: \(accentColor);
          border-left-color: var(--callout-color);
          background: color-mix(in srgb, var(--callout-color) 9%, \(paperColor));
        }
        .callout-title { color: var(--callout-color); }
        .callout-note { --callout-color: #2563EB; }
        .callout-tip { --callout-color: #059669; }
        .callout-important { --callout-color: #7C3AED; }
        .callout-warning { --callout-color: #D97706; }
        .callout-caution { --callout-color: #DC2626; }
        ul, ol {
          padding-left: 1.35em;
          margin: 0 0 1em;
          color: \(textColor);
        }
        li { margin: 0.32em 0; }
        li > ul, li > ol { margin-top: 0.32em; margin-bottom: 0.45em; }
        li > p { margin-bottom: 0.45em; }
        ul > li::marker { color: \(accentColor); }
        ol > li::marker { color: \(headingColor); font-weight: 600; }
        li > input[type="checkbox"] {
          margin-right: 0.45em;
          vertical-align: middle;
          accent-color: \(accentColor);
        }
        code {
          font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
          font-size: 0.88em;
          background: \(codeBackground);
          color: \(codeTextColor);
          padding: 0.12em 0.35em;
          border-radius: \(radius);
          border: 1px solid \(codeBorder);
        }
        pre {
          position: relative;
          background: \(codeBackground);
          color: \(codeTextColor);
          padding: 0.95rem 1.1rem;
          overflow-x: auto;
          border-radius: \(radius);
          border: 1px solid \(borderColor);
          margin: 1.1em 0 1.35em;
          line-height: 1.45;
          break-inside: avoid;
        }
        pre[data-language] { padding-top: 2.15rem; }
        pre[data-language]::before {
          content: attr(data-language);
          position: absolute;
          top: 0;
          left: 0;
          right: 0;
          padding: 0.38rem 0.8rem;
          border-bottom: 1px solid \(borderColor);
          color: \(accentColor);
          font-family: \(bodyStack);
          font-size: 0.68rem;
          font-weight: 700;
          letter-spacing: 0.08em;
          line-height: 1.2;
          text-transform: uppercase;
        }
        pre code {
          background: transparent;
          border: none;
          padding: 0;
          font-size: 0.86em;
          color: \(codeTextColor);
        }
        .table-scroll {
          width: 100%;
          max-width: 100%;
          margin: 1.25em 0 1.5em;
          overflow-x: auto;
          border: 1px \(tableBorderStyle) \(borderColor);
          border-radius: \(radius);
          -webkit-overflow-scrolling: touch;
          break-inside: auto;
        }
        table {
          border-collapse: collapse;
          width: 100%;
          max-width: 100%;
          min-width: 34rem;
          table-layout: auto;
          margin: 0;
          font-size: \(forPDF ? "0.82em" : "0.92em");
          border: none;
          break-inside: auto;
          display: table;
        }
        thead th {
          background: \(theadBackground);
          color: \(theadTextColor);
          font-weight: 600;
          letter-spacing: 0.02em;
          text-transform: uppercase;
          font-size: 0.78em;
        }
        th, td {
          border: 1px \(tableBorderStyle) \(borderColor);
          padding: \(forPDF ? "0.45em 0.5em" : "0.65em 0.85em");
          text-align: left;
          vertical-align: top;
          color: \(textColor);
          overflow-wrap: anywhere;
          word-break: break-word;
          hyphens: auto;
          min-width: 0;
        }
        th code, td code {
          white-space: pre-wrap;
          word-break: break-word;
          overflow-wrap: anywhere;
        }
        th pre, td pre {
          white-space: pre-wrap;
          word-break: break-word;
          overflow-x: hidden;
          max-width: 100%;
        }
        tbody tr:nth-child(even) td { background: \(zebra); }
        tbody tr:hover td { background: \(hover); }
        figure {
          margin: 1.5em 0 1.8em;
          break-inside: avoid;
        }
        img {
          max-width: 100%;
          height: auto;
          border: 1px solid \(borderColor);
          margin: 0.5em 0 1em;
          display: block;
        }
        figure img { margin: 0 auto; max-height: 34rem; object-fit: contain; }
        figcaption {
          padding: 0.55rem 0.2rem 0;
          color: \(textColor);
          font-size: 0.82em;
          line-height: 1.45;
          opacity: 0.72;
          text-align: center;
        }
        .front-matter {
          background: \(codeBackground);
          border: 1px solid \(borderColor);
          border-left: 3px solid \(accentColor);
          border-radius: \(radius);
          padding: 0.85rem 1.1rem;
          margin-bottom: 1.75rem;
          color: \(textColor);
          break-inside: avoid;
        }
        .front-matter h2 {
          margin: 0 0 0.5rem;
          font-size: 0.7rem;
          font-family: \(bodyStack);
          border: none;
          padding: 0;
          color: \(accentColor);
          letter-spacing: 0.1em;
          text-transform: uppercase;
          font-weight: 700;
        }
        .front-matter table { margin: 0; border: none; }
        .front-matter th, .front-matter td {
          border: none;
          border-bottom: 1px solid \(borderColor);
          padding: 0.35em 0.15em;
          background: transparent !important;
          text-transform: none;
          font-size: 0.92em;
          letter-spacing: 0;
          font-weight: 500;
        }
        .front-matter th { color: \(headingColor); width: 28%; }
        .mermaid {
          white-space: pre-wrap;
          background: \(codeBackground);
          color: \(codeTextColor);
          border: 1px solid \(borderColor);
          border-radius: \(radius);
          padding: 1rem;
          margin: 1.25em 0;
          font-family: ui-monospace, Menlo, Monaco, Consolas, monospace;
          font-size: 12px;
          line-height: 1.45;
        }
        .mermaid svg { max-width: 100%; height: auto; display: block; margin: 0 auto; }
        @media print {
          h1, h2, h3, h4, h5, h6, figure, pre, blockquote, .callout { break-after: avoid; }
          p, li { orphans: 3; widows: 3; }
          .table-scroll { overflow: visible; border-radius: 0; }
          .table-scroll table { min-width: 0; table-layout: fixed; }
        }
        \(profileStylesheet(forPDF: forPDF))
        """
    }

    private func profileStylesheet(forPDF: Bool) -> String {
        guard !forPDF else { return "" }
        switch documentStyle {
        case .executive:
            return "h2 { border-bottom-width: 2px; } thead th { letter-spacing: .075em; }"
        case .quietEditorial:
            return "h1 { text-align: center; } h1::after { margin-left: auto; margin-right: auto; } h2 { border-bottom-style: dotted; }"
        case .technical:
            return "h1, h2 { font-family: var(--body-font); } h2 { border-bottom: none; border-left: 4px solid var(--accent); padding: .15em 0 .15em .65em; }"
        case .darkEditorial:
            return "article.page { box-shadow: 0 20px 55px rgba(0,0,0,.35); } h2 { border-bottom-color: var(--accent); }"
        case .book:
            return "p { max-width: 64ch; } h1 { font-size: 2.25em; } h2 { border-bottom-style: double; }"
        case .presentation:
            return "h1 { font-size: 2.65em; } h2 { font-size: 1.65em; border-bottom-width: 3px; } p { font-size: 1.04em; }"
        case .accessible:
            return "a { text-decoration: underline; border: none; } h1::after { width: 100%; } th, td { border-width: 2px; }"
        case .minimal:
            return "article.page { box-shadow: 0 10px 30px rgba(15,23,42,.045); } h1::after { width: 2rem; height: 2px; } h2 { border-bottom: none; }"
        case .journal:
            return "p { max-width: 62ch; } h1 { font-size: 2.55em; } h2 { font-style: italic; border-bottom-style: double; } blockquote { font-family: var(--display-font); font-size: 1.06em; }"
        case .developer:
            return "h1, h2, h3 { font-family: var(--body-font); } h1::after { width: 100%; height: 1px; } h2 { border-bottom-style: dashed; }"
        case .softModern:
            return "article.page { border-radius: 18px; } h1::after { width: 2.5rem; height: 6px; border-radius: 99px; } h2 { border-bottom: none; } pre, blockquote, .table-scroll { border-radius: 12px; }"
        case .magazine:
            return "h1 { font-family: var(--body-font); font-size: 3em; font-weight: 800; letter-spacing: -.045em; } h1::after { width: 100%; height: 5px; } h2 { text-transform: uppercase; letter-spacing: .055em; border-bottom-width: 3px; }"
        case .portfolio:
            return "article.page { border-radius: 2px; } h1 { font-size: 2.7em; font-weight: 500; } h1::after { width: 1.25rem; height: 8px; } h2 { border: none; padding-left: .75em; box-shadow: inset 3px 0 var(--accent); } img { border-radius: 8px; }"
        }
    }

    // MARK: - Studio document palettes (stable IDs)

    /// Studio Paper — warm off-white paper, ink text, teal accent.
    static let light = PreviewTheme(
        id: "light",
        displayName: "Studio Paper",
        backgroundColor: "#E8EEF0",
        textColor: "#1C1917",
        headingColor: "#0C0A09",
        linkColor: "#0F766E",
        codeBackground: "#F1F5F4",
        codeTextColor: "#1C1917",
        borderColor: "#D6DEE0",
        blockquoteBorder: "#0F766E",
        isDark: false,
        accentColor: "#0F766E",
        paperColor: "#FFFEFB",
        stageColor: "#E8EEF0",
        theadBackground: "#134E4A",
        theadTextColor: "#F0FDFA",
        quoteBackground: "rgba(15,118,110,0.08)",
        displayFont: editorialSerif,
        bodyFont: editorialSans,
        fontSize: 16,
        lineHeight: 1.68,
        paragraphSpacing: 1.0,
        pageWidth: 700,
        mermaidTheme: "neutral",
        documentStyle: .quietEditorial
    )

    /// Studio Boardroom — default professional palette.
    static let enterpriseClean = PreviewTheme(
        id: "enterprise",
        displayName: "Studio Boardroom",
        backgroundColor: "#E7ECF1",
        textColor: "#0F172A",
        headingColor: "#020617",
        linkColor: "#0F766E",
        codeBackground: "#F1F5F9",
        codeTextColor: "#0F172A",
        borderColor: "#CBD5E1",
        blockquoteBorder: "#B45309",
        isDark: false,
        accentColor: "#0F766E",
        paperColor: "#FFFFFF",
        stageColor: "#E7ECF1",
        theadBackground: "#0F172A",
        theadTextColor: "#F8FAFC",
        quoteBackground: "rgba(180,83,9,0.08)",
        displayFont: editorialSerif,
        bodyFont: editorialSans,
        fontSize: 16,
        lineHeight: 1.58,
        paragraphSpacing: 0.95,
        pageWidth: 760,
        mermaidTheme: "neutral",
        documentStyle: .executive
    )

    /// Studio Cool — slate / teal, not Primer.
    static let github = PreviewTheme(
        id: "github",
        displayName: "Studio Cool",
        backgroundColor: "#E8EEF2",
        textColor: "#0F172A",
        headingColor: "#0C1B33",
        linkColor: "#0E7490",
        codeBackground: "#F0F7FA",
        codeTextColor: "#0F172A",
        borderColor: "#C5D4DE",
        blockquoteBorder: "#0E7490",
        isDark: false,
        accentColor: "#0E7490",
        paperColor: "#FBFCFD",
        stageColor: "#E8EEF2",
        theadBackground: "#155E75",
        theadTextColor: "#ECFEFF",
        quoteBackground: "rgba(14,116,144,0.08)",
        displayFont: editorialSerif,
        bodyFont: editorialSans,
        fontSize: 15.5,
        lineHeight: 1.62,
        paragraphSpacing: 0.9,
        pageWidth: 800,
        mermaidTheme: "neutral",
        documentStyle: .technical
    )

    /// Studio Ink — dark editorial.
    static let dark = PreviewTheme(
        id: "dark",
        displayName: "Studio Ink",
        backgroundColor: "#0B1220",
        textColor: "#E2E8F0",
        headingColor: "#F8FAFC",
        linkColor: "#5EEAD4",
        codeBackground: "#111827",
        codeTextColor: "#E2E8F0",
        borderColor: "#1E293B",
        blockquoteBorder: "#2DD4BF",
        isDark: true,
        accentColor: "#2DD4BF",
        paperColor: "#0F172A",
        stageColor: "#0B1220",
        theadBackground: "#2DD4BF",
        theadTextColor: "#042F2E",
        quoteBackground: "rgba(45,212,191,0.1)",
        displayFont: editorialSerif,
        bodyFont: editorialSans,
        fontSize: 16,
        lineHeight: 1.65,
        paragraphSpacing: 1.0,
        pageWidth: 740,
        mermaidTheme: "dark",
        documentStyle: .darkEditorial
    )

    /// Studio Warm — parchment + amber accent.
    static let sepia = PreviewTheme(
        id: "sepia",
        displayName: "Studio Warm",
        backgroundColor: "#EDE6DC",
        textColor: "#1C1917",
        headingColor: "#0C0A09",
        linkColor: "#B45309",
        codeBackground: "#F5EEE4",
        codeTextColor: "#1C1917",
        borderColor: "#D6CBB8",
        blockquoteBorder: "#D97706",
        isDark: false,
        accentColor: "#D97706",
        paperColor: "#FFF8F0",
        stageColor: "#EDE6DC",
        theadBackground: "#78350F",
        theadTextColor: "#FFFBEB",
        quoteBackground: "rgba(217,119,6,0.1)",
        displayFont: editorialSerif,
        bodyFont: editorialSans,
        fontSize: 16.5,
        lineHeight: 1.72,
        paragraphSpacing: 1.05,
        pageWidth: 680,
        mermaidTheme: "neutral",
        documentStyle: .book
    )

    /// Pitch / presentation retuned to Studio structure.
    static let presentation = PreviewTheme(
        id: "presentation",
        displayName: "Studio Deck",
        backgroundColor: "#020617",
        textColor: "#E2E8F0",
        headingColor: "#F8FAFC",
        linkColor: "#5EEAD4",
        codeBackground: "#0F172A",
        codeTextColor: "#E2E8F0",
        borderColor: "#1E293B",
        blockquoteBorder: "#F59E0B",
        isDark: true,
        accentColor: "#F59E0B",
        paperColor: "#0B1220",
        stageColor: "#020617",
        theadBackground: "#F59E0B",
        theadTextColor: "#1C1917",
        quoteBackground: "rgba(245,158,11,0.12)",
        displayFont: editorialSerif,
        bodyFont: editorialSans,
        fontSize: 17,
        lineHeight: 1.55,
        paragraphSpacing: 0.95,
        pageWidth: 820,
        mermaidTheme: "dark",
        documentStyle: .presentation
    )

    static let highContrast = PreviewTheme(
        id: "high-contrast",
        displayName: "High Contrast",
        backgroundColor: "#000000",
        textColor: "#FFFFFF",
        headingColor: "#FFFFFF",
        linkColor: "#FFFFFF",
        codeBackground: "#111111",
        codeTextColor: "#FFFFFF",
        borderColor: "#FFFFFF",
        blockquoteBorder: "#FFFFFF",
        isDark: true,
        accentColor: "#FFFFFF",
        paperColor: "#000000",
        stageColor: "#000000",
        theadBackground: "#FFFFFF",
        theadTextColor: "#000000",
        quoteBackground: "rgba(255,255,255,0.1)",
        displayFont: editorialSerif,
        bodyFont: editorialSans,
        fontSize: 17,
        lineHeight: 1.7,
        paragraphSpacing: 1.1,
        pageWidth: 760,
        mermaidTheme: "dark",
        documentStyle: .accessible
    )

    static let minimalReport = PreviewTheme(
        id: "minimal-report",
        displayName: "Minimal Report",
        backgroundColor: "#EEF1F4",
        textColor: "#26313D",
        headingColor: "#111827",
        linkColor: "#2563EB",
        codeBackground: "#F4F6F8",
        codeTextColor: "#172033",
        borderColor: "#D9DEE5",
        blockquoteBorder: "#2563EB",
        isDark: false,
        accentColor: "#2563EB",
        paperColor: "#FFFFFF",
        stageColor: "#EEF1F4",
        theadBackground: "#E8EDF3",
        theadTextColor: "#111827",
        quoteBackground: "rgba(37,99,235,0.06)",
        displayFont: editorialSans,
        bodyFont: editorialSans,
        fontSize: 15.5,
        lineHeight: 1.62,
        paragraphSpacing: 0.92,
        pageWidth: 780,
        mermaidTheme: "neutral",
        documentStyle: .minimal
    )

    static let journal = PreviewTheme(
        id: "journal",
        displayName: "Journal",
        backgroundColor: "#EAE3DA",
        textColor: "#312A27",
        headingColor: "#381E1E",
        linkColor: "#8F2D3E",
        codeBackground: "#F3ECE4",
        codeTextColor: "#3B2F2F",
        borderColor: "#D5C7B8",
        blockquoteBorder: "#8F2D3E",
        isDark: false,
        accentColor: "#8F2D3E",
        paperColor: "#FFFBF5",
        stageColor: "#EAE3DA",
        theadBackground: "#5C2434",
        theadTextColor: "#FFF8F0",
        quoteBackground: "rgba(143,45,62,0.075)",
        displayFont: editorialSerif,
        bodyFont: editorialSerif,
        fontSize: 17,
        lineHeight: 1.75,
        paragraphSpacing: 1.08,
        pageWidth: 660,
        mermaidTheme: "neutral",
        documentStyle: .journal
    )

    static let carbon = PreviewTheme(
        id: "carbon",
        displayName: "Carbon",
        backgroundColor: "#09090B",
        textColor: "#D4D4D8",
        headingColor: "#FAFAFA",
        linkColor: "#A7F3D0",
        codeBackground: "#111113",
        codeTextColor: "#E4E4E7",
        borderColor: "#303036",
        blockquoteBorder: "#34D399",
        isDark: true,
        accentColor: "#34D399",
        paperColor: "#18181B",
        stageColor: "#09090B",
        theadBackground: "#27272A",
        theadTextColor: "#A7F3D0",
        quoteBackground: "rgba(52,211,153,0.09)",
        displayFont: editorialSans,
        bodyFont: "SFMono-Regular, Menlo, Monaco, Consolas, monospace",
        fontSize: 15,
        lineHeight: 1.68,
        paragraphSpacing: 0.95,
        pageWidth: 820,
        mermaidTheme: "dark",
        documentStyle: .developer
    )

    static let bloom = PreviewTheme(
        id: "bloom",
        displayName: "Bloom",
        backgroundColor: "#F0ECF5",
        textColor: "#3D3645",
        headingColor: "#35294A",
        linkColor: "#7C3AED",
        codeBackground: "#F6F2FA",
        codeTextColor: "#392E46",
        borderColor: "#DDD3E7",
        blockquoteBorder: "#DB2777",
        isDark: false,
        accentColor: "#DB2777",
        paperColor: "#FFFCFF",
        stageColor: "#F0ECF5",
        theadBackground: "#6D28D9",
        theadTextColor: "#FAF5FF",
        quoteBackground: "rgba(219,39,119,0.07)",
        displayFont: editorialSerif,
        bodyFont: editorialSans,
        fontSize: 16,
        lineHeight: 1.66,
        paragraphSpacing: 1.0,
        pageWidth: 730,
        mermaidTheme: "base",
        documentStyle: .softModern
    )

    static let magazine = PreviewTheme(
        id: "magazine",
        displayName: "Magazine",
        backgroundColor: "#E9E6DE",
        textColor: "#252525",
        headingColor: "#111111",
        linkColor: "#D72638",
        codeBackground: "#F1EEE6",
        codeTextColor: "#171717",
        borderColor: "#CFC9BC",
        blockquoteBorder: "#D72638",
        isDark: false,
        accentColor: "#D72638",
        paperColor: "#FFFDF7",
        stageColor: "#E9E6DE",
        theadBackground: "#153CB4",
        theadTextColor: "#FFFFFF",
        quoteBackground: "rgba(21,60,180,0.065)",
        displayFont: editorialSans,
        bodyFont: editorialSans,
        fontSize: 16,
        lineHeight: 1.58,
        paragraphSpacing: 0.95,
        pageWidth: 840,
        mermaidTheme: "base",
        documentStyle: .magazine
    )

    static let portfolio = PreviewTheme(
        id: "portfolio",
        displayName: "Portfolio",
        backgroundColor: "#ECE9E2",
        textColor: "#333238",
        headingColor: "#24212D",
        linkColor: "#5B4BDB",
        codeBackground: "#F4F1EB",
        codeTextColor: "#302C3B",
        borderColor: "#D8D1C6",
        blockquoteBorder: "#5B4BDB",
        isDark: false,
        accentColor: "#F97316",
        paperColor: "#FFFEFA",
        stageColor: "#ECE9E2",
        theadBackground: "#2F2956",
        theadTextColor: "#FFF7ED",
        quoteBackground: "rgba(91,75,219,0.07)",
        displayFont: editorialSerif,
        bodyFont: editorialSans,
        fontSize: 16.5,
        lineHeight: 1.65,
        paragraphSpacing: 1.0,
        pageWidth: 780,
        mermaidTheme: "neutral",
        documentStyle: .portfolio
    )

    static let customPlaceholder = PreviewTheme(
        id: "custom",
        displayName: "Custom",
        backgroundColor: "#E7ECF1",
        textColor: "#0F172A",
        headingColor: "#020617",
        linkColor: "#0F766E",
        codeBackground: "#F1F5F9",
        codeTextColor: "#0F172A",
        borderColor: "#CBD5E1",
        blockquoteBorder: "#B45309",
        isDark: false,
        accentColor: "#0F766E",
        paperColor: "#FFFFFF",
        stageColor: "#E7ECF1",
        theadBackground: "#0F172A",
        theadTextColor: "#F8FAFC",
        quoteBackground: "rgba(15,118,110,0.08)",
        displayFont: editorialSerif,
        bodyFont: editorialSans,
        mermaidTheme: "neutral",
        documentStyle: .executive
    )

    static let builtIn: [PreviewTheme] = [
        .enterpriseClean, .light, .github, .dark, .sepia, .presentation,
        .minimalReport, .journal, .carbon, .bloom, .magazine, .portfolio,
        .highContrast
    ]

    /// Built-ins plus Custom for pickers.
    static var pickerThemes: [PreviewTheme] {
        builtIn + [.customPlaceholder]
    }
}

enum ThemeStore {
    static func theme(id: String) -> PreviewTheme {
        if id == "custom" { return .customPlaceholder }
        return PreviewTheme.builtIn.first { $0.id == id } ?? .enterpriseClean
    }
}
