# Parto Sem Silêncio

Esse site faz parte do meu TCC de Tecnologia em Sistemas para Internet. Juntei informações sobre violência obstétrica, dados públicos e os resultados de dois formulários, um respondido por mulheres com experiência de parto e outro por doulas e acompanhantes.

## Como abrir

Extraia o ZIP e abra a pasta `pss-main` no VS Code. Para ver o site, dá para usar a extensão Live Server no arquivo `index.html`. Se tiver Python instalado, também pode abrir o terminal nessa pasta e rodar `python -m http.server 8000`. Depois, acesse `http://localhost:8000` no navegador.

Abrir o `index.html` com dois cliques pode não funcionar direito, porque o site precisa carregar alguns arquivos JSON.

## Resultados dos formulários

Separei os resultados em experiências de parto, doulas e acompanhantes, e perguntas que aparecem nos dois formulários. Cada parte tem um seletor para escolher qual pergunta consultar.

Considerei válidas as cinco respostas do formulário de doulas e acompanhantes. Uma das participantes também tem experiência de parto, mas, para este formulário, ela entra como doula. Os resultados aparecem agrupados nos gráficos. Os formulários preenchidos e os relatos individuais não ficam no site.

Uso o R para gerar os números e os resumos dos gráficos a partir dos dois formulários. O site lê o arquivo `dados/resultados-pesquisa.json`. Deixei o passo a passo em [ATUALIZAR_RESULTADOS.md](ATUALIZAR_RESULTADOS.md).

## Outras informações

O site também tem uma parte sobre os registros do OuvidorSUS, outra sobre diferenças no atendimento por raça ou cor e um comparativo de informações de outros países. Cada fonte tem seu próprio período e grupo pesquisado, então os números não devem ser tratados como se viessem da mesma pesquisa.

Usei HTML, CSS e JavaScript. Os gráficos são feitos com ApexCharts, que já está na pasta `vendor`. O site não calcula uma taxa nacional de subnotificação. Mais detalhes sobre as fontes e os limites dos dados estão nos arquivos `REVISAO_DAS_FONTES.md`, `VERIFICACAO.md` e `ATUALIZAR_DADOS_PUBLICOS.md`.
