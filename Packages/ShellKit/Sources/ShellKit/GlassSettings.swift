import Foundation

/// Preferências do Vidro (CONTEXT.md). Padrão: desligado.
public struct GlassSettings: Equatable, Sendable {
    /// Intensidade: os dois estilos nativos de Liquid Glass.
    public enum Style: String, CaseIterable, Sendable {
        case regular
        case clear

        public var displayName: String {
            switch self {
            case .regular: "Regular"
            case .clear: "Transparente"
            }
        }
    }

    public static let defaultOpacity = 0.75

    public var isEnabled = false
    public var style = Style.regular
    public var tint = GlassTint.neutral
    /// Opacidade pedida. A aplicada é `effectiveOpacity`, nunca abaixo do piso do tom.
    public var opacity = defaultOpacity

    public init() {}

    public var effectiveOpacity: Double {
        let requested = opacity.isFinite ? opacity : Self.defaultOpacity
        return min(max(requested, tint.minimumOpacity), 1)
    }

    /// "Reduzir transparência" do macOS desliga o Vidro sem apagar a preferência.
    public func isGlassActive(reduceTransparency: Bool) -> Bool {
        isEnabled && !reduceTransparency
    }

    // MARK: - Persistência

    public enum Key {
        public static let enabled = "GlassEnabled"
        public static let style = "GlassStyle"
        public static let tint = "GlassTint"
        public static let opacity = "GlassOpacity"
    }

    /// Valor ausente ou desconhecido (versão futura, edição manual) cai no padrão.
    public init(defaults: UserDefaults) {
        isEnabled = defaults.bool(forKey: Key.enabled)
        style = defaults.string(forKey: Key.style).flatMap(Style.init(rawValue:)) ?? .regular
        tint = defaults.string(forKey: Key.tint).flatMap(GlassTint.init(rawValue:)) ?? .neutral
        if defaults.object(forKey: Key.opacity) != nil {
            let stored = defaults.double(forKey: Key.opacity)
            if stored.isFinite, stored > 0 { opacity = min(stored, 1) }
        }
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(isEnabled, forKey: Key.enabled)
        defaults.set(style.rawValue, forKey: Key.style)
        defaults.set(tint.rawValue, forKey: Key.tint)
        defaults.set(opacity, forKey: Key.opacity)
    }
}
