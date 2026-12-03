import AppKit
import WebKit

/// Barra "Localizar" sobre o canto superior direito, apoiada na busca do próprio WebKit.
final class FindBarView: NSView, NSSearchFieldDelegate {
    private weak var webView: WKWebView?
    private let field = NSSearchField()
    private let status = NSTextField(labelWithString: "")

    init(webView: WKWebView) {
        self.webView = webView
        super.init(frame: .zero)

        field.placeholderString = "Localizar na página"
        field.delegate = self
        field.sendsWholeSearchString = true
        status.textColor = .secondaryLabelColor
        status.font = .preferredFont(forTextStyle: .callout)

        let previous = button(symbol: "chevron.up", label: "Anterior", action: #selector(findPrevious))
        let next = button(symbol: "chevron.down", label: "Próximo", action: #selector(findNext))
        let done = NSButton(title: "Concluído", target: self, action: #selector(close))

        let stack = NSStackView(views: [field, status, previous, next, done])
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            field.widthAnchor.constraint(equalToConstant: 220),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) não é usado") }

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 10, yRadius: 10)
        NSColor.windowBackgroundColor.setFill()
        path.fill()
        NSColor.separatorColor.setStroke()
        path.stroke()
    }

    func open() {
        isHidden = false
        status.stringValue = ""
        window?.makeFirstResponder(field)
        field.selectText(nil)
    }

    @objc func close() {
        guard !isHidden else { return }
        isHidden = true
        window?.makeFirstResponder(webView)
    }

    @objc func findNext() { search(backwards: false) }

    @objc func findPrevious() { search(backwards: true) }

    private func search(backwards: Bool) {
        let query = field.stringValue
        guard !isHidden, !query.isEmpty, let webView else {
            open()
            return
        }
        let configuration = WKFindConfiguration()
        configuration.backwards = backwards
        configuration.wraps = true
        Task {
            let found = (try? await webView.find(query, configuration: configuration))?.matchFound ?? false
            status.stringValue = found ? "" : "Nada encontrado"
        }
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        switch commandSelector {
        case #selector(NSResponder.insertNewline(_:)):
            search(backwards: NSApp.currentEvent?.modifierFlags.contains(.shift) ?? false)
            return true
        case #selector(NSResponder.cancelOperation(_:)):
            close()
            return true
        default:
            return false
        }
    }

    private func button(symbol: String, label: String, action: Selector) -> NSButton {
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: label) ?? NSImage()
        let button = NSButton(image: image, target: self, action: action)
        button.toolTip = label
        return button
    }
}
