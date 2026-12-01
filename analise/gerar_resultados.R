#!/usr/bin/env Rscript
# Gera os dados que o navegador usa para exibir os resultados dos dois formulários.

pasta_analise <- local({
  origens <- unlist(lapply(sys.frames(), function(quadro) quadro$ofile), use.names = FALSE)
  arquivo <- if (length(origens)) tail(origens, 1L) else {
    sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  }
  dirname(normalizePath(arquivo, mustWork = TRUE))
})
source(file.path(pasta_analise, "resumos_formularios.R"), local = TRUE, encoding = "UTF-8")

ler_perguntas <- function() {
  if (!requireNamespace("jsonlite", quietly = TRUE)) {
    stop('Instale o pacote no R com install.packages("jsonlite").', call. = FALSE)
  }
  jsonlite::read_json(file.path(pasta_analise, "perguntas-pesquisa.json"), simplifyVector = FALSE)
}

normalizar <- function(x) {
  x <- enc2utf8(as.character(x))
  x[is.na(x)] <- ""
  x <- chartr(
    "áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ",
    "aaaaaeeeeiiiiooooouuuucnaaaaaeeeeiiiiooooouuuucn", x
  )
  x <- gsub("[\u0300-\u036f]", "", x, perl = TRUE)
  tolower(trimws(gsub("[^A-Za-z0-9]+", " ", x)))
}

ler_formulario <- function(caminho) {
  if (!file.exists(caminho)) stop("Arquivo de respostas não encontrado: ", caminho)
  if (tolower(tools::file_ext(caminho)) == "zip") {
    arquivos <- utils::unzip(caminho, list = TRUE)$Name
    membros <- arquivos[grepl("\\.csv$", arquivos, ignore.case = TRUE) &
                       !grepl("(^|/)(__MACOSX/|\\._)", arquivos)]
    if (length(membros) != 1L) stop("Cada ZIP deve conter um único CSV de formulário.")
    con <- unz(caminho, membros[[1L]], open = "rb")
  } else {
    con <- file(caminho, open = "rb")
  }
  on.exit(close(con))
  linhas <- readLines(con, encoding = "UTF-8", warn = FALSE)
  if (!length(linhas)) stop("O arquivo de respostas está vazio.")
  linhas[1L] <- sub("^\ufeff", "", linhas[1L])
  dados <- utils::read.csv(text = paste(linhas, collapse = "\n"), colClasses = "character",
                           check.names = FALSE, na.strings = character(), fill = FALSE)
  tem_resposta <- Reduce(`|`, lapply(dados, function(campo) !is.na(campo) & nzchar(trimws(campo))))
  dados <- dados[tem_resposta, , drop = FALSE]
  if (!nrow(dados)) stop("O formulário não contém envios.")
  dados
}

codificar_pergunta <- function(dados, pergunta) {
  colunas <- which(grepl(normalizar(pergunta$coluna), normalizar(names(dados)), fixed = TRUE))
  if (length(colunas) != 1L) stop("Confira o cabeçalho do CSV para a pergunta ", pergunta$id, ".")
  opcoes <- unlist(pergunta$opcoes, use.names = TRUE)
  correspondencia <- setNames(names(opcoes), normalizar(opcoes))
  prefixos <- unlist(pergunta$prefixos, use.names = TRUE)
  multiplas <- identical(pergunta$tipo, "multipla") || isTRUE(pergunta$multipla) ||
               isTRUE(pergunta$permite_multiplas)
  codificar <- function(texto) {
    codigo <- unname(correspondencia[texto])
    if (!is.na(codigo)) return(codigo)
    if (texto %in% c("nao se aplica", "prefiro nao responder", "prefiro nao informar")) return(".excluir")
    for (prefixo in names(prefixos)) {
      if (startsWith(texto, paste0(prefixo, " "))) return(unname(prefixos[[prefixo]]))
    }
    # Respostas abertas nunca viram rótulos no site, mesmo quando se repetem.
    if (isTRUE(pergunta$somente_motivos)) return(".sem_motivo")
    if (isTRUE(pergunta$somente_conhecidas)) ".excluir" else ".outra"
  }
  campo <- dados[[colunas]]
  partes <- if (multiplas) strsplit(campo, ";", fixed = TRUE) else as.list(campo)
  codigos <- lapply(partes, function(marcacoes) {
    textos <- normalizar(marcacoes)
    textos <- unique(textos[nzchar(textos)])
    unname(vapply(textos, codificar, character(1L)))
  })
  excluir <- c(".excluir", ".sem_motivo", unlist(pergunta$excluir, use.names = FALSE))
  aplicaveis <- lapply(codigos, function(linha) setdiff(linha, excluir))
  branco <- sum(lengths(codigos) == 0L)
  validas <- Filter(length, aplicaveis)
  resultado <- list(respostas = validas, base = length(validas), elegiveis = length(campo),
       sem_resposta = branco, excluidas = length(campo) - length(validas) - branco)
  if (isTRUE(pergunta$somente_motivos) || identical(pergunta$id, "experiencias-denuncia")) {
    fora <- codigos[lengths(aplicaveis) == 0L]
    motivo <- vapply(fora, function(x) {
      if (!length(x)) return("branco")
      if (any(x %in% c("nao_viveu", "sem_ocorrencia"))) return("sem_ocorrencia")
      if ("na" %in% x) return("na")
      if (".sem_motivo" %in% x) return("livre")
      "demais"
    }, character(1L))
    resultado$detalhe_base <- as.list(table(factor(motivo, levels = c("na", "sem_ocorrencia", "livre", "branco", "demais"))))
  }
  resultado
}

contar_pessoas <- function(respostas, codigos) {
  sum(vapply(respostas, function(marcacoes) any(marcacoes %in% codigos), logical(1L)))
}

itens_do_grafico <- function(pergunta, respostas, formulario, multipla) {
  if (!length(respostas)) return(list())
  categorias <- unlist(pergunta$opcoes, use.names = TRUE)
  rotulos_publicos <- unlist(pergunta$rotulos, use.names = TRUE)
  categorias[names(rotulos_publicos)] <- rotulos_publicos
  for (rotulo in names(pergunta$juntar)) {
    categorias[unlist(pergunta$juntar[[rotulo]], use.names = FALSE)] <- rotulo
  }
  categorias[".outra"] <- ".outra"
  por_pessoa <- lapply(respostas, function(x) unique(unname(categorias[x])))
  contagens <- table(unlist(por_pessoa, use.names = FALSE))
  minimo <- if (!is.null(pergunta$minimo_publico)) pergunta$minimo_publico else if (formulario == "profissionais") 1L else if (multipla) 2L else 3L
  rotulos <- names(contagens)[contagens >= minimo & names(contagens) != ".outra"]
  rotulos <- rotulos[order(-as.integer(contagens[rotulos]), normalizar(rotulos), method = "radix")]
  item <- function(rotulo, n) {
    list(rotulo = rotulo, quantidade = as.integer(n), percentual = round(n / length(respostas) * 100, 1L))
  }
  itens <- lapply(rotulos, function(rotulo) item(rotulo, unname(contagens[[rotulo]])))
  raros <- setdiff(names(contagens), rotulos)
  if (!length(raros)) return(itens)
  nomes <- ifelse(raros == ".outra", "Resposta em texto livre", raros)
  titulo <- if (length(nomes) == 1L) nomes[[1L]] else if (!is.null(pergunta$nome_agrupado)) pergunta$nome_agrupado else "Alternativas menos frequentes"
  agrupado <- item(titulo, contar_pessoas(por_pessoa, raros))
  if (length(nomes) > 1L) agrupado$opcoes_agrupadas <- as.list(nomes)
  c(itens, list(agrupado))
}

grafico_do_formulario <- function(pergunta, dados, formulario) {
  apuracao <- codificar_pergunta(dados, pergunta)
  multipla <- pergunta$tipo == "multipla" ||
              (isTRUE(pergunta$permite_multiplas) && any(lengths(apuracao$respostas) > 1L))
  itens <- itens_do_grafico(pergunta, apuracao$respostas, formulario, multipla)
  grafico <- c(pergunta[c("id", "titulo", "pergunta")],
    list(tipo = if (multipla) "multipla" else "unica"),
    apuracao[c("base", "elegiveis", "sem_resposta", "excluidas")],
    list(nota = "Resumo das respostas baseado nos dados do formulário.", itens = itens,
         resumo = resumir_pergunta(pergunta$id, apuracao$respostas),
         categoria = pergunta$categoria))
  if (!is.null(apuracao$detalhe_base)) grafico$detalhe_base <- apuracao$detalhe_base
  grafico
}

agregar_formulario <- function(dados, formulario, catalogo) {
  graficos <- lapply(catalogo[[formulario]], grafico_do_formulario, dados = dados, formulario = formulario)
  comuns <- lapply(catalogo$comuns, function(pergunta) {
    apuracao <- codificar_pergunta(dados, pergunta)
    contagens <- vapply(pergunta$indicadores, function(indicador) {
      contar_pessoas(apuracao$respostas, unlist(indicador$opcoes, use.names = FALSE))
    }, integer(1L))
    names(contagens) <- vapply(pergunta$indicadores, `[[`, character(1L), "chave")
    c(apuracao[c("base", "elegiveis", "sem_resposta", "excluidas")], list(contagens = contagens))
  })
  names(comuns) <- vapply(catalogo$comuns, `[[`, character(1L), "id")
  list(total = nrow(dados), graficos = graficos, comuns = comuns)
}

item_comparacao <- function(rotulo, quantidade, base) {
  list(rotulo = rotulo, quantidade = unname(quantidade), base = base,
       percentual = round(quantidade / base * 100, 1L))
}

comparar_formularios <- function(pergunta, experiencias, doulas) {
  mulheres <- experiencias$comuns[[pergunta$id]]
  profissionais <- doulas$comuns[[pergunta$id]]
  # Uma opção só aparece se puder ser apresentada para os dois formulários.
  disponiveis <- Filter(function(item) {
    mulheres$contagens[[item$chave]] >= 3L && profissionais$contagens[[item$chave]] >= 3L
  }, pergunta$indicadores)
  itens_mulheres <- lapply(disponiveis, function(item) {
    item_comparacao(item$mulheres, mulheres$contagens[[item$chave]], mulheres$base)
  })
  itens_doulas <- lapply(disponiveis, function(item) {
    item_comparacao(item$profissionais, profissionais$contagens[[item$chave]], profissionais$base)
  })
  itens <- if (identical(pergunta$ordem, "formulario")) {
    c(itens_mulheres, itens_doulas)
  } else {
    pares <- Map(function(m, d) list(m, d), itens_mulheres, itens_doulas)
    if (length(pares)) do.call(c, pares) else list()
  }
  resumo <- if (!length(disponiveis)) {
    "Nenhuma opção teve pelo menos três marcações em cada formulário."
  } else {
    resumir_comparacao(pergunta$id, disponiveis[[1L]], mulheres, profissionais)
  }
  grafico <- c(pergunta[c("id", "titulo", "pergunta")],
               list(tipo = "comparativa", base = mulheres$base + profissionais$base,
                    elegiveis = mulheres$elegiveis + profissionais$elegiveis,
                    sem_resposta = mulheres$sem_resposta + profissionais$sem_resposta,
                    excluidas = mulheres$excluidas + profissionais$excluidas,
                    nota = "As quantidades e os percentuais usam a base de cada formulário.",
                    itens = itens, resumo = resumo))
  if (!length(itens)) grafico$sem_categorias_comparaveis <- TRUE
  grafico
}

data_da_geracao <- function() {
  epoch <- Sys.getenv("SOURCE_DATE_EPOCH", unset = "")
  instante <- if (!nzchar(epoch)) Sys.time() else {
    if (!grepl("^[0-9]+$", epoch)) stop("SOURCE_DATE_EPOCH deve conter segundos Unix.")
    as.POSIXct(as.numeric(epoch), origin = "1970-01-01", tz = "UTC")
  }
  format(instante, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
}

montar_painel <- function(experiencias, doulas, catalogo) {
  grupos <- list(
    list(id = "mulheres", titulo = "Experiências de parto",
         descricao = sprintf("Respostas de %d %s com experiência de parto.", experiencias$total,
                             if (experiencias$total == 1L) "mulher" else "mulheres"),
         graficos = experiencias$graficos),
    list(id = "profissionais", titulo = "Doulas e acompanhantes",
         descricao = sprintf("%d %s do formulário de doulas e acompanhantes de parto.", doulas$total,
                             if (doulas$total == 1L) "resposta" else "respostas"),
         graficos = doulas$graficos),
    list(id = "comuns", titulo = "Perguntas em comum",
         descricao = "Comparação das perguntas presentes nos dois formulários, com as bases separadas.",
         graficos = lapply(catalogo$comuns, comparar_formularios, experiencias = experiencias, doulas = doulas))
  )
  tem_dados <- vapply(grupos, function(grupo) {
    any(vapply(grupo$graficos, function(grafico) grafico$base > 0L, logical(1L)))
  }, logical(1L))
  if (!any(tem_dados)) stop("Os dois formulários estão sem respostas aplicáveis às perguntas do painel.")
  list(schema_version = 1L, status = "disponivel", atualizado_em = data_da_geracao(),
       total_respostas = experiencias$total + doulas$total, sintese = catalogo$sintese, grupos = grupos)
}

gravar_atomicamente <- function(saida, gravar) {
  dir.create(dirname(saida), recursive = TRUE, showWarnings = FALSE)
  temporario <- tempfile(pattern = ".painel-", tmpdir = dirname(saida))
  on.exit(unlink(temporario))
  gravar(temporario)
  if (!file.rename(temporario, saida)) {
    stop("Falha ao gravar o arquivo. A versão anterior foi preservada: ", saida)
  }
  invisible(saida)
}

salvar_painel <- function(painel, saida) {
  gravar_atomicamente(saida, function(temporario) {
    jsonlite::write_json(painel, temporario, pretty = TRUE, auto_unbox = TRUE, digits = 8L, null = "null")
  })
}

saida_padrao <- function() file.path(dirname(pasta_analise), "dados", "resultados-pesquisa.json")

validar_destino <- function(saida, entradas) {
  if (tolower(tools::file_ext(saida)) != "json" ||
      normalizePath(saida, mustWork = FALSE) %in% normalizePath(entradas, mustWork = TRUE)) {
    stop("Indique um arquivo JSON de saída diferente dos formulários.")
  }
}

gerar_resultados <- function(experiencias, doulas, saida = saida_padrao()) {
  validar_destino(saida, c(experiencias, doulas))
  catalogo <- ler_perguntas()
  mulheres <- agregar_formulario(ler_formulario(experiencias), "mulheres", catalogo)
  profissionais <- agregar_formulario(ler_formulario(doulas), "profissionais", catalogo)
  salvar_painel(montar_painel(mulheres, profissionais, catalogo), saida)
}

# Os dois comandos históricos usam as mesmas funções do comando único.
# Entre as etapas, apenas contagens agregadas ficam no cache local do usuário.
cache_das_experiencias <- function(saida) {
  pasta <- tools::R_user_dir("PartoSemSilencio", which = "cache")
  dir.create(dirname(saida), recursive = TRUE, showWarnings = FALSE)
  caminho <- file.path(normalizePath(dirname(saida), winslash = "/"), basename(saida))
  fontes <- file.path(pasta_analise, c("gerar_resultados.R", "resumos_formularios.R", "perguntas-pesquisa.json"))
  chave <- tempfile()
  on.exit(unlink(chave))
  writeLines(enc2utf8(c(caminho, unname(tools::md5sum(fontes)))), chave, useBytes = TRUE)
  file.path(pasta, paste0(unname(tools::md5sum(chave)), ".rds"))
}

executar_etapa <- function(formulario, args) {
  if (!length(args) %in% 1:2) stop("Informe o CSV ou ZIP deste formulário e, se desejar, o JSON de saída.")
  saida <- if (length(args) == 2L) args[[2L]] else saida_padrao()
  validar_destino(saida, args[[1L]])
  catalogo <- ler_perguntas()
  cache <- cache_das_experiencias(saida)
  if (formulario == "mulheres") {
    agregado <- agregar_formulario(ler_formulario(args[[1L]]), formulario, catalogo)
    gravar_atomicamente(cache, function(caminho) saveRDS(agregado, caminho))
    message("Experiências de parto processadas. Execute agregar_profissionais.R com o segundo formulário.")
  } else {
    if (!file.exists(cache)) stop("Processe primeiro as experiências de parto para o mesmo arquivo de saída, ou execute gerar_resultados.R com os dois formulários.")
    experiencias <- readRDS(cache)
    doulas <- agregar_formulario(ler_formulario(args[[1L]]), formulario, catalogo)
    salvar_painel(montar_painel(experiencias, doulas, catalogo), saida)
    message("Resultados gerados em ", saida)
  }
  invisible(saida)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (!length(args) %in% 2:3) {
    stop('Use Rscript analise/gerar_resultados.R "experiencias.csv" "doulas.csv" [saida.json]', call. = FALSE)
  }
  destino <- if (length(args) == 3L) args[[3L]] else saida_padrao()
  gerar_resultados(args[[1L]], args[[2L]], destino)
  message("Resultados gerados em ", destino)
}
