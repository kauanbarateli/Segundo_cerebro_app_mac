import AppKit
import ShellKit

/// Região transparente sobre a faixa de título integrada. O site não põe nada clicável ali
/// (ADR-0003); a faixa arrasta a janela e responde ao duplo clique como uma barra de título.
final class TitlebarDragView: NSView {
    /// Quadro anterior ao "Preencher", para o duplo clique seguinte devolver a janela.
    private var frameBeforeFill: NSRect?

    override func hitTest(_ point: NSPoint) -> NSView? {
        super.hitTest(point) === self ? self : nil
    }

    override var mouseDownCanMoveWindow: Bool { false }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        if event.clickCount == 2 {
            performDoubleClickAction(on: window)
        } else {
            window.performDrag(with: event)
        }
    }

    func performDoubleClickAction(on window: NSWindow) {
        let defaults = UserDefaults.standard
        let action = TitlebarDoubleClickAction(
            preference: defaults.string(forKey: TitlebarDoubleClickAction.preferenceKey),
            legacyMinimize: defaults.bool(forKey: TitlebarDoubleClickAction.legacyMinimizeKey)
        )
        switch action {
        case .zoom: window.performZoom(nil)
        case .minimize: window.performMiniaturize(nil)
        case .fill: toggleFill(window)
        case .nothing: break
        }
    }

    /// O AppKit não expõe o "Preencher" da disposição de janelas: ocupamos a área útil da tela.
    private func toggleFill(_ window: NSWindow) {
        guard let area = window.screen?.visibleFrame else { return }
        if window.frame == area, let previous = frameBeforeFill {
            window.setFrame(previous, display: true, animate: true)
            frameBeforeFill = nil
        } else {
            frameBeforeFill = window.frame
            window.setFrame(area, display: true, animate: true)
        }
    }
}
