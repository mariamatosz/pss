# Atualizar os resultados dos formulários

O R lê os dois arquivos exportados do Google Forms, calcula as contagens e os percentuais e escreve os resumos que aparecem nos gráficos. O site carrega o resultado em `dados/resultados-pesquisa.json`.

## Pelo RStudio

Abra a pasta `pss-main` como diretório de trabalho. Se for a primeira vez que vai usar o pacote `jsonlite`, execute `install.packages("jsonlite")` no console do R.

Execute as linhas abaixo em ordem. Na primeira janela, escolha o formulário de experiências de parto. Na segunda, escolha o de doulas e acompanhantes. Cada arquivo pode ser o CSV em UTF-8 ou o ZIP original com um CSV dentro.

```r
source("analise/gerar_resultados.R", encoding = "UTF-8")
experiencias <- file.choose()
doulas <- file.choose()
gerar_resultados(experiencias, doulas)
```

## Pelo terminal

Na pasta `pss-main`, use os caminhos dos dois arquivos no seu computador.

```sh
Rscript analise/gerar_resultados.R "C:/Pesquisa/experiencias.csv" "C:/Pesquisa/doulas.csv"
```

Para conferir o resultado em outro arquivo, passe o caminho dele como terceiro argumento. A gravação do JSON acontece depois de processar os dois formulários. A data de geração pode mudar entre execuções.

Quem já usava os comandos em duas etapas pode executar `tratar_experiencias.R` e depois `agregar_profissionais.R`, com o mesmo destino nos dois comandos. A primeira etapa guarda as contagens no cache local do R. A segunda grava o painel completo. O script `tratar_respostas.R` atende ao questionário de exemplo mais antigo e usa `dados/resultados-modelo.json` como destino padrão.

## Como as respostas entram nos gráficos

O formulário de experiências de parto reuniu 16 respostas e o de doulas e acompanhantes reuniu 5. O envio foi considerado consentimento conforme a descrição dos formulários. O arquivo respondido define o grupo de cada participante, inclusive quando uma doula também é mãe.

A seleção tem 20 perguntas sobre experiências de parto, 10 sobre acompanhamento e 4 perguntas em comum. Nas comparações, cada percentual usa a quantidade de respostas aplicáveis daquele formulário. A pergunta sobre direitos, por exemplo, tem 15 respostas aplicáveis entre as mulheres e 5 entre as doulas e acompanhantes. Uma participante do primeiro formulário marcou “não se aplica”.

Nas perguntas de múltipla escolha, cada pessoa conta uma vez por opção. Para a categoria que reúne opções menos frequentes, cada pessoa também conta uma única vez. Nas comparações, uma opção precisa ter ao menos três marcações em cada formulário para aparecer.

Os títulos, os trechos que identificam as colunas e as alternativas usadas na análise estão em `analise/perguntas-pesquisa.json`. Se o questionário mudar, revise esse arquivo. O painel apresenta os nomes das alternativas reunidas. Textos livres ficam fora das legendas. Na pergunta sobre motivos para não denunciar, 6 mulheres indicaram pelo menos um motivo. Entre as demais, 7 marcaram “não se aplica”, 2 disseram não ter o que denunciar e 1 escreveu um comentário sem indicar um motivo. O enunciado orientava a marcar até duas alternativas. Uma resposta trouxe três marcações. A análise manteve as três e contou cada participante uma vez por motivo. Nas próximas atualizações, confira se as respostas livres apontam novos motivos. Os CSVs originais e os relatos individuais ficam fora do pacote do site.
