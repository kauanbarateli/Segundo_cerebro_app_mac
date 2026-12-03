import AppKit
import ShellKit

/// Esqueleto inicial. O ticket T01 substitui por janela, menus e política de navegação completos.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var mainWindowController: MainWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.build()
        let controller = MainWindowController(origin: AppConfiguration.webOrigin())
        controller.showWindow(nil)
        mainWindowController = controller
        NSApp.activate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { mainWindowController?.showWindow(nil) }
        return true
    }
}

enum AppConfiguration {
    /// Lê a origem do Info.plist (SCWebOrigin, definido por configuração no project.yml).
    static func webOrigin(bundle: Bundle = .main) -> WebOrigin {
        guard let raw = bundle.object(forInfoDictionaryKey: "SCWebOrigin") as? String,
              let origin = WebOrigin(validating: raw)
        else { return .production }
        return origin
    }
}
