import Foundation
import AppKit
import WebKit
import UniformTypeIdentifiers

@MainActor
enum ExportService {
    @discardableResult
    static func exportHTML(html: String, suggestedName: String = "document.html") -> Bool {
        let missing = WebResourceProvider.missingCriticalAssets()
        if let message = WebResourceProvider.missingAssetsMessage(for: missing) {
            presentMessage(message, style: .critical, title: "Cannot Export HTML")
            return false
        }

        let panel = NSSavePanel()
        panel.allowedContentTypes = [.html]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return false }
        do {
            try html.write(to: url, atomically: true, encoding: .utf8)
            presentMessage("Saved HTML to\n\(url.path)", style: .informational, title: "Export Complete")
            return true
        } catch {
            presentError(error)
            return false
        }
    }

    static func copyHTML(_ html: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(html, forType: .html)
        NSPasteboard.general.setString(html, forType: .string)
        presentMessage("Themed HTML is on the clipboard.", style: .informational, title: "Copied")
    }

    /// Multipage PDF via print pagination (not a single cropped WKPDF rect / tall strip).
    static func exportPDF(
        from webView: WKWebView,
        suggestedName: String = "document.pdf",
        paperSize: PDFPaperSize = .a4,
        marginInches: Double = 1.0
    ) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let printInfo = NSPrintInfo.shared.copy() as! NSPrintInfo
        printInfo.paperSize = paperSize.pointSize
        let margin = max(0.25, min(2.0, marginInches)) * 72.0
        printInfo.topMargin = margin
        printInfo.bottomMargin = margin
        printInfo.leftMargin = margin
        printInfo.rightMargin = margin
        printInfo.horizontalPagination = .fit
        printInfo.verticalPagination = .automatic
        printInfo.isHorizontallyCentered = true
        printInfo.isVerticallyCentered = false
        printInfo.jobDisposition = .save
        printInfo.dictionary()[NSPrintInfo.AttributeKey.jobSavingURL] = url
        printInfo.dictionary()[NSPrintInfo.AttributeKey(rawValue: "NSPrintBackgrounds")] = true

        let operation = webView.printOperation(with: printInfo)
        operation.showsPrintPanel = false
        operation.showsProgressPanel = false
        if webView.window == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: paperSize.pointSize.width, height: paperSize.pointSize.height),
                styleMask: [.titled],
                backing: .buffered,
                defer: false
            )
            window.contentView = webView
            window.orderOut(nil)
        }
        guard let window = webView.window else {
            fallbackCreatePDF(from: webView, to: url)
            return
        }
        operation.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
        presentMessage("Saved PDF to\n\(url.path)", style: .informational, title: "Export Complete")
    }

    /// Back-compat alias.
    static func exportPDFA4(from webView: WKWebView, suggestedName: String = "document.pdf") {
        exportPDF(from: webView, suggestedName: suggestedName, paperSize: .a4, marginInches: 1.0)
    }

    private static func fallbackCreatePDF(from webView: WKWebView, to url: URL) {
        let config = WKPDFConfiguration()
        webView.createPDF(configuration: config) { result in
            switch result {
            case .success(let data):
                do {
                    try data.write(to: url)
                    presentMessage("Saved PDF to\n\(url.path)", style: .informational, title: "Export Complete")
                } catch {
                    presentError(error)
                }
            case .failure(let error):
                presentError(error)
            }
        }
    }

    private static func presentError(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.runModal()
    }

    private static func presentMessage(_ message: String, style: NSAlert.Style, title: String) {
        let alert = NSAlert()
        alert.alertStyle = style
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}
