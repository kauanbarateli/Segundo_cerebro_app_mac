import Foundation
import Testing
@testable import ShellKit

private let policy = NavigationPolicy(origin: .production, build: .release)
private let site = URL(string: "https://www.segundocerebroapp.com.br/tarefas")!
private let storage = URL(string: "https://abcd.supabase.co/storage/v1/object/sign/files/a.png")!
private let foreign = URL(string: "https://example.com/a")!

@Suite("Política de respostas")
struct ResponsePolicyTests {
    @Test func paginaDoSiteEExibida() {
        #expect(policy.decide(NavigationResponseInfo(url: site)) == .allow)
        #expect(policy.decide(NavigationResponseInfo(url: site, statusCode: 404)) == .allow)
    }

    @Test(arguments: [500, 502, 503, 504])
    func erroDoServidorNoDocumentoPrincipal(status: Int) {
        #expect(policy.decide(NavigationResponseInfo(url: site, statusCode: status)) == .serverError(status: status))
        #expect(policy.decide(NavigationResponseInfo(url: site, statusCode: status, isMainFrame: false)) == .allow)
    }

    @Test(arguments: ["attachment", "ATTACHMENT; filename=\"a.txt\"", " attachment ;filename*=UTF-8''a"])
    func anexoViraDownload(disposition: String) {
        #expect(policy.decide(NavigationResponseInfo(url: site, contentDisposition: disposition)) == .download)
        #expect(policy.decide(NavigationResponseInfo(url: storage, contentDisposition: disposition)) == .download)
        #expect(policy.decide(NavigationResponseInfo(url: foreign, contentDisposition: disposition)) == .deny)
    }

    @Test func inlineContinuaNaPagina() {
        let response = NavigationResponseInfo(url: site, contentDisposition: "inline; filename=\"attachment.txt\"")
        #expect(policy.decide(response) == .allow)
    }

    @Test func tipoNaoExibivelViraDownload() {
        #expect(policy.decide(NavigationResponseInfo(url: site, canShowMIMEType: false)) == .download)
        #expect(policy.decide(NavigationResponseInfo(url: foreign, isMainFrame: false, canShowMIMEType: false)) == .deny)
    }

    @Test func armazenamentoExibivelAindaAssimViraDownload() {
        #expect(policy.decide(NavigationResponseInfo(url: storage)) == .download)
    }

    @Test func documentoPrincipalDeForaNuncaEExibido() {
        #expect(policy.decide(NavigationResponseInfo(url: foreign)) == .deny)
        #expect(policy.decide(NavigationResponseInfo(url: foreign, isMainFrame: false)) == .allow)
    }
}

@Suite("Falhas de página")
struct PageFailureTests {
    @Test(arguments: [NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost,
                      NSURLErrorCannotConnectToHost, NSURLErrorCannotFindHost, NSURLErrorTimedOut])
    func errosDeRedeSaoSemConexao(code: Int) {
        #expect(PageFailure(errorDomain: NSURLErrorDomain, code: code) == .offline)
    }

    @Test func cancelamentoETrocaDePoliticaNaoSaoFalha() {
        #expect(PageFailure(errorDomain: NSURLErrorDomain, code: NSURLErrorCancelled) == nil)
        #expect(PageFailure(errorDomain: "WebKitErrorDomain", code: 102) == nil)
    }

    @Test func demaisErrosSaoFalhaDeCarga() {
        #expect(PageFailure(errorDomain: NSURLErrorDomain, code: NSURLErrorSecureConnectionFailed) == .loadFailed)
        #expect(PageFailure(errorDomain: NSURLErrorDomain, code: NSURLErrorServerCertificateUntrusted) == .loadFailed)
        #expect(PageFailure(errorDomain: "WebKitErrorDomain", code: 101) == .loadFailed)
    }
}

@Suite("Fontes de download")
struct DownloadSourceTests {
    @Test(arguments: [
        "https://www.segundocerebroapp.com.br/api/files/read?id=1",
        "blob:https://www.segundocerebroapp.com.br/6f1c",
        "https://abcd.supabase.co/storage/v1/object/sign/files/a.pdf",
    ])
    func aceitaOrigemBlobEArmazenamento(url: String) {
        #expect(policy.allowsDownload(from: URL(string: url)!))
    }

    @Test(arguments: [
        "https://example.com/a.zip", "file:///etc/passwd", "data:text/plain,a",
        "blob:https://example.com/6f1c", "http://localhost:3000/a",
    ])
    func recusaOResto(url: String) {
        #expect(!policy.allowsDownload(from: URL(string: url)!))
    }
}
