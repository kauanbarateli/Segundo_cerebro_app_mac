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
