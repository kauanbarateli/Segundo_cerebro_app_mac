import Foundation

/// A origem que o app carrega como documento principal (CONTEXT.md: Origem canônica).
///
/// Só aceita HTTPS sem caminho, query ou fragmento, ou HTTP em `localhost`/`127.0.0.1`
/// (Origem de desenvolvimento).
public struct WebOrigin: Equatable, Sendable {
    public let scheme: String
    public let host: String
    public let port: Int?

    public static let production = WebOrigin(validating: "https://www.segundocerebroapp.com.br")!

    public init?(validating raw: String) {
        guard let components = URLComponents(string: raw.trimmingCharacters(in: .whitespaces)),
              let scheme = components.scheme?.lowercased(),
              let host = components.host?.lowercased(), !host.isEmpty,
              components.user == nil, components.password == nil,
              components.path.isEmpty || components.path == "/",
              components.query == nil, components.fragment == nil
        else { return nil }

        let isLocal = host == "localhost" || host == "127.0.0.1"
        switch scheme {
        case "https": break
        case "http" where isLocal: break
        default: return nil
        }
        self.scheme = scheme
        self.host = host
        self.port = components.port
    }

    public var isDevelopment: Bool { scheme == "http" }

    public var url: URL { url(path: "/") }

    /// URL de uma rota desta origem. `path` começa com `/` e não leva query.
    public func url(path: String) -> URL {
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.port = port
        components.path = path.hasPrefix("/") ? path : "/" + path
        return components.url!
    }

    /// Verdadeiro quando `url` pertence exatamente a esta origem (esquema, host e porta).
    public func contains(_ url: URL) -> Bool {
        guard let urlScheme = url.scheme?.lowercased(), let urlHost = url.host?.lowercased() else {
            return false
        }
        return urlScheme == scheme && urlHost == host && effectivePort(url.port, urlScheme) == effectivePort(port, scheme)
    }

    private func effectivePort(_ port: Int?, _ scheme: String) -> Int {
        port ?? (scheme == "https" ? 443 : 80)
    }
}
