import AppKit
import ShellKit
import WebKit

/// Downloads com painel de salvar. O arquivo chega numa pasta temporária do container e só
/// ao terminar vai para o destino: uma falha não destrói o arquivo que seria substituído.
final class DownloadCoordinator: NSObject, WKDownloadDelegate {
    private struct Transfer {
        let download: WKDownload
        var temporary: URL?
        var destination: URL?
        var wasRefused = false
    }

    /// Janela onde os painéis se ancoram.
    var window: () -> NSWindow? = { nil }

    private let policy: NavigationPolicy
    private var transfers: [ObjectIdentifier: Transfer] = [:]

    init(policy: NavigationPolicy) {
        self.policy = policy
    }

    func adopt(_ download: WKDownload) {
        download.delegate = self
        transfers[ObjectIdentifier(download)] = Transfer(download: download)
        AppLog.download.info("Download iniciado: \(AppLog.host(download.originalRequest?.url), privacy: .public)")
    }

    func download(
        _ download: WKDownload,
        decideDestinationUsing response: URLResponse,
        suggestedFilename: String
    ) async -> URL? {
        // Um erro do servidor não deve ser salvo como se fosse o arquivo.
        if let status = (response as? HTTPURLResponse)?.statusCode, status >= 400 {
            transfers[ObjectIdentifier(download)]?.wasRefused = true
            return nil
        }
        guard let window = window() else { return nil }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = DownloadFileName.sanitized(suggestedFilename)
        panel.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        guard await panel.beginSheetModal(for: window) == .OK, let destination = panel.url else { return nil }

        let folder = FileManager.default.temporaryDirectory
            .appending(path: "downloads", directoryHint: .isDirectory)
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            transfers[ObjectIdentifier(download)]?.wasRefused = true
            return nil
        }
        let temporary = folder.appending(path: destination.lastPathComponent)
        transfers[ObjectIdentifier(download)]?.temporary = temporary
        transfers[ObjectIdentifier(download)]?.destination = destination
        return temporary
    }

    func download(
        _ download: WKDownload,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        decisionHandler: @escaping @MainActor @Sendable (WKDownload.RedirectPolicy) -> Void
    ) {
        if let url = request.url, policy.allowsDownload(from: url) {
            decisionHandler(.allow)
            return
        }
        AppLog.download.notice("Redirecionamento de download recusado: \(AppLog.host(request.url), privacy: .public)")
        transfers[ObjectIdentifier(download)]?.wasRefused = true
        decisionHandler(.cancel)
    }

    func downloadDidFinish(_ download: WKDownload) {
        guard let transfer = transfers.removeValue(forKey: ObjectIdentifier(download)),
              let temporary = transfer.temporary, let destination = transfer.destination
        else { return }
        defer { discard(temporary) }
        do {
            // A substituição de um arquivo existente já foi confirmada no painel.
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.moveItem(at: temporary, to: destination)
            AppLog.download.info("Download concluído")
        } catch {
            let error = error as NSError
            AppLog.download.error("Gravação falhou: \(error.domain, privacy: .public) \(error.code, privacy: .public)")
            reportFailure("O arquivo foi baixado, mas não pôde ser gravado no local escolhido.")
        }
    }

    func download(_ download: WKDownload, didFailWithError error: any Error, resumeData: Data?) {
        let transfer = transfers.removeValue(forKey: ObjectIdentifier(download))
        if let temporary = transfer?.temporary { discard(temporary) }
        let error = error as NSError
        let cancelled = error.domain == NSURLErrorDomain && error.code == NSURLErrorCancelled
        // Cancelar no painel não é erro.
        if cancelled && transfer?.wasRefused != true {
            AppLog.download.info("Download cancelado")
            return
        }
        AppLog.download.error("Download falhou: \(error.domain, privacy: .public) \(error.code, privacy: .public)")
        reportFailure("Confira sua conexão e tente baixar o arquivo de novo.")
    }

    private func discard(_ temporary: URL) {
        try? FileManager.default.removeItem(at: temporary.deletingLastPathComponent())
    }

    private func reportFailure(_ message: String) {
        guard let window = window() else { return }
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Não foi possível concluir o download"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.beginSheetModal(for: window)
    }
}
