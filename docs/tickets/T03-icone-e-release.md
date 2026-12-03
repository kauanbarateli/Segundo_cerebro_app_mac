# T03 — Ícone e scripts de release

**Branch:** `claude/macos-t03-release` · **Sessão:** C · **Effort:** medium

## Objetivo

Dar ao app o ícone "2" no padrão macOS 26+ e um `make release` reprodutível que gera o arquivo público ad hoc ([ADR-0002](../adr/0002-distribuicao-publica-ad-hoc.md)).

## Pode tocar

`App/Resources/**`, `mk/release.mk`, `Scripts/release/**` (novo), `docs/release.md` (novo). **Não toque** em `App/Sources`, `Packages`, `App/project.yml` (o projeto já inclui `App/Resources` como recursos e `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`; se precisar de ajuste no project.yml, descreva no relatório em vez de editar).

## Escopo

1. **Ícone**
   - Fonte: símbolo "2" em `~/Desktop/Aplicativos/Segundo-Cerebro/src/app/icon.svg` (retângulo `#111111`, "2" `#F7F7F4`), geometria em `design-system/brand-manifest.json` e gerador `scripts/generate-pwa-assets.mjs` do repo web.
   - Preferência: formato Icon Composer (`AppIcon.icon`, camadas com o "2" em primeiro plano e fundo escuro, variantes claro/escuro/tinted) compilado pelo Xcode 27. Se o `.icon` não puder ser produzido/compilado sem a GUI, use `Assets.xcassets/AppIcon.appiconset` com todos os tamanhos macOS (16–1024 @1x/@2x) gerados do SVG, já no formato squircle com margem do grid Apple.
   - Conferir no Finder/Dock (screenshot) e que `make build` continua limpo.
2. **Release** (`mk/release.mk` com alvos `release` e `test-release`; reaproveite a lógica do Timbro em `~/Desktop/Aplicativos/Timbro/App/Scripts/release.sh` e `release-tool.py`, sem as partes de extensão/ponte):
   - Build Release em pasta própria (`build/release/DerivedData`) com assinatura ad hoc e `CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO`.
   - `dist/SegundoCerebro-<versão>-arm64.zip` via `ditto -c -k --keepParent`, `SHA256SUMS`, `release-notes.md` a partir de `CHANGELOG.md` (crie o CHANGELOG com 0.1.0).
   - Verificações: `codesign --verify --deep --strict`, entitlements esperados (sandbox, network.client, user-selected, downloads; nada além), `LSMinimumSystemVersion` 27.0, arquitetura só arm64, Origem de produção no Info.plist, ausência de `Signing.local.xcconfig`/team/segredos no pacote.
   - `test-release` roda o release numa pasta descartável e confere os itens acima.
3. **Continuidade entre versões** (risco do ad hoc): gere 0.1.0 e 0.1.1 de teste, instale a primeira em uma pasta de teste, abra (grava algo no `localStorage`/cookie da Origem de desenvolvimento), substitua pela segunda e confirme se o container do sandbox e os dados do WebKit continuam acessíveis sem alerta "acessar dados de outros apps". Se o ad hoc falhar e a assinatura Apple Development (via `make signing`) passar, documente e faça o release suportar `RELEASE_SIGNING=development`. Registre o resultado em `docs/release.md`.
4. `docs/release.md`: passo a passo para gerar a Release e publicá-la manualmente na web do GitHub (o `gh` não é usado), com o texto de instalação ("Abrir Mesmo Assim").

## Critérios de aceite

- `make build` limpo com ícone; `make release` gera zip + SHA256SUMS + notas; `make test-release` verde.
- Resultado do teste de continuidade documentado, com a assinatura recomendada.
