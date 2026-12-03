import Foundation
import JavaScriptCore
import Testing
@testable import ShellKit

@Suite("Contrato de apresentação")
struct PresentationContractTests {
    @Test(arguments: [
        ("1", true), (" 1 ", true), ("2", false), ("0", false), ("1.0", false), ("", false), (nil, false),
    ] as [(String?, Bool)])
    func soAVersaoConhecidaLigaOModoMac(content: String?, expected: Bool) {
        #expect(PresentationContract.supports(content) == expected)
    }

    @Test func leituraDaPagina() {
        let report = PageReport(javaScriptResult: ["contract": "1", "theme": "dark"])
        #expect(report == PageReport(supportsContract: true, theme: .dark))
        #expect(PageReport(javaScriptResult: ["contract": NSNull(), "theme": "azul"])
            == PageReport(supportsContract: false, theme: nil))
        #expect(PageReport(javaScriptResult: nil) == PageReport(supportsContract: false, theme: nil))
        #expect(PageReport(javaScriptResult: "1") == PageReport(supportsContract: false, theme: nil))
    }

    @Test func alturaDaFaixaAcompanhaZoomETelaCheia() {
        #expect(ShellMarks.titlebarHeight(points: 52, pageZoom: 1, isFullScreen: false) == 52)
        #expect(ShellMarks.titlebarHeight(points: 52, pageZoom: 2, isFullScreen: false) == 26)
        #expect(ShellMarks.titlebarHeight(points: 52, pageZoom: 1.5, isFullScreen: false) == 34.67)
        #expect(ShellMarks.titlebarHeight(points: 52, pageZoom: 0.5, isFullScreen: false) == 104)
        #expect(ShellMarks.titlebarHeight(points: 52, pageZoom: 0, isFullScreen: false) == 52)
        #expect(ShellMarks.titlebarHeight(points: 52, pageZoom: 1, isFullScreen: true) == 0)
    }

    @Test func origemComoONavegadorEscreve() {
        #expect(WebOrigin.production.serialized == "https://www.segundocerebroapp.com.br")
        #expect(WebOrigin(validating: "https://exemplo.com.br:443")!.serialized == "https://exemplo.com.br")
        #expect(WebOrigin(validating: "http://localhost:3000")!.serialized == "http://localhost:3000")
        #expect(WebOrigin(validating: "HTTP://LocalHost:80")!.serialized == "http://localhost")
    }
}

/// Roda os scripts de verdade contra uma página de mentira: é o que garante que a injeção não
/// escreve nada em outra origem.
@Suite("Scripts injetados")
struct PresentationScriptsTests {
    private let origin = WebOrigin(validating: "http://localhost:3000")!
    private let marks = ShellMarks(glass: true, titlebarHeight: 52)

    private func page(
        origin: String,
        isTopFrame: Bool = true,
        meta: String? = nil,
        theme: String? = nil
    ) -> JSContext {
        let context = JSContext()!
        context.exceptionHandler = { _, error in Issue.record("Erro no script: \(String(describing: error))") }
        context.setObject(origin, forKeyedSubscript: "pageOrigin" as NSString)
        context.setObject(isTopFrame, forKeyedSubscript: "isTop" as NSString)
        context.setObject(meta ?? NSNull(), forKeyedSubscript: "metaContent" as NSString)
        context.setObject(theme ?? NSNull(), forKeyedSubscript: "pageTheme" as NSString)
        context.evaluateScript("""
            var attributes = {}, style = {};
            if (pageTheme !== null) attributes["data-theme"] = pageTheme;
            var window = {}; window.top = isTop ? window : {};
            var location = { origin: pageOrigin };
            var document = {
                readyState: "complete",
                documentElement: {
                    setAttribute: (name, value) => { attributes[name] = value; },
                    getAttribute: (name) => name in attributes ? attributes[name] : null,
                    removeAttribute: (name) => { delete attributes[name]; },
                    style: {
                        setProperty: (name, value) => { style[name] = value; },
                        removeProperty: (name) => { delete style[name]; },
                    },
                },
                querySelector: (selector) => selector === 'meta[name="sc-shell-contract"]' && metaContent !== null
                    ? { getAttribute: () => metaContent } : null,
            };
            """)
        return context
    }

    private func written(_ context: JSContext) -> [String: String] {
        let values = context.evaluateScript("Object.assign({}, attributes, style)")!.toDictionary() ?? [:]
        return values as? [String: String] ?? [:]
    }

    private func read(_ context: JSContext) -> PageReport {
        context.setObject(origin.serialized, forKeyedSubscript: "expected" as NSString)
        context.evaluateScript("""
            var result = "pendente";
            (async function (origin) {
            \(PresentationScripts.readPage)
            })(expected).then((value) => { result = value; });
            """)
        let result = context.objectForKeyedSubscript("result")!
        return PageReport(javaScriptResult: result.isNull ? nil : result.toDictionary())
    }

    @Test func escreveAsTresMarcasNaOrigemCanonica() {
        let context = page(origin: "http://localhost:3000")
        context.evaluateScript(PresentationScripts.applyMarks(marks, origin: origin))
        #expect(written(context) == ["data-shell": "macos", "data-shell-glass": "on", "--shell-titlebar-height": "52px"])
    }

    @Test func atualizaOVidroEAAltura() {
        let context = page(origin: "http://localhost:3000")
        context.evaluateScript(PresentationScripts.applyMarks(marks, origin: origin))
        context.evaluateScript(PresentationScripts.applyMarks(ShellMarks(glass: false, titlebarHeight: 34.67), origin: origin))
        #expect(written(context)["data-shell-glass"] == "off")
        #expect(written(context)["--shell-titlebar-height"] == "34.67px")
    }

    @Test(arguments: [
        "http://localhost:3001", "https://localhost:3000", "http://127.0.0.1:3000",
        "https://www.segundocerebroapp.com.br", "https://accounts.google.com", "null",
    ])
    func naoEscreveEmOutraOrigem(other: String) {
        let context = page(origin: other)
        context.evaluateScript(PresentationScripts.applyMarks(marks, origin: origin))
        #expect(written(context).isEmpty)
    }

    @Test func naoEscreveEmFrameInterno() {
        let context = page(origin: "http://localhost:3000", isTopFrame: false)
        context.evaluateScript(PresentationScripts.applyMarks(marks, origin: origin))
        #expect(written(context).isEmpty)
    }

    @Test func origemEntraComoLiteral() {
        let script = PresentationScripts.applyMarks(marks, origin: .production)
        #expect(script.contains(#"location.origin !== "https://www.segundocerebroapp.com.br""#))
    }

    @Test func removeSoAsMarcasDoApp() {
        let context = page(origin: "http://localhost:3000", theme: "light")
        context.evaluateScript(PresentationScripts.applyMarks(marks, origin: origin))
        context.evaluateScript(PresentationScripts.removeMarks(origin: origin))
        #expect(written(context) == ["data-theme": "light"])
    }

    @Test func leVersaoETemaSemEscrever() {
        let context = page(origin: "http://localhost:3000", meta: "1", theme: "dark")
        #expect(read(context) == PageReport(supportsContract: true, theme: .dark))
        #expect(written(context) == ["data-theme": "dark"])
    }

    @Test func semMarcadorNaoHaContrato() {
        #expect(read(page(origin: "http://localhost:3000", theme: "light"))
            == PageReport(supportsContract: false, theme: .light))
    }

    @Test func naoLeOutraOrigem() {
        #expect(read(page(origin: "https://exemplo.com", meta: "1", theme: "dark"))
            == PageReport(supportsContract: false, theme: nil))
    }
}
