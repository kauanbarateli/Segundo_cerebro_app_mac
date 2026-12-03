import Foundation

/// Por que a página não está disponível. A tela nativa é escolhida a partir daqui.
public enum PageFailure: Equatable, Sendable {
    /// Sem internet ou servidor inalcançável.
    case offline
    /// Falha de carregamento que não é falta de rede (certificado, resposta inválida).
    case loadFailed
    case serverError(status: Int)
    case processTerminated

    private static let networkCodes: Set<Int> = [
        NSURLErrorTimedOut, NSURLErrorCannotFindHost, NSURLErrorCannotConnectToHost,
        NSURLErrorNetworkConnectionLost, NSURLErrorDNSLookupFailed, NSURLErrorNotConnectedToInternet,
        NSURLErrorInternationalRoamingOff, NSURLErrorCallIsActive, NSURLErrorDataNotAllowed,
    ]

    /// Classifica o erro de uma carga do documento principal. `nil` quando não há o que mostrar:
    /// navegação cancelada ou interrompida pela própria política (virou download, por exemplo).
    public init?(errorDomain: String, code: Int) {
        switch errorDomain {
        case NSURLErrorDomain:
            if code == NSURLErrorCancelled { return nil }
            self = Self.networkCodes.contains(code) ? .offline : .loadFailed
        case "WebKitErrorDomain":
            // 102: carga interrompida por mudança de política. 204: conteúdo assumido por plug-in de mídia.
            if code == 102 || code == 204 { return nil }
            self = .loadFailed
        default:
            self = .loadFailed
        }
    }
}
