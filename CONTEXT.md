# Segundo Cérebro para Mac

Vocabulário da frente do app para Mac. O glossário do produto (Usuário, Canal, Captura, Cofre etc.) está no `CONTEXT.md` do repositório web e vale aqui sem redefinição.

## Invólucro

**Aplicativo para Mac:** invólucro nativo que apresenta o Canal web numa janela macOS. Não é um Canal: toda ação passa pelo Canal web, e os Eventos de domínio continuam registrando o Canal web. Evitar: "cliente nativo", "Canal Mac".

**Origem canônica:** a única origem HTTPS que o Aplicativo para Mac carrega como documento principal; a mesma que o servidor usa para validar ações e montar links de e-mail e OAuth. Evitar: "URL base", "domínio" sem qualificação.

**Origem de desenvolvimento:** origem local, em modo demonstração, usada só em builds de desenvolvimento. Nunca recebe credenciais reais.

**Link externo:** destino fora da Origem canônica que a pessoa aciona explicitamente; abre no navegador padrão, não no app.

**Rota de navegador:** rota do site que o Aplicativo para Mac não exibe e entrega ao navegador padrão, porque o fluxo depende do mesmo navegador do início ao fim (cadastro, recuperação de senha, conexão com o Google).

## Apresentação

**Modo Mac:** apresentação do site quando ele está dentro do Aplicativo para Mac: faixa de título integrada e fundo que deixa o Vidro aparecer. No navegador, o site não muda.

**Contrato de apresentação:** acordo versionado e unidirecional entre o Aplicativo para Mac e o site sobre o Modo Mac. O app informa à página que ela está no Modo Mac e se o Vidro está ligado; o site anuncia a versão do contrato que entende. Não transporta dados pessoais nem comandos.

**Vidro:** material Liquid Glass do fundo da janela, configurável nos Ajustes. Distinto do tema claro/escuro/sistema do site. Evitar: "tema de vidro", "transparência" como sinônimo.

**Ajustes:** janela de preferências do Aplicativo para Mac (⌘,). Distinta das Configurações da conta, que são uma página do site.

## Distribuição

**Versão do app:** número semântico do binário instalado (por exemplo 0.1.0). Distinta da versão do site, que muda a cada deploy sem reinstalação.

**Release:** publicação de uma Versão do app com arquivo para download, soma SHA-256 e notas.
