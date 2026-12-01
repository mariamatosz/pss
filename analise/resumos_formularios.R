# O texto usa as marcações da mesma pergunta que alimenta o gráfico.
# As contagens são feitas antes do agrupamento visual das alternativas menos frequentes.
resumir_pergunta <- function(id, respostas) {
  base <- length(respostas)
  if (!base) return("Nenhuma resposta aplicável a esta pergunta.")
  n <- function(...) contar_pessoas(respostas, c(...))
  flexao <- function(valor, singular, plural) if (valor == 1L) singular else plural
  sujeito <- function(valor) {
    if (base == 1L) sprintf("%d de 1 participante", valor) else sprintf("%d das %d participantes", valor, base)
  }
  das_respostas <- function(valor) {
    if (base == 1L) sprintf("%d de 1 resposta", valor) else sprintf("%d das %d respostas", valor, base)
  }
  frase <- function(valor, singular, plural, complemento, com_base = FALSE) {
    trimws(paste(if (com_base) sujeito(valor) else valor, flexao(valor, singular, plural), complemento))
  }
  total <- function(valor) {
    if (valor == base) paste(flexao(base, "A", "As"), base, flexao(base, "participante", "participantes"))
    else sujeito(valor)
  }

  switch(id,
    "experiencias-informacao-pre-natal" = paste(
      frase(n("clara"), "disse", "disseram", "ter recebido informações claras e detalhadas.", TRUE),
      frase(n("nenhuma"), "disse que não recebeu", "disseram que não receberam", "informações sobre seus direitos.")),
    "experiencias-tipo-parto" = {
      contagens <- table(unlist(respostas, use.names = FALSE))
      vaginal <- n("vaginal")
      inicio <- if (vaginal == max(contagens) && sum(contagens == vaginal) == 1L) {
        sprintf("O parto vaginal sem intervenções foi a resposta mais frequente, com %s.", das_respostas(vaginal))
      } else {
        frase(vaginal, "relatou", "relataram", "parto vaginal sem intervenções.", TRUE)
      }
      cesarea <- n("indicacao")
      paste(inicio, cesarea, flexao(cesarea, "participante relatou", "participantes relataram"),
            "cesárea por indicação médica ou obstétrica.")
    },
    "experiencias-instituicao" = sprintf("%s %s parto em hospital ou maternidade privada, %d no SUS e %d em domicílio.",
      sujeito(n("privado")), flexao(n("privado"), "relatou", "relataram"), n("publico"), n("domicilio")),
    "experiencias-acompanhante" = frase(n("todo"), "disse", "disseram", "ter tido acompanhante durante todo o período.", TRUE),
    "experiencias-doula" = paste(
      frase(n("desconhecia"), "disse que não sabia", "disseram que não sabiam", "o que era doula na época.", TRUE),
      frase(n("sim"), "contou", "contaram", "com esse apoio no parto.")),
    "experiencias-episiotomia" = {
      nao <- n("nao")
      inicio <- frase(nao, "respondeu que não passou", "responderam que não passaram", "por episiotomia.", TRUE)
      paste(inicio, frase(n("consentiu", "nao_consultada"), "relatou", "relataram", "o procedimento."),
            frase(n("nao_lembra"), "não soube", "não souberam", "dizer ou lembrar se houve o corte."))
    },
    "experiencias-consentimento" = paste(
      frase(n("nao_lembra"), "não se lembrava", "não se lembravam", "de assinar um documento.", TRUE),
      frase(n("nao_assinou"), "disse que não", "disseram que não", flexao(n("nao_assinou"), "assinou.", "assinaram."))),
    "experiencias-peregrinacao" = paste(
      frase(n("primeiro"), "disse que foi atendida", "disseram que foram atendidas", "no primeiro local.", TRUE),
      frase(n("varios"), "relatou", "relataram", "ter passado por dois ou mais serviços.")),
    "experiencias-situacoes" = paste(
      frase(n("nenhuma"), "marcou que não vivenciou", "marcaram que não vivenciaram", "nenhuma situação da lista.", TRUE),
      sprintf("A falta de informação clara foi assinalada por %d.", n("informacao"))),
    "experiencias-tipos-violencia" = {
      informacao <- n("informacional")
      dificuldade <- n("indefinido")
      inicio <- frase(n("nenhuma"), "assinalou que não vivenciou", "assinalaram que não vivenciaram",
                      "violência obstétrica.", TRUE)
      texto <- if (informacao == dificuldade) {
        sprintf("Violência informacional e dificuldade de identificar o tipo apareceram em %d %s cada.",
                informacao, flexao(informacao, "resposta", "respostas"))
      } else {
        sprintf("Violência informacional apareceu em %d respostas e dificuldade de identificar o tipo em %d.",
                informacao, dificuldade)
      }
      paste(inicio, texto)
    },
    "percepcao-autorreconhecimento" = {
      nao <- n("nao")
      outras <- n("sim", "duvida")
      sprintf("%d %s %d %s que não. %d %s.",
              nao, if (base == 1L) "de" else "das", base, flexao(nao, "respondeu", "responderam"), outras,
              flexao(outras, "respondeu que sim ou que tinha dúvida", "responderam que sim ou que tinham dúvida"))
    },
    "experiencias-tempo-reconhecimento" = sprintf("%d %s a situação durante o parto e %d %s certeza. Para %d, a pergunta não se aplicava.",
        n("no_parto"), flexao(n("no_parto"), "participante reconheceu", "participantes reconheceram"),
        n("duvida"), flexao(n("duvida"), "ainda não tinha", "ainda não tinham"), n("na")),
    "experiencias-fonte-informacao" = sprintf("Redes sociais foram a primeira fonte para %s. Notícias e reportagens foram citadas por %d.",
      sujeito(n("redes")), n("noticias")),
    "experiencias-conversa-equipe" = paste(
      frase(n("clara"), "relatou", "relataram", "uma conversa clara e acolhedora.", TRUE),
      sprintf("%d %s que a conversa foi superficial e %d que não houve conversa.",
              n("superficial"), flexao(n("superficial"), "disse", "disseram"), n("nenhuma"))),
    "experiencias-impacto-pos-parto" = paste(
      frase(n("sem_impacto"), "disse", "disseram", "não ter percebido impacto.", TRUE),
      sprintf("Para %d, a pergunta não se aplicava.", n("na"))),
    "experiencias-saude-mental" = paste(
      frase(n("precisava"), "disse que sentia necessidade de apoio, mas não buscou.",
            "disseram que sentiam necessidade de apoio, mas não buscaram.", "", TRUE),
      frase(n("sem_atendimento"), "buscou e não conseguiu", "buscaram e não conseguiram", "atendimento.")),
    "experiencias-maternidade-futura" = paste(
      frase(n("nao"), "disse", "disseram", "que a experiência não influenciou planos futuros.", TRUE),
      frase(n("indecisa"), "ainda não tinha", "ainda não tinham", "pensado sobre isso.")),
    "experiencias-denuncia" = {
      sim <- n("sim")
      if (!sim) {
        inicio <- if (base == 1L) "A única resposta aplicável não indicou denúncia formal." else
          sprintf("Das %d participantes que responderam sobre denúncia, nenhuma relatou ter feito uma denúncia formal.", base)
      } else {
        inicio <- frase(sim, "indicou", "indicaram", "denúncia formal.", TRUE)
      }
      paste(inicio, sprintf("%d %s saber onde denunciar e %d %s não saber.",
                            n("sabe"), flexao(n("sabe"), "disse", "disseram"),
                            n("nao_sabe"), flexao(n("nao_sabe"), "disse", "disseram")))
    },
    "experiencias-motivos-nao-denuncia" = {
      canais <- n("canais")
      tempo <- n("tempo")
      medo <- n("medo")
      if (canais == tempo && canais == medo) {
        sprintf("Desconhecimento dos canais, falta de tempo ou energia no pós-parto e medo de retaliação ou julgamento receberam %d %s cada.",
                canais, flexao(canais, "marcação", "marcações"))
      } else {
        sprintf("Em %d respostas, houve %d marcações para desconhecimento dos canais, %d para falta de tempo ou energia e %d para medo de retaliação.",
                base, canais, tempo, medo)
      }
    },
    "experiencias-motivos-outras" = paste(
      frase(n("reconhecer"), "apontou", "apontaram", "dificuldade de reconhecer a situação como violência.", TRUE),
      sprintf("Medo de retaliação foi citado por %d.", n("medo"))),
    "doulas-locais-atuacao" = {
      publico <- n("publico")
      em <- if (base == 1L && publico == 1L) "na única resposta" else if (publico == base) {
        sprintf("nas %d respostas", base)
      } else paste("em", das_respostas(publico))
      sprintf("Hospital público foi assinalado %s. Hospital privado apareceu em %d e casa de parto em %d.", em,
              n("privado"), n("casa"))
    },
    "doulas-impedimento" = paste(
      frase(n("repetido", "uma"), "relatou", "relataram", "impedimento de entrada ao menos uma vez.", TRUE),
      frase(n("repetido"), "disse", "disseram", "que aconteceu mais de uma vez.")),
    "doulas-desrespeito-equipe" = paste(
      frase(n("algumas", "frequente"), "relatou", "relataram", "desrespeito ou intimidação.", TRUE),
      frase(n("algumas"), "disse", "disseram", "que aconteceu algumas vezes.")),
    "doulas-respaldo" = sprintf("%s %s não ter respaldo suficiente, %d %s ter respaldo parcial e %d %s.",
      sujeito(n("insuficiente")), flexao(n("insuficiente"), "disse", "disseram"),
      n("parcial"), flexao(n("parcial"), "disse", "disseram"),
      n("sim"), flexao(n("sim"), "se sentia respaldada", "se sentiam respaldadas")),
    "doulas-frequencia-situacoes" = {
      presenciou <- n("algumas", "frequente", "raro", "sempre")
      sprintf("%s %s já ter presenciado essas situações. %d %s algumas vezes e %d frequentemente.",
              total(presenciou), flexao(presenciou, "disse", "disseram"),
              n("algumas"), flexao(n("algumas"), "respondeu", "responderam"), n("frequente"))
    },
    "doulas-tipos-situacoes" = {
      demora <- n("demora")
      consentimento <- n("consentimento")
      if (demora == consentimento) {
        sprintf("Negligência ou demora e procedimentos sem consentimento foram assinalados em %s.", das_respostas(demora))
      } else {
        sprintf("Em %d respostas, negligência ou demora foi assinalada %d vezes e procedimentos sem consentimento, %d.",
                base, demora, consentimento)
      }
    },
    "doulas-acoes-apoio" = {
      if (n("emocional") == base && n("direitos") == base) {
        paste(total(base), flexao(base, "assinalou", "assinalaram"), "apoio emocional e orientação sobre direitos.")
      } else {
        paste(frase(n("emocional"), "assinalou", "assinalaram", "apoio emocional.", TRUE),
              frase(n("direitos"), "assinalou", "assinalaram", "orientação sobre direitos."))
      }
    },
    "doulas-orientacao-denuncia" = {
      inicio <- frase(n("uma"), "disse", "disseram", "ter apoiado uma denúncia uma vez.", TRUE)
      if (all(c(n("repetido"), n("canais"), n("nao")) > 0L)) {
        paste(inicio, "As outras respostas variaram entre apoio recorrente, orientação sobre canais e ausência de apoio.")
      } else {
        paste(inicio, frase(n("repetido"), "relatou", "relataram", "ter apoiado denúncias mais de uma vez."))
      }
    },
    "doulas-percepcao-identificacao" = frase(n("sem"), "disse", "disseram",
      "que a maioria das parturientes não sabe identificar nem denunciar.", TRUE),
    "doulas-percepcao-reconhecimento-equipe" = paste(
      frase(n("nao"), "disse", "disseram", "que a maioria não reconhece.", TRUE),
      frase(n("minoria"), "disse", "disseram", "que apenas uma minoria reconhece.")),
    stop("Falta o texto do resultado para ", id)
  )
}

resumir_comparacao <- function(id, indicador, mulheres, doulas) {
  chave <- indicador$chave
  m <- mulheres$contagens[[chave]]
  d <- doulas$contagens[[chave]]
  grupo_m <- sprintf("%d das %d mulheres", m, mulheres$base)
  grupo_d <- if (d == doulas$base) sprintf("as %d doulas", d) else sprintf("%d das %d doulas", d, doulas$base)
  if (id == "comparacao-direitos" && mulheres$base != mulheres$elegiveis) {
    grupo_m <- paste(grupo_m, "com resposta válida")
  }
  if (id == "comparacao-subnotificacao") {
    return(paste(grupo_m, "e", grupo_d, "consideraram a violência obstétrica muito ou extremamente subnotificada no Brasil (notas 4 ou 5)."))
  }
  paste(grupo_m, "e", grupo_d, indicador$frase)
}
