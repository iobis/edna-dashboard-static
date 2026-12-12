<script>
  import { loadSite } from '../lib/data.js';
  import { fmtInt, fmtNum, esc } from '../lib/format.js';
  import { CLASSIC, TOOLTIP } from '../lib/echarts.js';
  import { DARK2 } from '../lib/format.js';
  import DataTable from './DataTable.svelte';
  import Chart from './Chart.svelte';

  let { site } = $props();
  let rows = $state(null);
  // svelte-ignore state_referenced_locally
  loadSite(site.slug, 'samples').then((d) => (rows = d));

  const columns = [
    { key: 'name', label: 'Sample' },
    { key: 'station', label: 'Station', filter: true },
    { key: 'area', label: 'Area', filter: true, title: (r) => r.area },
    { key: 'date', label: 'Date' },
    { key: 'volume', label: 'Volume (mL)', align: 'right', html: (r) => fmtInt(r.volume) },
    { key: 'concentration', label: 'DNA (ng/µL)', align: 'right', html: (r) => fmtNum(r.concentration) },
    { key: 'species', label: 'Species', align: 'right' },
    { key: 'blank', label: 'Blank', align: 'center', value: (r) => (r.blank ? 'yes' : ''), html: (r) => (r.blank ? '<span class="blank-tag">blank</span>' : '') }
  ];

  function strip(field, name, digits) {
    const data = rows.filter((r) => r[field] != null).map((r, i) => ({
      value: [(r.blank ? 1 : 0) + (((i * 37) % 21) / 21 - 0.5) * 0.45, r[field]],
      name: r.name,
      blank: r.blank,
      itemStyle: { color: 'transparent', borderColor: r.blank ? DARK2[1] : DARK2[0], borderWidth: 1.5 }
    }));
    return {
      grid: { left: 52, right: 12, top: 16, bottom: 28 },
      tooltip: { ...TOOLTIP, trigger: 'item', formatter: (p) => `<strong>${esc(p.data.name)}</strong>${p.data.blank ? ' (blank)' : ''}<br>${name}: ${digits ? fmtNum(p.data.value[1], digits) : p.data.value[1]}` },
      xAxis: { ...CLASSIC, type: 'value', min: -0.5, max: 1.5, axisTick: { ...CLASSIC.axisTick, customValues: [0, 1] },
        axisLabel: { ...CLASSIC.axisLabel, customValues: [0, 1], formatter: (v) => (v === 0 ? 'sample' : 'blank') } },
      yAxis: { ...CLASSIC, type: 'value', name, nameLocation: 'middle', nameGap: 38 },
      series: [{
        type: 'scatter', symbolSize: 10, data
      }]
    };
  }

  const concOpt = $derived(rows ? strip('concentration', 'DNA concentration (ng/µL)', 2) : null);
  const spOpt = $derived(rows ? strip('species', 'Number of species', 0) : null);
</script>

<h3 class="h">Samples</h3>
<div class="prose small-prose">
  <p>All samples collected at the site, including negative controls (blanks). Blanks make sure that any DNA signal detected genuinely comes from the environmental sample, and help identify potential sources of contamination. Ideally, DNA concentrations in blanks are very low.</p>
</div>

{#if rows}
  <div class="grid-2 charts">
    <div class="card panel"><h3>DNA concentration</h3><Chart option={concOpt} height="240px" label="DNA concentration of samples and blanks" /></div>
    <div class="card panel"><h3>Species detected</h3><Chart option={spOpt} height="240px" label="Number of species in samples and blanks" /></div>
  </div>
  <DataTable {columns} {rows} pageSize={0} sortKey="name" sortDesc={false} />
{:else}
  <div class="loading">Loading…</div>
{/if}

<style>
  .h { font-size: 19px; font-weight: 800; margin-bottom: 6px; }
  .small-prose { font-size: 14px; margin-bottom: 14px; }
  .charts { margin-bottom: 20px; }
  .panel { padding: 14px 16px; }
  .panel h3 { font-size: 15px; margin-bottom: 4px; }
  :global(.blank-tag) { font-size: 11px; font-weight: 800; background: #eceff2; color: var(--ink-2); padding: 1px 6px; border-radius: 4px; }
</style>
