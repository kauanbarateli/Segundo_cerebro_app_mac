# ADR-0003 — Contrato de apresentação unidirecional para o Modo Mac

**Status:** aceito em 02/12/2026.

## Contexto

O mantenedor pediu barra de título integrada no padrão Apple e o fundo cinza do site trocado por Vidro (Liquid Glass) configurável nos Ajustes do app. Isso exige que o site saiba que está no app e se o Vidro está ligado, sem abrir uma ponte que deixe a página comandar o app.

## Decisão

Versão 1 do contrato:

| Lado | Sinal | Valores |
| --- | --- | --- |
| App → página | atributo `data-shell` em `<html>`, injetado por `WKUserScript` em `documentStart`, só no frame principal da Origem canônica | `macos` |
| App → página | atributo `data-shell-glass` em `<html>`, injetado no início e atualizado por `evaluateJavaScript` quando os Ajustes mudam | `on`, `off` |
| App → página | variável CSS `--shell-titlebar-height` em `<html>` | altura da faixa de título em px (padrão `52px`) |
| Página → app | `<meta name="sc-shell-contract" content="1">` no layout raiz, em todas as rotas | versão suportada |

- O app lê o marcador só por leitura do DOM ao fim da navegação. Sem marcador (deploy antigo ou outra origem), o app usa barra de título padrão e fundo sólido.
- Com `data-shell="macos"`, o site reserva a faixa de título no topo (sem conteúdo interativo nela) em todas as rotas, inclusive login e onboarding. Com `data-shell-glass="on"`, o fundo geral do site fica transparente; cartões, editores, formulários e diálogos continuam sólidos.
- Sem as marcas, o site fica exatamente como hoje.

## Alternativas

- User-agent: o servidor também saberia, mas qualquer cliente imita e exigiria mudança no servidor.
- Ponte `WKScriptMessageHandler`: permitiria configurar o Vidro pela página de Configurações, mas abre superfície de ataque sem necessidade.

## Consequências

- O site precisa ser publicado com o contrato antes da primeira Release que dependa dele.
- Mudanças no contrato incrementam a versão; o app aceita a versão que conhece e cai no modo padrão nas demais.
