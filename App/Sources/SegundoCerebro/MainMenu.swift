import AppKit

/// Barra de menus. ⌘K fica livre de propósito: é a Busca do site. ⌘B, ⌘I, ⌘Enter e Esc
/// também são do site e do editor, e nenhum menu os usa.
enum MainMenu {
    private static let appName = "Segundo Cérebro"

    static func install() {
        let main = NSMenu()
        let windows = windowMenu()
        let help = helpMenu()
        for menu in [appMenu(), fileMenu(), editMenu(), viewMenu(), goMenu(), windows, help] {
            let item = NSMenuItem()
            item.submenu = menu
            main.addItem(item)
        }
        NSApp.mainMenu = main
        NSApp.windowsMenu = windows
        NSApp.helpMenu = help
    }

    private static func appMenu() -> NSMenu {
        let menu = NSMenu(title: appName)
        add(menu, "Sobre o \(appName)", #selector(NSApplication.orderFrontStandardAboutPanel(_:)))
        add(menu, "Verificar atualizações…", #selector(AppDelegate.checkForUpdates(_:)))
        menu.addItem(.separator())
        // Ponto de extensão (T04): a ação já está ligada; falta a janela.
        add(menu, "Ajustes…", #selector(AppDelegate.showSettings(_:)), ",")
        add(menu, "Configurações da conta…", #selector(AppDelegate.openAccountSettings(_:)), ",", [.command, .shift])
        menu.addItem(.separator())
        add(menu, "Ocultar \(appName)", #selector(NSApplication.hide(_:)), "h")
        add(menu, "Ocultar outros", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option])
        add(menu, "Mostrar tudo", #selector(NSApplication.unhideAllApplications(_:)))
        menu.addItem(.separator())
        add(menu, "Encerrar \(appName)", #selector(NSApplication.terminate(_:)), "q")
        return menu
    }

    private static func fileMenu() -> NSMenu {
        let menu = NSMenu(title: "Arquivo")
        add(menu, "Nova captura", #selector(AppDelegate.newCapture(_:)), "n")
        menu.addItem(.separator())
        add(menu, "Fechar janela", #selector(NSWindow.performClose(_:)), "w")
        return menu
    }

    private static func editMenu() -> NSMenu {
        let menu = NSMenu(title: "Editar")
        add(menu, "Desfazer", Selector(("undo:")), "z")
        add(menu, "Refazer", Selector(("redo:")), "z", [.command, .shift])
        menu.addItem(.separator())
        add(menu, "Recortar", #selector(NSText.cut(_:)), "x")
        add(menu, "Copiar", #selector(NSText.copy(_:)), "c")
        add(menu, "Colar", #selector(NSText.paste(_:)), "v")
        add(menu, "Colar e manter estilo", #selector(NSTextView.pasteAsPlainText(_:)), "v", [.command, .option, .shift])
        add(menu, "Selecionar tudo", #selector(NSText.selectAll(_:)), "a")
        menu.addItem(.separator())
        add(menu, "Localizar…", #selector(AppDelegate.showFind(_:)), "f")
        add(menu, "Localizar próximo", #selector(AppDelegate.findNextMatch(_:)), "g")
        add(menu, "Localizar anterior", #selector(AppDelegate.findPreviousMatch(_:)), "g", [.command, .shift])
        return menu
    }

    private static func viewMenu() -> NSMenu {
        let menu = NSMenu(title: "Visualizar")
        add(menu, "Recarregar", #selector(AppDelegate.reloadPage(_:)), "r")
        menu.addItem(.separator())
        add(menu, "Tamanho real", #selector(AppDelegate.zoomActualSize(_:)), "0")
        add(menu, "Ampliar", #selector(AppDelegate.zoomPageIn(_:)), "+")
        // ⌘= é a mesma tecla sem Shift.
        let unshifted = add(menu, "Ampliar", #selector(AppDelegate.zoomPageIn(_:)), "=")
        unshifted.isHidden = true
        unshifted.allowsKeyEquivalentWhenHidden = true
        add(menu, "Reduzir", #selector(AppDelegate.zoomPageOut(_:)), "-")
        menu.addItem(.separator())
        add(menu, "Entrar em tela cheia", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control])
        return menu
    }

    private static func goMenu() -> NSMenu {
        let menu = NSMenu(title: "Ir")
        add(menu, "Início", #selector(AppDelegate.goHome(_:)), "1")
        add(menu, "Capturar", #selector(AppDelegate.goCapture(_:)), "2")
        add(menu, "Tarefas", #selector(AppDelegate.goTasks(_:)), "3")
        menu.addItem(.separator())
        add(menu, "Voltar", #selector(AppDelegate.goPageBack(_:)), "[")
        add(menu, "Avançar", #selector(AppDelegate.goPageForward(_:)), "]")
        return menu
    }

    private static func windowMenu() -> NSMenu {
        let menu = NSMenu(title: "Janela")
        add(menu, "Minimizar", #selector(NSWindow.performMiniaturize(_:)), "m")
        add(menu, "Zoom", #selector(NSWindow.performZoom(_:)))
        menu.addItem(.separator())
        add(menu, "Trazer tudo para a frente", #selector(NSApplication.arrangeInFront(_:)))
        return menu
    }

    private static func helpMenu() -> NSMenu {
        let menu = NSMenu(title: "Ajuda")
        add(menu, "Abrir no navegador", #selector(AppDelegate.openInDefaultBrowser(_:)))
        return menu
    }

    @discardableResult
    private static func add(
        _ menu: NSMenu,
        _ title: String,
        _ action: Selector,
        _ key: String = "",
        _ modifiers: NSEvent.ModifierFlags = .command
    ) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        return item
    }
}
