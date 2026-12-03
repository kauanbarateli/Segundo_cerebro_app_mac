import AppKit

/// Indicador de carga. Sem conteúdo ainda: um giro no centro. Com a página já na tela:
/// só uma linha fina no topo, sem cobrir nem bloquear nada.
final class LoadingIndicator: NSView {
    private let spinner = NSProgressIndicator()
    private let line = NSView()
    private var lineWidth: NSLayoutConstraint?
    private var progress = 0.0

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        spinner.style = .spinning
        spinner.isDisplayedWhenStopped = false
        spinner.setAccessibilityLabel("Carregando")
        line.wantsLayer = true
        line.isHidden = true

        for view in [spinner, line] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        let width = line.widthAnchor.constraint(equalToConstant: 0)
        lineWidth = width
        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: centerYAnchor),
            line.leadingAnchor.constraint(equalTo: leadingAnchor),
            line.topAnchor.constraint(equalTo: topAnchor),
            line.heightAnchor.constraint(equalToConstant: 2),
            width,
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) não é usado") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func layout() {
        super.layout()
        updateLineWidth()
    }

    override func updateLayer() {
        line.layer?.backgroundColor = NSColor.controlAccentColor.cgColor
    }

    override var wantsUpdateLayer: Bool { true }

    func update(isLoading: Bool, hasContent: Bool, progress: Double) {
        self.progress = progress
        if isLoading && !hasContent {
            spinner.startAnimation(nil)
        } else {
            spinner.stopAnimation(nil)
        }
        line.isHidden = !(isLoading && hasContent)
        needsDisplay = true
        updateLineWidth()
    }

    private func updateLineWidth() {
        lineWidth?.constant = bounds.width * min(max(progress, 0.08), 1)
    }
}
