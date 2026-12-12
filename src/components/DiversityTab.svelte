<script>
  import { loadSite } from '../lib/data.js';
  import { viridis, blues, SHAPES, NA_GRAY, esc, fmtInt, fmtNum } from '../lib/format.js';
  import { CLASSIC, LIGHT, TOOLTIP, LEGEND } from '../lib/echarts.js';
  import Chart from './Chart.svelte';

  let { site } = $props();

  let barplot = $state(null);
  let diversity = $state(null);
  // svelte-ignore state_referenced_locally
  loadSite(site.slug, 'barplot').then((d) => (barplot = d));
  // svelte-ignore state_referenced_locally
  loadSite(site.slug, 'diversity').then((d) => (diversity = d));

  const BAR_RANKS = ['phylum', 'class', 'order', 'family', 'genus', 'species'];
  const DIV_RANKS = ['ASV', 'kingdom', 'phylum', 'class', 'order', 'family', 'genus', 'species'];
  const ALPHA = ['Observed', 'Chao1', 'Shannon', 'Simpson'];

  let barRank = $state('phylum');
  let barMode = $state('abundance');
  let divRank = $state('species');
  let alphaMeasure = $state('Observed');
  let betaMeasure = $state('bray');

  // ---- Composition stacked bars (as in the original: top taxa + "other" in viridis, NA in gray) ----
  const composition = $derived.by(() => {
    if (!barplot?.[barRank]?.[barMode]) return null;
    const rows = barplot[barRank][barMode];
    // ggplot orders factor levels alphabetically (case-sensitive C locale puts "other" last)
    const taxa = [...new Set(rows.map((r) => r.taxon).filter((t) => t != null))].sort((a, b) => (a < b ? -1 : a > b ? 1 : 0));
    const colors = new Map(viridis(taxa.length).map((c, i) => [taxa[i], c]));

    const sampleLoc = new Map();
    for (const r of rows) sampleLoc.set(r.sample, r.location);
    const sorted = [...sampleLoc.keys()].sort((a, b) => sampleLoc.get(a).localeCompare(sampleLoc.get(b)) || a.localeCompare(b));

    // insert an empty spacer category between locations, like facet panels
    const categories = [];
    const bands = [];
    sorted.forEach((s) => {
      const loc = sampleLoc.get(s);
      if (bands.length && bands.at(-1).loc !== loc) categories.push(' '.repeat(bands.length));
      if (!bands.length || bands.at(-1).loc !== loc) bands.push({ loc, start: s, end: s });
      else bands.at(-1).end = s;
      categories.push(s);
    });
    const idx = new Map(categories.map((s, i) => [s, i]));

    const keys = [...taxa, null];
    const values = new Map(keys.map((k) => [k, new Array(categories.length).fill(null)]));
    for (const r of rows) {
      const arr = values.get(r.taxon ?? null);
      const i = idx.get(r.sample);
      arr[i] = (arr[i] ?? 0) + r.value;
    }
    return { categories, sampleLoc, keys, values, colors, bands };
  });

  const barOption = $derived.by(() => {
    const c = composition;
    if (!c) return null;
    const series = c.keys.map((k, i) => ({
      name: k ?? 'NA',
      type: 'bar',
      stack: 'total',
      barCategoryGap: '8%',
      data: c.values.get(k),
      itemStyle: { color: k == null ? NA_GRAY : c.colors.get(k), borderColor: '#9e9e9e', borderWidth: 0.4 },
      emphasis: { focus: 'series' },
      ...(i === 0
        ? {
            markArea: {
              silent: true,
              itemStyle: { color: 'rgba(0,0,0,0)' },
              label: { show: true, position: 'insideTop', color: '#1a1a1a', fontFamily: 'Mulish', fontSize: 12, distance: -20 },
              data: c.bands.map((b) => [{ name: b.loc, xAxis: b.start }, { xAxis: b.end }])
            }
          }
        : {})
    }));
    return {
      title: { text: 'The ten most common taxa', left: 0, top: 0, textStyle: { fontFamily: 'Mulish', fontSize: 15, fontWeight: 'normal', color: '#000' } },
      legend: { ...LEGEND, icon: 'rect', itemWidth: 14, itemHeight: 14, textStyle: { ...LEGEND.textStyle, color: '#1a1a1a' }, bottom: 0, left: 0, type: 'scroll',
        formatter: (n) => n },
      grid: { left: 70, right: 12, top: 64, bottom: 100 },
      tooltip: {
        ...TOOLTIP,
        trigger: 'axis',
        axisPointer: { type: 'shadow', shadowStyle: { color: 'rgba(0,0,0,0.05)' } },
        formatter: (ps) => {
          const s = ps[0].axisValue;
          if (!c.sampleLoc.has(s)) return '';
          const items = ps.filter((p) => p.value > 0).sort((a, b) => b.value - a.value);
          return `<strong>${esc(s)}</strong> · ${esc(c.sampleLoc.get(s))}<br>` +
            items.map((p) => `${p.marker}${esc(p.seriesName)} <span style="float:right;margin-left:16px;font-weight:700">${barMode === 'abundance' ? fmtNum(p.value * 100, 1) + '%' : fmtInt(p.value)}</span>`).join('<br>');
        }
      },
      xAxis: { ...LIGHT, type: 'category', data: c.categories, name: 'materialSampleID', nameLocation: 'middle', nameGap: 58, splitLine: { show: false },
        axisLabel: { ...LIGHT.axisLabel, rotate: 90, fontSize: 10, interval: 0 } },
      yAxis: {
        ...LIGHT, type: 'value', max: barMode === 'abundance' ? 1 : null,
        name: barMode === 'abundance' ? 'relative abundance' : 'reads', nameLocation: 'middle', nameGap: 54,
        axisLabel: { ...LIGHT.axisLabel, formatter: (v) => (barMode === 'abundance' ? fmtNum(v, 2) : v >= 1e6 ? v / 1e6 + 'M' : v >= 1e3 ? v / 1e3 + 'k' : v) }
      },
      series
    };
  });

  // ---- Alpha diversity (box plot per location + points, Blues fill, theme_classic) ----
  function quantile(sorted, q) {
    const pos = (sorted.length - 1) * q;
    const lo = Math.floor(pos), hi = Math.ceil(pos);
    return sorted[lo] + (sorted[hi] - sorted[lo]) * (pos - lo);
  }

  const locations = $derived(diversity ? [...new Set(diversity[divRank].alpha.map((r) => r.location))].sort() : []);
  const locColors = $derived(blues(locations.length));

  const alphaOption = $derived.by(() => {
    if (!diversity) return null;
    const alpha = diversity[divRank].alpha;
    const boxes = locations.map((loc, i) => {
      const v = alpha.filter((r) => r.location === loc && r[alphaMeasure] != null).map((r) => r[alphaMeasure]).sort((a, b) => a - b);
      return {
        value: v.length ? [v[0], quantile(v, 0.25), quantile(v, 0.5), quantile(v, 0.75), v.at(-1)] : [],
        itemStyle: { color: locColors[i], borderColor: '#333333', borderWidth: 1 }
      };
    });
    const points = alpha
      .filter((r) => r[alphaMeasure] != null)
      .map((r) => ({ value: [locations.indexOf(r.location), r[alphaMeasure]], name: r.sample, loc: r.location }));
    return {
      grid: { left: 60, right: 12, top: 16, bottom: 74 },
      tooltip: { ...TOOLTIP, trigger: 'item' },
      xAxis: [
        { ...CLASSIC, type: 'category', name: 'locationID', nameLocation: 'middle', nameGap: 56, data: locations,
          axisLabel: { ...CLASSIC.axisLabel, interval: 0, rotate: locations.length > 3 ? 30 : 0, width: 110, overflow: 'truncate' } },
        { type: 'value', min: -0.5, max: locations.length - 0.5, show: false }
      ],
      yAxis: { ...CLASSIC, type: 'value', name: alphaMeasure, nameLocation: 'middle', nameGap: 44, scale: alphaMeasure === 'Simpson' },
      series: [
        {
          type: 'boxplot', data: boxes, boxWidth: [12, 60],
          tooltip: { formatter: (p) => `<strong>${esc(p.name)}</strong><br>max ${fmtNum(p.data.value[4])}<br>Q3 ${fmtNum(p.data.value[3])}<br>median ${fmtNum(p.data.value[2])}<br>Q1 ${fmtNum(p.data.value[1])}<br>min ${fmtNum(p.data.value[0])}` }
        },
        {
          type: 'scatter', xAxisIndex: 1, data: points, symbolSize: 6,
          itemStyle: { color: '#000000' },
          tooltip: { formatter: (p) => `<strong>${esc(p.data.name)}</strong> · ${esc(p.data.loc)}<br>${alphaMeasure}: ${fmtNum(p.data.value[1])}` }
        }
      ]
    };
  });

  // ---- Beta diversity (PCoA; Blues fill, shapes 21-26, black outline) ----
  const betaOption = $derived.by(() => {
    if (!diversity) return null;
    const beta = diversity[divRank].beta[betaMeasure];
    if (!beta) return null;
    const series = locations.map((loc, i) => ({
      name: loc,
      type: 'scatter',
      symbol: SHAPES[i % SHAPES.length],
      symbolSize: 14,
      itemStyle: { color: locColors[i], borderColor: '#000000', borderWidth: 1 },
      data: beta.points.filter((p) => p.location === loc).map((p) => ({ value: [p.x, p.y], name: p.sample }))
    }));
    return {
      legend: { ...LEGEND, icon: undefined, itemWidth: 14, itemHeight: 14, textStyle: { ...LEGEND.textStyle, color: '#1a1a1a' }, bottom: 0, left: 0, type: 'scroll' },
      grid: { left: 60, right: 16, top: 16, bottom: 80 },
      tooltip: { ...TOOLTIP, trigger: 'item', formatter: (p) => `<strong>${esc(p.data.name)}</strong> · ${esc(p.seriesName)}<br>${fmtNum(p.data.value[0], 3)}, ${fmtNum(p.data.value[1], 3)}` },
      xAxis: { ...CLASSIC, type: 'value', name: beta.xLabel, nameLocation: 'middle', nameGap: 28, scale: true, axisLabel: { ...CLASSIC.axisLabel, formatter: (v) => fmtNum(v, 1) } },
      yAxis: { ...CLASSIC, type: 'value', name: beta.yLabel, nameLocation: 'middle', nameGap: 42, scale: true, axisLabel: { ...CLASSIC.axisLabel, formatter: (v) => fmtNum(v, 1) } },
      series
    };
  });

  const rankLabel = (r) => (r === 'ASV' ? 'ASV (all sequences)' : r[0].toUpperCase() + r.slice(1));
</script>

<section>
  <h3 class="h">Taxonomic composition of samples</h3>
  <div class="prose small-prose">
    <p>
      The number of sequences (reads) in each sample after quality filtering, as absolute numbers or as a share of each sample's reads. Samples are grouped by location.
      All sequences that received names are colored; the gray area shows reads that could not be resolved to a taxonomic name at the selected level. At each taxonomic level the ten most observed taxa receive a distinct color.
      Contamination from humans, bacteria and other prokaryotes, fungi and domestic animals was removed before the analysis.
    </p>
  </div>
  <div class="toolbar">
    <label class="field">
      <span>Rank</span>
      <select bind:value={barRank}>{#each BAR_RANKS as r}<option value={r}>{rankLabel(r)}</option>{/each}</select>
    </label>
    <div class="field">
      <span>Show</span>
      <div class="segmented">
        <button class:active={barMode === 'abundance'} onclick={() => (barMode = 'abundance')}>Relative</button>
        <button class:active={barMode === 'reads'} onclick={() => (barMode = 'reads')}>Reads</button>
      </div>
    </div>
  </div>
  <div class="card panel">
    {#if barOption}
      <div class="hscroll"><div class="inner" style:min-width={`${Math.max(640, composition.categories.length * 22)}px`}>
        <Chart option={barOption} height="480px" label="Stacked bar chart of taxonomic composition per sample" />
      </div></div>
    {:else}
      <div class="loading">Loading…</div>
    {/if}
  </div>
</section>

<section class="div-section">
  <h3 class="h">Diversity metrics</h3>
  <div class="toolbar">
    <label class="field">
      <span>Taxonomic rank</span>
      <select bind:value={divRank}>{#each DIV_RANKS as r}<option value={r}>{rankLabel(r)}</option>{/each}</select>
    </label>
    <label class="field">
      <span>Alpha diversity</span>
      <select bind:value={alphaMeasure}>{#each ALPHA as a}<option value={a}>{a}</option>{/each}</select>
    </label>
    <div class="field">
      <span>Beta diversity</span>
      <div class="segmented">
        <button class:active={betaMeasure === 'bray'} onclick={() => (betaMeasure = 'bray')}>Bray-Curtis</button>
        <button class:active={betaMeasure === 'jaccard'} onclick={() => (betaMeasure = 'jaccard')}>Jaccard</button>
      </div>
    </div>
  </div>

  <div class="grid-2">
    <div class="card panel">
      <h3>Alpha diversity: how diverse is each sample?</h3>
      <div class="prose">
        <p>The diversity of each sample, grouped by location (samples from the same location are replicates). <em>Observed</em> is the number of taxa or ASVs found; Chao1, Shannon and Simpson also account for the relative abundance of taxa, describing the richness and evenness of each sample.</p>
      </div>
      {#if alphaOption}<Chart option={alphaOption} height="380px" label="Alpha diversity box plot by location" />{/if}
    </div>
    <div class="card panel">
      <h3>Beta diversity: how different are samples?</h3>
      <div class="prose">
        <p>A principal coordinates analysis (PCoA) of the distances between samples in species composition. Points further apart are more different; samples from the same location often cluster together.</p>
      </div>
      {#if betaOption}<Chart option={betaOption} height="380px" label="PCoA scatter plot of samples" />{/if}
    </div>
  </div>
</section>

<style>
  .h { font-size: 19px; font-weight: 800; margin-bottom: 6px; }
  .small-prose { font-size: 14px; margin-bottom: 14px; }
  .panel { padding: 16px 18px; }
  .div-section { margin-top: 44px; }
  .hscroll { overflow-x: auto; }
  @media (min-width: 900px) { .hscroll .inner { min-width: 0 !important; } }
</style>
