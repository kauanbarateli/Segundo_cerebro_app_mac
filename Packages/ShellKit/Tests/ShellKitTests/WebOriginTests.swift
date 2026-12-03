import Foundation
import Testing
@testable import ShellKit

@Suite("WebOrigin")
struct WebOriginTests {
    @Test func aceitaProducaoEDesenvolvimento() throws {
        #expect(WebOrigin(validating: "https://www.segundocerebroapp.com.br") != nil)
        #expect(WebOrigin(validating: "http://localhost:3000")?.isDevelopment == true)
        #expect(WebOrigin(validating: "http://127.0.0.1:3100") != nil)
    }

    @Test func recusaOrigensInvalidas() {
        #expect(WebOrigin(validating: "http://www.segundocerebroapp.com.br") == nil)
        #expect(WebOrigin(validating: "https://www.segundocerebroapp.com.br/entrar") == nil)
        #expect(WebOrigin(validating: "https://www.segundocerebroapp.com.br?x=1") == nil)
        #expect(WebOrigin(validating: "https://user@www.segundocerebroapp.com.br") == nil)
        #expect(WebOrigin(validating: "file:///etc/passwd") == nil)
        #expect(WebOrigin(validating: "") == nil)
    }

    @Test func comparaOrigemExata() throws {
        let origin = WebOrigin.production
        #expect(origin.contains(URL(string: "https://www.segundocerebroapp.com.br/tarefas")!))
        #expect(origin.contains(URL(string: "https://www.segundocerebroapp.com.br:443/")!))
        #expect(!origin.contains(URL(string: "https://segundocerebroapp.com.br/")!))
        #expect(!origin.contains(URL(string: "http://www.segundocerebroapp.com.br/")!))
        #expect(!origin.contains(URL(string: "https://www.segundocerebroapp.com.br.evil.test/")!))
    }
}
