// swift-tools-version: 6.0
import PackageDescription

// Regras puras do invólucro: origem, política de navegação e afins. Sem AppKit nem WebKit,
// para testar com `swift test` sem abrir o app.
let package = Package(
    name: "ShellKit",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "ShellKit", targets: ["ShellKit"])
    ],
    targets: [
        .target(name: "ShellKit"),
        .testTarget(name: "ShellKitTests", dependencies: ["ShellKit"]),
    ]
)
