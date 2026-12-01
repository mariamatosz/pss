#!/usr/bin/env Rscript
# Primeira etapa do fluxo em dois comandos. O gerador principal também aceita os dois CSVs de uma vez.
arquivo <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
source(file.path(dirname(normalizePath(arquivo)), "gerar_resultados.R"), encoding = "UTF-8")
executar_etapa("mulheres", commandArgs(trailingOnly = TRUE))
