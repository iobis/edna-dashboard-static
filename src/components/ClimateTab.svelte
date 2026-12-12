<script>
  import { loadSite } from '../lib/data.js';
  import { IUCN, SET2, SCENARIO_COLORS, esc, fmtNum, rdbu } from '../lib/format.js';
  import { LIGHT, TOOLTIP, LEGEND } from '../lib/echarts.js';
  import Chart from './Chart.svelte';
  import DataTable from './DataTable.svelte';

  let { site, groups } = $props();
  let data = $state(null);
  // svelte-ignore state_referenced_locally
  loadSite(site.slug, 'climate').then((d) => (data = d));

  let group = $state('all');
  let iucn = $state('all');
  let anomaly = $state(false);

  const SCEN = [
    { key: 'current', label: 'Current' },
    { key: 'ssp1', label: 'SSP1 (2.6)' },
    { key: 'ssp2', label: 'SSP2 (4.5)' },
    { key: 'ssp3', label: 'SSP3 (7.0)' }
  ];

  const rows = $derived(
    data ? data.species.filter((r) => (group === 'all' || r.group === group) && (iucn === 'all' || r.iucn === iucn)) : []
  );
  const presentGroups = $derived(data ? groups.filter((g) => data.species.some((s) => s.group === g.group)) : groups);

  const riskOption = $derived.by(() => {
    if (!data) return null;
    const counts = SCEN.map((s) => rows.filter((r) => r[s.key] > 0).length);
    return {
      grid: { left: 56, right: 12, top: 36, bottom: 48, show: true, borderColor: '#b3b3b3', borderWidth: 1 },
      tooltip: {
        ...TOOLTIP, trigger: 'item',
        formatter: (p) => `<strong>${SCEN[p.dataIndex].label}</strong><br>${p.value} of ${rows.length} species at thermal risk` +
          (data.sst ? `<br>Mean SST ${fmtNum(data.sst[SCEN[p.dataIndex].key], 1)} °C` : '')
      },
      xAxis: { ...LIGHT, type: 'category', name: 'Scenario', nameLocation: 'middle', nameGap: 30, data: SCEN.map((s) => s.label.split(' ')[0]), splitLine: { show: false }, axisTick: { show: true, lineStyle: { color: '#b3b3b3' } }, axisLabel: { ...LIGHT.axisLabel, interval: 0, hideOverlap: false } },
      yAxis: { ...LIGHT, type: 'value', name: 'Number of species', nameLocation: 'middle', nameGap: 38, minInterval: 1, max: (v) => Math.max(v.max * 1.18, 5), axisLabel: { ...LIGHT.axisLabel, showMaxLabel: false } },
      series: [{
        type: 'bar', barWidth: '90%',
        data: counts.map((v, i) => ({ value: v, itemStyle: { color: SCENARIO_COLORS[i] } })),
        label: {
          show: !!data.sst, position: 'top', distance: 8, fontFamily: 'Mulish', fontSize: 15, color: '#000000',
          backgroundColor: '#ffffff', borderColor: '#333333', borderWidth: 0.6, borderRadius: 3, padding: [4, 6],
          formatter: (p) => `${fmtNum(data.sst?.[SCEN[p.dataIndex].key], 1)}°C`
        }
      }]
    };
  });

  const tempOption = $derived.by(() => {
    if (!data) return null;
    const stations = Object.keys(data.history).sort();
    const series = stations.map((st, i) => {
      const h = data.history[st];
      const mean = h.temp.reduce((a, b) => a + b, 0) / h.temp.length;
      return {
        name: st, type: 'line', showSymbol: false, symbolSize: 5, lineStyle: { width: 1.5 },
        itemStyle: { color: SET2[i % SET2.length] },
        emphasis: { focus: 'series' },
        data: h.year.map((y, j) => [String(y), +(anomaly ? h.temp[j] - mean : h.temp[j]).toFixed(2)]),
        ...(i === 0 && anomaly
          ? { markLine: { silent: true, symbol: 'none', lineStyle: { color: '#4161ff', type: 'dashed', width: 1 }, label: { position: 'insideEndTop', formatter: `${h.year.length} years average`, color: '#4161ff', fontFamily: 'Mulish', fontSize: 11 }, data: [{ yAxis: 0 }] } }
          : {})
      };
    });
    return {
      legend: { ...LEGEND, icon: undefined, top: 0, left: 0, type: 'scroll' },
      grid: { left: 52, right: 16, top: 40, bottom: 70 },
      tooltip: {
        ...TOOLTIP, trigger: 'axis',
        valueFormatter: (v) => (anomaly && v > 0 ? '+' : '') + fmtNum(v, 2) + ' °C'
      },
      xAxis: { ...LIGHT, type: 'category', boundaryGap: false, name: 'Time', nameLocation: 'middle', nameGap: 28, axisLine: { show: true, lineStyle: { color: '#bdbdbd' } } },
      yAxis: { ...LIGHT, type: 'value', scale: true, name: anomaly ? 'Anomaly (°C)' : 'Temperature (°C)', nameLocation: 'middle', nameGap: 38, axisLine: { show: true, lineStyle: { color: '#bdbdbd' } } },
      dataZoom: [{ type: 'slider', height: 20, bottom: 4, borderColor: '#cccccc', backgroundColor: '#f7f7f7', fillerColor: 'rgba(160,160,160,0.25)', dataBackground: { lineStyle: { color: '#999' }, areaStyle: { color: '#ddd' } }, handleStyle: { color: '#ffffff', borderColor: '#888' }, textStyle: { fontFamily: 'Mulish', color: '#5b6573' } }],
      series
    };
  });

  const cell = (k) => ({
    key: k,
    align: 'right',
    width: '96px',
    html: (r) => (r[k] == null ? '–' : (r[k] > 0 ? '+' : '') + fmtNum(r[k], 2)),
    style: (r) => `background:${rdbu(r[k])};color:#000000;font-weight:700`
  });
  const DEPTH = { S: '#675292', NS: '#b69354', NA: '#868686' };
  const columns = [
    { key: 'species', label: 'Species', filter: true, html: (r) => `<em>${esc(r.species)}</em>` },
    { key: 'phylum', label: 'Phylum', filter: true },
    { key: 'class', label: 'Class', filter: true },
    { key: 'depth', label: 'Depth', filter: true, align: 'center', width: '80px', style: (r) => `color:${DEPTH[r.depth]};font-weight:800` },
    { key: 'limit', label: 'Limit (°C)', align: 'right', width: '96px', html: (r) => fmtNum(r.limit, 1) },
    { ...cell('current'), label: 'Current' },
    { ...cell('ssp1'), label: 'SSP1' },
    { ...cell('ssp2'), label: 'SSP2' },
    { ...cell('ssp3'), label: 'SSP3' }
  ];
</script>

<div class="toolbar">
  <label class="field">
    <span>Group</span>
    <select bind:value={group}>
      <option value="all">All species</option>
      {#each presentGroups as g}<option value={g.group}>{g.label}</option>{/each}
    </select>
  </label>
  <label class="field">
    <span>IUCN Red List category</span>
    <select bind:value={iucn}>
      <option value="all">All species</option>
      {#each IUCN as c}<option value={c.id}>{c.id}: {c.label}</option>{/each}
    </select>
  </label>
</div>

{#if !data}
  <div class="loading">Loading…</div>
{:else}
  <div class="grid-2">
    <div class="card panel">
      <h3>Species at thermal risk</h3>
      <div class="prose">
        <p>The number of species at thermal risk at this site under current conditions and three climate scenarios (SSPs) for 2100. Thermal risk occurs when the site's temperature exceeds a species' thermal limit: the 95th percentile of temperatures where the species has been recorded. Some species, especially in the tropics, may already exceed this limit. It does not mean local extinction, but signals stressful conditions that may affect survival. Values at the top of the bars indicate the average sea surface temperature for the site during that period.</p>
      </div>
      <Chart option={riskOption} height="320px" label="Bar chart of species at thermal risk per scenario" />
    </div>
    <div class="card panel">
      <div class="title-row">
        <h3>Sea surface temperature at the stations</h3>
        <label class="switch" title="The difference between each year and the station's average over the whole period">
          <input type="checkbox" bind:checked={anomaly} /> Show anomaly
        </label>
      </div>
      <div class="prose">
        <p>Mean annual sea surface temperature at each sampling station since 1993. Show the anomaly to compare each year with the station's average over the whole period and highlight warmer or cooler years. Drag the slider to zoom in on a period.</p>
      </div>
      <Chart option={tempOption} height="320px" label="Line chart of annual sea surface temperature per station" />
    </div>
  </div>

  <section class="risk">
    <h3 class="h">Species thermal risk</h3>
    <div class="note">
      <strong>Note:</strong> this table highlights species that may be at thermal risk at this site, based on their current thermal limits. Since the region has not yet experienced the extreme temperatures projected for the future, it is uncertain how tropical species, which already live near their upper thermal limits, will respond to these unprecedented conditions.
    </div>

    <div class="scale">
      <span class="muted small">Site temperature minus species' thermal limit (°C):</span>
      <span class="ramp">
        <span class="tick">−3</span>
        <span class="bar" style:background={`linear-gradient(to right, ${[-3, -2.25, -1.5, -0.75, 0, 0.75, 1.5, 2.25, 3].map(rdbu).join(', ')})`}></span>
        <span class="tick">+3</span>
      </span>
      <span class="small"><strong style="color:#2166AC">below limit</strong> · <strong style="color:#B2182B">above limit (at risk)</strong></span>
    </div>

    <DataTable {columns} {rows} pageSize={15} sortKey="current" empty="No species match these filters." />

    <div class="prose explain">
      <p><strong>Depth</strong> is the main depth zone where the species lives:
        <strong style="color:#675292">S</strong> (surface, up to 200 m);
        <strong style="color:#b69354">NS</strong> (not limited to the surface, deeper than 200 m; bottom temperature is used to evaluate the thermal limit);
        <strong style="color:#868686">NA</strong> (depth preference unknown; sea surface temperature is used).</p>
      <p><strong>Shared Socioeconomic Pathways (SSPs)</strong> describe possible futures based on greenhouse gas emissions and societal development.
        SSP1 (2.6): sustainable development with low emissions, strong international cooperation and rapid adoption of green technologies.
        SSP2 (4.5): a middle-of-the-road scenario with moderate emissions and mixed success in climate policies.
        SSP3 (7.0): regional rivalry with high emissions and limited climate action.</p>
    </div>
  </section>
{/if}

<style>
  .panel { padding: 16px 18px; }
  .title-row { display: flex; justify-content: space-between; align-items: baseline; gap: 12px; flex-wrap: wrap; }
  .risk { margin-top: 40px; }
  .h { font-size: 19px; font-weight: 800; margin-bottom: 10px; }
  .note { background: #fff8e8; border: 1px solid #f5e2b3; border-radius: 8px; padding: 12px 14px; font-size: 14px; color: #5a4a1e; margin-bottom: 16px; max-width: 110ch; }
  .scale { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 14px; margin-bottom: 12px; }
  .ramp { display: inline-flex; align-items: center; gap: 6px; font-size: 12px; color: var(--ink-2); }
  .ramp .bar { width: 180px; height: 12px; border-radius: 2px; display: block; }
  .explain { margin-top: 18px; font-size: 14px; max-width: 110ch; }
</style>
