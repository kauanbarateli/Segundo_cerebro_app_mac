import Foundation
import Testing
@testable import ShellKit

private let production = NavigationPolicy(origin: .production, build: .release)
private let development = NavigationPolicy(origin: WebOrigin(validating: "http://localhost:3000")!, build: .debug)
private let site = "https://www.segundocerebroapp.com.br"
private let automaticActions: [NavigationAction] = [.redirect, .reload, .backForward]

private func decide(
    _ raw: String,
    _ action: NavigationAction = .userLink,
    frame: NavigationFrame = .main,
    download: Bool = false,
    policy: NavigationPolicy = production
) -> NavigationDecision {
    policy.decide(NavigationRequest(url: URL(string: raw)!, action: action, frame: frame, wantsDownload: download))
}

@Suite("Política de navegação · Origem canônica")
struct CanonicalOriginTests {
    @Test(arguments: NavigationAction.allCases)
    func abreOSiteEmQualquerAcao(action: NavigationAction) {
        #expect(decide(site + "/tarefas?filtro=hoje", action) == .allowInApp)
    }

    @Test func ignoraMaiusculasEPortaPadrao() {
        #expect(decide("HTTPS://WWW.SegundoCerebroApp.COM.BR/Tarefas") == .allowInApp)
        #expect(decide(site + ":443/capturar") == .allowInApp)
    }

    @Test func linkDoSiteComDownloadViraArquivo() {
        #expect(decide(site + "/api/files/read?id=1&download=1", download: true) == .download)
    }

    @Test(arguments: ["/termos-de-servico", "/privacidade", "/privacidade/origem-cadastro"])
    func paginasDeLeituraEmAbaNovaVaoAoNavegador(path: String) {
        #expect(decide(site + path, .newWindow) == .openInBrowser)
        // Na mesma janela continuam no app.
        #expect(decide(site + path, .userLink) == .allowInApp)
    }

    @Test(arguments: ["/tarefas", "/entrar", "/conhecimento?pagina=1", "/privacidades"])
    func demaisPedidosDeJanelaNovaFicamNaMesmaJanela(path: String) {
        #expect(decide(site + path, .newWindow) == .allowInApp)
    }
}

@Suite("Política de navegação · Rotas de navegador")
struct BrowserRoutePolicyTests {
    @Test(arguments: NavigationAction.allCases)
    func cadastroERecuperacaoSaemDoApp(action: NavigationAction) {
        #expect(decide(site + "/cadastro", action) == .browserRoute(.signUp))
        #expect(decide(site + "/recuperar-senha", action) == .browserRoute(.passwordRecovery))
    }

    @Test(arguments: [
        "/cadastro/", "/cadastro/confirmar", "/cadastro/definir-senha?x=1", "/CADASTRO",
        "/criar-conta", "/criar-conta?origem=x",
        "//cadastro", "/%63adastro",
    ])
    func subrotasEVariacoesDeCadastro(path: String) {
        #expect(decide(site + path) == .browserRoute(.signUp))
    }

    @Test(arguments: ["/cadastros", "/meu-cadastro", "/tarefas/cadastro", "/recuperar-senhas"])
    func nomesParecidosFicamNoApp(path: String) {
        #expect(decide(site + path) == .allowInApp)
    }

    @Test(arguments: NavigationAction.allCases)
    func googleSaiDoAppEmQualquerAcao(action: NavigationAction) {
        let url = "https://accounts.google.com/o/oauth2/v2/auth?client_id=x&state=y"
        #expect(decide(url, action) == .browserRoute(.googleConnection))
        #expect(decide(url, action, policy: development) == .browserRoute(.googleConnection))
    }

    @Test func hostParecidoComOGoogleNaoERotaDeNavegador() {
        #expect(decide("https://accounts.google.com.evil.test/o", .redirect) == .deny(.automaticExternal))
        #expect(decide("https://accounts-google.com/o", .redirect) == .deny(.automaticExternal))
    }

    @Test func enderecoNoNavegadorNuncaLevaQuery() {
        for route in BrowserRoute.allCases {
            let url = route.browserURL(in: .production)
            #expect(url.query == nil)
            #expect(url.fragment == nil)
            #expect(WebOrigin.production.contains(url))
        }
        #expect(BrowserRoute.signUp.browserURL(in: .production).absoluteString == site + "/cadastro")
        #expect(BrowserRoute.passwordRecovery.browserURL(in: .production).absoluteString == site + "/recuperar-senha")
        #expect(BrowserRoute.googleConnection.browserURL(in: .production).absoluteString == site + "/calendario")
    }

    @Test func navegacaoDoClienteNextSoContaNaOrigem() {
        #expect(production.browserRoute(forClientNavigationTo: URL(string: site + "/cadastro")!) == .signUp)
        #expect(production.browserRoute(forClientNavigationTo: URL(string: site + "/recuperar-senha?notice=1")!) == .passwordRecovery)
        #expect(production.browserRoute(forClientNavigationTo: URL(string: site + "/entrar")!) == nil)
        #expect(production.browserRoute(forClientNavigationTo: URL(string: "https://outro.test/cadastro")!) == nil)
    }
}

@Suite("Política de navegação · destinos externos")
struct ExternalDestinationTests {
    @Test(arguments: ["https://example.com/artigo", "http://example.com/", "https://calendar.google.com/event?eid=1"])
    func linkDaPessoaVaiAoNavegador(url: String) {
        #expect(decide(url, .userLink) == .openInBrowser)
        #expect(decide(url, .newWindow) == .openInBrowser)
    }

    @Test(arguments: automaticActions)
    func saidaAutomaticaERecusada(action: NavigationAction) {
        #expect(decide("https://example.com/", action) == .deny(.automaticExternal))
    }

    @Test func formularioExternoERecusado() {
        #expect(decide("https://example.com/coleta", .formSubmission) == .deny(.externalForm))
    }

    @Test(arguments: [
        "https://segundocerebroapp.com.br/",
        "https://www.segundocerebroapp.com.br.evil.test/",
        "https://evil-www.segundocerebroapp.com.br/",
        "https://www.segundocerebroapp.com.br:8443/",
        "http://www.segundocerebroapp.com.br/",
        "https://www.segundocerebroapp.com.br./",
        // Homógrafos: «е» e «о» cirílicos, e o domínio com acento (IDN).
        "https://www.sеgundocerebroapp.com.br/",
        "https://www.segundocerebrоapp.com.br/",
        "https://www.segundocérebroapp.com.br/",
        "https://www.xn--segundocrebroapp-gqb.com.br/",
    ])
    func hostParecidoNuncaEntraNoApp(url: String) {
        #expect(decide(url, .redirect) == .deny(.automaticExternal))
        #expect(decide(url, .userLink) == .openInBrowser)
    }

    @Test func credenciaisEmbutidasSaoRecusadas() {
        #expect(decide("https://usuario:senha@www.segundocerebroapp.com.br/") == .deny(.embeddedCredentials))
        #expect(decide("https://www.segundocerebroapp.com.br@evil.test/") == .deny(.embeddedCredentials))
    }

    @Test func emailSoPorAcaoDaPessoa() {
        #expect(decide("mailto:contato@example.com") == .openInBrowser)
        #expect(decide("MAILTO:contato@example.com", .newWindow) == .openInBrowser)
        #expect(decide("mailto:contato@example.com", .redirect) == .deny(.automaticExternal))
    }

    @Test(arguments: [
        "javascript:alert(1)", "JavaScript:alert(1)", "tel:+5511999999999", "ftp://example.com/x",
        "x-apple.systempreferences:com.apple.preference.security", "facetime://x", "sms:123",
        "vscode://file/etc/passwd", "ws://example.com/",
    ])
    func esquemasDesconhecidosSaoRecusados(url: String) {
        for action in NavigationAction.allCases {
            #expect(decide(url, action) == .deny(.unsupportedScheme))
        }
    }

    @Test(arguments: ["file:///etc/passwd", "FILE:///Users/x/.ssh/id_rsa"])
    func arquivosLocaisSaoRecusados(url: String) {
        #expect(decide(url) == .deny(.unsupportedScheme))
    }

    @Test(arguments: [
        "http://localhost/", "http://localhost:3000/", "https://LOCALHOST/", "http://localhost./",
        "http://app.localhost/", "http://impressora.local/", "http://intranet/", "http://nas.lan/",
        "http://127.0.0.1/", "http://127.1/", "http://2130706433/", "http://0x7f.0.0.1/", "http://0.0.0.0/",
        "http://192.168.0.1/", "http://10.0.0.5/admin", "http://169.254.169.254/latest/meta-data",
        "http://[::1]/", "http://[fe80::1]/", "https://8.8.8.8/",
    ])
    func destinosLocaisEIPsSaoRecusados(url: String) {
        #expect(decide(url, .userLink) == .deny(.localDestination))
        #expect(decide(url, .redirect) == .deny(.localDestination))
        #expect(decide(url, .userLink, frame: .subframe) == .deny(.localDestination))
    }
}

@Suite("Política de navegação · Origem de desenvolvimento")
struct DevelopmentOriginTests {
    @Test func debugCarregaAOrigemDeDesenvolvimento() {
        #expect(decide("http://localhost:3000/tarefas", .redirect, policy: development) == .allowInApp)
        #expect(decide("http://localhost:3000/recuperar-senha", policy: development) == .browserRoute(.passwordRecovery))
        #expect(decide("http://localhost:3000/termos-de-servico", .newWindow, policy: development) == .openInBrowser)
    }

    @Test(arguments: ["http://localhost:3001/", "https://localhost:3000/", "http://127.0.0.1:3000/", "http://localhost/"])
    func outraPortaOuHostLocalContinuaRecusado(url: String) {
        #expect(decide(url, policy: development) == .deny(.localDestination))
    }

    @Test func releaseNuncaAceitaOrigemDeDesenvolvimento() {
        let misconfigured = NavigationPolicy(origin: development.origin, build: .release)
        #expect(decide("http://localhost:3000/", .redirect, policy: misconfigured) == .deny(.localDestination))
        #expect(!misconfigured.isTrustedDocument(URL(string: "http://localhost:3000/")!))
    }
}

@Suite("Política de navegação · data, blob e about")
struct OpaqueDocumentTests {
    @Test func dataNuncaEDocumento() {
        for frame in NavigationFrame.allCases {
            #expect(decide("data:text/html,<script>alert(1)</script>", frame: frame) == .deny(.opaqueDocument))
        }
        #expect(decide("data:text/plain;base64,QQ==", download: true) == .deny(.opaqueDocument))
    }

    @Test func blobDaOrigemViraArquivo() {
        #expect(decide("blob:\(site)/6f1c", download: true) == .download)
        #expect(decide("blob:\(site)/6f1c", .newWindow) == .download)
        #expect(decide("blob:\(site)/6f1c", .redirect, frame: .subframe) == .allowInApp)
        #expect(decide("blob:http://localhost:3000/6f1c", download: true, policy: development) == .download)
    }

    @Test(arguments: [
        "blob:https://evil.test/6f1c",
        "blob:https://www.segundocerebroapp.com.br.evil.test/6f1c",
        "blob:http://www.segundocerebroapp.com.br/6f1c",
        "blob:https://www.segundocerebroapp.com.br:444/6f1c",
        "blob:https://www.segundocerebroapp.com.br@evil.test/6f1c",
        "blob:null/6f1c",
        "blob:http://localhost:3000/6f1c",
    ])
    func blobDeOutraOrigemERecusado(url: String) {
        #expect(decide(url, download: true) == .deny(.opaqueDocument))
    }

    @Test func aboutSoEmSubframeVazio() {
        #expect(decide("about:blank", .redirect, frame: .subframe) == .allowInApp)
        #expect(decide("about:srcdoc", .redirect, frame: .subframe) == .allowInApp)
        #expect(decide("about:blank", .newWindow) == .deny(.opaqueDocument))
        #expect(decide("about:config", frame: .subframe) == .deny(.opaqueDocument))
    }
}

@Suite("Política de navegação · armazenamento e subframes")
struct StorageAndSubframeTests {
    private let object = "https://abcd.supabase.co/storage/v1/object/sign/files/a.pdf?token=x"

    @Test(arguments: NavigationAction.allCases)
    func armazenamentoSoComoDownload(action: NavigationAction) {
        #expect(decide(object, action) == .download)
    }

    @Test(arguments: [
        "https://abcd.supabase.co/auth/v1/verify",
        "https://supabase.co/storage/v1/object/a",
        "https://abcd.supabase.co.evil.test/storage/v1/object/a",
        "https://evilsupabase.co/storage/v1/object/a",
        "http://abcd.supabase.co/storage/v1/object/a",
        "https://abcd.supabase.co:8443/storage/v1/object/a",
        "https://abcd.supabase.co/storage/v1/%2e%2e/%2e%2e/auth",
    ])
    func foraDoArmazenamentoValeARegraExterna(url: String) {
        #expect(decide(url, .redirect) == .deny(.automaticExternal))
    }

    @Test func subframeNaoMudaODocumentoPrincipal() {
        #expect(decide("https://player.example.com/v", .redirect, frame: .subframe) == .allowInApp)
        #expect(decide(site + "/cadastro", .redirect, frame: .subframe) == .allowInApp)
        #expect(decide("http://example.com/", .redirect, frame: .subframe) == .deny(.insecureSubframe))
        #expect(decide(object, .redirect, frame: .subframe) == .deny(.restrictedSubframe))
        #expect(decide("https://accounts.google.com/x", .redirect, frame: .subframe) == .deny(.restrictedSubframe))
        #expect(decide("file:///etc/passwd", frame: .subframe) == .deny(.unsupportedScheme))
    }

    @Test func downloadExternoPedidoPelaPessoaVaiAoNavegador() {
        #expect(decide("https://example.com/a.zip", download: true) == .openInBrowser)
        #expect(decide("https://example.com/a.zip", .redirect, download: true) == .deny(.automaticExternal))
    }
}
