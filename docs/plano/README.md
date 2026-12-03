# Plano — Segundo Cérebro para Mac v0.1

Fechado em 02/12/2026 após investigação técnica (doc de 02/12 no Codex) e sessão de grilling com o mantenedor. Este arquivo é a referência de escopo; decisões difíceis de reverter estão nos [ADRs](../adr/).

## Decisões

| Tema | Decisão |
| --- | --- |
| Público | Download público desde a v1 ([ADR-0002](../adr/0002-distribuicao-publica-ad-hoc.md)) |
| Conta Apple | Time gratuito: assinatura ad hoc, sem notarização |
| Arquitetura | Swift 6 + AppKit/`WKWebView` + SwiftUI nos Ajustes ([ADR-0001](../adr/0001-involucro-wkwebview-do-canal-web.md)) |
| Sistema | Só macOS 27, Apple Silicon (`arm64`) |
| Identidade | `com.kauanbarateli.segundocerebro`, "Segundo Cérebro", executável `SegundoCerebro`, 0.1.0 |
| Escopo v1 | Janela única com restauração; ícone "2"; menus; ⌘K fica com o site; estados de carregamento/offline/erro/WebKit encerrado; Links externos no navegador; upload e download nativos |
| Fora da v1 | Barra de menus, atalho global, notificações, badge, várias janelas/abas, Universal Links, Sparkle, modo offline |
| Mudança web | Permitida só para o Modo Mac ([ADR-0003](../adr/0003-contrato-de-apresentacao-unidirecional.md)); o site no navegador não muda |
| Barra de título | Integrada no padrão Apple: botões de janela sobre a faixa reservada pelo site |
| Vidro | Fundo geral em Liquid Glass; superfícies sólidas. Ajustes: ligar/desligar, intensidade (Regular/Transparente), cor de tom, opacidade. **Desligado** por padrão. Respeita "Reduzir transparência". Opacidade com piso que mantém contraste ≥ 4,5:1 |
| Ajustes | Janela nativa ⌘, (Aparência). "Configurações da conta…" (⇧⌘,) abre `/configuracoes` do site |
| Google Calendar | Rota de navegador ([ADR-0004](../adr/0004-rotas-de-navegador.md)) |
| Cadastro / recuperação | Rotas de navegador |
| Cofre | Liberado no app, sem teste dedicado (decisão do mantenedor) |
| Canal | O app não é Canal novo; eventos continuam "web" |
| Sandbox | App Sandbox + Hardened Runtime ligados |
| Testes | Release → produção fixa. Debug → `http://localhost:3000` (demo, testes automatizados). Fluxos autenticados reais por checklist manual do mantenedor em produção |
| Repositórios | App e docs neste repo (público). Mudança do Modo Mac no repo web, em branch própria; coordenador integra na `main` do web; **o deploy web é feito pelo mantenedor no final** |
| Atualização | Aviso pela API pública de Releases + abrir página de download |
| Telemetria | Nenhuma |
| Git | SSH `github-pessoal`, sem `gh`, commits sem coautoria |

## Arquitetura do app

```text
SegundoCerebro.app (sandbox, hardened runtime)
├─ AppDelegate · ciclo de vida, menus, Ajustes, aviso de atualização
├─ MainWindowController · janela, barra integrada, Vidro, estados
│   └─ WKWebView (data store persistente) → Origem canônica
│       ├─ NavigationDelegate · política (ShellKit), Rotas de navegador, downloads
│       ├─ UIDelegate · target=_blank, painel de arquivos
│       └─ WKUserScript · Contrato de apresentação v1 (só escreve marcas)
└─ ShellKit (Swift package, testável) · WebOrigin, NavigationPolicy, BrowserRoutes, versões, contraste
```

## Sequência e sessões

| Ticket | Sessão | Depende de | Effort |
| --- | --- | --- | --- |
| [T01 Base do app](../tickets/T01-base-do-app.md) | A | esqueleto | high |
| [T02 Modo Mac no site](../tickets/T02-modo-mac-no-site.md) | B (repo web) | ADR-0003 | high |
| [T03 Ícone e release](../tickets/T03-icone-e-release.md) | C | esqueleto | medium |
| [T04 Ajustes, Vidro e barra integrada](../tickets/T04-ajustes-vidro-barra.md) | D | T01, contrato de T02 | high |
| [T05 Atualização, README e checklist](../tickets/T05-atualizacao-readme-checklist.md) | E | T01, T03 | medium |

Ordem de entrega: T01/T02/T03 em paralelo → T04/T05 → validação integrada → deploy web (mantenedor) → Release 0.1.0.

## Aceite da v0.1

- `make test` e `make build CONFIG=Release` limpos; app abre a Origem canônica com sandbox.
- Debug contra `localhost:3000` (demo): navegação interna, Captura, Tarefas, ⌘K, upload por seletor/arrastar/colar, download de `blob:` (kit do Cofre), Links externos, Rotas de navegador, offline e volta, WebKit encerrado.
- Modo Mac: barra integrada e Vidro com contrato presente; fallback para barra padrão sem contrato.
- Checklist manual do mantenedor em produção ([T05](../tickets/T05-atualizacao-readme-checklist.md)): sessão após reabrir, logout, troca de conta, Captura vista no site, Calendário pelo navegador.
- Release ad hoc com SHA-256 e README de instalação.

## Estado em 03/12/2026

| Item | Estado |
| --- | --- |
| T01–T05 | Integrados na `main` deste repo (`0196fb0`): 103 testes, builds Debug/Release e `make test-release` verdes |
| T02 (site) | Integrado na `main` do repo web (`61a4f73d`), **sem deploy**; o deploy de produção é do mantenedor |
| Validação integrada | App Debug real (sandbox) contra o site da `main` web em modo demo: contrato v1 lido, barra integrada e Vidro aplicados |
| Release 0.1.0 | Gerada localmente em `dist/` a partir do commit que mostra o nome "Segundo Cérebro" no Finder e no Launchpad. A tag `v0.1.0` ainda aponta para `0196fb0`: mover para esse commit antes de publicar pela web do GitHub ([docs/release.md](../release.md)) |

### Para o mantenedor fechar a v0.1

1. Deploy de produção do repo web a partir da `main` (`61a4f73d` ou posterior). Sem isso, o app usa barra padrão e fundo sólido.
2. Publicar a Release `v0.1.0` com `dist/SegundoCerebro-0.1.0-arm64.zip` e `dist/SHA256SUMS`.
3. Executar o [checklist manual](../checklist-aceite-manual.md) em produção com a Release baixada.
