# Checklist de aceite manual

Para o mantenedor executar **em produção**, com a Release baixada da página pública. Cobre o que os testes automatizados não alcançam: conta real, quarentena, navegador padrão, Finder e troca de versão.

**Como usar:** copie este arquivo para fora do repositório antes de preencher. Em cada item, marque `OK`, `Falhou` ou `Não se aplica` e anote o que viu. O repositório é público: não registre e-mail, senha, conteúdo pessoal nem dados financeiros.

## Preparação

- Site em produção já publicado com o Modo Mac (necessário para o item 12).
- Release publicada conforme [release.md](release.md).
- Duas contas de teste do Segundo Cérebro (A e B). Use dados que possam ser apagados.
- Uma conta Google para o Calendário.
- Navegador padrão com a conta A já conectada.
- Se o app já esteve neste Mac, encerre-o e apague a cópia antiga de **Aplicativos**.

| Campo | Valor |
| --- | --- |
| Data | |
| Versão do app | |
| macOS e modelo do Mac | |
| Commit ou tag da Release | |

## 1. Download com quarentena e "Abrir Mesmo Assim"

1. No navegador, baixe o zip e o `SHA256SUMS` da página da Release. Não copie o app do `dist/` local: ele não teria quarentena.
2. Na pasta dos dois arquivos, rode:

   ```bash
   shasum -a 256 -c SHA256SUMS
   ```

3. Descompacte, arraste **SegundoCerebro.app** para **Aplicativos** e confira a marca de quarentena:

   ```bash
   xattr -p com.apple.quarantine /Applications/SegundoCerebro.app
   ```

4. Abra o app, feche o aviso sem mover para o Lixo, vá em **Ajustes do Sistema > Privacidade e Segurança** e clique em **Abrir Mesmo Assim**.

**Esperado:** soma `OK`; a marca de quarentena existe; o macOS bloqueia a primeira abertura; depois de **Abrir Mesmo Assim** o app abre, com o ícone "2" no Dock e no Finder. Os textos dos botões batem com os do [README](../README.md#instalação) (se não baterem, anote os textos reais). Reabrir depois não pede nada.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 2. Abrir e entrar

1. Na tela de entrada, entre com a conta A.

**Esperado:** o site carrega sem tela de erro; a entrada leva ao Início (ou ao onboarding); nenhum pedido de permissão inesperado do macOS; **Segundo Cérebro > Sobre** mostra a versão da Release. Sem aviso de atualização.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 3. Encerrar e reabrir com a sessão

1. Mude o tamanho e a posição da janela.
2. Feche a janela com ⌘W e clique no ícone do Dock.
3. Encerre com ⌘Q e abra de novo.
4. Reinicie o Mac e abra de novo.

**Esperado:** em todas as vezes a conta A continua conectada, sem pedir senha; a janela volta com o tamanho e a posição salvos; nenhum "Abrir Mesmo Assim" novo.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 4. Captura no app, vista no navegador

1. No app, ⌘N. Escreva uma nota com título reconhecível e salve.
2. No navegador, abra **Capturar** na conta A e recarregue.

**Esperado:** a nota aparece uma única vez no navegador, com o mesmo título e texto.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 5. Criar e editar Tarefa

1. ⌘3, crie uma tarefa em **Nova tarefa**.
2. Edite título e prazo e salve.
3. Recarregue no app (⌘R) e no navegador.

**Esperado:** uma só tarefa, com os valores editados, nos dois lugares.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 6. ⌘K e atalhos

1. ⌘K em Início, em Tarefas e com o cursor no editor de uma nota.
2. Experimente ⌘1, ⌘2, ⌘3, ⌘[, ⌘], ⌘F, ⌘+, ⌘- e ⌘0.
3. No editor, ⌘B, ⌘I e ⌘Enter.

**Esperado:** ⌘K abre a Busca do site e Esc a fecha; os atalhos de menu fazem o que o menu diz; os atalhos do editor continuam funcionando.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 7. Upload de imagem

1. Numa nota, **Anexar imagem** e escolha um PNG ou JPEG no painel.
2. Arraste outra imagem do Finder para a nota.
3. Copie uma imagem (por exemplo ⌃⇧⌘4) e cole com ⌘V.
4. Salve e abra a nota no navegador.

**Esperado:** as três imagens aparecem, uma vez cada, no app e no navegador. Soltar um arquivo na janela nunca troca a página pelo arquivo.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 8. Download

1. Baixe uma imagem ou arquivo da conta (do Drive ou de um anexo).
2. No painel de salvar, aceite a pasta Downloads. Repita e cancele.

**Esperado:** o arquivo salvo abre e está íntegro; cancelar não mostra erro nem deixa arquivo.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 9. Links externos, cadastro e recuperação

1. Clique num link para outro site (por exemplo, dentro de uma nota).
2. **Ajuda > Abrir no navegador**.
3. Saia da conta, na tela de entrada clique em **Esqueci a senha** e depois no link de criar conta (se o cadastro estiver aberto). Entre de novo.

**Esperado:** o link externo e a página atual abrem no navegador padrão, e o app fica onde estava. Cadastro e recuperação mostram um aviso nativo com **Abrir no navegador** e **Cancelar**; o app continua na tela de entrada.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 10. Calendário pelo navegador

1. No app, abra o Calendário e clique em **Conectar Google**.
2. No aviso, **Cancelar**. Depois repita e escolha **Abrir no navegador**.
3. No navegador, com a conta A, conecte o Google pelo Calendário.
4. Volte ao app.

**Esperado:** a tela do Google nunca aparece dentro do app. Ao cancelar, a página volta utilizável. Pelo navegador a conexão termina; ao voltar, o app recarrega sozinho e mostra a conta Google e os compromissos.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 11. Cofre

1. Abra o Cofre. Se for a primeira vez, crie-o e baixe as duas metades do kit pelo painel de salvar.
2. **Desbloquear Cofre**, crie um item de teste, copie um campo e cole num editor de texto.
3. **Bloquear Cofre**.
4. Desbloqueie de novo e troque para outro app; volte. Repita minimizando a janela.

**Esperado:** o kit é salvo em arquivos legíveis; desbloquear mostra o item; copiar funciona; bloquear esconde tudo. Trocar de app ou minimizar também bloqueia (regra do site).

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 12. Vidro e barra de título integrada

1. Confira a janela com o Vidro desligado (padrão), em tema claro e escuro.
2. Arraste a janela pela faixa do topo e dê um duplo clique nela.
3. ⌘, e ligue o **Vidro**; varie intensidade, cor de tom e opacidade, até o mínimo, sobre papel de parede claro e escuro.
4. Entre e saia da tela cheia.
5. Em **Ajustes do Sistema > Acessibilidade > Tela**, ligue **Reduzir transparência**; depois desligue.
6. Encerre e reabra.

**Esperado:** barra integrada, com os botões da janela sobre a faixa e nada clicável coberto, inclusive na tela de entrada; arrastar move a janela e o duplo clique segue a preferência do sistema. O Vidro muda na hora, sem recarregar, e o texto segue legível no mínimo de opacidade. Reduzir transparência deixa o fundo sólido e desabilita os controles, com explicação. As escolhas persistem.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 13. Sem internet

1. Desligue o Wi-Fi e use ⌘R.
2. Religue e clique em **Tentar de novo** (ou ⌘R).

**Esperado:** tela de sem conexão (ou a página offline do site); ao voltar, a página carrega, a sessão continua e nada é duplicado.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 14. Verificar atualizações na versão mais recente

1. **Segundo Cérebro > Verificar atualizações…** com internet.
2. Repita sem internet.

**Esperado:** com internet, "O app está atualizado" com a versão instalada. Sem internet, "Não foi possível verificar atualizações". Se aparecer "Nenhuma atualização disponível", a API não está vendo a Release: confira se ela não ficou como rascunho ou pré-lançamento.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 15. Sair e confirmar a ausência de conteúdo

1. Nas opções da conta A, **Sair da conta**.
2. Tente ⌘[, ⌘1, ⌘2 e ⌘3.
3. Encerre e reabra. Reabra também com o Wi-Fi desligado.

**Esperado:** sempre a tela de entrada (ou a tela sem conexão); nenhuma nota, tarefa, compromisso ou item da conta A aparece, nem por um instante.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 16. Trocar de conta

1. Entre com a conta B.
2. Passe por Início, Capturar, Tarefas, Calendário, Cofre e a Busca (⌘K).
3. Encerre e reabra. Depois saia e volte à conta A.

**Esperado:** só dados da conta B enquanto ela está conectada, inclusive em rascunhos e na Busca; a sessão da B persiste ao reabrir; de volta à A, os dados dela estão lá.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## 17. Atualizar uma versão sobre a outra, preservando a sessão

Precisa de uma Release **mais nova** que a instalada. Na 0.1.0 não há anterior: execute este item ao publicar a 0.1.1 (ou a próxima), partindo da versão antiga instalada e conectada. O teste automatizado de continuidade não cobre quarentena, "Abrir Mesmo Assim" nem a sessão real.

1. Antes de publicar, na versão antiga: entre com a conta A, anote os Ajustes de aparência e a ampliação, e deixe um rascunho de nota sem salvar.
2. Publique a versão nova.
3. Na versão antiga, **Verificar atualizações…**. Num dia em que a checagem automática ainda não rodou (ela é no máximo diária), abra o app e veja se o aviso aparece sozinho.
4. **Abrir página de download**, baixe o zip e confira a soma como no item 1.
5. Encerre o app (⌘Q), arraste a versão nova para **Aplicativos** e escolha **Substituir**.
6. Abra e faça o **Abrir Mesmo Assim** de novo.
7. Use o app, encerre e reabra.

**Esperado:** o aviso mostra as duas versões e lembra do "Abrir Mesmo Assim"; **Abrir página de download** leva à Release nova no GitHub. O macOS bloqueia a versão nova uma vez e a libera depois da autorização. A conta A continua conectada, com rascunho, Ajustes e ampliação preservados; **nenhum** alerta sobre acessar dados de outros apps; **Sobre** mostra a versão nova; **Verificar atualizações…** diz que está atualizado.

**Resultado:** ☐ OK ☐ Falhou ☐ N/A — Observação:

## Fechamento

| Campo | Valor |
| --- | --- |
| Itens com falha | |
| Release aprovada? | |

Se os itens 1, 3, 15, 16 ou 17 falharem, não anuncie a Release (no 17: sessão perdida ou alerta de dados de outros apps).
