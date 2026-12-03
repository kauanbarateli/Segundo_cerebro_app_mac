import Foundation

/// Saneia o nome sugerido pela página antes de oferecê-lo no painel de salvar.
public enum DownloadFileName {
    public static let fallback = "arquivo"
    /// Folga sob o limite de 255 bytes do APFS.
    static let maximumBytes = 200

    public static func sanitized(_ suggested: String) -> String {
        var scalars = String.UnicodeScalarView()
        for scalar in suggested.unicodeScalars {
            // Controles e marcas de direção disfarçam a extensão real do arquivo.
            if scalar.properties.generalCategory == .control || scalar.properties.isBidiControl { continue }
            switch scalar {
            case "/", "\\", ":": scalars.append("-")
            default: scalars.append(scalar)
            }
        }

        var name = String(scalars).trimmingCharacters(in: .whitespacesAndNewlines)
        // Sem arquivo oculto nem sobra de travessia de diretório no começo.
        name = String(name.drop { $0 == "." || $0 == "-" || $0 == " " })
        while name.hasSuffix(".") || name.hasSuffix(" ") { name.removeLast() }
        return name.isEmpty ? fallback : truncated(name)
    }

    private static func truncated(_ name: String) -> String {
        guard name.utf8.count > maximumBytes else { return name }
        let fileExtension = (name as NSString).pathExtension
        let suffix = fileExtension.isEmpty || fileExtension.utf8.count > 20 ? "" : "." + fileExtension
        var stem = suffix.isEmpty ? name : (name as NSString).deletingPathExtension
        while stem.utf8.count + suffix.utf8.count > maximumBytes { stem.removeLast() }
        return stem + suffix
    }
}
