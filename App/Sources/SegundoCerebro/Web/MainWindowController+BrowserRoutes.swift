import AppKit
import ShellKit

/// Rotas de navegador (ADR-0004): detectar, voltar, avisar e entregar ao navegador padrão.
extension MainWindowController {
    static let signInPath = "/entrar"

    /// Observa `webView.url`: o cliente Next troca de rota com `history.pushState`,
    /// sem passar pelo delegate de navegação.
    func urlDidChange() {
        guard !isProvisional, !isLeavingClientRoute, let url = webView.url else { return }
        guard let route = policy.browserRoute(forClientNavigationTo: url) else {
            // Carregando, a URL ainda pode ser a de um pedido que não vai chegar.
            if !webView.isLoading { rememberSitePage(url) }
            return
        }
        isLeavingClientRoute = true
        // Fora do callback de KVO, para não navegar no meio da notificação.
        Task {
            leaveClientRoute()
            isLeavingClientRoute = false
            presentBrowserRoute(route)
        }
    }

    func rememberSitePage(_ url: URL?) {
        guard let url, policy.isTrustedDocument(url),
              policy.browserRoute(forClientNavigationTo: url) == nil
        else { return }
        lastSiteURL = url
    }

    private func leaveClientRoute() {
        // O WebKit tira do histórico a página que fez `pushState` sem gesto recente (um clique
        // com rede lenta, por exemplo): só vale voltar se o item anterior for mesmo ela.
        if let previous = lastSiteURL, webView.backForwardList.backItem?.url == previous {
            webView.goBack()
        } else {
            load(lastSiteURL ?? origin.url(path: Self.signInPath))
        }
    }

    func presentBrowserRoute(_ route: BrowserRoute) {
        guard !isPresentingBrowserRoute, let window = visibleWindow() else { return }
        isPresentingBrowserRoute = true
        AppLog.navigation.info("Rota de navegador: \(route.rawValue, privacy: .public)")

        let text = Self.prompt(for: route)
        let alert = NSAlert()
        alert.messageText = text.title
        alert.informativeText = text.message
        alert.addButton(withTitle: "Abrir no navegador")
        alert.addButton(withTitle: "Cancelar").keyEquivalent = "\u{1b}"

        Task {
            let response = await alert.beginSheetModal(for: window)
            isPresentingBrowserRoute = false
            let accepted = response == .alertFirstButtonReturn
            if accepted {
                openExternally(route.browserURL(in: origin))
            }
            if route == .googleConnection {
                if accepted {
                    reloadOnActivation = true
                } else {
                    // A página ficou esperando um redirecionamento que não virá; recarregar a destrava.
                    reloadPage()
                }
            }
        }
    }

    private static func prompt(for route: BrowserRoute) -> (title: String, message: String) {
        switch route {
        case .signUp:
            ("Crie a conta no navegador",
             "O cadastro precisa começar e terminar no mesmo navegador. Depois de criar a conta, volte ao app e entre.")
        case .passwordRecovery:
            ("Recupere a senha no navegador",
             "O link enviado por e-mail abre no navegador padrão, então a recuperação precisa começar lá. Depois, volte ao app e entre.")
        case .googleConnection:
            ("Conecte o Google no navegador",
             "O Google não permite essa conexão dentro do app. No navegador, entre na sua conta e conecte pelo Calendário. Ao voltar, o app atualiza a página.")
        }
    }
}
