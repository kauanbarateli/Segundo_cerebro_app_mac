# Release do Segundo Cérebro para Mac

Como gerar e publicar uma Release. Assinatura **ad hoc**, sem notarização, só macOS 27 em Apple Silicon ([ADR-0002](adr/0002-distribuicao-publica-ad-hoc.md)).

## Gerar

1. Suba a versão em `App/project.yml` (`CFBundleShortVersionString` e `CFBundleVersion`) e escreva a seção `## x.y.z` no [CHANGELOG.md](../CHANGELOG.md). Sem a seção, o release para.
2. Com a `main` limpa e atualizada:

   ```bash
   make test
   ```

   ```bash
   make test-release
   ```

   ```bash
   make release
   ```

3. Os arquivos saem em `dist/` (fora do git):
   - `SegundoCerebro-<versão>-arm64.zip`
   - `SHA256SUMS`
   - `release-notes.md`

O `make release` compila em `build/release/DerivedData`, tira os símbolos de depuração (que guardam caminhos da sua pasta) e assina de novo com Hardened Runtime, porque o Xcode o desliga em assinatura ad hoc. Depois confere o zip, como quem baixa o recebe: assinatura (`codesign --verify --deep --strict`), entitlements (só sandbox, `network.client`, `files.user-selected.read-write` e `files.downloads.read-write`), `LSMinimumSystemVersion` 27.0, arquitetura só `arm64`, Origem de produção, ícone e ausência de xcconfig, team, segredos e caminhos pessoais. Se algo falha, `dist/` fica como estava.

O `make test-release` faz o mesmo numa pasta descartável e ainda adultera cópias do pacote para provar que as conferências recusam.

## Publicar (na web do GitHub; o `gh` não é usado)

1. Abra <https://github.com/kauanbarateli/Segundo_cerebro_app_mac/releases/new>.
2. Em **Choose a tag**, crie `v<versão>` (por exemplo `v0.1.0`) apontando para a `main` no commit usado no build.
3. Título: `Segundo Cérebro para Mac <versão>`.
4. Cole o conteúdo de `dist/release-notes.md` na descrição.
5. Anexe `dist/SegundoCerebro-<versão>-arm64.zip` e `dist/SHA256SUMS`.
6. Deixe **Set as the latest release** marcado e sem **pre-release** (o aviso de atualização consulta a última Release; enquanto não houver nenhuma, a API responde 404 e o app trata como "sem atualização"). A tag precisa ser `v<versão>`.
7. **Publish release**. Depois baixe o zip pela página e confira:

   ```bash
   cd ~/Downloads && shasum -a 256 SegundoCerebro-*-arm64.zip
   ```

   A soma precisa ser igual à do `SHA256SUMS`.

## Texto de instalação

Já vai nas notas geradas:

1. Baixe o zip e abra o arquivo para descompactar.
2. Arraste **SegundoCerebro.app** para a pasta **Aplicativos**.
3. Abra o app. O macOS vai avisar que não conseguiu verificá-lo: clique em **OK** (não mova para o Lixo).
4. Vá em **Ajustes do Sistema > Privacidade e Segurança**, role até **Segurança** e clique em **Abrir Mesmo Assim**.
5. Confirme com Touch ID ou senha. Esse passo se repete a cada versão baixada.

## Continuidade entre versões

**Risco avaliado:** na assinatura ad hoc cada versão tem uma identidade de código diferente (o `cdhash`). O macOS poderia tratar a versão nova como outro app: pedir para "acessar dados de outros apps" e perder a sessão.

**Resultado (02/12/2026, macOS 27.2.1, Xcode 27.2): passou com ad hoc.**

```bash
make test-continuity
```

| Abertura | Cookie `HttpOnly` já guardado | `localStorage` já guardado | Alerta |
| --- | --- | --- | --- |
| 0.1.0, primeira | não | não | nenhum |
| 0.1.0, reaberta | sim | sim | nenhum |
| 0.1.1, no lugar da 0.1.0 | sim | sim | nenhum |
| 0.1.1, reaberta | sim | sim | nenhum |
| volta para a 0.1.0 | sim | sim | nenhum |

As duas versões tinham `cdhash` diferentes. No registro do sistema, o `secinitd` criou o container com `signer:none`, e não apareceu pedido de `SystemPolicyAppData` ligado ao app de teste.

**Assinatura recomendada: ad hoc.** Apple Development não é necessária e levaria o certificado (com e-mail e team) para dentro do pacote público; por isso o release não tem esse modo.

**Como o teste funciona:** parte do pacote do release, troca o identificador para `com.kauanbarateli.segundocerebro.continuidade` (o container do app de verdade não é tocado), aponta a Origem para um servidor local (porta 3987, ou `CONTINUITY_PORT`), muda o número da versão, assina de novo e instala numa pasta temporária. O app abre e fecha sozinho; não responda a alertas durante o teste. Se uma janela de permissão aparecer, o teste falha.

**Container de teste:** o macOS protege as pastas em `~/Library/Containers`, e o script não consegue apagar a que criou. Para remover, apague pelo Finder a pasta do identificador de teste (só ela).

**O que o teste não cobre:**

- O download com quarentena e o fluxo **Abrir Mesmo Assim** de uma versão sobre a outra. Confira no [checklist manual](checklist-aceite-manual.md) com a Release publicada.
- A sessão real em produção (só dados sintéticos foram usados).
- Versões futuras do macOS: rode `make test-continuity` de novo depois de atualizar o sistema.
