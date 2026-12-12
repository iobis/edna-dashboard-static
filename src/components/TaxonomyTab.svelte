<script>
  import { loadSite } from '../lib/data.js';
  import { esc, fmtInt } from '../lib/format.js';
  import DataTable from './DataTable.svelte';

  let { site } = $props();
  let rows = $state(null);
  // svelte-ignore state_referenced_locally
  loadSite(site.slug, 'taxonomy').then((d) => (rows = d));

  const icon = (p) => (p === 'Chordata' || p === 'Chlorophyta' ? `images/icons/taxon_${p}.svg` : 'images/icons/taxon_unknown.svg');
  const listCount = (v) => String(v ?? '').split(',').filter(Boolean).length;

  const columns = [
    { key: 'phylum', label: 'Phylum', filter: true, width: '150px', html: (r) => `<img src="${icon(r.phylum)}" alt="" width="14" height="14" style="vertical-align:-2px;margin-right:6px;opacity:.7">${esc(r.phylum ?? '–')}` },
    { key: 'class', label: 'Class', filter: true, width: '150px' },
    { key: 'species', label: 'Species', filter: true, html: (r) => `<em>${esc(r.species)}</em>` },
    { key: 'target_gene', label: 'Marker', filter: true, width: '110px' },
    { key: 'localities', label: 'Localities', filter: true, value: (r) => String(r.localities ?? '').split(',').join(', '), title: (r) => String(r.localities ?? '').split(',').join(', ') },
    { key: 'samples', label: 'Samples', filter: true, align: 'right', width: '100px', html: (r) => `<span title="${esc(r.samples)}">${listCount(r.samples)}</span>` },
    { key: 'reads', label: 'Reads', align: 'right', width: '110px', html: (r) => fmtInt(r.reads) }
  ];
</script>

<h3 class="h">Taxonomic composition</h3>
<div class="prose small-prose">
  <p>All species identified at the site across all samples, ordered by number of reads. Filter on any column, or click a column header to sort. For more information on each species, see the Species tab.</p>
</div>
{#if rows}
  <DataTable {columns} {rows} pageSize={12} sortKey="reads" />
{:else}
  <div class="loading">Loading…</div>
{/if}

<h3 class="h krona-h">Taxonomic pie chart</h3>
<div class="prose small-prose">
  <p>The taxonomic composition of all DNA sequences at the site. Click a slice to zoom into a group, or use the controls on the left to change the depth shown.</p>
</div>
<div class="krona card">
  <iframe src={`krona/${site.slug}.html`} title={`Krona chart for ${site.name}`} loading="lazy"></iframe>
</div>

<style>
  .h { font-size: 19px; font-weight: 800; margin-bottom: 6px; }
  .krona-h { margin-top: 40px; }
  .small-prose { font-size: 14px; margin-bottom: 14px; }
  .krona { overflow: hidden; }
  iframe { width: 100%; height: 680px; border: 0; display: block; }
</style>
