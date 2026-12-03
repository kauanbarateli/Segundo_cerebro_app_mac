import Foundation

/// Classificação de hosts usada pela política: destinos locais e o armazenamento de arquivos.
enum HostClassification {
    private static let localSuffixes = [".localhost", ".local", ".internal", ".lan", ".home.arpa"]

    static func trimmingTrailingDots(_ host: String) -> String {
        var host = host
        while host.hasSuffix(".") { host.removeLast() }
        return host
    }

    /// Verdadeiro para qualquer IP literal e para nomes que só resolvem na máquina ou na rede local.
    static func isLocalOrIPLiteral(_ rawHost: String) -> Bool {
        let host = trimmingTrailingDots(rawHost.lowercased())
        // IPv6 chega sem colchetes.
        if host.isEmpty || host.contains(":") { return true }
        if host == "localhost" || localSuffixes.contains(where: host.hasSuffix) { return true }
        let labels = host.split(separator: ".", omittingEmptySubsequences: false)
        // Nome de um rótulo só é nome de rede local.
        guard labels.count > 1, let last = labels.last else { return true }
        // Pela norma de URL, host terminado em número é IPv4 (decimal, octal ou 0x).
        return isNumericLabel(last)
    }

    private static func isNumericLabel(_ label: Substring) -> Bool {
        if label.hasPrefix("0x") { return label.dropFirst(2).allSatisfy(\.isHexDigit) }
        return !label.isEmpty && label.allSatisfy { $0.isASCII && $0.isNumber }
    }

    /// Objeto do Supabase Storage (`https://<projeto>.supabase.co/storage/v1/…`).
    static func isStorageObject(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https",
              url.port == nil || url.port == 443,
              let host = url.host?.lowercased(),
              host.hasSuffix(".supabase.co"), !host.hasPrefix("."),
              url.path.hasPrefix("/storage/v1/"),
              !url.pathComponents.contains("..")
        else { return false }
        return true
    }
}
