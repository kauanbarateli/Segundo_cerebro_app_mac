import AppKit
import ShellKit
import WebKit

extension MainWindowController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url else { return .cancel }
        let wantsDownload = navigationAction.shouldPerformDownload

        guard let target = navigationAction.targetFrame else {
            // Janela nova: quem decide é `createWebViewWith`. Só o download se resolve aqui.
            guard wantsDownload else { return .allow }
            return apply(decision(for: url, .newWindow, wantsDownload: true), to: url)
        }

        let isMainFrame = target.isMainFrame
        var action = Self.action(for: navigationAction.navigationType)
        if isMainFrame {
            // O WebKit mantém o tipo original ("link") num redirecionamento do servidor;
            // o mesmo WKNavigation voltando aqui é o que o denuncia.
            if let navigation = navigationAction.mainFrameNavigation, navigation === trackedNavigation {
                action = .redirect
            }
            trackedNavigation = navigationAction.mainFrameNavigation
        }

        let decision = decision(for: url, action, frame: isMainFrame ? .main : .subframe, wantsDownload: wantsDownload)
        let result = apply(decision, to: url)

        // Reenvio de formulário (recarregar ou voltar num resultado de POST) vira GET,
        // para nunca duplicar uma gravação.
        if result == .allow, isMainFrame, navigationAction.navigationType == .formResubmitted {
            load(url)
            return .cancel
        }
        if isMainFrame {
            if result == .allow { allowedRequest = navigationAction.request }
            if result == .cancel { retryDidNotLoad() }
        }
        return result
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        guard let url = navigationResponse.response.url else { return .cancel }
        let http = navigationResponse.response as? HTTPURLResponse
        let info = NavigationResponseInfo(
            url: url,
            statusCode: http?.statusCode,
            isMainFrame: navigationResponse.isForMainFrame,
            canShowMIMEType: navigationResponse.canShowMIMEType,
            contentDisposition: http?.value(forHTTPHeaderField: "Content-Disposition")
        )
        switch policy.decide(info) {
        case .allow:
            return .allow
        case .download:
            retryDidNotLoad()
            return .download
        case .serverError(let status):
            AppLog.navigation.error("Erro do servidor \(status, privacy: .public): \(AppLog.host(url), privacy: .public)")
            showFailure(.serverError(status: status), retry: retryTarget(failing: url))
            return .cancel
        case .deny:
            AppLog.navigation.notice("Resposta recusada: \(AppLog.host(url), privacy: .public)")
            retryDidNotLoad()
            return .cancel
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isProvisional = true
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        isProvisional = false
        trackedNavigation = nil
        mainDocumentDidCommit()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        mainDocumentDidFinish()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        // Documento já na tela: o que chegou continua visível.
        isProvisional = false
        logFailure(error, stage: "após commit")
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
        isProvisional = false
        trackedNavigation = nil
        let error = error as NSError
        guard let failure = PageFailure(errorDomain: error.domain, code: error.code) else { return }
        logFailure(error, stage: "provisória")
        let failing = error.userInfo[NSURLErrorFailingURLErrorKey] as? URL
        showFailure(failure, retry: retryTarget(failing: failing))
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        AppLog.lifecycle.error("Processo de conteúdo do WebKit encerrado")
        // Sem recarga automática: poderia repetir uma gravação em curso.
        webContentDidTerminate()
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        downloads.adopt(download)
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        downloads.adopt(download)
    }

    // MARK: - Apoio

    func decision(
        for url: URL,
        _ action: NavigationAction,
        frame: NavigationFrame = .main,
        wantsDownload: Bool = false
    ) -> NavigationDecision {
        policy.decide(NavigationRequest(url: url, action: action, frame: frame, wantsDownload: wantsDownload))
    }

    /// Executa o que a decisão pede fora do WebView e diz ao WebKit o que fazer com a navegação.
    private func apply(_ decision: NavigationDecision, to url: URL) -> WKNavigationActionPolicy {
        switch decision {
        case .allowInApp:
            return .allow
        case .download:
            return .download
        case .openInBrowser:
            AppLog.navigation.info("Link externo: \(AppLog.host(url), privacy: .public)")
            openExternally(url)
            return .cancel
        case .browserRoute(let route):
            presentBrowserRoute(route)
            // Primeira carga já caiu numa Rota de navegador: a janela não pode ficar vazia.
            if !hasContent { load(origin.url(path: Self.signInPath)) }
            return .cancel
        case .deny(let reason):
            logDenial(reason, url)
            return .cancel
        }
    }

    func logDenial(_ reason: DenyReason, _ url: URL) {
        AppLog.navigation.notice("Navegação recusada (\(reason.rawValue, privacy: .public)): \(AppLog.host(url), privacy: .public)")
    }

    private func logFailure(_ error: any Error, stage: String) {
        let error = error as NSError
        AppLog.navigation.error("Falha \(stage, privacy: .public): \(error.domain, privacy: .public) \(error.code, privacy: .public)")
    }

    /// Para onde "Tentar de novo" vai. Falha de um envio de formulário volta à página
    /// de onde ele saiu, sem reenviar.
    private func retryTarget(failing: URL?) -> URL? {
        if allowedRequest?.httpMethod?.uppercased() == "POST" { return committedURL }
        return failing ?? allowedRequest?.url ?? committedURL
    }

    private static func action(for type: WKNavigationType) -> NavigationAction {
        switch type {
        case .linkActivated: .userLink
        case .formSubmitted: .formSubmission
        case .formResubmitted, .reload: .reload
        case .backForward: .backForward
        case .other: .redirect
        @unknown default: .redirect
        }
    }
}
