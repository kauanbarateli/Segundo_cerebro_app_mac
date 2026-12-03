import Foundation
import Testing
@testable import ShellKit

private let releases = "https://github.com/kauanbarateli/Segundo_cerebro_app_mac/releases"

private func body(
    tag: String = "v0.2.0",
    page: String = "\(releases)/tag/v0.2.0",
    draft: Bool = false,
    prerelease: Bool = false
) -> Data {
    // Campos extras como os da API real, que o parsing ignora.
    Data("""
    {"id": 1, "name": "x", "tag_name": "\(tag)", "html_url": "\(page)",
     "draft": \(draft), "prerelease": \(prerelease), "assets": []}
    """.utf8)
}

@Suite("Versão do app")
struct AppVersionTests {
    @Test func leComESemPrefixoDeTag() throws {
        #expect(try #require(AppVersion("v0.1.0")) == AppVersion("0.1.0"))
        #expect(AppVersion("12.3.45")?.description == "12.3.45")
        #expect(AppVersion("1.0.0-beta.2+7")?.description == "1.0.0-beta.2")
    }

    @Test(arguments: [
        "", "v", "1", "1.2", "1.2.3.4", "1..3", "a.b.c", "-1.0.0", "+1.0.0", "1.-2.0", "1.0.0-", "1.0.0-a..b",
        "1.0.0+", "vv1.0.0", " 1.0.0", "1.0.0 ", "1.0.0-é", "١.0.0", "99999999999999999999.0.0",
    ])
    func recusaOQueNaoEVersao(raw: String) {
        #expect(AppVersion(raw) == nil)
    }

    @Test(arguments: [
        ("0.0.1", "0.1.0"), ("0.1.0", "0.1.1"), ("0.9.0", "0.10.0"), ("0.99.99", "1.0.0"),
        ("1.0.0-alpha", "1.0.0"), ("1.0.0-alpha", "1.0.0-alpha.1"), ("1.0.0-alpha.1", "1.0.0-alpha.beta"),
        ("1.0.0-beta.2", "1.0.0-beta.11"), ("1.0.0-rc.1", "1.0.1-alpha"),
    ])
    func ordenaComoSemVer(older: String, newer: String) throws {
        let older = try #require(AppVersion(older))
        let newer = try #require(AppVersion(newer))
        #expect(older < newer)
        #expect(!(newer < older))
    }

    @Test func igualNaoEMaior() throws {
        let version = try #require(AppVersion("1.2.3"))
        #expect(!(version < version))
        #expect(AppVersion("1.2.3+a") == AppVersion("v1.2.3+b"))
    }
}

@Suite("Consulta de atualização")
struct UpdateCheckTests {
    @Test func requisicaoSoLevaNomeGenericoEVersao() {
        let request = UpdateCheck.request(installedVersion: "0.1.0")
        #expect(request.url?.absoluteString == "https://api.github.com/repos/kauanbarateli/Segundo_cerebro_app_mac/releases/latest")
        #expect(request.httpMethod == "GET")
        #expect(request.httpBody == nil)
        #expect(request.allHTTPHeaderFields == [
            "User-Agent": "SegundoCerebroMac/0.1.0",
            "Accept": "application/vnd.github+json",
            "Accept-Language": "pt-BR",
        ])
        #expect(!request.httpShouldHandleCookies)
        #expect(request.timeoutInterval == 10)
    }

    @Test func versaoMaisNovaEOferecida() throws {
        let outcome = UpdateCheck.evaluate(statusCode: 200, body: body(), installedVersion: "0.1.0")
        #expect(outcome == .available(
            version: try #require(AppVersion("0.2.0")),
            page: try #require(URL(string: "\(releases)/tag/v0.2.0"))
        ))
    }

    @Test(arguments: ["0.2.0", "0.3.0"])
    func igualOuMaisAntigaNaoAvisa(installed: String) {
        #expect(UpdateCheck.evaluate(statusCode: 200, body: body(), installedVersion: installed) == .upToDate)
    }

    @Test func semReleaseNaoEErro() {
        let notFound = Data(#"{"message":"Not Found","status":"404"}"#.utf8)
        #expect(UpdateCheck.evaluate(statusCode: 404, body: notFound, installedVersion: "0.1.0") == .noRelease)
    }

    @Test func rascunhoEPreLancamentoNaoSaoOferecidos() {
        #expect(UpdateCheck.evaluate(statusCode: 200, body: body(draft: true), installedVersion: "0.1.0") == .noRelease)
        #expect(UpdateCheck.evaluate(statusCode: 200, body: body(prerelease: true), installedVersion: "0.1.0") == .noRelease)
    }

    @Test(arguments: [403, 429, 500, 204])
    func outrosStatusSaoFalha(status: Int) {
        #expect(UpdateCheck.evaluate(statusCode: status, body: body(), installedVersion: "0.1.0") == .failed(.httpStatus(status)))
    }

    @Test(arguments: ["", "<html></html>", "[]", "{}", #"{"tag_name":"v9.0.0"}"#])
    func respostaIlegivelEFalha(raw: String) {
        #expect(UpdateCheck.evaluate(statusCode: 200, body: Data(raw.utf8), installedVersion: "0.1.0") == .failed(.invalidResponse))
    }

    @Test func versaoIlegivelEFalha() {
        #expect(UpdateCheck.evaluate(statusCode: 200, body: body(tag: "nightly"), installedVersion: "0.1.0") == .failed(.invalidVersion))
        #expect(UpdateCheck.evaluate(statusCode: 200, body: body(), installedVersion: "0") == .failed(.invalidVersion))
    }

    @Test func paginaForaDoRepositorioNaoEAberta() {
        let outcome = UpdateCheck.evaluate(statusCode: 200, body: body(page: "https://example.com/x"), installedVersion: "0.1.0")
        #expect(outcome == .failed(.untrustedPage))
    }

    @Test(arguments: ["\(releases)/tag/v0.2.0", "\(releases)/latest", "https://GitHub.com/kauanbarateli/Segundo_cerebro_app_mac/releases/tag/v1.0.0"])
    func aceitaPaginasDeRelease(raw: String) throws {
        #expect(UpdateCheck.isTrustedReleasePage(try #require(URL(string: raw))))
    }

    @Test(arguments: [
        "http://github.com/kauanbarateli/Segundo_cerebro_app_mac/releases/tag/v1.0.0",
        "https://github.com.evil.example/kauanbarateli/Segundo_cerebro_app_mac/releases/tag/v1.0.0",
        "https://evilgithub.com/kauanbarateli/Segundo_cerebro_app_mac/releases/tag/v1.0.0",
        "https://www.github.com/kauanbarateli/Segundo_cerebro_app_mac/releases/tag/v1.0.0",
        "https://github.com@evil.example/kauanbarateli/Segundo_cerebro_app_mac/releases/tag/v1.0.0",
        "https://x@github.com/kauanbarateli/Segundo_cerebro_app_mac/releases/tag/v1.0.0",
        "https://github.com:8443/kauanbarateli/Segundo_cerebro_app_mac/releases/tag/v1.0.0",
        "https://github.com/outra/Segundo_cerebro_app_mac/releases/tag/v1.0.0",
        "https://github.com/kauanbarateli/Segundo_cerebro_app_mac_falso/releases/tag/v1.0.0",
        "https://github.com/kauanbarateli/Segundo_cerebro_app_mac",
        "https://github.com/kauanbarateli/Segundo_cerebro_app_mac/releases/",
        "https://github.com/kauanbarateli/Segundo_cerebro_app_mac/releases/../../../outra/repo",
        "https://github.com/kauanbarateli/Segundo_cerebro_app_mac/releases/%2e%2e/%2e%2e/%2e%2e/outra",
        "https://github.com/kauanbarateli/Segundo_cerebro_app_mac/releases/tag/v1.0.0?redirect=x",
        "https://github.com/kauanbarateli/Segundo_cerebro_app_mac/releases/tag/v1.0.0#x",
        "file:///kauanbarateli/Segundo_cerebro_app_mac/releases/tag/v1.0.0",
        "javascript:alert(1)",
    ])
    func recusaPaginasQueNaoSaoDeRelease(raw: String) throws {
        #expect(!UpdateCheck.isTrustedReleasePage(try #require(URL(string: raw))))
    }
}

@Suite("Frequência da checagem automática")
struct UpdateScheduleTests {
    private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

    @Test func primeiraVezRoda() {
        #expect(UpdateSchedule.isDue(lastCheck: nil, now: now))
    }

    @Test func noMaximoUmaVezPorDia() {
        #expect(!UpdateSchedule.isDue(lastCheck: now, now: now))
        #expect(!UpdateSchedule.isDue(lastCheck: now - UpdateSchedule.interval + 1, now: now))
        #expect(UpdateSchedule.isDue(lastCheck: now - UpdateSchedule.interval, now: now))
    }

    @Test func registroNoFuturoNaoSuspende() {
        #expect(UpdateSchedule.isDue(lastCheck: now + 3600, now: now))
    }
}
