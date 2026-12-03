import Foundation
import os

/// Logs locais, sem dados pessoais: só a classe do evento e o host. Nunca caminho,
/// query, conteúdo ou mensagem de erro que possa carregar a URL.
enum AppLog {
    private static let subsystem = "com.kauanbarateli.segundocerebro"

    static let navigation = Logger(subsystem: subsystem, category: "navigation")
    static let download = Logger(subsystem: subsystem, category: "download")
    static let lifecycle = Logger(subsystem: subsystem, category: "lifecycle")
    static let appearance = Logger(subsystem: subsystem, category: "appearance")
    static let update = Logger(subsystem: subsystem, category: "update")

    /// Host da URL ou, quando ela não tem host (`blob:`, `mailto:`), só o esquema.
    static func host(_ url: URL?) -> String {
        url?.host ?? url?.scheme ?? "-"
    }
}
