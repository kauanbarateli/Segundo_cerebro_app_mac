import Foundation
import UniformTypeIdentifiers

/// Traduz o atributo `accept` de um campo de arquivo para os tipos do painel de abrir.
public enum AcceptedFileTypes {
    private static let families: [String: UTType] = [
        "image/*": .image, "audio/*": .audio, "video/*": .movie, "text/*": .text,
    ]

    /// Lista vazia significa "sem filtro". Se algum item não puder ser traduzido, não filtra:
    /// é melhor o site recusar um arquivo do que o painel esconder um arquivo válido.
    public static func contentTypes(mimeTypes: [String], fileExtensions: [String]) -> [UTType] {
        var result: [UTType] = []
        let resolved: [UTType?] = mimeTypes.map { raw in
            let mime = raw.trimmingCharacters(in: .whitespaces).lowercased()
            return families[mime] ?? UTType(mimeType: mime)
        } + fileExtensions.map { raw in
            let name = raw.trimmingCharacters(in: CharacterSet(charactersIn: ". ")).lowercased()
            return name.isEmpty ? nil : UTType(filenameExtension: name)
        }
        for type in resolved {
            guard let type else { return [] }
            if !result.contains(type) { result.append(type) }
        }
        return result
    }
}
