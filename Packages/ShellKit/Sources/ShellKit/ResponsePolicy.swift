import Foundation

/// O que se sabe de uma resposta antes de exibi-la.
public struct NavigationResponseInfo: Equatable, Sendable {
    public var url: URL
    public var statusCode: Int?
    public var isMainFrame: Bool
    public var canShowMIMEType: Bool
    public var contentDisposition: String?

    public init(
        url: URL,
        statusCode: Int? = 200,
        isMainFrame: Bool = true,
        canShowMIMEType: Bool = true,
        contentDisposition: String? = nil
    ) {
        self.url = url
        self.statusCode = statusCode
        self.isMainFrame = isMainFrame
        self.canShowMIMEType = canShowMIMEType
        self.contentDisposition = contentDisposition
    }

    var isAttachment: Bool {
        guard let disposition = contentDisposition?.trimmingCharacters(in: .whitespaces).lowercased() else {
            return false
        }
        return disposition.split(separator: ";").first?.trimmingCharacters(in: .whitespaces) == "attachment"
    }
}

public enum ResponseDecision: Equatable, Sendable {
    case allow
    case download
    case serverError(status: Int)
    case deny
}

extension NavigationPolicy {
    public func decide(_ response: NavigationResponseInfo) -> ResponseDecision {
        let isSource = allowsDownload(from: response.url)
        if response.isMainFrame, isSource, let status = response.statusCode, status >= 500 {
            return .serverError(status: status)
        }
        if response.isAttachment || !response.canShowMIMEType {
            return isSource ? .download : .deny
        }
        guard response.isMainFrame else { return .allow }
        if isTrustedDocument(response.url) { return .allow }
        // Armazenamento e blob nunca viram documento principal, mesmo quando o WebKit saberia exibi-los.
        return isSource ? .download : .deny
    }
}
