import AppKit
import SwiftUI

/// Janela de Ajustes: a cena `Settings` do SwiftUI dentro do ciclo de vida do AppKit.
/// O item "Ajustes…" continua no menu montado pelo app.
final class SettingsPresenter {
    private let representation: NSHostingSceneRepresentation<SettingsWindowScene>

    /// Registrar antes do fim da abertura do app.
    init(model: AppearanceModel) {
        representation = NSHostingSceneRepresentation { SettingsWindowScene(model: model) }
        NSApplication.shared.addSceneRepresentation(representation)
    }

    func open() {
        NSApp.activate()
        representation.environment.openSettings()
    }
}

struct SettingsWindowScene: Scene {
    let model: AppearanceModel

    var body: some Scene {
        Settings {
            AppearanceSettingsView(model: model)
        }
    }
}
