import AppKit
import ShellKit

/// Aviso de atualização (ADR-0002): consulta a última Release pública, avisa e abre a página
/// de download. Não baixa nem instala nada. A checagem automática é silenciosa quando não há
/// o que oferecer; a pedida pelo menu sempre responde.
final class UpdateChecker {
    static let lastCheckKey = "UpdateLastAutomaticCheck"

    private let installedVersion: String
    private let session: URLSession
    private let defaults: UserDefaults
    /// Janela onde o aviso se ancora.
    private let window: () -> NSWindow?

    private var isRunning = false
    /// Um pedido do menu espera resposta, mesmo que a consulta em curso seja a automática.
    private var reportsResult = false

    init(
        installedVersion: String = AppConfiguration.version(),
        session: URLSession = UpdateChecker.makeSession(),
        defaults: UserDefaults = .standard,
        window: @escaping () -> NSWindow?
    ) {
        self.installedVersion = installedVersion
        self.session = session
        self.defaults = defaults
        self.window = window
    }

    /// Sem cookies, cache ou credenciais: cada consulta é anônima e não deixa rastro local.
    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        configuration.timeoutIntervalForResource = UpdateCheck.timeout
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }

    func checkOnLaunch() {
        let last = defaults.object(forKey: Self.lastCheckKey) as? Date
        let now = Date.now
        guard UpdateSchedule.isDue(lastCheck: last, now: now) else { return }
        // Registra a tentativa: sem rede ou com a API recusando, também não insiste no mesmo dia.
        defaults.set(now, forKey: Self.lastCheckKey)
        start()
    }

    func checkNow() {
        reportsResult = true
        start()
    }

    private func start() {
        guard !isRunning else { return }
        isRunning = true
        Task {
            let outcome = await fetch()
            log(outcome)
            await present(outcome, manual: reportsResult)
            reportsResult = false
            isRunning = false
        }
    }

    private func fetch() async -> UpdateOutcome {
        do {
            let (body, response) = try await session.data(for: UpdateCheck.request(installedVersion: installedVersion))
            guard let status = (response as? HTTPURLResponse)?.statusCode else { return .failed(.invalidResponse) }
            return UpdateCheck.evaluate(statusCode: status, body: body, installedVersion: installedVersion)
        } catch {
            return .failed(.network)
        }
    }

    /// Só a classe do resultado: nada da resposta vai para o log.
    private func log(_ outcome: UpdateOutcome) {
        switch outcome {
        case .available(let version, _):
            AppLog.update.info("Versão nova disponível: \(version.description, privacy: .public)")
        case .upToDate:
            AppLog.update.info("Sem atualização: versão em dia")
        case .noRelease:
            AppLog.update.info("Sem atualização: nenhuma Release publicada")
        case .failed(let failure):
            AppLog.update.notice("Consulta falhou: \(String(describing: failure), privacy: .public)")
        }
    }

    private func present(_ outcome: UpdateOutcome, manual: Bool) async {
        switch outcome {
        case .available(let version, let page):
            await offer(version, page: page, manual: manual)
        case .upToDate where manual:
            await inform("O app está atualizado", "A versão \(installedVersion) é a mais recente.")
        case .noRelease where manual:
            await inform(
                "Nenhuma atualização disponível",
                "Ainda não há versão publicada para baixar. Você está com a versão \(installedVersion)."
            )
        case .failed where manual:
            await inform(
                "Não foi possível verificar atualizações",
                "Confira sua conexão e tente de novo mais tarde.",
                style: .warning
            )
        case .upToDate, .noRelease, .failed:
            break
        }
    }

    private func offer(_ version: AppVersion, page: URL, manual: Bool) async {
        let alert = NSAlert()
        alert.messageText = "Há uma versão nova do Segundo Cérebro"
        alert.informativeText = """
        A versão \(version) está disponível; você está com a \(installedVersion).

        Ao abrir a versão baixada, o macOS vai pedir “Abrir Mesmo Assim” de novo, em \
        Ajustes do Sistema > Privacidade e Segurança.
        """
        alert.addButton(withTitle: "Abrir página de download")
        alert.addButton(withTitle: "Agora não").keyEquivalent = "\u{1b}"
        guard await run(alert, manual: manual) == .alertFirstButtonReturn else { return }
        if !NSWorkspace.shared.open(page) {
            AppLog.update.error("Abertura da página de download falhou")
        }
    }

    private func inform(_ title: String, _ message: String, style: NSAlert.Style = .informational) async {
        let alert = NSAlert()
        alert.alertStyle = style
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        _ = await run(alert, manual: true)
    }

    /// Sempre como sheet: um alerta modal prenderia o app inteiro, inclusive o site.
    private func run(_ alert: NSAlert, manual: Bool) async -> NSApplication.ModalResponse {
        guard let window = window() else { return .abort }
        if manual, window.isMiniaturized { window.deminiaturize(nil) }
        return await alert.beginSheetModal(for: window)
    }
}
