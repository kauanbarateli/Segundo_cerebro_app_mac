import AppKit
import ShellKit
import WebKit

/// Contrato de apresentação v1 na janela principal (ADR-0003): escreve as marcas na página,
/// lê se ela entende o contrato e, conforme a resposta, usa a barra integrada e o Vidro ou
/// a barra padrão com fundo sólido.
final class WindowPresentation {
    private let window: NSWindow
    private let webView: WKWebView
    private let origin: WebOrigin
    private let appearance: AppearanceModel

    let backdrop = GlassBackdropView()
    let dragRegion = TitlebarDragView()
    private var dragHeight: NSLayoutConstraint?

    /// Altura da faixa nativa sobre o conteúdo, em pontos; 0 com barra padrão ou em tela cheia.
    var onBandHeightChange: ((CGFloat) -> Void)?

    /// Barra integrada em uso.
    private(set) var isIntegrated: Bool
    private var isFullScreen = false
    /// Resposta do documento em tela; nula enquanto ele não foi lido.
    private var documentSupportsContract: Bool?
    private var documentGeneration = 0
    private var titlebarPoints = PresentationContract.defaultTitlebarHeight
    private var appliedChrome: (integrated: Bool, fullScreen: Bool) = (false, false)
    private var themeObservation: NSKeyValueObservation?
    private var fullScreenObservers: [any NSObjectProtocol] = []

    init(window: NSWindow, webView: WKWebView, origin: WebOrigin, appearance: AppearanceModel) {
        self.window = window
        self.webView = webView
        self.origin = origin
        self.appearance = appearance
        isIntegrated = appearance.lastLoadSupportedContract(origin: origin)
    }

    /// Coloca o Vidro abaixo da página e a região de arraste acima de tudo.
    func install(in rootView: NSView) {
        backdrop.isHidden = true
        dragRegion.isHidden = true
        rootView.addSubview(backdrop, positioned: .below, relativeTo: webView)
        rootView.addSubview(dragRegion, positioned: .above, relativeTo: nil)
        for view in [backdrop, dragRegion] {
            view.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                view.leadingAnchor.constraint(equalTo: rootView.leadingAnchor),
                view.trailingAnchor.constraint(equalTo: rootView.trailingAnchor),
                view.topAnchor.constraint(equalTo: rootView.topAnchor),
            ])
        }
        backdrop.bottomAnchor.constraint(equalTo: rootView.bottomAnchor).isActive = true
        let height = dragRegion.heightAnchor.constraint(equalToConstant: 0)
        height.isActive = true
        dragHeight = height
    }

    /// Chamado uma vez, antes da primeira carga: registra o script e monta a janela.
    func start() {
        appearance.onChange = { [weak self] in self?.apply() }
        // O tema do site muda sem navegação; a cor de tema da página muda junto.
        themeObservation = webView.observe(\.themeColor) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.readPage(isFinal: false) }
        }
        observeFullScreen()
        apply()
    }

    // MARK: - Eventos da página

    func documentDidCommit() {
        documentGeneration += 1
        documentSupportsContract = nil
        // Lê assim que o documento for analisado, sem esperar imagens e demais recursos.
        readPage(isFinal: false)
    }

    func documentDidFinish() {
        readPage(isFinal: true)
    }

    /// Rota trocada no cliente ou página restaurada do cache: reafirma as marcas, que o React
    /// apaga ao montar um novo `<html>`.
    func pageURLDidChange() {
        guard documentSupportsContract == true else { return }
        writeMarks()
    }

    func zoomDidChange() {
        apply()
    }

    // MARK: - Leitura

    private func readPage(isFinal: Bool) {
        let generation = documentGeneration
        Task {
            var result: Any?
            do {
                result = try await webView.callAsyncJavaScript(
                    PresentationScripts.readPage,
                    arguments: ["origin": origin.serialized],
                    contentWorld: .defaultClient
                )
            } catch {
                // Documento ainda mudando: a leitura do fim da carga decide.
                guard isFinal else { return }
            }
            // A resposta de um documento que já saiu da tela não vale para o atual.
            guard generation == documentGeneration else { return }
            pageDidReport(PageReport(javaScriptResult: result))
        }
    }

    private func pageDidReport(_ report: PageReport) {
        if documentSupportsContract != report.supportsContract {
            AppLog.appearance.info("Contrato de apresentação: \(report.supportsContract ? "v1" : "ausente", privacy: .public)")
        }
        documentSupportsContract = report.supportsContract
        isIntegrated = report.supportsContract
        appearance.pageDidReport(report, origin: origin)
        apply()
    }

    // MARK: - Aplicação

    /// O Vidro pedido nos Ajustes, se o sistema permitir e o WebView puder ficar transparente.
    /// Sem transparência, a página sem fundo apareceria sobre o branco do WebView.
    private var wantsGlass: Bool {
        appearance.isGlassActive && WebViewFactory.supportsTransparency(webView)
    }

    private func apply() {
        applyChrome()
        measureBand()
        let band = isIntegrated && !isFullScreen ? titlebarPoints : 0
        dragHeight?.constant = band
        dragRegion.isHidden = band == 0
        onBandHeightChange?(band)
        applyGlass(isIntegrated && wantsGlass)
        writeMarks()
    }

    private func applyChrome() {
        guard appliedChrome != (isIntegrated, isFullScreen) else { return }
        appliedChrome = (isIntegrated, isFullScreen)
        // Em tela cheia a barra só aparece com o menu: opaca e sem a barra de ferramentas
        // vazia, que ficaria fixa como uma faixa.
        let overContent = isIntegrated && !isFullScreen
        let frame = window.frame
        let responder = window.firstResponder

        if isIntegrated {
            window.styleMask.insert(.fullSizeContentView)
        } else {
            window.styleMask.remove(.fullSizeContentView)
        }
        window.titlebarAppearsTransparent = overContent
        window.titleVisibility = overContent ? .hidden : .visible
        window.titlebarSeparatorStyle = overContent ? .none : .automatic
        if overContent {
            // A barra unificada vazia é o jeito nativo de ter a faixa alta, com os botões
            // de janela centrados nela. Só ícones: com rótulos a faixa cresce.
            if window.toolbar == nil {
                let toolbar = NSToolbar(identifier: "MainToolbar")
                toolbar.displayMode = .iconOnly
                toolbar.allowsDisplayModeCustomization = false
                window.toolbar = toolbar
                window.toolbarStyle = .unified
            }
        } else {
            window.toolbar = nil
        }

        if !window.styleMask.contains(.fullScreen) {
            // Trocar de barra não mexe no tamanho nem na posição da janela.
            window.setFrame(frame, display: true)
        }
        if let responder, window.firstResponder !== responder { window.makeFirstResponder(responder) }
    }

    /// A altura real da barra integrada, caso o sistema mude a medida.
    private func measureBand() {
        guard isIntegrated, !isFullScreen, !window.styleMask.contains(.fullScreen) else { return }
        window.layoutIfNeeded()
        let measured = window.frame.height - window.contentLayoutRect.maxY
        if measured > 0 { titlebarPoints = measured }
    }

    private func applyGlass(_ active: Bool) {
        backdrop.isHidden = !active
        if active { backdrop.apply(appearance.glass, theme: appearance.pageTheme) }
        window.isOpaque = !active
        window.backgroundColor = active ? .clear : .windowBackgroundColor
        WebViewFactory.setDrawsBackground(!active, on: webView)
        webView.underPageBackgroundColor = active ? .clear : nil
    }

    /// Atualiza o script dos próximos documentos e a página em tela, sem recarregar.
    private func writeMarks() {
        let marks = ShellMarks(
            glass: wantsGlass,
            titlebarHeight: ShellMarks.titlebarHeight(
                points: titlebarPoints,
                pageZoom: webView.pageZoom,
                isFullScreen: isFullScreen
            )
        )
        let apply = PresentationScripts.applyMarks(marks, origin: origin)
        WebViewFactory.setPresentationScript(apply, on: webView)
        // Página sem contrato fica sem marca nenhuma, como no navegador.
        let live = documentSupportsContract == false ? PresentationScripts.removeMarks(origin: origin) : apply
        webView.evaluateJavaScript(live, in: nil, in: .defaultClient) { result in
            if case .failure = result { AppLog.appearance.debug("Marcas não escritas na página") }
        }
    }

    // MARK: - Tela cheia

    private func observeFullScreen() {
        // A barra volta só depois da saída: trocada durante a animação, ela fica com a
        // altura errada.
        let changes: [(NSNotification.Name, Bool)] = [
            (NSWindow.willEnterFullScreenNotification, true),
            (NSWindow.didExitFullScreenNotification, false),
        ]
        fullScreenObservers = changes.map { name, entering in
            NotificationCenter.default.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.isFullScreen = entering
                    self?.apply()
                }
            }
        }
    }
}
