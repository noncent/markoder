import Foundation

enum PreviewHTMLBuilder {
    static func build(
        bodyHTML: String,
        theme: PreviewTheme,
        resourceBaseURL: URL?,
        documentBaseURL: URL? = nil,
        exportMode: HTMLExportMode = .screen,
        embedRuntime: Bool = false
    ) -> String {
        let base = resourceBaseURL ?? WebResourceProvider.baseURL
        let processedBody = rewriteRelativeImages(in: bodyHTML, documentBaseURL: documentBaseURL)
        let highlightName: String
        switch theme.codeBlockTheme {
        case "dark": highlightName = "github-dark.min.css"
        case "light": highlightName = "github.min.css"
        default: highlightName = theme.isDark ? "github-dark.min.css" : "github.min.css"
        }

        let highlightCSS = loadText(named: highlightName, from: base) ?? ""
        let katexCSS = loadText(named: "katex.min.css", from: base) ?? ""
        let stage = theme.stageColor.isEmpty ? theme.backgroundColor : theme.stageColor
        let paper = theme.paperColor.isEmpty ? theme.backgroundColor : theme.paperColor
        let mermaidTheme = theme.mermaidTheme
        let body = processedBody.isEmpty ? "<p><em>Empty document</em></p>" : processedBody
        let sheet = exportMode == .pdf ? theme.pdfPrintStylesheet() : theme.documentStylesheet()
        let exportAttr: String
        switch exportMode {
        case .pdf:
            exportAttr = #" data-export="pdf""#
        case .screen where embedRuntime:
            exportAttr = #" data-export="html""#
        default:
            exportAttr = ""
        }
        let bg = exportMode == .pdf ? paper : stage

        let reinforcedCSS: String
        if embedRuntime && exportMode != .pdf {
            reinforcedCSS = """
            html[data-export="html"], html[data-export="html"] body {
              background: \(stage) !important;
              color: \(theme.textColor) !important;
              margin: 0 !important;
              min-height: 100%;
            }
            html[data-export="html"] body {
              min-height: 100% !important;
            }
            html[data-export="html"] article.page,
            html[data-export="html"] .page {
              max-width: \(Int(theme.pageWidth))px !important;
              margin: 0 auto !important;
              background: \(paper) !important;
              color: \(theme.textColor) !important;
              border: 1px solid \(theme.borderColor) !important;
              overflow-x: hidden !important;
            }
            """
        } else {
            reinforcedCSS = ""
        }

        let runtimeScripts: String
        if embedRuntime && exportMode != .pdf {
            runtimeScripts = embeddedRuntimeScripts(from: base, mermaidTheme: mermaidTheme)
        } else {
            runtimeScripts = ""
        }

        return """
        <!DOCTYPE html>
        <html lang="en" data-mermaid-theme="\(mermaidTheme)"\(exportAttr)>
        <head>
          <meta charset="utf-8" />
          <meta name="viewport" content="width=device-width, initial-scale=1" />
          <meta name="color-scheme" content="\(theme.isDark ? "dark" : "light")" />
          <title>Markoder Export</title>
          <style>
          \(katexCSS)
          </style>
          <style>
          \(highlightCSS)
          </style>
          <style>
          \(sheet)
          html, body { background: \(bg) !important; }
          \(reinforcedCSS)
          </style>
        </head>
        <body>
          <article class="page">
            \(body)
          </article>
          \(runtimeScripts)
        </body>
        </html>
        """
    }

    /// Inline BundledWeb scripts + boot so exported HTML matches live preview outside WKWebView.
    private static func embeddedRuntimeScripts(from base: URL?, mermaidTheme: String) -> String {
        let names = ["highlight.min.js", "katex.min.js", "auto-render.min.js", "mermaid.min.js"]
        var parts: [String] = []
        for name in names {
            if let source = loadText(named: name, from: base), !source.isEmpty {
                parts.append("<script>\n\(source)\n</script>")
            }
        }

        let boot = """
        <script>
        (function () {
          try {
            document.querySelectorAll('pre code').forEach(function (el) {
              if (window.hljs) { hljs.highlightElement(el); }
            });
          } catch (e) {}
          try {
            if (window.renderMathInElement) {
              renderMathInElement(document.body, {
                delimiters: [
                  {left: '$$', right: '$$', display: true},
                  {left: '$', right: '$', display: false}
                ],
                throwOnError: false
              });
            }
          } catch (e) {}
          try {
            if (window.mermaid) {
              var theme = document.documentElement.getAttribute('data-mermaid-theme') || '\(mermaidTheme)';
              mermaid.initialize({ startOnLoad: false, theme: theme, securityLevel: 'loose' });
              mermaid.run({ querySelector: '.mermaid' });
            }
          } catch (e) {}
        })();
        </script>
        """
        parts.append(boot)
        return parts.joined(separator: "\n")
    }

    private static func loadText(named name: String, from base: URL?) -> String? {
        guard let base else { return nil }
        let url = base.appendingPathComponent(name)
        return try? String(contentsOf: url, encoding: .utf8)
    }

    private static func rewriteRelativeImages(in html: String, documentBaseURL: URL?) -> String {
        guard let docBase = documentBaseURL else { return html }
        var result = html
        let pattern = #"src="(?!https?:|file:|data:)([^"]+)""#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return html }
        let matches = regex.matches(in: html, options: [], range: NSRange(location: 0, length: (html as NSString).length))
        for match in matches.reversed() {
            guard match.numberOfRanges == 2,
                  let fullRange = Range(match.range, in: result),
                  let pathRange = Range(match.range(at: 1), in: result) else { continue }
            let relative = String(result[pathRange])
            let fileURL = docBase.appendingPathComponent(relative).standardizedFileURL
            let absolute: String
            if let data = try? Data(contentsOf: fileURL), !data.isEmpty {
                absolute = "data:\(imageMIMEType(for: fileURL));base64,\(data.base64EncodedString())"
            } else {
                absolute = fileURL.absoluteString
            }
            result.replaceSubrange(fullRange, with: "src=\"\(absolute)\"")
        }
        return result
    }

    private static func imageMIMEType(for url: URL) -> String {
        switch url.pathExtension.lowercased() {
        case "jpg", "jpeg": return "image/jpeg"
        case "gif": return "image/gif"
        case "webp": return "image/webp"
        case "svg": return "image/svg+xml"
        default: return "image/png"
        }
    }
}
