import Foundation
import Testing
import UniformTypeIdentifiers
@testable import ShellKit

@Suite("Nome de download")
struct DownloadFileNameTests {
    @Test func preservaNomesNormais() {
        #expect(DownloadFileName.sanitized("segundo-cerebro-cofre-metade-A.txt") == "segundo-cerebro-cofre-metade-A.txt")
        #expect(DownloadFileName.sanitized("Relatório de março.pdf") == "Relatório de março.pdf")
    }

    @Test func removeCaminhoControlesEArquivoOculto() {
        #expect(DownloadFileName.sanitized("../../x.txt") == "x.txt")
        #expect(DownloadFileName.sanitized("/etc/passwd") == "etc-passwd")
        #expect(DownloadFileName.sanitized("a\\b:c.txt") == "a-b-c.txt")
        #expect(DownloadFileName.sanitized(".zshrc") == "zshrc")
        #expect(DownloadFileName.sanitized("nota\u{0}\n.txt") == "nota.txt")
        // Marca de direção usada para disfarçar extensão.
        #expect(DownloadFileName.sanitized("foto\u{202E}gpj.app") == "fotogpj.app")
    }

    @Test(arguments: ["", "   ", ".", "..", "\u{202E}"])
    func nomeVazioGanhaPadrao(raw: String) {
        #expect(DownloadFileName.sanitized(raw) == DownloadFileName.fallback)
    }

    @Test func limitaOTamanhoSemPerderAExtensao() {
        let name = DownloadFileName.sanitized(String(repeating: "é", count: 400) + ".txt")
        #expect(name.utf8.count <= DownloadFileName.maximumBytes)
        #expect(name.hasSuffix(".txt"))
    }
}

@Suite("Tipos aceitos no painel de abrir")
struct AcceptedFileTypesTests {
    @Test func traduzMIMEEExtensao() {
        let types = AcceptedFileTypes.contentTypes(mimeTypes: ["image/png", "image/jpeg"], fileExtensions: [".txt", "json"])
        #expect(types == [.png, .jpeg, .plainText, .json])
    }

    @Test func traduzFamiliasSemRepetir() {
        #expect(AcceptedFileTypes.contentTypes(mimeTypes: ["image/*", "IMAGE/*"], fileExtensions: []) == [.image])
    }

    @Test func semAcceptOuComItemDesconhecidoNaoFiltra() {
        #expect(AcceptedFileTypes.contentTypes(mimeTypes: [], fileExtensions: []).isEmpty)
        #expect(AcceptedFileTypes.contentTypes(mimeTypes: ["image/png", "isto não é mime"], fileExtensions: [""]).isEmpty)
    }
}

@Suite("Ampliação")
struct PageZoomTests {
    @Test func andaPelosDegrausERespeitaOsLimites() {
        #expect(PageZoom.larger(than: 1.0) == 1.15)
        #expect(PageZoom.smaller(than: 1.0) == 0.85)
        #expect(PageZoom.larger(than: 3.0) == 3.0)
        #expect(PageZoom.smaller(than: 0.5) == 0.5)
    }

    @Test func corrigeValoresForaDaFaixa() {
        #expect(PageZoom.clamped(10) == 3.0)
        #expect(PageZoom.clamped(0) == PageZoom.actualSize)
        #expect(PageZoom.clamped(.nan) == PageZoom.actualSize)
    }
}
