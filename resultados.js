(function () {
  'use strict';
  const status = document.getElementById('pesquisa-status');
  const content = document.getElementById('pesquisa-conteudo');
  if (!status || !content) return;
  const area = document.getElementById('pesquisa-graficos');
  const filters = document.getElementById('pesquisa-filtros');
  const instances = [];
  const number = new Intl.NumberFormat('pt-BR', { maximumFractionDigits: 1 });
  const alternativas = new Intl.ListFormat('pt-BR', { type: 'disjunction' });
  const enumeracao = new Intl.ListFormat('pt-BR', { type: 'conjunction' });
  let generation = 0;
  function node(tag, cls, text) {
    const e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text != null) e.textContent = text;
    return e;
  }
  function loadCharts() { return window.carregarApexCharts(); }
  const integer = n => Number.isSafeInteger(n) && n >= 0;
  const safeText = s => typeof s === 'string' && s.length > 0 && s.length <= 1200 && !/[<>]/.test(s);
  function validate(data) {
    if (!data || data.schema_version !== 1 || !Array.isArray(data.grupos) || (data.sintese != null && !safeText(data.sintese))) throw new Error('Formato inválido');
    if (data.status === 'pendente') {
      if (data.grupos.length || data.total_respostas !== null) throw new Error('Estado pendente inválido');
      return;
    }
    if (data.status !== 'disponivel' || !integer(data.total_respostas) || data.total_respostas < 1 ||
        typeof data.atualizado_em !== 'string' || !Number.isFinite(Date.parse(data.atualizado_em)) || !data.grupos.length) throw new Error('Metadados inválidos');
    const ids = new Set();
    let anyData = false;
    data.grupos.forEach(g => {
      if (!safeText(g.id) || ids.has(g.id) || !safeText(g.titulo) || (g.descricao != null && !safeText(g.descricao)) || !Array.isArray(g.graficos)) throw new Error('Grupo inválido');
      ids.add(g.id);
      g.graficos.forEach(q => {
        if (!safeText(q.id) || ids.has(q.id) || !safeText(q.titulo) || !safeText(q.pergunta) || !safeText(q.resumo) || !['unica', 'multipla', 'comparativa'].includes(q.tipo) ||
            ![q.base, q.elegiveis, q.sem_resposta, q.excluidas].every(integer) || q.elegiveis > data.total_respostas ||
            q.base + q.sem_resposta + q.excluidas !== q.elegiveis || !Array.isArray(q.itens)) throw new Error('Pergunta inválida');
        ids.add(q.id);
        if (q.detalhe_base) {
          const valores = ['na', 'sem_ocorrencia', 'livre', 'branco', 'demais'].map(k => q.detalhe_base[k]);
          if (!valores.every(integer) || valores.reduce((s, v) => s + v, 0) !== q.elegiveis - q.base) throw new Error('Detalhe da base inválido');
        }
        const comparacaoSemCategorias = q.tipo === 'comparativa' && q.sem_categorias_comparaveis === true;
        if ((q.base === 0 && q.itens.length) ||
            (q.base > 0 && !q.itens.length && !comparacaoSemCategorias)) throw new Error('Base inconsistente');
        const labels = new Set();
        q.itens.forEach(i => {
          const denominator = q.tipo === 'comparativa' ? i.base : q.base;
          if (!safeText(i.rotulo) || labels.has(i.rotulo) || !integer(i.quantidade) || !integer(denominator) || denominator < 1 || i.quantidade > denominator ||
              !Number.isFinite(i.percentual) || i.percentual < 0 || i.percentual > 100 ||
              Math.abs(i.percentual - i.quantidade / denominator * 100) > 0.051) throw new Error('Indicador inválido');
          labels.add(i.rotulo);
          if (i.opcoes_agrupadas && (!Array.isArray(i.opcoes_agrupadas) || !i.opcoes_agrupadas.every(safeText))) throw new Error('Opções inválidas');
        });
        if (q.tipo === 'unica' && q.itens.reduce((sum, i) => sum + i.quantidade, 0) !== q.base) throw new Error('Total inconsistente');
        if (q.base > 0) anyData = true;
      });
    });
    if (!anyData) throw new Error('Nenhuma resposta válida');
  }
  function incluirAlternativas(elemento, item) {
    if (!item.opcoes_agrupadas) return;
    elemento.appendChild(node('small', 'opcoes-agrupadas', 'Inclui ' + alternativas.format(item.opcoes_agrupadas.map(s => s.charAt(0).toLocaleLowerCase('pt-BR') + s.slice(1))) + '.'));
  }
  function explicarBase(q) {
    if (q.tipo === 'comparativa') return 'Cada percentual considera as participantes do respectivo formulário.';
    const pessoas = q.base === 1 ? 'participante' : 'participantes';
    const multipla = q.tipo === 'multipla' ? ' Cada participante pôde marcar mais de uma opção.' : '';
    if (!q.detalhe_base) return 'A pergunta teve ' + q.base + (q.base === 1 ? ' resposta.' : ' respostas.') + multipla;
    const d = q.detalhe_base;
    const sujeito = q.base + (q.elegiveis === 1 ? ' de 1 participante ' : ' das ' + q.elegiveis + ' participantes ');
    const inicio = q.id === 'experiencias-motivos-nao-denuncia'
      ? sujeito + (q.base === 1 ? 'indicou' : 'indicaram') + ' pelo menos um motivo.'
      : q.base + ' ' + pessoas + (q.base === 1 ? ' respondeu' : ' responderam') + ' sobre denúncia formal.';
    const razoes = [
      [d.na, 'marcou', 'marcaram', '“não se aplica”'],
      [d.sem_ocorrencia, 'informou', 'informaram', 'que não havia o que denunciar'],
      [d.livre, 'deixou', 'deixaram', 'um comentário sem motivo identificado'],
      [d.branco, 'deixou', 'deixaram', 'a pergunta em branco'],
      [d.demais, 'deu', 'deram', 'uma resposta fora das opções consideradas']
    ].filter(([n]) => n > 0).map(([n, sing, plural, texto]) => n + ' ' + (n === 1 ? sing : plural) + ' ' + texto);
    return inicio + (razoes.length ? ' ' + enumeracao.format(razoes) + '.' : '') + multipla;
  }
  function table(q) {
    const details = node('details');
    details.appendChild(node('summary', null, 'Consultar tabela de resultados'));
    const t = node('table', 'pesquisa-tabela');
    t.appendChild(node('caption', null, q.tipo === 'comparativa' ? q.titulo + ': bases separadas por grupo' : q.titulo + ': ' + number.format(q.base) + ' respostas válidas'));
    const head = t.createTHead().insertRow();
    (q.tipo === 'comparativa' ? ['Grupo e resposta', 'Quantidade', 'Base do grupo', 'Percentual'] : ['Resposta', 'Quantidade', 'Percentual']).forEach(s => {
      const th = node('th', null, s); th.scope = 'col'; head.appendChild(th);
    });
    const body = t.createTBody();
    q.itens.forEach(i => {
      const row = body.insertRow();
      const th = node('th', null, i.rotulo); th.scope = 'row'; row.appendChild(th);
      incluirAlternativas(th, i);
      row.appendChild(node('td', null, number.format(i.quantidade)));
      if (q.tipo === 'comparativa') row.appendChild(node('td', null, number.format(i.base)));
      row.appendChild(node('td', null, number.format(i.percentual) + '%'));
    });
    details.appendChild(t);
    return details;
  }
  async function showGroup(g, button) {
    instances.splice(0).forEach(chart => chart.destroy());
    area.replaceChildren();
    filters.querySelectorAll('button').forEach(b => b.setAttribute('aria-pressed', String(b === button)));
    const group = node('div', 'pesquisa-grupo');
    group.appendChild(node('h3', null, g.titulo));
    if (g.descricao) group.appendChild(node('p', 'grupo-subtitulo', g.descricao));
    const cardHost = node('div', 'pergunta-atual');
    if (g.graficos.length > 1) {
      const field = node('label', 'filtro-pergunta');
      field.appendChild(node('span', null, 'Escolha uma pergunta'));
      const select = node('select', 'filtro-pergunta-controle');
      select.id = 'seletor-pergunta-resultados';
      const categoryGroups = new Map();
      g.graficos.forEach(q => {
        const option = node('option', null, q.titulo);
        option.value = q.id;
        if (q.categoria) {
          if (!categoryGroups.has(q.categoria)) {
            const optionGroup = node('optgroup');
            optionGroup.label = q.categoria;
            categoryGroups.set(q.categoria, optionGroup);
            select.appendChild(optionGroup);
          }
          categoryGroups.get(q.categoria).appendChild(option);
        } else {
          select.appendChild(option);
        }
      });
      field.appendChild(select);
      group.appendChild(field);
      select.addEventListener('change', () => {
        const selected = g.graficos.find(q => q.id === select.value);
        if (selected) renderQuestion(selected);
      });
    }
    group.appendChild(cardHost);
    area.appendChild(group);

    async function renderQuestion(q) {
      const current = ++generation;
      instances.splice(0).forEach(chart => chart.destroy());
      cardHost.replaceChildren();
      const card = node('article', 'chartbox pesquisa-card');
      card.appendChild(node('h4', null, q.titulo));
      const prompt = node('p', 'pergunta-grafico');
      prompt.appendChild(node('strong', null, 'Pergunta:'));
      prompt.appendChild(document.createTextNode(' ' + q.pergunta));
      card.appendChild(prompt);
      const summary = node('p', 'resumo-respostas');
      summary.appendChild(node('strong', null, 'Resumo das respostas:'));
      summary.appendChild(document.createTextNode(' ' + q.resumo));
      card.appendChild(summary);
      cardHost.appendChild(card);
      card.appendChild(node('p', 'note', explicarBase(q)));
      if (!q.itens.length) return;
      const chartArea = node('div', 'pesquisa-chart');
      chartArea.setAttribute('aria-hidden', 'true');
      card.appendChild(chartArea);
      const dataTable = table(q);
      card.appendChild(dataTable);
      try {
        await loadCharts();
        if (current !== generation) return;
        const chart = new window.ApexCharts(chartArea, {
          chart: { type: 'bar', height: Math.max(260, q.itens.length * 60), fontFamily: 'system-ui, sans-serif', foreColor: '#433858',
            toolbar: { show: false }, animations: { enabled: !window.matchMedia('(prefers-reduced-motion: reduce)').matches } },
          series: [{ name: 'Respostas válidas (%)', data: q.itens.map(i => i.percentual) }],
          colors: q.tipo === 'comparativa' ? q.itens.map(i => /experiências de parto/i.test(i.rotulo) || /com experiência de parto/i.test(i.rotulo) ? '#6f3fc3' : '#9a72cf') : ['#6f3fc3'],
          plotOptions: { bar: { horizontal: true, borderRadius: 4, barHeight: '55%', distributed: q.tipo === 'comparativa' } },
          dataLabels: { enabled: false },
          xaxis: { categories: q.itens.map((i, n) => String(n + 1)), min: 0, max: 100, tickAmount: 4, labels: { formatter: n => number.format(n) + '%' } },
          yaxis: { labels: { maxWidth: 45 } },
          tooltip: { x: { formatter: (_, context) => q.itens[context.dataPointIndex].rotulo },
            y: { formatter: (n, context) => { const item = q.itens[context.dataPointIndex]; return number.format(n) + '% (' + item.quantidade + (q.tipo === 'comparativa' ? ' de ' + item.base : '') + ' respostas)'; } } },
          grid: { borderColor: '#d6cbe8' }
        });
        instances.push(chart);
        await chart.render();
        if (current !== generation) return;
        const key = node('ol', 'pesquisa-legenda');
        q.itens.forEach(i => {
          const conta = number.format(i.quantidade) + (q.tipo === 'comparativa' ? ' de ' + number.format(i.base) : '');
          const unidade = (q.tipo === 'comparativa' ? i.base : i.quantidade) === 1 ? ' resposta' : ' respostas';
          const entrada = node('li', null, i.rotulo + ' (' + conta + unidade + ', ' + number.format(i.percentual) + '%)');
          incluirAlternativas(entrada, i);
          key.appendChild(entrada);
        });
        chartArea.after(key);
      } catch (_) {
        if (current !== generation) return;
        chartArea.replaceChildren(node('p', 'note', 'O gráfico não pôde ser exibido. Consulte a tabela abaixo.'));
        dataTable.open = true;
      }
    }
    if (g.graficos.length) renderQuestion(g.graficos[0]);
  }
  function renderData(data) {
    ++generation;
    instances.splice(0).forEach(chart => chart.destroy());
    area.replaceChildren();
    filters.replaceChildren();
    content.hidden = false;
    status.hidden = true;
    document.getElementById('pesquisa-contexto-real').hidden = false;
    document.getElementById('pesquisa-fonte-real').hidden = false;
    document.getElementById('pesquisa-resumo').textContent = data.sintese ||
      'Dois formulários mostram perspectivas diferentes sobre a violência obstétrica.';
    data.grupos.forEach((g, index) => {
      const b = node('button', 'seg', g.titulo);
      b.type = 'button'; b.setAttribute('aria-pressed', 'false');
      b.addEventListener('click', () => showGroup(g, b));
      filters.appendChild(b);
      if (!index) showGroup(g, b);
    });
  }
  async function init() {
    try {
      const response = await fetch('dados/resultados-pesquisa.json', { cache: 'no-store' });
      if (!response.ok) throw new Error('Falha ao carregar JSON');
      const data = await response.json();
      validate(data);
      if (data.status === 'pendente') return;
      renderData(data);

    } catch (_) {
      status.replaceChildren(node('h3', null, 'Resultados temporariamente indisponíveis'), node('p', null,
        location.protocol === 'file:' ? 'Abra o projeto por um servidor local ou pelo endereço publicado para consultar os resultados.' : 'Não foi possível consultar os resultados agora. Tente novamente mais tarde.'));
      content.hidden = true;
      status.hidden = false;
    }
  }
  init();
})();
