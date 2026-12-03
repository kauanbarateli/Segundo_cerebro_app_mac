# T02 — Modo Mac no site (repo web)

**Repositório:** `kauanbarateli/Segundo-Cerebro` (clone `~/Desktop/Aplicativos/Segundo-Cerebro`) · **Branch:** `claude/macos-shell-mode` · **Sessão:** B · **Effort:** high

## Objetivo

Implementar no site o lado web do [Contrato de apresentação v1](../adr/0003-contrato-de-apresentacao-unidirecional.md), sem mudar nada para quem usa o navegador.

## Regras do repo web

Siga o `AGENTS.md` do repo web: Impeccable local (`.agents/skills/impeccable/SKILL.md`, leia inteiro antes do visual), DS 2.1, valores novos marcados OBSERVADO/INFERIDO/RECOMENDADO, contraste medido nos fundos reais claro/escuro, foco visível, movimento reduzido, fronteiras de camadas (`components/ui` não depende de `features`). Sem migrations, sem mudança de servidor/Auth. Commits sem coautoria. **Não faça merge nem deploy**: push da branch e relatório; o coordenador integra e o mantenedor faz o deploy.

## Escopo

1. `<meta name="sc-shell-contract" content="1">` no layout raiz (`src/app/layout.tsx`), presente em todas as rotas (públicas, auth, onboarding, workspace, offline, erro).
2. Com `html[data-shell="macos"]`:
   - Faixa de título no topo com altura `var(--shell-titlebar-height, 52px)`, sem conteúdo interativo, em todas as rotas. No workspace, o menu lateral e o conteúdo começam abaixo dela (ou o menu lateral se estende por trás dos botões de janela, que ficam no canto superior esquerdo ~80 px — escolha a composição mais fiel ao padrão macOS 26+ com Impeccable e justifique). Telas de auth (`src/components/features/auth/auth-frame.tsx`) e onboarding também respeitam a faixa.
   - Dock interno (preferência de navegação) e diálogos/popovers continuam corretos com a faixa.
   - Nenhum elemento interativo pode ficar sob os botões de janela.
3. Com `html[data-shell="macos"][data-shell-glass="on"]`: o fundo geral (body, shell, áreas cinza atrás do menu lateral e do conteúdo) fica transparente; cartões, editores, formulários, diálogos, menus e toasts continuam sólidos com os tokens atuais. Garantir legibilidade do texto que fica direto sobre o fundo (títulos de página, itens do menu lateral): usar tokens existentes; se precisar de token novo, marcar RECOMENDADO e documentar. O app garante um piso de opacidade; o site não deve depender de transparência total.
4. Sem `data-shell`, o HTML/CSS renderizado precisa ser idêntico ao atual (nenhuma regressão visual no navegador).
5. React: `<html>` já tem `suppressHydrationWarning`; confirme que atributos injetados antes da hidratação não são removidos nem geram erro, e que a troca de tema (`data-account-theme`) convive com as marcas.
6. Testes: unitários onde fizer sentido e Playwright (demo, porta 3100, como o repo já faz) injetando os atributos via `addInitScript` para verificar faixa, ausência de interativos sob os botões, transparência com Vidro ligado e ausência de mudança sem marcas, em claro e escuro, larguras 900/1280/1600.
7. Documente o contrato do lado web num arquivo curto em `docs/` do repo web (ex.: `docs/implementation/modo-mac-contrato-v1.md`), apontando para este ADR no repo do app.

## Critérios de aceite

- `npm run check` verde (ou, se algum gate depender de rede/serviço indisponível, registrar exatamente qual e por quê).
- Testes Playwright novos verdes; screenshots claro/escuro com e sem marcas anexadas ao relatório (em `test-results`/fora do git).
- Diff restrito a CSS/layout/meta e testes; nenhuma mudança de comportamento sem as marcas.
