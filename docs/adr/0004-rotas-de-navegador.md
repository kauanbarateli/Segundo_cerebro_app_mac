# ADR-0004 — Fluxos que dependem do mesmo navegador saem do app

**Status:** aceito em 02/12/2026.

## Contexto

- Google Calendar: `POST /api/calendar/oauth/start` grava cookies de fluxo no armazenamento do WebView e o callback exige esses cookies e a sessão `sc-auth`. O Google bloqueia OAuth dentro de WebViews embutidos.
- Recuperação de senha: exige o cookie `sc-flow-request` e o `state` do mesmo navegador; o link do e-mail abre no navegador padrão, então uma recuperação iniciada no app falha.
- Cadastro: termina em outro navegador, mas com passo extra (código e nova senha).

## Decisão

- O app trata como Rotas de navegador: `/cadastro` (e subrotas), `/recuperar-senha` e qualquer navegação para `accounts.google.com`.
- Detecção: `decidePolicyFor` para navegações completas e observação de `WKWebView.url` (KVO) para navegações do cliente Next (`history.pushState`).
- Ao detectar, o app cancela ou volta, mostra um aviso nativo em pt-BR e oferece abrir a rota equivalente no navegador padrão (para o Google: `/calendario`). Na volta ao app, recarrega a página para ler o estado do servidor.
- Universal Links ficam fora da v1.

## Consequências

- Para conectar o Google, a pessoa precisa estar logada no site também pelo navegador.
- Sem mudança no servidor.
