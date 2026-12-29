CINEPRIMEX ROKU — BASE COMPATÍVEL (ROKU SCENEGRAPH / BRIGHTSCRIPT)

O projeto usa estrutura de canal Roku com manifest na raiz, main.brs e componentes SceneGraph.
Inclui tela de carregamento, logo, fundo escuro e navegação pelo controle remoto.

IMPORTANTE:
- Este ZIP é um projeto-fonte Roku, não um app já publicado/instalado.
- Para catálogo pela internet sem computador ligado, publique um JSON de catálogo em hospedagem online (ex.: GitHub Pages ou servidor estático) e configure a URL no código.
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

ETAPA 4 — HOSPEDAGEM ESTÁTICA DO CATÁLOGO

- O workflow .github/workflows/publish-catalog.yml publica backend/catalog.json no GitHub Pages quando esse arquivo muda na branch main; também pode ser iniciado manualmente pelo GitHub Actions.
- Para ativar: publique este projeto em um repositório GitHub, abra Settings > Pages e selecione GitHub Actions como origem de publicação. O Pages hospeda o JSON sem exigir que um computador pessoal fique ligado.
- Aguarde a execução bem-sucedida de “Publish CinePrimex catalog” em Actions. O endereço público da página aparece no ambiente github-pages da execução.
- No config.json do app Roku, substitua apenas o valor vazio de catalogUrl pela URL do Pages seguida de catalog.json. A URL real depende do repositório e não está configurada neste projeto.
- Reempacote e instale o app com essa configuração. Para atualizar o catálogo depois, edite backend/catalog.json e envie a alteração para main; o workflow publicará a nova versão.
- O catálogo continua vazio até você inserir metadados e fontes autorizadas. Não publique informações privadas: GitHub Pages serve o JSON publicamente.

ENVIO INICIAL AO GITHUB

- Crie primeiro um repositório vazio no GitHub, sem README, licença ou .gitignore inicial.
- No terminal, execute os comandos abaixo. Quando solicitado, cole a URL real do repositório copiada do GitHub; não use uma URL de exemplo.

  cd /root/cineprimex_restaurado
  git init -b main
  git add .
  git commit -m "Initial CinePrimex Roku project"
  read -r -p "URL do repositório GitHub: " REPO_URL
  git remote add origin "$REPO_URL"
  git push -u origin main

- A autenticação do Git deve ser feita pelo método oficial configurado no seu ambiente. Não cole tokens ou senhas nos arquivos do projeto nem nos comandos.
