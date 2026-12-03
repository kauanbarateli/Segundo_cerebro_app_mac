# T01 — Base do app: janela, navegação, menus, estados e arquivos

**Branch:** `claude/macos-t01-base` · **Sessão:** A · **Effort:** high

## Objetivo

Transformar o esqueleto num app utilizável: o site carrega na janela com política de navegação segura, menus Mac, estados de erro, Rotas de navegador, upload e download.

## Pode tocar

`App/Sources/SegundoCerebro/**`, `Packages/ShellKit/**`, `App/project.yml` (só o necessário: arquivos, settings, entitlements justificados), `Makefile` (fora do bloco `-include`). **Não toque** em `App/Resources/`, `mk/`, `docs/` (exceto relatório no próprio ticket).

## Escopo

1. **ShellKit**
   - `NavigationPolicy`: recebe URL, tipo de ação (link do usuário, redirecionamento, formulário, recarga, nova janela, frame principal ou subframe), origem configurada e build (Debug/Release) e devolve `.allowInApp`, `.openInBrowser`, `.browserRoute(BrowserRoute)`, `.download` ou `.deny(reason)`. Regras: documento principal só da Origem canônica; HTTPS externo acionado pelo usuário → navegador; redirecionamento automático para outro host → negar (exceto `accounts.google.com` → Rota de navegador do Google); `mailto:` → navegador/app de e-mail; esquemas desconhecidos, `file:`, IPs/hosts locais → negar (exceto Origem de desenvolvimento em Debug); host do Supabase Storage (`*.supabase.co/storage/v1/`) só como download.
   - `BrowserRoute`: `/cadastro` (e subrotas), `/recuperar-senha`, Google OAuth. Para cada uma, a URL equivalente no site a abrir no navegador (Google → `/calendario`).
   - Testes Swift Testing cobrindo cada regra, inclusive entradas maliciosas (host parecido, porta diferente, `javascript:`, `data:`, `blob:` de outra origem, maiúsculas, IDN).
2. **Janela e WebView**
   - Data store persistente padrão; `isInspectable` só em Debug; `applicationNameForUserAgent` = `SegundoCerebroMac/<versão>` (informativo; o site não depende dele).
   - Restauração de tamanho/posição (já há autosave); conteúdo mínimo 900×600.
   - `WKNavigationDelegate`: aplica a política; trata `navigationAction.shouldPerformDownload` e respostas com `Content-Disposition: attachment` ou MIME não exibível como download.
   - KVO de `webView.url` para detectar Rotas de navegador em navegação do cliente Next; ao detectar: voltar (`goBack` ou carregar `/entrar`), mostrar aviso nativo (sheet) em pt-BR com "Abrir no navegador" e "Cancelar".
   - Ao reativar o app depois de uma Rota de navegador do Google, recarregar a página.
   - `WKUIDelegate`: `createWebViewWith` (target=_blank) passa pela política e nunca cria segunda janela no app; `runOpenPanelWith` abre `NSOpenPanel` respeitando múltipla seleção e tipos aceitos; alertas/confirmações JS como sheets nativas.
   - `WKDownloadDelegate`: `NSSavePanel` com nome sugerido saneado, destino padrão Downloads, cancelamento, erro em pt-BR; revelar no Finder ao concluir (opcional).
3. **Estados**: carregando (indicador discreto, sem cobrir a página quando já há conteúdo), sem conexão (falha provisória com erro de rede), erro do servidor (5xx no documento principal), processo WebKit encerrado (`webViewWebContentProcessDidTerminate`). Tela nativa simples com mensagem e botão "Tentar de novo"; nunca recarregar automaticamente durante possível gravação. Observação: o service worker do site pode servir `/offline` em vez de falhar — tratar como estado aceitável e documentar.
4. **Menus** (pt-BR, padrão Apple):
   - Segundo Cérebro: Sobre, Ajustes… ⌘, (item presente, ação vazia até T04), Configurações da conta… ⇧⌘, (abre `/configuracoes` no app), Ocultar, Ocultar outros, Mostrar tudo, Encerrar.
   - Arquivo: Nova captura ⌘N (abre `/capturar`), Fechar janela ⌘W.
   - Editar: Desfazer/Refazer, Recortar/Copiar/Colar/Colar e manter estilo, Selecionar tudo, Localizar (⌘F se viável via `WKWebView` find).
   - Visualizar: Recarregar ⌘R, Tamanho real/Ampliar/Reduzir (`pageZoom`, ⌘0/⌘+/⌘-), Entrar em tela cheia ⌃⌘F.
   - Ir: Início ⌘1 (`/`), Capturar ⌘2 (`/capturar`), Tarefas ⌘3 (`/tarefas`), Voltar ⌘[ / Avançar ⌘]. Não colidir com atalhos do site e do Tiptap (⌘B/⌘I/⌘K/⌘Enter/⌘Z/Esc); confira no código web antes de fixar.
   - Janela: Minimizar ⌘M, Zoom, Trazer tudo para a frente. Ajuda: Abrir no navegador (URL atual se for da Origem canônica).
   - **Não** atribuir ⌘K a nenhum item.
5. **Logs**: `Logger` por categoria (`navigation`, `download`, `lifecycle`), registrando só classe do evento e host, nunca caminho/query.

## Critérios de aceite

- `make test` verde com a suíte de política; `make build` e `make build CONFIG=Release` sem warnings.
- Com `npm run dev` (modo demo) no repo web: navegar entre módulos, criar Captura e Tarefa, ⌘K abre a Busca, upload por seletor/arrastar/colar numa Captura, baixar o kit de recuperação do Cofre demo (blob) para Downloads, link externo de termos abre no navegador, `/cadastro` e `/recuperar-senha` mostram o aviso e abrem no navegador.
- Desligar a rede → estado sem conexão (ou `/offline` do SW) → religar e "Tentar de novo" volta sem duplicar Captura.
- `kill` do processo WebContent → estado de WebKit encerrado → recuperar.
- Evidência: relatório com comandos e resultados; capturas de tela em `build/evidence/T01/` (fora do git).

## Relatório (2026-12-02)

### Branch e commits

`claude/macos-t01-base`, a partir da `main` (`3a49cae`):

- `b1e0f7f` T01: política de navegação, rotas de navegador e apoio no ShellKit
- `f1f7187` T01: janela, WebView, menus, estados, rotas de navegador, upload e download
- o commit deste relatório

### Implementado

- **ShellKit:** `NavigationPolicy`, `BrowserRoute`, `ResponsePolicy`, classificação de host, `PageFailure`, saneamento de nome de arquivo, tipos aceitos no painel de abrir e passos de zoom.
- **Janela e WebView:** data store persistente, inspetor só em Debug, `SegundoCerebroMac/<versão>` no user-agent, mínimo 900×600, política aplicada a navegação, resposta e janela nova, download com painel de salvar, Rotas de navegador (inclusive navegação do cliente Next), recarga ao voltar do Google, upload e diálogos JS como sheets.
- **Estados:** carregando, sem conexão, falha de carga, erro 5xx e WebKit encerrado, com "Tentar de novo" e sem recarga automática.
- **Menus** em pt-BR, barra de Localizar (⌘F) e logs por categoria só com classe do evento e host.

### Menus e atalhos

| Menu | Itens |
| --- | --- |
| Segundo Cérebro | Sobre · Ajustes… ⌘, (vazio) · Configurações da conta… ⇧⌘, · Ocultar ⌘H · Ocultar outros ⌥⌘H · Mostrar tudo · Encerrar ⌘Q |
| Arquivo | Nova captura ⌘N · Fechar janela ⌘W |
| Editar | Desfazer ⌘Z · Refazer ⇧⌘Z · Recortar ⌘X · Copiar ⌘C · Colar ⌘V · Colar e manter estilo ⌥⇧⌘V · Selecionar tudo ⌘A · Localizar… ⌘F · Localizar próximo ⌘G · Localizar anterior ⇧⌘G |
| Visualizar | Recarregar ⌘R · Tamanho real ⌘0 · Ampliar ⌘+ (e ⌘=) · Reduzir ⌘- · Entrar em tela cheia ⌃⌘F (o macOS exibe 🌐F; ⌃⌘F continua funcionando) |
| Ir | Início ⌘1 · Capturar ⌘2 · Tarefas ⌘3 · Voltar ⌘[ · Avançar ⌘] |
| Janela | Minimizar ⌘M · Zoom · Trazer tudo para a frente |
| Ajuda | Abrir no navegador |

⌘K, ⌘B, ⌘I, ⌘Enter e Esc ficam com o site.

### Pontos de extensão para T04

- `AppDelegate.showSettings(_:)`: item Ajustes… já ligado, ação vazia.
- `MainWindowController.mainDocumentDidFinish()`: leitura do `meta` do Contrato de apresentação.
- `rootView` (o Vidro entra abaixo do `webView`), estilo da janela no `init` e `WebViewFactory` para o `WKUserScript`.

### Validação

- `make test`: 56 testes em 13 suítes, todos passaram.
- `make build` e `make build CONFIG=Release`: sem warnings.
- App Debug em sandbox contra o modo demo: Início carregou; com o processo WebContent encerrado, apareceu a tela nativa.
- **Arnês de teste** (fora do git): compila os fontes reais do app (menos `main.swift`) com o ShellKit, em sandbox e Hardened Runtime, outro bundle id, origem `localhost:3999` por um proxy local até o demo. Os 13 cenários passaram (122 conferências): base, menus, busca (⌘K e módulos), Captura (seletor, colar, arrastar; criada uma vez), Tarefa (criada uma vez), kit do Cofre demo gravado em `~/Downloads` e reaberto, Rotas de navegador, links e recusas, diálogos, sem conexão e retorno, erro 503, WebKit encerrado e Localizar.
- Limites do arnês: cliques feitos por JavaScript ou ação do controle (sem mouse real); abertura no navegador interceptada; painéis respondidos pelo arnês (o painel real foi conferido e cancelado); área de transferência isolada; arraste com `NSDraggingInfo` sintético; rede desligada no proxy.
- Capturas em `build/evidence/T01/`.

### Defeito achado no teste e corrigido

O WebKit deixa fora do histórico a página que fez `pushState` sem gesto recente. Ao sair de uma Rota de navegador, `goBack` podia cair duas páginas atrás. O app agora guarda a última página do site e só usa `goBack` se o item anterior for ela. Também foi incluído `/criar-conta` (caminho que o site liga na entrada e redireciona para `/cadastro`) como Rota de navegador.

### Desvios

- Node 26.13.0 no teste (não há Node 24 na máquina); `npm ci` avisou `EBADENGINE`. O repo web não foi alterado.
- API privada do WebKit, protegida por `responds(to:)` ou opcional: tipos aceitos no painel de abrir (`_acceptedMIMETypes`, `_acceptedFileExtensions`) e diálogo de `beforeunload`, que o site usa. A API pública não cobre nenhum dos dois.
- Redirecionamento do servidor é reconhecido por `WKNavigationAction.mainFrameNavigation`, porque o WebKit mantém o tipo "link".
- `App/project.yml`: só `CFBundleLocalizations: [pt-BR]`. Nenhum entitlement novo.
- Download é gravado numa pasta temporária e movido ao terminar. Revelar no Finder (opcional) não foi feito.
- Botão extra "Voltar à página" nas telas de falha quando já havia conteúdo.
- Cancelar o aviso do Google recarrega a página, que ficaria presa esperando o redirecionamento.
- Termos e privacidade em aba nova abrem no navegador; os outros links da própria origem em aba nova usam a mesma janela. Hosts locais e qualquer IP são recusados fora da origem de desenvolvimento.
- Um `a.click()` feito por script não se distingue de um clique da pessoa (o WebKit informa "link").
- Zoom é lembrado entre aberturas; reenvio de formulário vira GET; ⌘1–3 fazem carga completa (no demo a memória se perde).
- Service worker: desligado em desenvolvimento. Em produção ele pode servir `/offline` antes da tela nativa; é um estado aceitável e ⌘R recarrega.

### Pendências

- Para o checklist manual (T05): mouse e arraste reais do Finder, área de transferência real, navegador padrão, login com conta real, fluxo do Google e download do Storage em produção.
- O sandbox registra `deny mach-lookup com.apple.Safari.SafeBrowsing.Service` (também visto por T03). A página carrega; nenhum entitlement foi acrescentado.
- Builds ad hoc do Xcode levam `get-task-allow`, e o Debug sai sem Hardened Runtime (o Xcode desliga na assinatura ad hoc); o Release sai com `adhoc,runtime`. O empacotamento é de T03.
- Ficou o container do arnês em `~/Library/Containers/com.kauanbarateli.segundocerebro.t01harness` (apagável pelo Finder).
