import AppKit
import ShellKit

/// Tela nativa que cobre a página quando ela não está disponível.
final class PageStatusView: NSView {
    var onRetry: (() -> Void)?
    var onDismiss: (() -> Void)?

    private let icon = NSImageView()
    private let titleLabel = NSTextField(labelWithString: "")
    private let messageLabel = NSTextField(wrappingLabelWithString: "")
    private let retryButton = NSButton(title: "Tentar de novo", target: nil, action: nil)
    private let dismissButton = NSButton(title: "Voltar à página", target: nil, action: nil)

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)

        icon.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 44, weight: .regular)
        icon.contentTintColor = .secondaryLabelColor
        titleLabel.font = .preferredFont(forTextStyle: .title1)
        titleLabel.alignment = .center
        messageLabel.font = .preferredFont(forTextStyle: .body)
        messageLabel.textColor = .secondaryLabelColor
        messageLabel.alignment = .center
        messageLabel.isSelectable = false

        retryButton.target = self
        retryButton.action = #selector(retry)
        retryButton.keyEquivalent = "\r"
        retryButton.controlSize = .large
        dismissButton.target = self
        dismissButton.action = #selector(dismiss)
        dismissButton.controlSize = .large

        let buttons = NSStackView(views: [dismissButton, retryButton])
        buttons.spacing = 12

        let stack = NSStackView(views: [icon, titleLabel, messageLabel, buttons])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 12
        stack.setCustomSpacing(20, after: messageLabel)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            messageLabel.widthAnchor.constraint(equalToConstant: 420),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) não é usado") }

    override var isOpaque: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        dirtyRect.fill()
    }

    // Cliques e rolagem não atravessam para a página coberta.
    override func mouseDown(with event: NSEvent) {}
    override func scrollWheel(with event: NSEvent) {}

    func show(_ failure: PageFailure, canDismiss: Bool) {
        let content = Self.content(for: failure)
        icon.image = NSImage(systemSymbolName: content.symbol, accessibilityDescription: nil)
        titleLabel.stringValue = content.title
        messageLabel.stringValue = content.message
        dismissButton.isHidden = !canDismiss
        setRetrying(false)
        isHidden = false
        window?.makeFirstResponder(retryButton)
        NSAccessibility.post(element: titleLabel, notification: .announcementRequested, userInfo: [
            .announcement: content.title,
            .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])
    }

    func setRetrying(_ retrying: Bool) {
        retryButton.isEnabled = !retrying
        retryButton.title = retrying ? "Tentando…" : "Tentar de novo"
    }

    @objc private func retry() { onRetry?() }

    @objc private func dismiss() { onDismiss?() }

    private static func content(for failure: PageFailure) -> (symbol: String, title: String, message: String) {
        switch failure {
        case .offline:
            ("wifi.slash", "Sem conexão",
             "Não foi possível acessar o Segundo Cérebro. Confira sua internet e tente de novo.")
        case .loadFailed:
            ("exclamationmark.triangle", "A página não carregou",
             "Houve um problema ao abrir a página. Tente de novo em instantes.")
        case .serverError(let status):
            ("exclamationmark.icloud", "O servidor encontrou um problema",
             "O Segundo Cérebro respondeu com erro (código \(status)). Tente de novo em instantes.")
        case .processTerminated:
            ("exclamationmark.arrow.circlepath", "A página parou de funcionar",
             "O processo do WebKit foi encerrado. Nada foi reenviado. Tente de novo para reabrir a página.")
        }
    }
}
