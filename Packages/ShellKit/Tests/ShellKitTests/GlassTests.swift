import Foundation
import Testing
@testable import ShellKit

@Suite("Contraste")
struct ContrastTests {
    @Test func extremosDaWCAG() {
        #expect(abs(SRGBColor.black.contrastRatio(with: .white) - 21) < 0.001)
        #expect(SRGBColor.white.contrastRatio(with: .white) == 1)
    }

    /// Razões dos tokens sólidos publicadas pelo site (docs/implementation/modo-mac-contrato-v1.md).
    @Test func reproduzAsRazoesDoDesignSystem() {
        #expect(abs(DesignTokens.ink(.light).contrastRatio(with: DesignTokens.canvas(.light)) - 16.60) < 0.01)
        #expect(abs(DesignTokens.ink(.dark).contrastRatio(with: DesignTokens.canvas(.dark)) - 17.19) < 0.01)
    }

    @Test func compoeComOArredondamentoDoValidador() {
        let half = DesignTokens.canvas(.light).composited(over: .black, alpha: 0.52)
        #expect(half == SRGBColor(0x7F7F7E))
    }

    @Test func textoNoMeioDosExtremosNaoTemGarantia() {
        let gray = SRGBColor(0x808080)
        #expect(Contrast.worstCase(ink: gray, tint: .white, alpha: 0.2) == 1)
        #expect(Contrast.minimumOpacityPercent(ink: gray, tint: .white) == nil)
    }
}

@Suite("Tons do Vidro")
struct GlassTintTests {
    /// Na curva do sRGB, o tom neutro reproduz o piso que o lado web publicou (52% no claro,
    /// 60% no escuro). A tela com gama 2,2 sobe o escuro para 63%: o app usa o maior.
    @Test(arguments: [(PageTheme.light, 52, 52), (.dark, 60, 63)])
    func pisoNeutroPartirDoDoSite(theme: PageTheme, site: Int, app: Int) {
        let ink = DesignTokens.ink(theme)
        let canvas = DesignTokens.canvas(theme)
        let onlySRGB = (0...100).first { percent in
            [SRGBColor.black, .white].allSatisfy {
                ink.contrastRatio(with: canvas.composited(over: $0, alpha: Double(percent) / 100)) >= 4.5
            }
        }
        #expect(onlySRGB == site)
        #expect(Contrast.minimumOpacityPercent(ink: ink, tint: canvas) == app)
    }

    @Test(arguments: [
        (GlassTint.neutral, 63), (.stone, 68), (.blue, 66), (.teal, 67), (.violet, 66), (.amber, 66),
    ])
    func pisoDeCadaTom(tint: GlassTint, percent: Int) {
        #expect(tint.minimumOpacity == Double(percent) / 100)
    }

    @Test(arguments: GlassTint.allCases, PageTheme.allCases)
    func noPisoOTextoCumpreAA(tint: GlassTint, theme: PageTheme) {
        let ratio = Contrast.worstCase(ink: DesignTokens.ink(theme), tint: tint.color(for: theme), alpha: tint.minimumOpacity)
        #expect(ratio >= Contrast.bodyTextFloor)
    }

    /// O pior caso nos extremos vale para qualquer papel de parede entre eles.
    @Test(arguments: GlassTint.allCases, PageTheme.allCases)
    func qualquerPapelDeParedeCumpreAA(tint: GlassTint, theme: PageTheme) {
        let text = DesignTokens.ink(theme).relativeLuminance
        let color = tint.color(for: theme)
        let levels = Array(stride(from: 0.0, through: 255, by: 51))
        for red in levels {
            for green in levels {
                for blue in levels {
                    let wallpaper = SRGBColor(red: red, green: green, blue: blue)
                    for space in BlendSpace.allCases {
                        let background = color.luminance(over: wallpaper, alpha: tint.minimumOpacity, in: space)
                        let ratio = (max(text, background) + 0.05) / (min(text, background) + 0.05)
                        #expect(ratio >= Contrast.bodyTextFloor)
                    }
                }
            }
        }
    }

    @Test func tonsColoridosVemDosTokens() {
        // 12% de `info` claro (#3f6fd8) sobre `canvas` claro (#f5f5f2).
        #expect(GlassTint.blue.color(for: .light) == SRGBColor(0xDFE5EF))
        #expect(GlassTint.stone.color(for: .dark) == SRGBColor(0x232321))
    }
}

@Suite("Preferências do Vidro")
struct GlassSettingsTests {
    private func defaults() -> UserDefaults {
        let name = "ShellKitTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func padraoEDesligado() {
        let settings = GlassSettings(defaults: defaults())
        #expect(!settings.isEnabled)
        #expect(settings.style == .regular)
        #expect(settings.tint == .neutral)
        #expect(settings.opacity == GlassSettings.defaultOpacity)
        #expect(!settings.isGlassActive(reduceTransparency: false))
    }

    @Test func salvaELe() {
        let store = defaults()
        var settings = GlassSettings()
        settings.isEnabled = true
        settings.style = .clear
        settings.tint = .violet
        settings.opacity = 0.83
        settings.save(to: store)
        #expect(GlassSettings(defaults: store) == settings)
    }

    @Test func valoresDesconhecidosCaemNoPadrao() {
        let store = defaults()
        store.set("frosted", forKey: GlassSettings.Key.style)
        store.set("arco-iris", forKey: GlassSettings.Key.tint)
        store.set(-3.0, forKey: GlassSettings.Key.opacity)
        let settings = GlassSettings(defaults: store)
        #expect(settings.style == .regular)
        #expect(settings.tint == .neutral)
        #expect(settings.opacity == GlassSettings.defaultOpacity)
    }

    @Test(arguments: [0.0, 0.1, 0.62, .nan, -1])
    func opacidadeNuncaFicaAbaixoDoPiso(requested: Double) {
        var settings = GlassSettings()
        settings.opacity = requested
        #expect(settings.effectiveOpacity >= settings.tint.minimumOpacity)
        #expect(settings.effectiveOpacity <= 1)
    }

    @Test func trocarDeTomReaplicaOPiso() {
        var settings = GlassSettings()
        settings.opacity = 0.63
        #expect(settings.effectiveOpacity == 0.63)
        settings.tint = .stone
        #expect(settings.effectiveOpacity == 0.68)
        // A escolha não é apagada: voltando ao tom anterior, volta o valor.
        settings.tint = .neutral
        #expect(settings.effectiveOpacity == 0.63)
    }

    @Test func reduzirTransparenciaDesligaSemApagarAEscolha() {
        var settings = GlassSettings()
        settings.isEnabled = true
        #expect(settings.isGlassActive(reduceTransparency: false))
        #expect(!settings.isGlassActive(reduceTransparency: true))
        #expect(settings.isEnabled)
    }
}

@Suite("Duplo clique na barra de título")
struct TitlebarDoubleClickTests {
    @Test(arguments: [
        ("Maximize", false, TitlebarDoubleClickAction.zoom),
        ("Fill", false, .fill),
        ("Minimize", false, .minimize),
        ("None", true, .nothing),
        (nil, true, .minimize),
        (nil, false, .zoom),
        ("Outro", false, .zoom),
    ] as [(String?, Bool, TitlebarDoubleClickAction)])
    func segueAPreferencia(preference: String?, legacy: Bool, expected: TitlebarDoubleClickAction) {
        #expect(TitlebarDoubleClickAction(preference: preference, legacyMinimize: legacy) == expected)
    }
}
