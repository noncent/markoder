import SwiftUI
import WebKit
import AppKit

/// Document preview: WKWebView loads full HTML5 page (theme document stylesheet).
/// Mermaid / KaTeX / highlight are injected from BundledWeb.
struct MarkdownPreviewView: NSViewRepresentable {
    let html: String
    let resourceBaseURL: URL?
    var backgroundColor: NSColor = .textBackgroundColor
    var reloadToken: Int = 0
    var scrollFractionFromEditor: Double? = nil
    var applyEditorScroll: Bool = false
    var scrollSyncEnabled: Bool = false
    var onWebViewReady: ((WKWebView) -> Void)?
    var onPreviewError: ((String?) -> Void)?
    var onScrollFractionChanged: ((Double) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: 720))
        container.wantsLayer = true
        container.layer?.backgroundColor = backgroundColor.cgColor

        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        let userController = config.userContentController
        userController.add(context.coordinator, name: "markoderScroll")
        Self.injectBundledScripts(
            into: config,
            resourceBaseURL: resourceBaseURL ?? WebResourceProvider.baseURL
        )
        Self.injectScrollReporter(into: config)

        let webView = WKWebView(frame: container.bounds, configuration: config)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.setValue(true, forKey: "drawsBackground")
        webView.underPageBackgroundColor = backgroundColor
        webView.navigationDelegate = context.coordinator
        #if DEBUG
        if #available(macOS 13.3, *) {
            webView.isInspectable = true
        }
        #endif

        container.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            webView.topAnchor.constraint(equalTo: container.topAnchor),
            webView.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        context.coordinator.webView = webView
        context.coordinator.resourceBaseURL = resourceBaseURL ?? WebResourceProvider.baseURL
        context.coordinator.backgroundColor = backgroundColor
        context.coordinator.onPreviewError = onPreviewError
        context.coordinator.onScrollFractionChanged = onScrollFractionChanged
        context.coordinator.scrollSyncEnabled = scrollSyncEnabled
        context.coordinator.reloadToken = reloadToken
        DispatchQueue.main.async {
            context.coordinator.load(html: html, in: webView, force: true)
        }
        onWebViewReady?(webView)
        return container
    }

    func updateNSView(_ container: NSView, context: Context) {
        container.layer?.backgroundColor = backgroundColor.cgColor
        guard let webView = context.coordinator.webView else { return }
        webView.underPageBackgroundColor = backgroundColor
        context.coordinator.resourceBaseURL = resourceBaseURL ?? WebResourceProvider.baseURL
        context.coordinator.backgroundColor = backgroundColor
        context.coordinator.onWebViewReady = onWebViewReady
        context.coordinator.onPreviewError = onPreviewError
        context.coordinator.onScrollFractionChanged = onScrollFractionChanged
        context.coordinator.scrollSyncEnabled = scrollSyncEnabled
        onWebViewReady?(webView)

        let forceReload = context.coordinator.reloadToken != reloadToken
        context.coordinator.reloadToken = reloadToken

        if webView.bounds.width < 2 || webView.bounds.height < 2 {
            DispatchQueue.main.async {
                context.coordinator.load(html: html, in: webView, force: forceReload)
            }
        } else {
            context.coordinator.load(html: html, in: webView, force: forceReload)
        }

        if applyEditorScroll, let fraction = scrollFractionFromEditor {
            context.coordinator.applyScrollFraction(fraction)
        }
    }

    static func injectScrollReporter(into config: WKWebViewConfiguration) {
        let source = """
        (function(){
          var last = -1;
          var ticking = false;
          function report() {
            ticking = false;
            var max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
            var f = Math.min(1, Math.max(0, window.scrollY / max));
            if (Math.abs(f - last) < 0.01) return;
            last = f;
            try { window.webkit.messageHandlers.markoderScroll.postMessage({ fraction: f }); } catch (e) {}
          }
          window.addEventListener('scroll', function(){
            if (!ticking) { ticking = true; requestAnimationFrame(report); }
          }, { passive: true });
        })();
        """
        config.userContentController.addUserScript(
            WKUserScript(source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        )
    }

    /// Shared by live preview and PDF export for WYSIWYG scripts.
    static func injectBundledScripts(into config: WKWebViewConfiguration, resourceBaseURL: URL?) {
        guard let base = resourceBaseURL else { return }
        let controller = config.userContentController
        let files = ["highlight.min.js", "katex.min.js", "auto-render.min.js"]
        for name in files {
            let url = base.appendingPathComponent(name)
            guard let data = try? Data(contentsOf: url),
                  var source = String(data: data, encoding: .utf8) else {
                NSLog("Markoder: missing script %@", name)
                continue
            }
            source.append("\n")
            controller.addUserScript(
                WKUserScript(source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
            )
        }

        let boot = """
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
        })();
        """
        controller.addUserScript(
            WKUserScript(source: boot, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        )
    }

    static func runMermaid(in webView: WKWebView, resourceBaseURL: URL?) {
        guard let base = resourceBaseURL else { return }
        let mermaidURL = base.appendingPathComponent("mermaid.min.js")
        guard let data = try? Data(contentsOf: mermaidURL),
              let source = String(data: data, encoding: .utf8) else { return }
        webView.evaluateJavaScript(source) { _, _ in
            let run = """
            (function(){
              try {
                if (!window.mermaid) return;
                var theme = document.documentElement.getAttribute('data-mermaid-theme') || 'default';
                mermaid.initialize({ startOnLoad: false, theme: theme, securityLevel: 'loose' });
                mermaid.run({ querySelector: '.mermaid' });
              } catch (e) {}
            })();
            """
            webView.evaluateJavaScript(run, completionHandler: nil)
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var lastHTML: String = "\u{0}"
        var reloadToken: Int = 0
        weak var webView: WKWebView?
        var onWebViewReady: ((WKWebView) -> Void)?
        var onPreviewError: ((String?) -> Void)?
        var onScrollFractionChanged: ((Double) -> Void)?
        var scrollSyncEnabled: Bool = false
        var resourceBaseURL: URL? = WebResourceProvider.baseURL
        var backgroundColor: NSColor = .textBackgroundColor
        private var suppressScrollReport = false

        func applyScrollFraction(_ fraction: Double) {
            guard let webView else { return }
            suppressScrollReport = true
            let js = """
            (function(){
              var max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
              window.scrollTo(0, max * \(fraction));
            })();
            """
            webView.evaluateJavaScript(js) { [weak self] _, _ in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    self?.suppressScrollReport = false
                }
            }
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard scrollSyncEnabled, !suppressScrollReport else { return }
            guard message.name == "markoderScroll" else { return }
            if let body = message.body as? [String: Any], let fraction = body["fraction"] as? Double {
                onScrollFractionChanged?(fraction)
            }
        }

        func load(html: String, in webView: WKWebView, force: Bool = false) {
            guard force || lastHTML != html else { return }
            lastHTML = html
            onPreviewError?(nil)
            let page = html.isEmpty ? Self.placeholder(bg: backgroundColor) : html
            webView.loadHTMLString(page, baseURL: resourceBaseURL)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            onPreviewError?(nil)
            MarkdownPreviewView.runMermaid(in: webView, resourceBaseURL: resourceBaseURL)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            NSLog("Markoder preview provisional failed: %@", error.localizedDescription)
            onPreviewError?(error.localizedDescription)
            webView.loadHTMLString(
                Self.errorPage(message: error.localizedDescription, bg: backgroundColor),
                baseURL: nil
            )
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            NSLog("Markoder preview failed: %@", error.localizedDescription)
            onPreviewError?(error.localizedDescription)
            webView.loadHTMLString(
                Self.errorPage(message: error.localizedDescription, bg: backgroundColor),
                baseURL: nil
            )
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            if navigationAction.navigationType == .linkActivated,
               let scheme = url.scheme?.lowercased(),
               scheme == "http" || scheme == "https" {
                NSWorkspace.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        private static func placeholder(bg: NSColor) -> String {
            let hex = bg.hexString ?? "#E7EEF2"
            return """
            <!DOCTYPE html>
            <html><head><meta charset="utf-8" />
            <style>
              html,body{margin:0;background:\(hex);color:#64748b;font:16px -apple-system,BlinkMacSystemFont,sans-serif}
              .msg{padding:2.5rem;max-width:36rem}
              .card{background:#FFFEFA;border-radius:16px;padding:1.5rem 1.75rem;box-shadow:0 12px 32px rgba(15,23,42,.1)}
            </style></head>
            <body><div class="msg"><div class="card">Your document preview will appear here.</div></div></body></html>
            """
        }

        private static func errorPage(message: String, bg: NSColor) -> String {
            let hex = bg.hexString ?? "#E7EEF2"
            let safe = HTMLEscape.escape(message)
            return """
            <!DOCTYPE html>
            <html><head><meta charset="utf-8" />
            <style>
              html,body{margin:0;background:\(hex);color:#0f172a;font:15px -apple-system,BlinkMacSystemFont,sans-serif}
              .wrap{padding:2.5rem;max-width:40rem}
              .card{background:#FFF7ED;border:1px solid #FDBA74;border-radius:14px;padding:1.25rem 1.5rem}
              h1{font-size:1.1rem;margin:0 0 .5rem;color:#9A3412}
              p{margin:.35rem 0;color:#7C2D12;line-height:1.45}
              .tip{color:#57534E;font-size:.9rem}
            </style></head>
            <body><div class="wrap"><div class="card">
              <h1>Preview could not load</h1>
              <p>\(safe)</p>
              <p class="tip">Try the Reload Preview button in the status bar. If Mermaid, math, or code highlighting is missing, reinstall the app so BundledWeb assets are present.</p>
            </div></div></body></html>
            """
        }
    }
}

private extension NSColor {
    var hexString: String? {
        guard let rgb = usingColorSpace(.sRGB) else { return nil }
        let r = Int(round(rgb.redComponent * 255))
        let g = Int(round(rgb.greenComponent * 255))
        let b = Int(round(rgb.blueComponent * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
