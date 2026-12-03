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
        // Nenhum WKScriptMessageHandler: a página não comanda o app (ADR-0003).
        return configuration
    }

    // MARK: - Contrato de apresentação

    /// Troca o script que escreve as marcas em cada novo documento. Só no frame principal e num
    /// mundo de conteúdo próprio, onde o JavaScript da página não interfere.
    static func setPresentationScript(_ source: String, on webView: WKWebView) {
        let controller = webView.configuration.userContentController
        controller.removeAllUserScripts()
        controller.addUserScript(WKUserScript(
            source: source,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true,
            in: .defaultClient
        ))
    }

    /// O macOS não tem API pública para um WKWebView transparente (`underPageBackgroundColor`
    /// só cobre a área além da página). A propriedade é privada do WebKit: se deixar de existir,
    /// o Vidro fica indisponível e a página continua com o fundo dela.
    static func supportsTransparency(_ webView: WKWebView) -> Bool {
        webView.responds(to: NSSelectorFromString("_setDrawsBackground:"))
    }

    static func setDrawsBackground(_ draws: Bool, on webView: WKWebView) {
        guard supportsTransparency(webView) else { return }
        webView.setValue(draws, forKey: "drawsBackground")
    }
}
