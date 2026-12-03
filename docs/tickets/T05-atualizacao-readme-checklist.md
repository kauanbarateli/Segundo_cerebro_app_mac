# T05 — Aviso de atualização, README e checklist manual

**Branch:** `claude/macos-t05-atualizacao` · **Sessão:** E · **Effort:** medium · **Depende de:** T01 e T03 integrados na `main`.

## Escopo

1. **Aviso de atualização**
   - ShellKit: comparação de versões semânticas e parsing mínimo da resposta de `https://api.github.com/repos/kauanbarateli/Segundo_cerebro_app_mac/releases/latest` (`tag_name` `v0.1.0`, `html_url`, `draft`, `prerelease`), com testes.
   - App: checagem no lançamento no máximo 1×/dia e item de menu "Verificar atualizações…"; sem dados enviados além da requisição; timeout curto; falha silenciosa no automático e mensagem no manual. Aviso nativo: versão nova, lembrete de que o macOS vai pedir "Abrir Mesmo Assim" de novo, botão "Abrir página de download" (`html_url`, validado como `https://github.com/kauanbarateli/Segundo_cerebro_app_mac/releases/...`).
2. **README.md** do repo: o que é, requisitos (macOS 27, Apple Silicon), instalação passo a passo com "Abrir Mesmo Assim" (Ajustes do Sistema > Privacidade e Segurança), como o app usa a conta (é o mesmo site), privacidade (sem telemetria; só consulta de versão ao GitHub), limitações da v1 (Google Calendar, cadastro e recuperação pelo navegador), desenvolvimento (`make`), licença/autor.
3. **Checklist manual** `docs/checklist-aceite-manual.md` para o mantenedor executar em produção com a Release instalada: abrir e entrar; encerrar e reabrir com sessão; criar Captura no app e ver no navegador; criar/editar Tarefa; ⌘K; sair e confirmar ausência de conteúdo; trocar de conta; Calendário "Conectar no navegador" e voltar; Cofre desbloquear/bloquear; upload de imagem; Vidro e barra integrada; atualização da Versão do app preservando a sessão. Cada item com resultado esperado e campo de resultado.

## Critérios de aceite

- Testes ShellKit verdes; build limpo; verificação manual simulando versão antiga (`CFBundleShortVersionString` 0.0.1 em build local) mostra o aviso quando existir Release mais nova (ou documenta a resposta 404 enquanto não houver Release).
- README e checklist revisados contra o comportamento real.
