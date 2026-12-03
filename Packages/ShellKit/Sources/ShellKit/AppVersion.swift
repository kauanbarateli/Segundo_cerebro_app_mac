/// Versão do app (CONTEXT.md): número semântico `MAIOR.MENOR.CORREÇÃO`, com pré-lançamento
/// opcional. Aceita o `v` das tags de Release e ignora metadados de build (`+…`).
public struct AppVersion: Comparable, Sendable, CustomStringConvertible {
    public let major: Int
    public let minor: Int
    public let patch: Int
    public let prerelease: [String]

    public init?(_ raw: String) {
        var text = Substring(raw)
        if text.first == "v" { text = text.dropFirst() }

        let withoutBuild = text.split(separator: "+", maxSplits: 1, omittingEmptySubsequences: false)
        if withoutBuild.count == 2, Self.identifiers(withoutBuild[1]) == nil { return nil }

        let parts = withoutBuild[0].split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
        let core = parts[0].split(separator: ".", omittingEmptySubsequences: false)
        let numbers = core.compactMap(Self.number)
        guard core.count == 3, numbers.count == 3 else { return nil }

        if parts.count == 2 {
            guard let identifiers = Self.identifiers(parts[1]) else { return nil }
            prerelease = identifiers
        } else {
            prerelease = []
        }
        (major, minor, patch) = (numbers[0], numbers[1], numbers[2])
    }

    public var description: String {
        let core = "\(major).\(minor).\(patch)"
        return prerelease.isEmpty ? core : core + "-" + prerelease.joined(separator: ".")
    }

    /// Precedência do SemVer: compara os números; empatando, o pré-lançamento vem antes da versão final.
    public static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        let left = (lhs.major, lhs.minor, lhs.patch)
        let right = (rhs.major, rhs.minor, rhs.patch)
        if left != right { return left < right }
        if lhs.prerelease.isEmpty { return false }
        if rhs.prerelease.isEmpty { return true }
        for (a, b) in zip(lhs.prerelease, rhs.prerelease) where a != b {
            switch (number(a[...]), number(b[...])) {
            case let (x?, y?): return x < y
            // Identificador numérico tem precedência menor que o textual.
            case (_?, nil): return true
            case (nil, _?): return false
            case (nil, nil): return a < b
            }
        }
        return lhs.prerelease.count < rhs.prerelease.count
    }

    /// Só dígitos ASCII: `Int` sozinho aceitaria sinal.
    private static func number(_ text: Substring) -> Int? {
        guard !text.isEmpty, text.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return Int(text)
    }

    private static func identifiers(_ text: Substring) -> [String]? {
        let items = text.split(separator: ".", omittingEmptySubsequences: false)
        let valid = items.allSatisfy { item in
            !item.isEmpty && item.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }
        }
        return valid ? items.map(String.init) : nil
    }
}
