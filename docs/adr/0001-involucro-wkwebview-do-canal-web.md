# ADR-0001 — O app é um invólucro WKWebView do Canal web

**Status:** aceito em 02/12/2026.

## Contexto

O Segundo Cérebro é um monolito Next.js 15 com sessão em cookie `HttpOnly`, Server Actions com checagem exata de `Origin` contra `APP_URL`, Route Handlers e Supabase. `output: 'export'` não suporta essas partes. O objetivo é ter o app no Mac o quanto antes, com os mesmos dados do navegador.

## Decisão

App Swift 6 (AppKit para janela e `WKWebView`, SwiftUI para os Ajustes) que carrega a Origem canônica hospedada como documento principal, com armazenamento persistente padrão do WebKit. O app não é um Canal novo: as ações continuam passando pelo Canal web. Sem ponte JS da página para o app.

## Alternativas

- **Tauri 2:** mesmo WebKit no Mac, mais uma camada Rust; só compensa com Windows/Linux.
- **Electron:** Chromium embutido, pacote maior e runtime para manter; só se houver incompatibilidade essencial no WebKit.
- **SwiftUI 100% nativo:** reescreveria editor, telas e o Cofre e exigiria API de cliente nativo.

## Consequências

- Mudanças de interface chegam pelo deploy web, sem reinstalar o app.
- O app precisa tratar no lado nativo: `target=_blank`, painéis de arquivo, downloads (`blob:` e anexos), Rotas de navegador e estados de erro.
- Eventos de domínio não distinguem Mac de navegador até que haja motivo e decisão própria.
