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

    /// Multipage A4 PDF via print pagination (not a single cropped WKPDF rect / tall strip).
    static func exportPDFA4(from webView: WKWebView, suggestedName: String = "document.pdf") {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let printInfo = NSPrintInfo.shared.copy() as! NSPrintInfo
        // A4 in points (72 dpi): 210mm × 297mm; Office-like 1" (25.4mm) gutters.
        printInfo.paperSize = NSSize(width: 595.28, height: 841.89)
        let inch = 72.0
        printInfo.topMargin = inch
        printInfo.bottomMargin = inch
        printInfo.leftMargin = inch
        printInfo.rightMargin = inch
        printInfo.horizontalPagination = .fit
        printInfo.verticalPagination = .automatic
        printInfo.isHorizontallyCentered = true
        printInfo.isVerticallyCentered = false
        printInfo.jobDisposition = .save
        printInfo.dictionary()[NSPrintInfo.AttributeKey.jobSavingURL] = url
        // Keep CSS backgrounds (table headers, code chips, zebra) in the PDF.
        printInfo.dictionary()[NSPrintInfo.AttributeKey(rawValue: "NSPrintBackgrounds")] = true

        let operation = webView.printOperation(with: printInfo)
        operation.showsPrintPanel = false
        operation.showsProgressPanel = false
        // Run on the offscreen webview's window if present; otherwise fabricate one.
        if webView.window == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 794, height: 1123),
                styleMask: [.titled],
                backing: .buffered,
                defer: false
            )
            window.contentView = webView
            window.orderOut(nil)
        }
        guard let window = webView.window else {
            // Fallback: full-document createPDF (may be a tall single page).
            fallbackCreatePDF(from: webView, to: url)
            return
        }
        operation.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
        presentMessage("Saved PDF to\n\(url.path)", style: .informational, title: "Export Complete")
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
