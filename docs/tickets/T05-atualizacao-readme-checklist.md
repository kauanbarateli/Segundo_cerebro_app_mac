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

## Relatório (2026-12-02)

### Implementado

- **ShellKit:** `AppVersion` (precedência SemVer), `UpdateCheck` (requisição, leitura da resposta, validação do `html_url`) e `UpdateSchedule` (no máximo uma vez a cada 24 h), com testes.
- **App:** `Updates/UpdateChecker.swift`; item **Verificar atualizações…** abaixo de Sobre; checagem no lançamento; categoria de log `update`.
- **Requisição:** sessão efêmera sem cookies, cache ou credenciais, tempo limite de 10 s. Cabeçalhos na rede (medidos num servidor local): `User-Agent: SegundoCerebroMac/<versão>`, `Accept`, `Accept-Language: pt-BR` (fixo, para não enviar a lista de idiomas), `Accept-Encoding`, `Connection`, `Host`.
- **Sem Release publicada:** a API responde 404. Automático: silêncio. Manual: "Nenhuma atualização disponível". Rascunho e pré-lançamento são tratados igual.
- `README.md`, `docs/checklist-aceite-manual.md`, uma linha no `CHANGELOG.md` e duas notas no `docs/release.md`.

### Validação

- `make test`: 74 testes em 16 suítes, todos passaram. `make build` e `make build CONFIG=Release` sem warnings.
- Cópia do build Debug como 0.0.1 (outro bundle id, sandbox), contra a API real em 02/12/2026: primeira abertura registrou "nenhuma Release publicada" sem aviso; a segunda, no mesmo dia, não consultou.
- Arnês fora do git (fontes reais do app menos `main.swift`, sem sandbox, respostas simuladas por `URLProtocol`): item de menu contra a API real (404), versão nova (automático e manual, texto e botões), em dia, sem rede, 1×/dia, cliques repetidos e janela fechada. Na primeira de sete rodadas a conferência "manual, em dia" não achou o aviso na tela; não se repetiu nas seis seguintes e a causa não foi identificada.

### Pendências

- Aviso de versão nova contra uma Release real e o botão **Abrir página de download** abrindo o navegador: não testados (não há Release; o arnês só usou "Agora não"). Checklist, item 17.
- Sem imagem dos avisos: a captura de tela saiu em branco; a conferência foi pelo texto da janela.
- Depois de integrar T04: conferir no app a seção Aparência do README, o item 12 do checklist e os atalhos de Ajustes. Foram escritos a partir do ticket T04.
- O texto do primeiro aviso do macOS (item 1 do checklist) não foi conferido com um download real.
- Licença: o repositório não tem arquivo `LICENSE`; o README diz isso. Decisão do mantenedor.
- A checagem automática só roda no lançamento: quem deixa o app aberto por dias usa o menu.

### Desvios

- `AppLog.swift` ganhou uma linha (categoria `update`), além de `MainMenu.swift` e `AppDelegate.swift`.
