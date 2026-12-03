import Foundation

/// Cor sRGB opaca, com canais de 0 a 255.
public struct SRGBColor: Equatable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// `0xRRGGBB`, como nos tokens do DS.
    public init(_ hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF), green: Double((hex >> 8) & 0xFF), blue: Double(hex & 0xFF))
    }

    public static let black = SRGBColor(0x000000)
    public static let white = SRGBColor(0xFFFFFF)

    /// Esta cor com opacidade `alpha` sobre um fundo opaco. A composição é feita nos valores
    /// codificados (com gama) e arredondada para 8 bits, como no validador do DS 2.1
    /// (`design-system/validate.mjs`) e na composição de camadas na tela.
    public func composited(over background: SRGBColor, alpha: Double) -> SRGBColor {
        func channel(_ top: Double, _ bottom: Double) -> Double {
            (top * alpha + bottom * (1 - alpha)).rounded()
        }
        return SRGBColor(
            red: channel(red, background.red),
            green: channel(green, background.green),
            blue: channel(blue, background.blue)
        )
    }

    /// Luminância relativa da WCAG 2.
    public var relativeLuminance: Double {
        Self.luminance(Self.linear(red), Self.linear(green), Self.linear(blue))
    }

    /// Luminância desta camada composta sobre um fundo, na curva em que a tela mistura.
    public func luminance(over background: SRGBColor, alpha: Double, in space: BlendSpace) -> Double {
        switch space {
        case .srgbCurve:
            return composited(over: background, alpha: alpha).relativeLuminance
        case .gamma22:
            func channel(_ top: Double, _ bottom: Double) -> Double {
                let gamma = BlendSpace.gamma
                let encoded = pow(Self.linear(top), 1 / gamma) * alpha + pow(Self.linear(bottom), 1 / gamma) * (1 - alpha)
                return pow(encoded, gamma)
            }
            return Self.luminance(
                channel(red, background.red),
                channel(green, background.green),
                channel(blue, background.blue)
            )
        }
    }

    private static func linear(_ channel: Double) -> Double {
        let value = channel / 255
        return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }

    private static func luminance(_ red: Double, _ green: Double, _ blue: Double) -> Double {
        0.2126 * red + 0.7152 * green + 0.0722 * blue
    }

    /// Razão de contraste da WCAG 2, de 1 a 21.
    public func contrastRatio(with other: SRGBColor) -> Double {
        Contrast.ratio(relativeLuminance, other.relativeLuminance)
    }
}

/// Curva em que o macOS mistura as camadas: a do próprio espaço de cor da tela. Medido no Mac:
/// numa tela em Adobe RGB a mistura segue a gama 2,2, não a curva do sRGB (P3 usa a do sRGB).
public enum BlendSpace: CaseIterable, Sendable {
    case srgbCurve
    case gamma22

    /// Gama do Adobe RGB (1998), 563/256, usada também por muitos monitores externos.
    static let gamma = 563.0 / 256.0
}

public enum Contrast {
    /// Piso da WCAG AA para texto de corpo.
    public static let bodyTextFloor = 4.5

    static func ratio(_ first: Double, _ second: Double) -> Double {
        (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }

    /// Pior contraste do texto `ink` sobre uma camada `tint` com opacidade `alpha`, qualquer que
    /// seja o que há atrás dela e a curva de mistura da tela. Preto e branco limitam todo papel
    /// de parede e o que o material de vidro faça com ele: cada canal composto fica entre os dois.
    public static func worstCase(ink: SRGBColor, tint: SRGBColor, alpha: Double) -> Double {
        let text = ink.relativeLuminance
        return BlendSpace.allCases.map { space in
            let darkest = tint.luminance(over: .black, alpha: alpha, in: space)
            let lightest = tint.luminance(over: .white, alpha: alpha, in: space)
            // Se o texto cai entre os dois extremos, algum fundo possível se confunde com ele.
            if darkest <= text, text <= lightest { return 1 }
            return min(ratio(text, darkest), ratio(text, lightest))
        }.min() ?? 1
    }

    /// Menor opacidade, em pontos percentuais inteiros, com que a camada garante `target`.
    /// Nulo quando nem a camada opaca garante.
    public static func minimumOpacityPercent(
        ink: SRGBColor,
        tint: SRGBColor,
        target: Double = bodyTextFloor
    ) -> Int? {
        (0...100).first { worstCase(ink: ink, tint: tint, alpha: Double($0) / 100) >= target }
    }
}
