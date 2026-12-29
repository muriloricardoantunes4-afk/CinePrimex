CINEPRIMEX ROKU — BASE COMPATÍVEL (ROKU SCENEGRAPH / BRIGHTSCRIPT)

O projeto usa estrutura de canal Roku com manifest na raiz, main.brs e componentes SceneGraph.
Inclui tela de carregamento, logo, fundo escuro e navegação pelo controle remoto.

IMPORTANTE:
- Este ZIP é um projeto-fonte Roku, não um app já publicado/instalado.
- Para catálogo pela internet sem computador ligado, publique o JSON do catálogo em hospedagem online, como o Cloudflare Pages preparado neste projeto, e configure a URL no app Roku.
- O carregador remoto do catálogo está implementado. A URL de hospedagem ainda precisa ser publicada e configurada; o ZIP não contém conteúdo de reprodução próprio.
- Streams precisam ser de fontes que você tem autorização para usar e em formatos suportados pelo Roku.
- Para empacotar, mantenha manifest na raiz do ZIP. Instalação por Developer Mode requer Roku na mesma rede durante o envio.

ETAPA 2 — CONFIGURAÇÃO DO CATÁLOGO

- config.json contém catalogUrl. O valor inicial vazio significa que nenhum endpoint remoto foi configurado.
- backend/catalog.json é um modelo sem títulos, canais ou links de reprodução.
- O JSON possui as listas movies, series, animes e liveTv. Cada lista aceita objetos com os campos:
  - id: identificador estável e único do conteúdo.
  - title: título apresentado no app.
  - description: sinopse ou descrição.
  - image: URL da imagem de capa, quando fornecida.
  - category: categoria ou gênero.
  - year: ano de lançamento, quando conhecido.
  - sources: lista de fontes autorizadas; pode ficar vazia.
- Cada fonte deve conter url e format (formato compatível com o Roku). label pode identificar a fonte na interface.
- Preencha somente metadados e URLs fornecidos ou autorizados pelo proprietário. Não use URLs de exemplo como fontes reais.
- Antes de hospedar, configure catalogUrl com a URL HTTPS real do JSON. O arquivo não configura nem publica hospedagem por conta própria.

ETAPA 4 — SITE PÚBLICO NO CLOUDFLARE PAGES

- O site estático está em public-site/. O workflow .github/workflows/publish-catalog.yml publica somente os arquivos gerados por scripts/build-public.sh: index.html, styles.css, app.js, logo.png e catalog.json.
- O repositório pode permanecer privado: a publicação é feita pelo GitHub Actions usando a API do Cloudflare, sem habilitar GitHub Pages. Os fontes Roku, config.json, README e scripts não são enviados ao Pages.
- Crie um projeto Cloudflare Pages antes de executar o workflow. No GitHub, configure os Actions secrets CLOUDFLARE_API_TOKEN e CLOUDFLARE_ACCOUNT_ID e a Actions variable CLOUDFLARE_PAGES_PROJECT.
- O token deve ter somente as permissões necessárias para publicar no Cloudflare Pages da conta escolhida. Nunca o grave nos arquivos, no catálogo ou no histórico do Git.
- O workflow executa em alterações de backend/catalog.json, public-site/, scripts/build-public.sh ou no próprio workflow, na branch main; pode ser iniciado manualmente pelo GitHub Actions, mas somente a partir da branch main.
- Após um deploy real, consulte o projeto no Cloudflare para obter a URL. Este projeto ainda não foi publicado e não tem URL pública configurada.
- Para atualizar o site, altere public-site/ ou backend/catalog.json e envie a alteração para main. O script falha se o diretório de saída não estiver vazio e copia somente os arquivos permitidos.
- O catálogo continua vazio até você inserir metadados e fontes autorizadas. Como o site e catalog.json são públicos, qualquer conteúdo exibido e URLs necessárias à reprodução podem ser inspecionados ou copiados; não inclua dados privados e não há proteção total contra cópias.

SITE E PLAYER WEB

- O site carrega ./catalog.json da mesma origem, oferece abas separadas para Filmes, Séries, Animes e TV ao vivo, busca, detalhes e reprodução HTML5 quando o navegador aceita mp4/HLS.
- O player depende de compatibilidade do navegador, CORS e disponibilidade da fonte. HLS não é suportado nativamente por todos os navegadores; nenhum link de vídeo é incluído neste projeto.
- O conteúdo, o HTML, o CSS, o JavaScript e as URLs necessárias ao navegador são públicos por definição. O deploy não expõe arquivos fora da lista permitida, mas isso não protege o conteúdo nem o código enviado ao navegador contra inspeção ou cópia.

PACOTE DE DESENVOLVIMENTO ROKU

- O pacote Roku é independente do site e contém manifest, main.brs, config.json, componentes e imagens. Não é apenas o site dentro de um ZIP.
- Para criar o ZIP de desenvolvimento, execute: bash scripts/package-roku.sh /caminho/de/saida/cineprimex-roku.zip
- Instalação por Developer Mode requer um Roku na mesma rede. Este projeto não foi compilado nem testado em dispositivo Roku.

ENVIO INICIAL AO GITHUB

- Crie primeiro um repositório vazio no GitHub, sem README, licença ou .gitignore inicial.
- Antes de enviar qualquer arquivo, confirme nas configurações do GitHub que o repositório está privado. A publicação do site continua pública porque o workflow envia somente o artefato estático permitido ao Cloudflare.
- No terminal, execute os comandos abaixo. Quando solicitado, cole a URL real do repositório copiada do GitHub; não use uma URL de exemplo.

  cd /root/cineprimex_restaurado
  git init -b main
  git add .
  git commit -m "Initial CinePrimex Roku project"
  read -r -p "URL do repositório GitHub: " REPO_URL
  git remote add origin "$REPO_URL"
  git push -u origin main

- A autenticação do Git deve ser feita pelo método oficial configurado no seu ambiente. Não cole tokens ou senhas nos arquivos do projeto nem nos comandos.
