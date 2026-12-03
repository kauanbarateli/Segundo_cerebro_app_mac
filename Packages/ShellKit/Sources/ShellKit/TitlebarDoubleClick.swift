/// O que o duplo clique na barra de título faz, segundo os Ajustes do Sistema
/// (Mesa e Dock). As chaves são as globais do macOS.
public enum TitlebarDoubleClickAction: Equatable, Sendable {
    case zoom
    case fill
    case minimize
    case nothing

    public static let preferenceKey = "AppleActionOnDoubleClick"
    public static let legacyMinimizeKey = "AppleMiniaturizeOnDoubleClick"

    public init(preference: String?, legacyMinimize: Bool) {
        switch preference {
        case "Maximize": self = .zoom
        case "Fill": self = .fill
        case "Minimize": self = .minimize
        case "None": self = .nothing
        default: self = legacyMinimize ? .minimize : .zoom
        }
    }
}
