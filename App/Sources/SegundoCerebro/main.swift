import AppKit

// Ponto de entrada. O delegate fica numa constante global para não ser liberado
// (NSApplication.delegate é weak).
let delegate = AppDelegate()
let application = NSApplication.shared
application.delegate = delegate
application.setActivationPolicy(.regular)
application.run()
