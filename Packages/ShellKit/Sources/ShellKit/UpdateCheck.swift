import Foundation

/// Resultado de uma consulta à última Release.
public enum UpdateOutcome: Equatable, Sendable {
    case available(version: AppVersion, page: URL)
    case upToDate
    /// Não há Release publicada que se possa oferecer. Não é erro.
    case noRelease
    case failed(UpdateFailure)
}

public enum UpdateFailure: Equatable, Sendable {
    case network
    case httpStatus(Int)
    case invalidResponse
    case invalidVersion
    /// A Release aponta para fora da página de Releases deste repositório.
    case untrustedPage
}

/// Consulta à API pública de Releases do GitHub (ADR-0002). A requisição não leva nada
/// que identifique a pessoa: só o nome genérico do app e a versão instalada.
public enum UpdateCheck {
    private static let repository = "kauanbarateli/Segundo_cerebro_app_mac"

    public static let latestReleaseURL = URL(string: "https://api.github.com/repos/\(repository)/releases/latest")!
    public static let timeout: TimeInterval = 10

    public static func request(installedVersion: String) -> URLRequest {
        var request = URLRequest(url: latestReleaseURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        request.httpShouldHandleCookies = false
        request.setValue("SegundoCerebroMac/\(installedVersion)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        // Fixo: o padrão do sistema enviaria a lista de idiomas da pessoa.
        request.setValue("pt-BR", forHTTPHeaderField: "Accept-Language")
        return request
    }

    /// Decide o que fazer com a resposta. 404 é o que a API devolve enquanto não há Release.
    public static func evaluate(statusCode: Int, body: Data, installedVersion: String) -> UpdateOutcome {
        if statusCode == 404 { return .noRelease }
        guard statusCode == 200 else { return .failed(.httpStatus(statusCode)) }
        guard let release = try? JSONDecoder().decode(Release.self, from: body) else {
            return .failed(.invalidResponse)
        }
        if release.draft || release.prerelease { return .noRelease }
        guard let published = AppVersion(release.tagName), let installed = AppVersion(installedVersion) else {
            return .failed(.invalidVersion)
        }
        guard published > installed else { return .upToDate }
        guard let page = URL(string: release.htmlURL), isTrustedReleasePage(page) else {
            return .failed(.untrustedPage)
        }
        return .available(version: published, page: page)
    }

    /// Só `https://github.com/<repositório>/releases/…`, sem credenciais, porta, query,
    /// fragmento, caracteres codificados ou segmentos que subam de pasta.
    public static func isTrustedReleasePage(_ url: URL) -> Bool {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: true),
              components.scheme?.lowercased() == "https",
              components.host?.lowercased() == "github.com",
              components.port == nil, components.user == nil, components.password == nil,
              components.query == nil, components.fragment == nil
        else { return false }

        let path = components.percentEncodedPath
        let prefix = "/\(repository)/releases/"
        guard path.hasPrefix(prefix), path.count > prefix.count, !path.contains("%") else { return false }
        return !path.split(separator: "/").contains { $0 == "." || $0 == ".." }
    }

    private struct Release: Decodable {
        let tagName: String
        let htmlURL: String
        let draft: Bool
        let prerelease: Bool

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case htmlURL = "html_url"
            case draft, prerelease
        }
    }
}

/// Quando a checagem automática pode rodar: no máximo uma vez por dia.
public enum UpdateSchedule {
    public static let interval: TimeInterval = 24 * 60 * 60

    public static func isDue(lastCheck: Date?, now: Date) -> Bool {
        guard let lastCheck else { return true }
        let elapsed = now.timeIntervalSince(lastCheck)
        // Registro no futuro (relógio corrigido) não pode suspender a checagem.
        return elapsed < 0 || elapsed >= interval
    }
}
