import Foundation

/// Lado do app no Contrato de apresentação v1 (ADR-0003). O app escreve três marcas em `<html>`
/// e só lê a versão anunciada pela página e o tema em que ela está desenhando. Não há ponte:
/// a página não tem como chamar o app.
public enum PresentationContract {
    public static let supportedVersion = "1"
    public static let metaName = "sc-shell-contract"
    public static let shellAttribute = "data-shell"
    public static let shellValue = "macos"
    public static let glassAttribute = "data-shell-glass"
    public static let titlebarHeightProperty = "--shell-titlebar-height"
    /// Altura da faixa de título integrada, em pontos (barra unificada do macOS).
    public static let defaultTitlebarHeight = 52.0

    /// Só a versão conhecida liga o Modo Mac; ausente ou qualquer outra cai no padrão.
    public static func supports(_ metaContent: String?) -> Bool {
        metaContent?.trimmingCharacters(in: .whitespaces) == supportedVersion
    }
}

/// O que o app escreve na página.
public struct ShellMarks: Equatable, Sendable {
    public var glass: Bool
    /// Em px de CSS, já descontado o zoom da página.
    public var titlebarHeight: Double

    public init(glass: Bool, titlebarHeight: Double) {
        self.glass = glass
        self.titlebarHeight = titlebarHeight
    }

    /// Altura a informar em px de CSS: a faixa tem tamanho fixo em pontos, e o zoom da página
    /// aumenta o px. Em tela cheia não há botões de janela sobre o conteúdo, então não há faixa.
    public static func titlebarHeight(points: Double, pageZoom: Double, isFullScreen: Bool) -> Double {
        guard !isFullScreen, points > 0 else { return 0 }
        let zoom = pageZoom.isFinite && pageZoom > 0 ? pageZoom : 1
        return (points / zoom * 100).rounded() / 100
    }

    var cssTitlebarHeight: String {
        let value = max(titlebarHeight, 0)
        return value == value.rounded() ? "\(Int(value))px" : "\(value)px"
    }
}

/// O que o app lê da página, sem alterar nada.
public struct PageReport: Equatable, Sendable {
    public let supportsContract: Bool
    public let theme: PageTheme?

    public init(supportsContract: Bool, theme: PageTheme?) {
        self.supportsContract = supportsContract
        self.theme = theme
    }

    /// Resultado de `PresentationScripts.readPage`. Qualquer formato inesperado é "sem contrato".
    public init(javaScriptResult: Any?) {
        let values = javaScriptResult as? [String: Any]
        self.init(
            supportsContract: PresentationContract.supports(values?["contract"] as? String),
            theme: PageTheme(dataTheme: values?["theme"] as? String)
        )
    }
}

/// JavaScript que o app executa na página. Todo trecho confere a origem do próprio documento
/// antes de ler ou escrever, mesmo já sendo injetado só no frame principal.
public enum PresentationScripts {
    /// Define as marcas. Serve para o `WKUserScript` em `documentStart` e para atualizar ao vivo.
    public static func applyMarks(_ marks: ShellMarks, origin: WebOrigin) -> String {
        guarded(origin, body: """
            root.setAttribute(\(literal(PresentationContract.shellAttribute)), \(literal(PresentationContract.shellValue)));
            root.setAttribute(\(literal(PresentationContract.glassAttribute)), \(literal(marks.glass ? "on" : "off")));
            root.style.setProperty(\(literal(PresentationContract.titlebarHeightProperty)), \(literal(marks.cssTitlebarHeight)));
        """)
    }

    /// Tira as marcas de uma página sem contrato: ela fica exatamente como no navegador.
    public static func removeMarks(origin: WebOrigin) -> String {
        guarded(origin, body: """
            root.removeAttribute(\(literal(PresentationContract.shellAttribute)));
            root.removeAttribute(\(literal(PresentationContract.glassAttribute)));
            root.style.removeProperty(\(literal(PresentationContract.titlebarHeightProperty)));
        """)
    }

    /// Corpo de função assíncrona (`callAsyncJavaScript`) com o argumento `origin`. Espera o
    /// documento ser analisado e só lê.
    public static let readPage = """
        if (window.top !== window || location.origin !== origin) return null;
        if (document.readyState === "loading") {
            await new Promise((resolve) => document.addEventListener("DOMContentLoaded", resolve, { once: true }));
        }
        const meta = document.querySelector('meta[name="\(PresentationContract.metaName)"]');
        const root = document.documentElement;
        return {
            contract: meta ? meta.getAttribute("content") : null,
            theme: root ? root.getAttribute("data-theme") : null,
        };
        """

    private static func guarded(_ origin: WebOrigin, body: String) -> String {
        """
        (() => {
            if (window.top !== window || location.origin !== \(literal(origin.serialized))) return;
            const root = document.documentElement;
            if (!root) return;
        \(body)
        })();
        """
    }

    /// Texto como literal de JavaScript, com os escapes do JSON.
    private static func literal(_ text: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: text, options: [.fragmentsAllowed, .withoutEscapingSlashes]),
              let literal = String(data: data, encoding: .utf8)
        else { return "\"\"" }
        return literal
    }
}

extension WebOrigin {
    /// A origem como o navegador a escreve em `location.origin`: sem a porta padrão do esquema.
    public var serialized: String {
        let isDefaultPort = port == nil || port == (scheme == "https" ? 443 : 80)
        return isDefaultPort ? "\(scheme)://\(host)" : "\(scheme)://\(host):\(port!)"
    }
}
