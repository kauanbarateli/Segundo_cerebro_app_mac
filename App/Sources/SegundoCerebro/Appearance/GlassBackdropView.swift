import AppKit
import ShellKit

/// Fundo da janela com o Vidro ligado: o Liquid Glass nativo e, por cima dele, a camada de tom
/// na opacidade escolhida. A camada fica fora do material de propósito: o contraste garantido
/// pelo piso não depende de como o vidro trata o que há atrás da janela.
final class GlassBackdropView: NSView {
    private let glass = NSGlassEffectView()
    private let tintLayerView = NSView()
    private var settings = GlassSettings()
    private var theme: PageTheme?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        glass.cornerRadius = 0
        tintLayerView.wantsLayer = true
        for view in [glass, tintLayerView] {
            view.frame = bounds
            view.autoresizingMask = [.width, .height]
            addSubview(view)
        }
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) não é usado") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// `theme` é o do site: o material e o tom o acompanham, mesmo que o macOS esteja no outro.
    func apply(_ settings: GlassSettings, theme: PageTheme?) {
        self.settings = settings
        self.theme = theme
        glass.style = settings.style == .clear ? .clear : .regular
        // Só neste fundo: na janela, mudaria o `prefers-color-scheme` que o site observa.
        appearance = theme.flatMap { NSAppearance(named: $0 == .dark ? .darkAqua : .aqua) }
        updateTint()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateTint()
    }

    private var resolvedTheme: PageTheme {
        theme ?? (effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .dark : .light)
    }

    private func updateTint() {
        let color = settings.tint.color(for: resolvedTheme)
        tintLayerView.layer?.backgroundColor = color.nsColor(alpha: settings.effectiveOpacity).cgColor
    }
}
