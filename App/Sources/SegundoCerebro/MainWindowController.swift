import AppKit
import ShellKit
import WebKit

/// Janela principal com o site. Esqueleto: o ticket T01 acrescenta delegates de navegação,
/// UI, downloads, estados de erro e Rotas de navegador.
final class MainWindowController: NSWindowController {
    let origin: WebOrigin
    let webView: WKWebView

    init(origin: WebOrigin) {
        self.origin = origin
        let configuration = WKWebViewConfiguration()
        // Persistente: sessão (cookie sc-auth), rascunhos e journals do site (localStorage).
        configuration.websiteDataStore = .default()
        webView = WKWebView(frame: .zero, configuration: configuration)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1280, height: 820),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Segundo Cérebro"
        window.minSize = NSSize(width: 900, height: 600)
        window.contentView = webView
        window.center()
        window.setFrameAutosaveName("MainWindow")
        super.init(window: window)

        webView.load(URLRequest(url: origin.url))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) não é usado") }
}
