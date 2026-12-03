# T04 — Ajustes, Vidro e barra de título integrada

**Branch:** `claude/macos-t04-aparencia` · **Sessão:** D · **Effort:** high · **Depende de:** T01 integrado na `main`; lado web de T02 (branch `claude/macos-shell-mode` do repo web) para testar.

## Objetivo

Implementar o lado do app do [Contrato de apresentação v1](../adr/0003-contrato-de-apresentacao-unidirecional.md): janela de Ajustes, Vidro configurável e barra de título integrada, com fallback seguro.

## Escopo

1. **Contrato (ShellKit + app)**
   - `WKUserScript` em `documentStart`, só no frame principal, que define `data-shell="macos"`, `data-shell-glass` e `--shell-titlebar-height` em `document.documentElement`. Só executa se a origem do documento for a Origem canônica (checar `location.origin` no próprio script contra o valor injetado).
   - Atualização ao vivo de `data-shell-glass` via `evaluateJavaScript` quando os Ajustes mudam (sem recarregar).
   - Ao fim de cada navegação do documento principal, ler `meta[name="sc-shell-contract"]` (só leitura). Versão `1` → modo integrado; ausente/outra → barra padrão e fundo sólido, sem marcas de Vidro.
2. **Barra integrada**: `fullSizeContentView`, `titlebarAppearsTransparent`, `titleVisibility = .hidden`; área nativa transparente de arraste cobrindo a faixa de título (duplo clique segue a preferência do sistema: zoom/minimizar); botões de janela alinhados verticalmente ao centro da faixa. Tela cheia sem faixa vazia estranha (ajustar `--shell-titlebar-height` em tela cheia se necessário).
3. **Vidro**
   - Fundo da janela com o material Liquid Glass nativo do macOS 26+ (`NSGlassEffectView`; estilos Regular e Transparente) atrás do `WKWebView` transparente (`underPageBackgroundColor` clara, sem desenhar fundo próprio quando o Vidro está ligado).
   - Cor de tom: paleta curta derivada dos tokens DS 2.1 do repo web (`design-system/` e `globals.css`); documente a origem de cada cor.
   - Opacidade: controle deslizante com **piso** calculado para manter contraste ≥ 4,5:1 do texto sobre o fundo em papel de parede branco e preto, claro e escuro. Lógica de contraste em ShellKit com testes.
   - "Reduzir transparência" do sistema ligado → fundo sólido, controles de Vidro desabilitados com explicação; reagir à mudança em tempo real.
   - Padrão: **Vidro desligado**.
4. **Ajustes (⌘,)**: janela SwiftUI `Settings` com seção Aparência (ligar Vidro, Intensidade, Cor de tom, Opacidade, prévia) e item informativo de versão. Persistência em `UserDefaults`. Liga o item "Ajustes…" criado em T01.
5. Testes: ShellKit (contrato, contraste, piso de opacidade); manual com o site da branch T02 rodando em `localhost:3000` (Vidro on/off, intensidades, tons, opacidade mínima, Reduzir transparência, claro/escuro, sem contrato = fallback).

## Critérios de aceite

- Build limpo, testes verdes.
- Screenshots: barra integrada com contrato; fallback sem contrato (site da `main` atual); Vidro Regular/Transparente em claro e escuro; Reduzir transparência.
- Nenhuma ponte página→app; script injetado não roda em outra origem.
