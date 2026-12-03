import WebKit

/// Configuração única do WKWebView.
enum WebViewFactory {
    static func makeWebView(appVersion: String) -> WKWebView {
        let webView = WKWebView(frame: .zero, configuration: makeConfiguration(appVersion: appVersion))
        webView.allowsBackForwardNavigationGestures = true
        // A prévia de link carregaria um destino externo dentro do app, fora da política.
        webView.allowsLinkPreview = false
        #if DEBUG
        webView.isInspectable = true
        #endif
        return webView
    }

    private static func makeConfiguration(appVersion: String) -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        // Persistente: sessão (cookie sc-auth), rascunhos e journals do site (localStorage).
        configuration.websiteDataStore = .default()
        // Informativo; o site não depende dele.
        configuration.applicationNameForUserAgent = "SegundoCerebroMac/\(appVersion)"
        // Janela nova só com gesto da pessoa.
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        // Ponto de extensão (T04): o WKUserScript do Contrato de apresentação entra aqui.
        // Nenhum WKScriptMessageHandler: a página não comanda o app (ADR-0003).
        return configuration
    }
}
