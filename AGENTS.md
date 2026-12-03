# Segundo Cérebro para Mac — instruções do projeto

App nativo macOS que apresenta o site do Segundo Cérebro numa janela Mac. O site, a conta e as regras vivem no repositório web `kauanbarateli/Segundo-Cerebro` (clone local em `~/Desktop/Aplicativos/Segundo-Cerebro`). Este repositório contém só o app e a documentação da frente.

## Antes de implementar

- Leia [CONTEXT.md](CONTEXT.md), o [plano](docs/plano/README.md), os [ADRs](docs/adr/) e o seu ticket em [docs/tickets](docs/tickets/). O ticket define escopo, arquivos que você pode tocar e critérios de aceite.
- Faça só o que o ticket pede. Se precisar tocar arquivo de outro ticket, pare e registre no relatório final.
- Interface em pt-BR. Comentários de código em pt-BR, curtos, explicando o porquê.

## Git

- Remote obrigatório: `git@github-pessoal:kauanbarateli/<repo>.git`. Nunca use `github.com` direto, `gh` CLI, `gh auth` nem altere chaves/`~/.ssh/config`.
- Confira `git config user.name` = `kauan sousa barateli` e `user.email` = `kauanbarateli.dev@gmail.com` antes do primeiro commit.
- Commits objetivos em pt-BR, **sem linha de coautoria** (não adicione `Co-Authored-By`).
- Trabalhe na sua branch `claude/macos-<ticket>`; faça push dela. Merge na `main` é feito pelo coordenador após revisão.

## Build e testes

- `make build` (Debug, origem `http://localhost:3000`), `make run`, `make test`, `make build CONFIG=Release` (origem de produção). O Makefile fixa `DEVELOPER_DIR` no Xcode 27.2.
- Lógica pura (política de navegação, versões, contraste) vai em `Packages/ShellKit` com testes Swift Testing. AppKit/WebKit ficam em `App/Sources/SegundoCerebro`.
- Swift 6 com concorrência estrita, isolamento padrão `MainActor` e warnings como erro: o build precisa sair limpo.
- Para testar com o site: no repo web, `npm ci` (Node 24) e `npm run dev` sobem o **modo demo** em `http://localhost:3000`, sem `.env` nem banco. Não use credenciais reais; nunca digite senha em produção.
- Alvos extras do Makefile ficam em `mk/<frente>.mk` (incluídos automaticamente).

## Regras do invólucro (ADRs 0001–0004)

- Documento principal só da Origem canônica. Links externos acionados pelo usuário abrem no navegador padrão; redirecionamento automático para outro host é bloqueado; esquemas desconhecidos e destinos locais (exceto a Origem de desenvolvimento em Debug) são recusados.
- Sem ponte JS da página para o app (`WKScriptMessageHandler` proibido). O app só **escreve** marcas na página pelo Contrato de apresentação (ADR-0003).
- Nunca registrar URL completa, query string, conteúdo, e-mail, tokens ou dados financeiros em log. Use `Logger` com subsistema `com.kauanbarateli.segundocerebro` e categorias por área.
- Sandbox e Hardened Runtime ficam ligados. Não acrescente entitlements sem registrar no ticket.
- Não altere o código web sem ticket próprio. Mudanças no repo web seguem o `AGENTS.md` de lá (Impeccable, DS 2.1, contraste medido, `npm run check`).

## Relatório final de cada sessão

Liste: branch e commits, o que foi implementado, o que foi validado (comandos e resultado), o que ficou pendente e qualquer desvio do ticket.
