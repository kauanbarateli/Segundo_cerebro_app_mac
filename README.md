# Segundo Cérebro para Mac

App para macOS que mostra o [Segundo Cérebro](https://www.segundocerebroapp.com.br) numa janela Mac, com a mesma conta e os mesmos dados do navegador.

- [Requisitos](#requisitos)
- [Instalação](#instalação)
- [Atualização](#atualização)
- [Conta e dados](#conta-e-dados)
- [Privacidade](#privacidade)
- [Limitações da versão 1](#limitações-da-versão-1)
- [Desenvolvimento](#desenvolvimento)
- [Autor e licença](#autor-e-licença)

## Requisitos

- **macOS 27** ou mais novo.
- Mac com **Apple Silicon** (`arm64`). Macs com Intel não são atendidos.
- Conexão com a internet.

## Instalação

O app é assinado *ad hoc*, **sem notarização da Apple**: não há como o macOS confirmar quem o publicou. Por isso ele pede uma autorização manual na primeira abertura de **cada versão baixada**. Baixe só pela página de [Releases deste repositório](https://github.com/kauanbarateli/Segundo_cerebro_app_mac/releases).

1. Na [última Release](https://github.com/kauanbarateli/Segundo_cerebro_app_mac/releases/latest), baixe `SegundoCerebro-<versão>-arm64.zip`. Se a página disser que não há Releases, a primeira versão ainda não foi publicada.
2. (Opcional) Confira o download: baixe também o `SHA256SUMS`, deixe os dois na mesma pasta e rode no Terminal, dentro dela:

   ```bash
   shasum -a 256 -c SHA256SUMS
   ```

   A resposta precisa terminar em `OK`.
3. Abra o zip para descompactar e arraste **SegundoCerebro.app** para a pasta **Aplicativos**.
4. Abra o app. O macOS vai avisar que não conseguiu verificá-lo: feche o aviso em **OK** (não mova o app para o Lixo).
5. Vá em **Ajustes do Sistema > Privacidade e Segurança**, role até **Segurança** e clique em **Abrir Mesmo Assim**.
6. Confirme com Touch ID ou senha e abra o app.

Para remover o app, saia da conta, encerre-o e arraste-o para o Lixo. Os dados locais do WebKit ficam em `~/Library/Containers/com.kauanbarateli.segundocerebro`, que pode ser apagada pelo Finder.

## Atualização

O app não se atualiza sozinho. Ele consulta a última Release publicada aqui:

- ao ser aberto, no máximo uma vez por dia; sem versão nova ou sem rede, não mostra nada;
- quando você escolhe **Segundo Cérebro > Verificar atualizações…**; aí ele sempre responde.

Havendo versão nova, o aviso oferece **Abrir página de download**, que leva à Release no navegador. Baixe, encerre o app, substitua o antigo na pasta **Aplicativos** e repita o **Abrir Mesmo Assim**.

Enquanto não houver nenhuma Release publicada, a API do GitHub responde 404. O app trata isso como "sem atualização": silêncio no lançamento e, pelo menu, "Nenhuma atualização disponível". Rascunhos e pré-lançamentos também não são oferecidos.

O site muda por conta própria: melhorias nele aparecem no app sem reinstalar. A versão em **Sobre o Segundo Cérebro** é a do app.

## Conta e dados

O app é um invólucro: carrega o mesmo site hospedado que você abre no navegador ([ADR-0001](docs/adr/0001-involucro-wkwebview-do-canal-web.md)). Conta, senha, regras e dados são os mesmos, e o que você cria num lugar aparece no outro.

A sessão é separada da do navegador: você entra uma vez no app e ela continua depois de encerrá-lo. Para sair, use **Sair da conta** nas opções da conta, no próprio site.

- Links para fora do site abrem no navegador padrão.
- Anexos entram pelo seletor de arquivos, arrastando ou colando; downloads passam pelo painel de salvar do macOS, com a pasta Downloads como padrão.
- **⌘K** continua sendo a Busca do site.

| Atalho | Ação |
| --- | --- |
| ⌘N | Nova captura |
| ⌘1 · ⌘2 · ⌘3 | Início · Capturar · Tarefas |
| ⌘[ · ⌘] | Voltar · Avançar |
| ⌘R | Recarregar |
| ⌘F | Localizar na página |
| ⌘0 · ⌘+ · ⌘- | Tamanho real · Ampliar · Reduzir |
| ⌘, | Ajustes do app (aparência) |
| ⇧⌘, | Configurações da conta (página do site) |

### Aparência

Em **Ajustes…** (⌘,) fica o **Vidro**, o fundo em Liquid Glass, com intensidade, cor de tom e opacidade. Ele vem **desligado** e respeita a opção "Reduzir transparência" do macOS. A barra de título integrada e o Vidro dependem de o site publicado oferecer suporte; sem isso, o app usa a barra padrão e fundo sólido.

## Privacidade

- **Sem telemetria**, sem análise de uso e sem envio de relatórios de erro.
- Além do que o próprio site faz, como numa aba do navegador, a única conexão iniciada pelo app é a **consulta de versão** a `api.github.com`. Ela não leva conta, e-mail, cookies nem identificador do seu Mac: vai o nome genérico `SegundoCerebroMac/<versão>` e os cabeçalhos comuns de uma requisição HTTP. Como em qualquer acesso, o GitHub vê o seu endereço IP.
- Os logs ficam só no seu Mac e registram a classe do evento e, no máximo, o domínio. Nunca endereço completo, conteúdo, e-mail, tokens ou dados financeiros.
- O app roda em **App Sandbox** com Hardened Runtime. Pode acessar a rede, a pasta Downloads e os arquivos que você escolher nos painéis ou arrastar para a janela.
- A página não comanda o app: não há ponte de JavaScript para o código nativo.

O tratamento dos dados da conta é o do site; veja a política de privacidade nele.

## Limitações da versão 1

Três fluxos precisam começar e terminar no mesmo navegador e, por isso, saem do app ([ADR-0004](docs/adr/0004-rotas-de-navegador.md)):

| Fluxo | Como fazer |
| --- | --- |
| **Conectar o Google Calendar** | O app avisa e abre o Calendário no navegador. Entre na sua conta lá, conecte e volte ao app, que recarrega a página. O Google não permite essa conexão dentro do app. |
| **Criar conta** | Pelo navegador; depois, entre no app. |
| **Recuperar a senha** | Pelo navegador, inclusive o link do e-mail; depois, entre no app. |

Também ficam de fora desta versão:

- atualização automática (só o aviso);
- notificações, contador no Dock, ícone na barra de menus e atalho global;
- várias janelas ou abas;
- links do site abrindo direto no app;
- modo offline: sem conexão, o app mostra uma tela com **Tentar de novo** (ou a página offline do próprio site).

## Desenvolvimento

Precisa de um Mac com Apple Silicon, macOS 27, Xcode 27.2 em `/Applications/Xcode.app` e o [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```bash
make help
```

| Comando | O que faz |
| --- | --- |
| `make build` | Compila em Debug, com origem `http://localhost:3000` |
| `make run` | Compila e abre o app |
| `make test` | Testes das regras puras (`Packages/ShellKit`) |
| `make build CONFIG=Release` | Compila com a origem de produção |
| `make release` | Gera `dist/` com zip, `SHA256SUMS` e notas ([passo a passo](docs/release.md)) |
| `make test-release` | Confere o pacote numa pasta descartável |
| `make test-continuity` | Confere se a sessão sobrevive à troca de versão |

O build Debug usa o site em **modo demonstração**: no repositório web, com Node 24, rode `npm ci` e `npm run dev`. Não use credenciais reais nele.

Estrutura: `App/` (AppKit e WebKit), `Packages/ShellKit/` (política de navegação, versões e outras regras testáveis), `mk/` e `Scripts/` (release), `docs/`.

Leia antes de mexer: [AGENTS.md](AGENTS.md), [CONTEXT.md](CONTEXT.md), [plano](docs/plano/README.md), [ADRs](docs/adr/) e [tickets](docs/tickets/). Antes de anunciar uma Release, siga o [checklist de aceite manual](docs/checklist-aceite-manual.md).

## Autor e licença

Feito por [kauanbarateli](https://github.com/kauanbarateli).

O repositório é público, mas ainda não traz um arquivo de licença: nenhum direito de uso, cópia ou distribuição do código é concedido além do que a lei e os termos do GitHub já permitem.
