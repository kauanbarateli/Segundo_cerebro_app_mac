// Apoio do teste de continuidade: encerra o app de teste com educação (para o WebKit gravar os
// dados) e lista janelas de alerta do sistema.
import AppKit

let arguments = CommandLine.arguments
switch arguments.dropFirst().first {
case "quit" where arguments.count == 3:
    let apps = NSRunningApplication.runningApplications(withBundleIdentifier: arguments[2])
    apps.forEach { _ = $0.terminate() }
    let limit = Date().addingTimeInterval(10)
    while apps.contains(where: { !$0.isTerminated }), Date() < limit {
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))
    }
    exit(apps.allSatisfy(\.isTerminated) ? 0 : 1)
case "alerts":
    // Os pedidos de permissão do macOS são janelas destes processos.
    let prompters: Set = ["UserNotificationCenter", "CoreServicesUIAgent", "SecurityAgent"]
    let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    for window in windows {
        if let owner = window[kCGWindowOwnerName as String] as? String, prompters.contains(owner),
           let number = window[kCGWindowNumber as String] as? Int {
            print("\(owner) \(number)")
        }
    }
default:
    exit(2)
}
