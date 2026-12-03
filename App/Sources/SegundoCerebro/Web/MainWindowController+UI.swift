import AppKit
import ShellKit
import WebKit

extension MainWindowController: WKUIDelegate {
    /// `target=_blank` e `window.open`. Nunca há segunda janela: o destino passa pela política.
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard let url = navigationAction.request.url, !url.absoluteString.isEmpty else { return nil }
        switch decision(for: url, .newWindow, wantsDownload: navigationAction.shouldPerformDownload) {
        case .allowInApp:
            webView.load(navigationAction.request)
        case .openInBrowser:
            AppLog.navigation.info("Link externo: \(AppLog.host(url), privacy: .public)")
            openExternally(url)
        case .browserRoute(let route):
            presentBrowserRoute(route)
        case .download:
            let request = navigationAction.request
            Task { downloads.adopt(await webView.startDownload(using: request)) }
        case .deny(let reason):
            logDenial(reason, url)
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        runOpenPanelWith parameters: WKOpenPanelParameters,
        initiatedByFrame frame: WKFrameInfo
    ) async -> [URL]? {
        guard let window = visibleWindow() else { return nil }
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = parameters.allowsDirectories
        panel.canChooseFiles = !parameters.allowsDirectories
        let types = AcceptedFileTypes.contentTypes(
            mimeTypes: Self.acceptList(parameters, key: "_acceptedMIMETypes"),
            fileExtensions: Self.acceptList(parameters, key: "_acceptedFileExtensions")
        )
        if !types.isEmpty { panel.allowedContentTypes = types }
        return await panel.beginSheetModal(for: window) == .OK ? panel.urls : nil
    }

    /// A API pública não informa o `accept` do campo. Estas propriedades são privadas do WebKit:
    /// se deixarem de existir, o painel apenas abre sem filtro.
    private static func acceptList(_ parameters: WKOpenPanelParameters, key: String) -> [String] {
        guard parameters.responds(to: NSSelectorFromString(key)) else { return [] }
        return parameters.value(forKey: key) as? [String] ?? []
    }

    // MARK: - Diálogos de JavaScript

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo
    ) async {
        _ = await runDialog(message, buttons: ["OK"])
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo
    ) async -> Bool {
        await runDialog(message, buttons: ["OK", "Cancelar"])
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo
    ) async -> String? {
        let field = NSTextField(string: defaultText ?? "")
        field.frame = NSRect(x: 0, y: 0, width: 300, height: 24)
        return await runDialog(prompt, buttons: ["OK", "Cancelar"], accessory: field) ? field.stringValue : nil
    }

    /// Aviso de alterações não salvas (`beforeunload`), que o site usa em rascunhos. O método é
    /// privado do WebKit: sem ele, menus como Recarregar descartariam a edição sem perguntar.
    @objc(_webView:runBeforeUnloadConfirmPanelWithMessage:initiatedByFrame:completionHandler:)
    func webView(
        _ webView: WKWebView,
        runBeforeUnloadConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping @MainActor @Sendable (Bool) -> Void
    ) {
        Task {
            let leave = await runDialog(
                "Há alterações que podem não ter sido salvas.",
                title: "Sair desta página?",
                buttons: ["Ficar na página", "Sair"]
            ) == false
            if !leave { retryDidNotLoad() }
            completionHandler(leave)
        }
    }

    /// Sheet na janela. Verdadeiro quando o primeiro botão foi escolhido.
    private func runDialog(
        _ message: String,
        title: String = "Segundo Cérebro",
        buttons: [String],
        accessory: NSView? = nil
    ) async -> Bool {
        guard let window = visibleWindow() else { return false }
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        for (index, title) in buttons.enumerated() {
            let button = alert.addButton(withTitle: title)
            if index > 0, title == "Cancelar" { button.keyEquivalent = "\u{1b}" }
        }
        alert.accessoryView = accessory
        if let accessory { alert.window.initialFirstResponder = accessory }
        return await alert.beginSheetModal(for: window) == .alertFirstButtonReturn
    }
}
