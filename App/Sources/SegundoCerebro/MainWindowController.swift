import AppKit
import ShellKit
import WebKit

/// Janela única com o site. Os delegates do WebKit ficam nas extensões em `Web/`.
final class MainWindowController: NSWindowController {
    static let minimumContentSize = NSSize(width: 900, height: 600)
    private static let zoomDefaultsKey = "PageZoom"

    let origin: WebOrigin
    let policy: NavigationPolicy
    let webView: WKWebView
    let downloads: DownloadCoordinator

    /// Raiz do conteúdo: a página e, por cima, carga, localizar e telas de estado.
    private let rootView = NSView()
    private let loadingIndicator = LoadingIndicator()
    private let statusView = PageStatusView()
    private lazy var findBar = FindBarView(webView: webView)
    /// Barra integrada e Vidro (Contrato de apresentação).
    let presentation: WindowPresentation
    private var findBarTop: NSLayoutConstraint?
    private var observations: [NSKeyValueObservation] = []

    // Estado de navegação, escrito pelos delegates.

    /// Já existe um documento do site na tela.
    var hasContent = false { didSet { updateLoading() } }
    /// Entre o início e o commit de uma carga completa. Nesse intervalo quem decide é o delegate.
    var isProvisional = false
    /// Navegação principal em andamento, para reconhecer redirecionamentos do servidor.
    weak var trackedNavigation: WKNavigation?
    /// Último pedido do documento principal que a política deixou passar.
    var allowedRequest: URLRequest?
    var committedURL: URL?
    /// Última página do site que não é Rota de navegador: para onde voltar ao sair de uma.
    var lastSiteURL: URL?
    private(set) var failure: PageFailure?
    private var retryURL: URL?

    var isPresentingBrowserRoute = false
    var isLeavingClientRoute = false
    var reloadOnActivation = false

    init(origin: WebOrigin, appearance: AppearanceModel) {
        self.origin = origin
        policy = NavigationPolicy(origin: origin, build: AppConfiguration.buildFlavor)
        webView = WebViewFactory.makeWebView(appVersion: AppConfiguration.version())
        downloads = DownloadCoordinator(policy: policy)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1280, height: 820),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Segundo Cérebro"
        window.contentMinSize = Self.minimumContentSize
        window.isReleasedWhenClosed = false
        window.tabbingMode = .disallowed
        window.collectionBehavior = [.fullScreenPrimary]
        presentation = WindowPresentation(window: window, webView: webView, origin: origin, appearance: appearance)
        super.init(window: window)

        installViews()
        window.contentView = rootView
        window.setContentSize(NSSize(width: 1280, height: 820))
        window.center()
        // Restaura tamanho e posição salvos; sem cascata para não deslocar o que foi restaurado.
        shouldCascadeWindows = false
        window.setFrameAutosaveName("MainWindow")

        downloads.window = { [weak self] in self?.visibleWindow() }
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.pageZoom = savedZoom
        observeWebView()
        presentation.onBandHeightChange = { [weak self] height in self?.findBarTop?.constant = height + 12 }
        presentation.start()

        load(origin.url)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) não é usado") }

    private func installViews() {
        statusView.isHidden = true
        statusView.onRetry = { [weak self] in self?.retry() }
        statusView.onDismiss = { [weak self] in self?.dismissFailure() }
        findBar.isHidden = true
        webView.alphaValue = 0

        for view in [webView, loadingIndicator, findBar, statusView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            rootView.addSubview(view)
        }
        for view in [webView, loadingIndicator, statusView] {
            NSLayoutConstraint.activate([
                view.leadingAnchor.constraint(equalTo: rootView.leadingAnchor),
                view.trailingAnchor.constraint(equalTo: rootView.trailingAnchor),
                view.topAnchor.constraint(equalTo: rootView.topAnchor),
                view.bottomAnchor.constraint(equalTo: rootView.bottomAnchor),
            ])
        }
        let findTop = findBar.topAnchor.constraint(equalTo: rootView.topAnchor, constant: 12)
        findBarTop = findTop
        NSLayoutConstraint.activate([
            findTop,
            findBar.trailingAnchor.constraint(equalTo: rootView.trailingAnchor, constant: -12),
        ])
        presentation.install(in: rootView)
    }

    private func observeWebView() {
        observations = [
            webView.observe(\.url) { [weak self] _, _ in
                MainActor.assumeIsolated {
                    self?.presentation.pageURLDidChange()
                    self?.urlDidChange()
                }
            },
            webView.observe(\.isLoading) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.updateLoading() }
            },
            webView.observe(\.estimatedProgress) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.updateLoading() }
            },
        ]
    }

    private func updateLoading() {
        webView.alphaValue = hasContent ? 1 : 0
        loadingIndicator.update(
            isLoading: webView.isLoading && failure == nil,
            hasContent: hasContent,
            progress: webView.estimatedProgress
        )
    }

    /// A janela, trazida de volta se estiver fechada, para ancorar sheets.
    func visibleWindow() -> NSWindow? {
        if let window, !window.isVisible, !window.isMiniaturized { showWindow(nil) }
        return window
    }

    // MARK: - Comandos

    /// Sempre GET: nada que a pessoa já enviou é reenviado.
    func load(_ url: URL) {
        webView.load(URLRequest(url: url))
    }

    /// Abre uma rota do site na janela (menus Arquivo, Ir e "Configurações da conta").
    func navigate(path: String) {
        showWindow(nil)
        findBar.close()
        if failure != nil { statusView.setRetrying(true) }
        load(origin.url(path: path))
    }

    func reloadPage() {
        if failure != nil {
            retry()
        } else if webView.url == nil {
            load(origin.url)
        } else {
            webView.reload()
        }
    }

    func navigateBack() {
        webView.goBack()
    }

    func navigateForward() {
        webView.goForward()
    }

    var pageZoom: Double { Double(webView.pageZoom) }

    func setZoom(_ value: Double) {
        let zoom = PageZoom.clamped(value)
        webView.pageZoom = zoom
        UserDefaults.standard.set(zoom, forKey: Self.zoomDefaultsKey)
        // A altura da faixa é informada em px de CSS, que mudam com o zoom.
        presentation.zoomDidChange()
    }

    private var savedZoom: Double {
        PageZoom.clamped(UserDefaults.standard.double(forKey: Self.zoomDefaultsKey))
    }

    var canFind: Bool { hasContent && failure == nil }

    func showFind() {
        showWindow(nil)
        findBar.open()
    }

    func findNext() { findBar.findNext() }

    func findPrevious() { findBar.findPrevious() }

    /// Abre no navegador padrão a página atual, ou o início se ela não for da Origem canônica.
    func openCurrentPageInBrowser() {
        let current = webView.url.flatMap { policy.isTrustedDocument($0) ? $0 : nil }
        openExternally(current ?? origin.url)
    }

    func openExternally(_ url: URL) {
        if !NSWorkspace.shared.open(url) {
            AppLog.navigation.error("Abertura externa falhou: \(AppLog.host(url), privacy: .public)")
        }
    }

    func applicationDidBecomeActive() {
        // Volta do navegador depois de conectar o Google: o estado novo está no servidor.
        guard reloadOnActivation else { return }
        reloadOnActivation = false
        reloadPage()
    }

    // MARK: - Estados da página

    func showFailure(_ failure: PageFailure, retry url: URL?) {
        self.failure = failure
        retryURL = url
        findBar.close()
        webView.setAccessibilityHidden(true)
        statusView.show(failure, canDismiss: hasContent && failure != .processTerminated)
        updateLoading()
    }

    func hideFailure() {
        guard failure != nil else { return }
        failure = nil
        retryURL = nil
        statusView.isHidden = true
        webView.setAccessibilityHidden(false)
        window?.makeFirstResponder(webView)
        updateLoading()
    }

    /// A nova tentativa terminou sem carregar nada (política recusou, por exemplo).
    func retryDidNotLoad() {
        if failure != nil { statusView.setRetrying(false) }
    }

    private func retry() {
        guard failure != nil else { return }
        statusView.setRetrying(true)
        let target = retryURL ?? committedURL ?? origin.url
        // `load` da URL atual com fragmento não recarregaria o documento.
        if hasContent, webView.url == target {
            webView.reload()
        } else {
            load(target)
        }
    }

    private func dismissFailure() {
        webView.stopLoading()
        hideFailure()
    }

    func mainDocumentDidCommit() {
        committedURL = webView.url
        rememberSitePage(webView.url)
        hasContent = true
        hideFailure()
        presentation.documentDidCommit()
    }

    func webContentDidTerminate() {
        isProvisional = false
        let target = committedURL
        hasContent = false
        showFailure(.processTerminated, retry: target)
    }

    /// Fim da carga de um documento principal: lê o Contrato de apresentação da página.
    func mainDocumentDidFinish() {
        presentation.documentDidFinish()
    }
}
