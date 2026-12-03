import ShellKit
import SwiftUI

/// Ajustes do Aplicativo para Mac. Não confundir com as Configurações da conta, que são do site.
struct AppearanceSettingsView: View {
    @Bindable var model: AppearanceModel
    @Environment(\.colorScheme) private var colorScheme

    private var controlsDisabled: Bool { model.reduceTransparency }

    var body: some View {
        Form {
            Section {
                Toggle("Vidro no fundo da janela", isOn: $model.glass.isEnabled)
                    .disabled(controlsDisabled)
                Group {
                    Picker("Intensidade", selection: $model.glass.style) {
                        ForEach(GlassSettings.Style.allCases, id: \.self) { style in
                            Text(style.displayName).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                    LabeledContent("Cor de tom") {
                        TintPicker(selection: $model.glass.tint, theme: previewTheme)
                    }
                    opacityControl
                }
                .disabled(controlsDisabled || !model.glass.isEnabled)
            } header: {
                Text("Aparência")
            } footer: {
                footer
            }

            Section("Prévia") {
                GlassPreview(settings: model.glass, isActive: model.isGlassActive, theme: previewTheme)
            }

            Section {
                LabeledContent("Versão do app", value: Self.versionText)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle("Ajustes")
    }

    private var previewTheme: PageTheme {
        model.pageTheme ?? (colorScheme == .dark ? .dark : .light)
    }

    private var opacityControl: some View {
        let floor = model.glass.tint.minimumOpacity
        let opacity = Binding(
            get: { model.glass.effectiveOpacity },
            set: { model.glass.opacity = $0 }
        )
        return VStack(alignment: .leading, spacing: 4) {
            LabeledContent("Opacidade") {
                HStack {
                    Slider(value: opacity, in: floor...1) { Text("Opacidade") }
                        .labelsHidden()
                        .accessibilityValue(Self.percent(model.glass.effectiveOpacity))
                    Text(Self.percent(model.glass.effectiveOpacity))
                        .monospacedDigit()
                        .frame(width: 44, alignment: .trailing)
                        .accessibilityHidden(true)
                }
            }
            Text("O mínimo deste tom é \(Self.percent(floor)): abaixo disso o texto poderia ficar difícil de ler sobre alguns papéis de parede.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var footer: some View {
        if model.reduceTransparency {
            Label(
                "“Reduzir transparência” está ligado em Ajustes do Sistema › Acessibilidade › Tela. O fundo fica sólido até que a opção seja desligada.",
                systemImage: "info.circle"
            )
        } else if model.siteSupportsContract == false {
            Label(
                "A página aberta agora não oferece o Modo Mac. A janela usa a barra padrão e fundo sólido.",
                systemImage: "info.circle"
            )
        }
    }

    private static func percent(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }

    private static var versionText: String {
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        let version = AppConfiguration.version()
        return build.map { "\(version) (\($0))" } ?? version
    }
}

/// Amostras dos tons, com o nome do escolhido ao lado.
private struct TintPicker: View {
    @Binding var selection: GlassTint
    let theme: PageTheme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: 8) {
            Text(selection.displayName)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            ForEach(GlassTint.allCases, id: \.self) { tint in
                Button {
                    selection = tint
                } label: {
                    Circle()
                        .fill(tint.swatch(for: theme).color())
                        .overlay(Circle().strokeBorder(.secondary.opacity(0.5), lineWidth: 1))
                        .frame(width: 18, height: 18)
                        .padding(3)
                        .overlay(Circle().strokeBorder(Color.accentColor, lineWidth: selection == tint ? 2 : 0))
                }
                .buttonStyle(.plain)
                .help(tint.displayName)
                .accessibilityLabel(tint.displayName)
                .accessibilityAddTraits(selection == tint ? .isSelected : [])
            }
        }
        .opacity(isEnabled ? 1 : 0.4)
    }
}

/// O fundo como a janela o desenha, sobre um papel de parede com branco, cores e preto.
private struct GlassPreview: View {
    let settings: GlassSettings
    let isActive: Bool
    let theme: PageTheme

    private var ink: Color { DesignTokens.ink(theme).color() }

    var body: some View {
        ZStack {
            wallpaper
            sample.padding(14)
        }
        .frame(height: 128)
        .clipShape(.rect(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var sample: some View {
        let text = VStack(spacing: 4) {
            Text("Texto sobre o fundo")
                .font(.headline)
            Text(caption)
                .font(.caption)
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity)

        if isActive {
            text
                .background(settings.tint.color(for: theme).color(alpha: settings.effectiveOpacity), in: .rect(cornerRadius: 8))
                .glassEffect(settings.style == .clear ? .clear : .regular, in: .rect(cornerRadius: 8))
                .environment(\.colorScheme, theme == .dark ? .dark : .light)
        } else {
            text.background(DesignTokens.canvas(theme).color(), in: .rect(cornerRadius: 8))
        }
    }

    private var caption: String {
        let name = theme == .dark ? "escuro" : "claro"
        guard isActive else { return "Fundo sólido · tema \(name)" }
        let ratio = Contrast.worstCase(
            ink: DesignTokens.ink(theme),
            tint: settings.tint.color(for: theme),
            alpha: settings.effectiveOpacity
        )
        let text = ratio.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "pt_BR")))
        return "Contraste mínimo \(text):1 · tema \(name)"
    }

    private var wallpaper: some View {
        let colors: [Color] = [.white, .yellow, .pink, .purple, .blue, .teal, .black]
        return HStack(spacing: 0) {
            ForEach(colors.indices, id: \.self) { colors[$0] }
        }
        .accessibilityHidden(true)
    }
}
