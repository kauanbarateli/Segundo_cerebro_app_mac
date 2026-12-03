# ADR-0002 — Distribuição pública ad hoc, sem notarização, só macOS 27 em Apple Silicon

**Status:** aceito em 02/12/2026.

## Contexto

O mantenedor quer download público desde a primeira versão. O time Apple disponível é gratuito: não há Developer ID nem notarização. O macOS 27 roda só em Apple Silicon.

## Decisão

- Público: download público pelas GitHub Releases do repositório `kauanbarateli/Segundo_cerebro_app_mac` (público). Página `/mac` no site fica para depois.
- Assinatura ad hoc (ou Apple Development, se o ticket T03 provar que só ela preserva container e sessão entre versões). Sem notarização; o README orienta "Abrir Mesmo Assim" em Ajustes > Privacidade e Segurança.
- `LSMinimumSystemVersion` 27.0, `arm64`.
- App Sandbox e Hardened Runtime ligados desde o primeiro build, com `network.client`, `files.user-selected.read-write` e `files.downloads.read-write`.
- Atualização: o app consulta a última Release na API pública do GitHub, avisa e abre a página de download. Sparkle fica para a v1.1.
- Telemetria: nenhuma; só logs locais sem dados pessoais.

## Alternativas

- Assinar o Apple Developer Program antes do lançamento (Developer ID + notarização): melhor experiência, adiado pelo mantenedor.
- Sandbox desligado como no Timbro: ligar depois invalidaria os testes de arquivo.

## Consequências

- Cada download manual exige "Abrir Mesmo Assim" de novo; o aviso de atualização precisa dizer isso.
- Migrar para Developer ID depois exige só trocar a identidade e acrescentar notarização ao script de release.
