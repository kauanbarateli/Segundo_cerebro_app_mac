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

## Relatório (2026-12-03)

### Branch e commits

`claude/macos-t04-aparencia`, a partir da `main` (`eec781e`):

- `99581ad` T04: contrato de apresentação, contraste e preferências do Vidro no ShellKit
- `fcfead3` T04: Ajustes, Vidro em Liquid Glass e barra de título integrada
- o commit deste relatório

### Implementado

- **Contrato v1:** `WKUserScript` em `documentStart`, só no frame principal e num mundo isolado (`defaultClient`), que escreve `data-shell`, `data-shell-glass` e `--shell-titlebar-height`; o próprio script confere o frame e `location.origin`. Mudanças nos Ajustes valem na hora, sem recarregar. O app lê o `meta[name="sc-shell-contract"]`: `1` usa o modo integrado; ausente ou outra versão usa barra padrão, fundo sólido e nenhuma marca. As marcas são reafirmadas nas rotas trocadas no cliente.
- **Barra integrada:** `fullSizeContentView`, barra transparente, título oculto e `NSToolbar` vazia unificada (faixa de 52 pt, botões de janela centrados). Região nativa de arraste com duplo clique pela preferência do sistema (zoom, preencher, minimizar ou nada). Em tela cheia a faixa vira 0. Com zoom da página, a altura é dividida pelo zoom para o site reservar os mesmos 52 pt.
- **Vidro:** `NSGlassEffectView` (Regular e Transparente) atrás do `WKWebView` transparente, com a camada de tom acima do vidro. A camada segue o tema do site, que pode diferir do tema do macOS. Desligado por padrão. "Reduzir transparência" deixa o fundo sólido e desabilita os controles, ao vivo.
- **Ajustes (⌘,):** cena SwiftUI `Settings` ligada ao ciclo AppKit (`NSHostingSceneRepresentation`), com liga/desliga, Intensidade, Cor de tom, Opacidade com piso, prévia com o contraste mínimo e versão. Persistência em `UserDefaults` (`GlassEnabled`, `GlassStyle`, `GlassTint`, `GlassOpacity`; o app também lembra a origem que respondeu ao contrato, para já abrir integrado).

### Cores de tom

Valores de `design-system/tokens/tokens.json` do repo web (`color.light.*` e `color.dark.*`, os mesmos de `src/app/globals.css`). Os tons coloridos são recomendação deste app: 12% do sinal sobre o `canvas` do mesmo tema.

| Tom | Origem | Claro | Escuro | Piso |
| --- | --- | --- | --- | --- |
| Neutro | `canvas` | `#f5f5f2` | `#0d0d0c` | 63% |
| Pedra | `surface-hover` | `#e9e7e1` | `#232321` | 68% |
| Azul | 12% `info` (`#3f6fd8` / `#5c88e6`) | `#dfe5ef` | `#161c26` | 66% |
| Verde-água | 12% `work` (`#20b8a5`) | `#dbeee9` | `#0f221e` | 67% |
| Violeta | 12% `personal` (`#8b5cf6` / `#9d78f8`) | `#e8e3f2` | `#1e1a28` | 66% |
| Âmbar | 12% `warning` (`#a96918` / `#c98a2b`) | `#ece4d8` | `#241c10` | 66% |

### Cálculo do piso de opacidade

- Texto medido: `--ink` (`#161613` claro, `#f2f1ec` escuro), a única tinta que o site deixa direto sobre o Vidro.
- O piso é a menor opacidade inteira em que o contraste WCAG fica ≥ 4,5:1 sobre papel de parede **preto e branco**; como cada canal composto fica entre esses extremos, vale para qualquer papel de parede e para o que o material faça com ele.
- A conta é feita em duas curvas de mistura: sRGB (arredondando a 8 bits, como o `design-system/validate.mjs`) e gama 563/256. A tela deste Mac está em Adobe RGB e mistura em gama 2,2: no piso só de sRGB o Transparente escuro mediu 4,14 a 4,29:1 na tela.
- Cada tom usa o maior valor entre os dois temas e as duas curvas, então trocar o tema nunca deixa a opacidade abaixo do permitido. Pisos nos claros: 52 a 56%. Nos escuros, só em sRGB: 60/66/64/65/64/65%; com gama 2,2: 63/68/66/67/66/66% (ordem da tabela).
- Código em `ColorContrast.swift` e `GlassTint.swift`; testes em `GlassTests.swift`. Os pisos neutros do site (52% e 60%) são reproduzidos na curva sRGB; o app usa 63%.

### Validação

- `make test`: 85 testes em 19 suítes, todos passaram. Os scripts do contrato rodam em JavaScriptCore contra uma página falsa (não escrevem em outra origem nem em iframe; a leitura não escreve).
- `make build` e `make build CONFIG=Release`: sem warnings do código. O Release sai com Hardened Runtime e sem `localhost:3000` no binário.
- **Arnês** (fora do git, sem sandbox): compila os fontes reais do app, menos `main.swift`, e confere janela, página e pixels capturados.
  - Site da `main` web (`d2c94ea4`, sem o contrato): 10 de 10. Barra padrão, nenhuma marca, fundo sólido mesmo com o Vidro ligado, aviso nos Ajustes.
  - Site de teste local (mecânica): marcas desde o `documentStart`, iframe e outra origem intocados, versão `2` cai no fallback, arraste, botões de janela, duplo clique e volta, troca ao vivo sem recarregar, tema do site diferente do sistema, zoom, rota no cliente, Reduzir transparência e tela cheia. Contraste real no piso: 26 de 26 (mínimo ≈ 8,33:1 no claro e ≈ 5,79:1 no escuro).
  - Site da branch T02 `claude/macos-shell-mode-b681b7` (`246739f1`), em `npm run dev` na porta 3000: 29 de 29, com o caminho conferido em cada rota. Contraste no piso do tom neutro: claro 10,93 (Regular) e 8,83 (Transparente); escuro 10,53 e 6,11. Nada clicável nos 52 px do topo.
- **App Debug real, em sandbox:** abriu, leu o contrato v1, o menu tem um único "Ajustes…" e ele abre a janela; as escolhas ficaram gravadas no contêiner do app. Nenhuma negação de sandbox vista no log.

Capturas em `build/evidence/T04/`:

| Critério | Arquivos |
| --- | --- |
| Barra integrada com contrato | `modo-mac/mac-inicio-claro-solido.png`, `mac-inicio-escuro-solido.png` |
| Fallback sem contrato | `fallback-sem-contrato.png`, `ajustes-sem-contrato.png` |
| Vidro Regular e Transparente | `modo-mac/vidro-regular-claro.png`, `vidro-regular-escuro.png`, `vidro-clear-claro.png`, `vidro-clear-escuro.png` |
| Reduzir transparência | `modo-mac/reduzir-transparencia-janela.png`, `reduzir-transparencia-ajustes.png` |
| Tons, piso, zoom, tela cheia, Localizar, rotas | demais arquivos de `modo-mac/` |
| Ajustes | `modo-mac/ajustes-vidro-claro.png`, `ajustes-vidro-escuro.png`, `app-sandbox/ajustes.png` |

### Pendências

- Conferir à mão: arraste com mouse real, "Reduzir transparência" ligado nos Ajustes do Sistema (o teste injetou o valor) e persistência após encerrar e reabrir o app (coberta só por teste e pela leitura do que foi gravado). O item 12 do checklist da T05 cobre os três.
- Em produção, o Modo Mac depende do deploy do lado web (T02). Até lá o app usa o fallback.
- O comentário "falta a janela" em `MainMenu.swift` ficou desatualizado; o arquivo não foi tocado para não conflitar com a T05.

### Desvios

- **API privada do WebKit:** `drawsBackground`, protegida por `responds(to: "_setDrawsBackground:")`. `underPageBackgroundColor` sozinha não deixa o WebView transparente. Sem a API, o Vidro não é aplicado.
- Além do `meta`, o app lê `data-theme` em `<html>` e observa `themeColor` (KVO), só leitura, para o tom seguir o tema do site.
- Pisos de opacidade maiores que os publicados pelo site (ver o cálculo).
- "Preencher" no duplo clique é emulado com o `visibleFrame` da tela.
- `NSGlassEffectView` existe no SDK; não foi preciso usar `NSVisualEffectView`.
- Nenhum entitlement novo. `MainMenu.swift` e o repo web não foram alterados.
- Na primeira passada no site da T02, cinco capturas de rota saíram em Tarefas e a conferência não via o caminho. Com o caminho conferido, as cinco rotas passaram. Causa provável, não confirmada: recarga do servidor de desenvolvimento ao compilar cada rota pela primeira vez.
- Teste com Node 26.13.0 (não há Node 24 na máquina).
