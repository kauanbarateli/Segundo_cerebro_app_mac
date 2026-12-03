import Foundation

/// Tipo de build. Só o Debug pode usar a Origem de desenvolvimento.
public enum BuildFlavor: CaseIterable, Sendable {
    case debug
    case release
}

/// O que provocou a navegação.
public enum NavigationAction: CaseIterable, Sendable {
    /// Link acionado pela pessoa, na própria janela.
    case userLink
    /// Pedido de janela nova (`target=_blank`, `window.open` com gesto).
    case newWindow
    case formSubmission
    /// Navegação automática: redirecionamento do servidor, script, `meta refresh`
    /// ou carga iniciada pelo próprio app.
    case redirect
    case reload
    case backForward

    var isUserInitiatedLink: Bool { self == .userLink || self == .newWindow }
}

public enum NavigationFrame: CaseIterable, Sendable {
    case main
    case subframe
}

public struct NavigationRequest: Equatable, Sendable {
    public var url: URL
    public var action: NavigationAction
    public var frame: NavigationFrame
    /// A página pediu download (atributo `download` do link).
    public var wantsDownload: Bool

    public init(url: URL, action: NavigationAction, frame: NavigationFrame = .main, wantsDownload: Bool = false) {
        self.url = url
        self.action = action
        self.frame = frame
        self.wantsDownload = wantsDownload
    }
}

public enum NavigationDecision: Equatable, Sendable {
    case allowInApp
    /// Entrega a própria URL ao navegador padrão (ou ao app de e-mail).
    case openInBrowser
    case browserRoute(BrowserRoute)
    case download
    case deny(DenyReason)
}

/// Classe da recusa. É o que vai para o log, nunca a URL.
public enum DenyReason: String, Equatable, Sendable {
    case malformedURL
    case embeddedCredentials
    case unsupportedScheme
    case localDestination
    /// `data:`, `about:` no documento principal ou `blob:` de outra origem.
    case opaqueDocument
    case insecureSubframe
    /// Redirecionamento, script, recarga ou histórico tentando sair da Origem canônica.
    case automaticExternal
    case externalForm
    /// Armazenamento de arquivos e Google não aparecem dentro de subframe.
    case restrictedSubframe
}

/// Decide o destino de cada navegação (ADRs 0001 e 0004). Lógica pura.
public struct NavigationPolicy: Sendable {
    public let origin: WebOrigin
    public let build: BuildFlavor

    /// Páginas de leitura que o site abre em aba nova para não perder o formulário atual.
    private static let readingPages: Set<String> = ["termos-de-servico", "privacidade"]

    public init(origin: WebOrigin, build: BuildFlavor) {
        self.origin = origin
        self.build = build
    }

    public func decide(_ request: NavigationRequest) -> NavigationDecision {
        switch request.url.scheme?.lowercased() {
        case "https", "http":
            decideWeb(request)
        case "mailto":
            request.action.isUserInitiatedLink ? .openInBrowser : .deny(.automaticExternal)
        case "blob":
            decideBlob(request)
        case "about":
            decideAbout(request)
        case "data":
            .deny(.opaqueDocument)
        case nil:
            .deny(.malformedURL)
        default:
            .deny(.unsupportedScheme)
        }
    }

    /// A URL é um documento da Origem canônica que este build pode carregar.
    public func isTrustedDocument(_ url: URL) -> Bool {
        guard origin.contains(url), url.user == nil, url.password == nil else { return false }
        return !(origin.isDevelopment && build == .release)
    }

    /// Para navegações do cliente Next (`history.pushState`), que não passam pelo delegate.
    public func browserRoute(forClientNavigationTo url: URL) -> BrowserRoute? {
        isTrustedDocument(url) ? BrowserRoute.matching(path: url.path) : nil
    }

    /// Fontes das quais o app aceita gravar um arquivo: a Origem canônica, seus blobs e o
    /// armazenamento de arquivos. Vale também para redirecionamentos de um download em curso.
    public func allowsDownload(from url: URL) -> Bool {
        if url.scheme?.lowercased() == "blob" { return blobOwner(url).map(isTrustedDocument) ?? false }
        return isTrustedDocument(url) || HostClassification.isStorageObject(url)
    }

    private func decideWeb(_ request: NavigationRequest) -> NavigationDecision {
        let url = request.url
        guard let host = url.host, !host.isEmpty else { return .deny(.malformedURL) }
        guard url.user == nil, url.password == nil else { return .deny(.embeddedCredentials) }

        if origin.contains(url) {
            guard isTrustedDocument(url) else { return .deny(.localDestination) }
            if request.frame == .subframe { return .allowInApp }
            if let route = BrowserRoute.matching(path: url.path) { return .browserRoute(route) }
            if request.wantsDownload { return .download }
            if request.action == .newWindow, isReadingPage(url) { return .openInBrowser }
            return .allowInApp
        }

        if HostClassification.isLocalOrIPLiteral(host) { return .deny(.localDestination) }

        if request.frame == .subframe {
            // Conteúdo incorporado continua sujeito à CSP do site; o documento principal não muda.
            guard url.scheme?.lowercased() == "https" else { return .deny(.insecureSubframe) }
            if BrowserRoute.isGoogleAccounts(url) || HostClassification.isStorageObject(url) {
                return .deny(.restrictedSubframe)
            }
            return .allowInApp
        }

        if BrowserRoute.isGoogleAccounts(url) { return .browserRoute(.googleConnection) }
        if HostClassification.isStorageObject(url) { return .download }

        switch request.action {
        case .userLink, .newWindow: return .openInBrowser
        case .formSubmission: return .deny(.externalForm)
        case .redirect, .reload, .backForward: return .deny(.automaticExternal)
        }
    }

    private func decideBlob(_ request: NavigationRequest) -> NavigationDecision {
        guard let owner = blobOwner(request.url), isTrustedDocument(owner) else { return .deny(.opaqueDocument) }
        // No documento principal um blob vira arquivo, para não substituir o site.
        return request.frame == .subframe ? .allowInApp : .download
    }

    private func decideAbout(_ request: NavigationRequest) -> NavigationDecision {
        let target = request.url.absoluteString.lowercased()
        let isEmptyFrame = target == "about:blank" || target == "about:srcdoc"
        return request.frame == .subframe && isEmptyFrame ? .allowInApp : .deny(.opaqueDocument)
    }

    /// A origem embutida em `blob:https://host/uuid`.
    private func blobOwner(_ url: URL) -> URL? {
        URL(string: String(url.absoluteString.dropFirst("blob:".count)))
    }

    private func isReadingPage(_ url: URL) -> Bool {
        guard let first = url.path.split(separator: "/").first else { return false }
        return Self.readingPages.contains(first.lowercased())
    }
}
