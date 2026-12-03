/// Tema em que o site está desenhando (`data-theme` em `<html>`). O texto direto sobre o Vidro
/// é dele, então o tom da camada precisa acompanhá-lo, e não a aparência do macOS.
public enum PageTheme: String, CaseIterable, Sendable {
    case light
    case dark

    public init?(dataTheme: String?) {
        guard let dataTheme, let theme = PageTheme(rawValue: dataTheme) else { return nil }
        self = theme
    }
}

/// Valores do DS 2.1 usados pelo app, copiados de `design-system/tokens/tokens.json`
/// do repositório web (`color.light.*` e `color.dark.*`). Nenhuma cor nova nasce aqui.
public enum DesignTokens {
    public static func canvas(_ theme: PageTheme) -> SRGBColor {
        theme == .light ? SRGBColor(0xF5F5F2) : SRGBColor(0x0D0D0C)
    }

    public static func surfaceHover(_ theme: PageTheme) -> SRGBColor {
        theme == .light ? SRGBColor(0xE9E7E1) : SRGBColor(0x232321)
    }

    /// Tinta principal: a única que o site usa direto sobre o Vidro (ADR-0003, T02).
    public static func ink(_ theme: PageTheme) -> SRGBColor {
        theme == .light ? SRGBColor(0x161613) : SRGBColor(0xF2F1EC)
    }

    public static func info(_ theme: PageTheme) -> SRGBColor {
        theme == .light ? SRGBColor(0x3F6FD8) : SRGBColor(0x5C88E6)
    }

    public static func work(_: PageTheme) -> SRGBColor {
        SRGBColor(0x20B8A5)
    }

    public static func personal(_ theme: PageTheme) -> SRGBColor {
        theme == .light ? SRGBColor(0x8B5CF6) : SRGBColor(0x9D78F8)
    }

    public static func warning(_ theme: PageTheme) -> SRGBColor {
        theme == .light ? SRGBColor(0xA96918) : SRGBColor(0xC98A2B)
    }
}

/// Paleta curta de tons do Vidro. Os neutros são tokens do DS 2.1; os coloridos misturam o
/// sinal semântico do DS no `canvas` do mesmo tema, na proporção `accentShare` (recomendação
/// deste app: o suficiente para o tom aparecer sem subir muito o piso de opacidade).
public enum GlassTint: String, CaseIterable, Sendable {
    case neutral
    case stone
    case blue
    case teal
    case violet
    case amber

    public static let accentShare = 0.12

    public var displayName: String {
        switch self {
        case .neutral: "Neutro"
        case .stone: "Pedra"
        case .blue: "Azul"
        case .teal: "Verde-água"
        case .violet: "Violeta"
        case .amber: "Âmbar"
        }
    }

    public func color(for theme: PageTheme) -> SRGBColor {
        switch self {
        case .neutral: DesignTokens.canvas(theme)
        case .stone: DesignTokens.surfaceHover(theme)
        case .blue: mixed(DesignTokens.info(theme), theme)
        case .teal: mixed(DesignTokens.work(theme), theme)
        case .violet: mixed(DesignTokens.personal(theme), theme)
        case .amber: mixed(DesignTokens.warning(theme), theme)
        }
    }

    /// Cor da amostra nos Ajustes: o sinal puro nos tons coloridos, porque a mistura a 12%
    /// quase não se distingue num círculo pequeno.
    public func swatch(for theme: PageTheme) -> SRGBColor {
        switch self {
        case .neutral, .stone: color(for: theme)
        case .blue: DesignTokens.info(theme)
        case .teal: DesignTokens.work(theme)
        case .violet: DesignTokens.personal(theme)
        case .amber: DesignTokens.warning(theme)
        }
    }

    /// Piso de opacidade da camada de tom: o menor valor que mantém a tinta principal a 4,5:1
    /// ou mais sobre papel de parede preto e branco, no tema claro e no escuro e nas duas curvas
    /// de mistura (`BlendSpace`). Um piso só para os dois temas: a troca de tema nunca deixa a
    /// opacidade escolhida abaixo do permitido.
    public var minimumOpacity: Double {
        let percents = PageTheme.allCases.map { theme in
            Contrast.minimumOpacityPercent(ink: DesignTokens.ink(theme), tint: color(for: theme)) ?? 100
        }
        return Double(percents.max() ?? 100) / 100
    }

    private func mixed(_ accent: SRGBColor, _ theme: PageTheme) -> SRGBColor {
        accent.composited(over: DesignTokens.canvas(theme), alpha: Self.accentShare)
    }
}
