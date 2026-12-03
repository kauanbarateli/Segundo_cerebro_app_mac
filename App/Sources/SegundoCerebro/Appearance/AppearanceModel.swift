import AppKit
import Observation
import ShellKit

/// Estado de apresentação partilhado pela janela principal e pelos Ajustes.
@Observable
final class AppearanceModel {
    private static let supportedOriginKey = "ShellContractOrigin"

    /// Preferências do Vidro. Cada mudança é salva e aplicada na hora.
    var glass: GlassSettings {
        didSet {
            guard glass != oldValue else { return }
            glass.save(to: defaults)
            onChange?()
        }
    }

    /// "Reduzir transparência" (Ajustes do Sistema › Acessibilidade › Tela).
    private(set) var reduceTransparency: Bool
    /// O que o site em tela anunciou; nulo até a primeira leitura.
    private(set) var siteSupportsContract: Bool?
    /// Tema em que o site está desenhando; nulo quando a página não informa.
    private(set) var pageTheme: PageTheme?

    var isGlassActive: Bool { glass.isGlassActive(reduceTransparency: reduceTransparency) }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let readReduceTransparency: () -> Bool
    @ObservationIgnored private var accessibilityObserver: (any NSObjectProtocol)?

    init(
        defaults: UserDefaults = .standard,
        reduceTransparency: @escaping () -> Bool = { NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency }
    ) {
        self.defaults = defaults
        readReduceTransparency = reduceTransparency
        glass = GlassSettings(defaults: defaults)
        self.reduceTransparency = reduceTransparency()
        accessibilityObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.accessibilityOptionsDidChange() }
        }
    }

    func accessibilityOptionsDidChange() {
        let current = readReduceTransparency()
        guard current != reduceTransparency else { return }
        reduceTransparency = current
        onChange?()
    }

    func pageDidReport(_ report: PageReport, origin: WebOrigin) {
        siteSupportsContract = report.supportsContract
        pageTheme = report.theme
        if report.supportsContract {
            defaults.set(origin.serialized, forKey: Self.supportedOriginKey)
        } else {
            defaults.removeObject(forKey: Self.supportedOriginKey)
        }
    }

    /// A última carga desta origem anunciou o contrato: a janela já abre integrada,
    /// sem trocar de barra no meio da primeira carga. A leitura da página confirma ou desfaz.
    func lastLoadSupportedContract(origin: WebOrigin) -> Bool {
        defaults.string(forKey: Self.supportedOriginKey) == origin.serialized
    }
}
