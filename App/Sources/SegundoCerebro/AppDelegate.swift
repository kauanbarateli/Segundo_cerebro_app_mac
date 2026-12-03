import AppKit
import ShellKit

/// Ciclo de vida e ações dos menus. As ações chegam aqui pela cadeia de resposta mesmo com a
/// janela fechada, e então a reabrem.
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    private var mainWindowController: MainWindowController?
    private let appearance = AppearanceModel()
    private var settings: SettingsPresenter?

    func applicationWillFinishLaunching(_ notification: Notification) {
        settings = SettingsPresenter(model: appearance)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
        MainMenu.install()
        let controller = MainWindowController(origin: AppConfiguration.webOrigin(), appearance: appearance)
        controller.showWindow(nil)
        mainWindowController = controller
        NSApp.activate()
        AppLog.lifecycle.info("App iniciado: \(AppLog.host(controller.origin.url), privacy: .public)")
        updateChecker.checkOnLaunch()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        mainWindowController?.applicationDidBecomeActive()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { mainWindowController?.showWindow(nil) }
        return true
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        true
    }

    // MARK: - Menu do app

    @objc func showSettings(_ sender: Any?) {
        settings?.open()
    }

    @objc func openAccountSettings(_ sender: Any?) {
        mainWindowController?.navigate(path: "/configuracoes")
    }

    // MARK: - Atualização

    private lazy var updateChecker = UpdateChecker { [weak self] in self?.mainWindowController?.visibleWindow() }

    @objc func checkForUpdates(_ sender: Any?) {
        updateChecker.checkNow()
    }

    // MARK: - Arquivo e Ir

    @objc func newCapture(_ sender: Any?) {
        mainWindowController?.navigate(path: "/capturar")
    }

    @objc func goHome(_ sender: Any?) {
        mainWindowController?.navigate(path: "/")
    }

    @objc func goCapture(_ sender: Any?) {
        mainWindowController?.navigate(path: "/capturar")
    }

    @objc func goTasks(_ sender: Any?) {
        mainWindowController?.navigate(path: "/tarefas")
    }

    // Nomes próprios (e não `goBack:`/`reload:`): o WKWebView responde a esses antes do delegate.
    @objc func goPageBack(_ sender: Any?) {
        mainWindowController?.navigateBack()
    }

    @objc func goPageForward(_ sender: Any?) {
        mainWindowController?.navigateForward()
    }

    // MARK: - Editar e Visualizar

    @objc func showFind(_ sender: Any?) {
        mainWindowController?.showFind()
    }

    @objc func findNextMatch(_ sender: Any?) {
        mainWindowController?.findNext()
    }

    @objc func findPreviousMatch(_ sender: Any?) {
        mainWindowController?.findPrevious()
    }

    @objc func reloadPage(_ sender: Any?) {
        mainWindowController?.showWindow(nil)
        mainWindowController?.reloadPage()
    }

    @objc func zoomActualSize(_ sender: Any?) {
        mainWindowController?.setZoom(PageZoom.actualSize)
    }

    @objc func zoomPageIn(_ sender: Any?) {
        guard let controller = mainWindowController else { return }
        controller.setZoom(PageZoom.larger(than: controller.pageZoom))
    }

    @objc func zoomPageOut(_ sender: Any?) {
        guard let controller = mainWindowController else { return }
        controller.setZoom(PageZoom.smaller(than: controller.pageZoom))
    }

    // MARK: - Ajuda

    @objc func openInDefaultBrowser(_ sender: Any?) {
        mainWindowController?.openCurrentPageInBrowser()
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        guard let controller = mainWindowController else { return false }
        switch menuItem.action {
        case #selector(goPageBack(_:)):
            return controller.webView.canGoBack
        case #selector(goPageForward(_:)):
            return controller.webView.canGoForward
        case #selector(showFind(_:)), #selector(findNextMatch(_:)), #selector(findPreviousMatch(_:)):
            return controller.canFind
        case #selector(zoomActualSize(_:)):
            return controller.pageZoom != PageZoom.actualSize
        case #selector(zoomPageIn(_:)):
            return PageZoom.larger(than: controller.pageZoom) > controller.pageZoom
        case #selector(zoomPageOut(_:)):
            return PageZoom.smaller(than: controller.pageZoom) < controller.pageZoom
        default:
            return true
        }
    }
}
