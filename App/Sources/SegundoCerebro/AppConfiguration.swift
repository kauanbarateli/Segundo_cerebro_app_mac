import Foundation
import ShellKit

enum AppConfiguration {
    static var buildFlavor: BuildFlavor {
        #if DEBUG
        .debug
        #else
        .release
        #endif
    }

    /// Lê a origem do Info.plist (SCWebOrigin, definido por configuração no project.yml).
    /// Um Release mal configurado cai na produção em vez de aceitar origem local.
    static func webOrigin(bundle: Bundle = .main) -> WebOrigin {
        guard let raw = bundle.object(forInfoDictionaryKey: "SCWebOrigin") as? String,
              let origin = WebOrigin(validating: raw),
              buildFlavor == .debug || !origin.isDevelopment
        else { return .production }
        return origin
    }

    static func version(bundle: Bundle = .main) -> String {
        bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }
}
