import Foundation

/// Rota do site que o app não exibe e entrega ao navegador padrão, porque o fluxo
/// depende do mesmo navegador do início ao fim (CONTEXT.md e ADR-0004).
public enum BrowserRoute: String, CaseIterable, Sendable {
    case signUp
    case passwordRecovery
    case googleConnection

    /// Caminho equivalente no site, para abrir no navegador. Nunca leva query nem fragmento:
    /// os originais podem carregar tokens ou o estado de um fluxo preso ao WebView.
    public var browserPath: String {
        switch self {
        case .signUp: "/cadastro"
        case .passwordRecovery: "/recuperar-senha"
        // O fluxo do Google começa de novo na tela do Calendário, já no navegador.
        case .googleConnection: "/calendario"
        }
    }

    public func browserURL(in origin: WebOrigin) -> URL {
        origin.url(path: browserPath)
    }

    /// Rota de navegador correspondente a um caminho da Origem canônica. Compara o primeiro
    /// segmento sem diferenciar maiúsculas: na dúvida, o navegador é o lado seguro.
    public static func matching(path: String) -> BrowserRoute? {
        switch path.split(separator: "/").first?.lowercased() {
        // `/criar-conta` é o caminho que o site liga na tela de entrada e redireciona para `/cadastro`.
        case "cadastro", "criar-conta": .signUp
        case "recuperar-senha": .passwordRecovery
        default: nil
        }
    }

    /// O Google bloqueia OAuth em WebViews: qualquer ida a `accounts.google.com` sai do app.
    public static func isGoogleAccounts(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http",
              let host = url.host?.lowercased()
        else { return false }
        return HostClassification.trimmingTrailingDots(host) == "accounts.google.com"
    }
}
