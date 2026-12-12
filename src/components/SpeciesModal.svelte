<script>
  import { onMount } from 'svelte';
  import { loadSite } from '../lib/data.js';
  import { IUCN, clean, esc, fmtInt } from '../lib/format.js';
  import DataTable from './DataTable.svelte';

  let { site, species, onclose } = $props();

  let rows = $state(null);
  let colorDna = $state(true);
  let bgDna = $state(false);
  let dialog;

  onMount(() => {
    dialog.showModal();
    loadSite(site.slug, 'sequences').then((d) => (rows = d[species.name] ?? []));
  });

  const iucnLabel = $derived(IUCN.find((c) => c.id === species.iucn)?.label);
  const totalReads = $derived(rows ? rows.reduce((a, r) => a + r.reads, 0) : null);
  const nSamples = $derived(rows ? new Set(rows.flatMap((r) => r.samples.split(','))).size : null);

  const BASE = { A: '#5d1af6', T: '#c99a00', G: '#0eab72', C: '#c50936' };
  function dna(seq) {
    if (!colorDna && !bgDna) return esc(seq);
    return seq.replace(/[ATGC]/g, (b) =>
      bgDna ? `<span style="background:${BASE[b]};color:#fff">${b}</span>` : `<span style="color:${BASE[b]}">${b}</span>`
    );
  }

  const list = (v) => {
    const parts = String(v ?? '').split(',').map(clean).filter(Boolean);
    return parts.length ? [...new Set(parts)].join(', ') : '–';
  };

  const columns = $derived([
    { key: 'reads', label: 'Reads', align: 'right', value: (r) => r.reads, html: (r) => fmtInt(r.reads) },
    { key: 'target_gene', label: 'Marker' },
    { key: 'samples', label: 'Samples', value: (r) => r.samples.split(',').length, html: (r) => `<span title="${esc(r.samples)}">${r.samples.split(',').length}</span>`, align: 'right' },
    { key: 'localities', label: 'Localities', value: (r) => list(r.localities), title: (r) => list(r.localities) },
    { key: 'rdp_confidences', label: 'RDP confidence', value: (r) => list(r.rdp_confidences) },
    { key: 'vsearch_identity', label: 'VSEARCH identity', value: (r) => list(r.vsearch_identity) },
    {
      key: 'ncbi', label: 'Best match (NCBI)', value: (r) => list(r.ncbi),
      html: (r) => {
        const ids = String(r.ncbi ?? '').split(',').map(clean).filter(Boolean);
        return ids.length ? ids.map((id) => `<a href="https://www.ncbi.nlm.nih.gov/nuccore/${encodeURIComponent(id)}" target="_blank" rel="noopener">${esc(id)}</a>`).join(', ') : '–';
      }
    },
    { key: 'DNA_sequence', label: 'DNA sequence', sort: false, html: (r) => `<span class="seq">${dna(r.DNA_sequence)}</span>` }
  ]);
</script>

<!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
<dialog bind:this={dialog} onclose={onclose} onclick={(e) => e.target === dialog && dialog.close()} aria-labelledby="sp-title">
  <div class="inner">
    <button class="close" aria-label="Close" onclick={() => dialog.close()}>×</button>
    <div class="head">
      <img src={species.img ?? species.alt} alt="" title={species.credits} />
      <div class="info">
        <h2 id="sp-title">{species.name}</h2>
        {#if species.iucn}
          <div class="iucn"><span class="badge iucn-{species.iucn}">{species.iucn}</span> {iucnLabel} <span class="muted small">(IUCN Red List)</span></div>
        {/if}
        <div class="links small">
          {#if species.accepted}
            <a href={`https://obis.org/taxon/${species.accepted}`} target="_blank" rel="noopener">OBIS</a>
            <a href={`https://www.marinespecies.org/aphia.php?p=taxdetails&id=${species.accepted}`} target="_blank" rel="noopener">WoRMS {species.aphia}</a>
          {/if}
          {#if species.external}
            <a href={species.external.url} target="_blank" rel="noopener">{species.external.source} {species.external.id}</a>
          {/if}
        </div>
        <p class="small"><strong>Common names:</strong> {species.common.length ? species.common.join(', ') : 'not found'}{#if species.common.length}{' '}<span class="muted">(source: WoRMS)</span>{/if}</p>
        <p class="small desc">
          {#if species.info}{species.info} <span class="muted">(source: {species.infoSource})</span>{:else}<span class="muted">Additional information not available.</span>{/if}
        </p>
        {#if species.credits}<p class="credits">Photo: {species.credits}</p>{/if}
      </div>
    </div>

    <div class="seqs">
      <div class="seq-head">
        <h3>DNA sequences</h3>
        {#if rows}
          <span class="muted small">{rows.length} sequence{rows.length === 1 ? '' : 's'} · {fmtInt(totalReads)} reads · {nSamples} sample{nSamples === 1 ? '' : 's'}</span>
        {/if}
        <div class="switches">
          <label class="switch"><input type="checkbox" bind:checked={colorDna} /> Color bases</label>
          <label class="switch"><input type="checkbox" bind:checked={bgDna} /> Background</label>
        </div>
      </div>
      {#if rows}
        <DataTable {columns} {rows} pageSize={8} sortKey="reads" dense />
      {:else}
        <div class="loading">Loading sequences…</div>
      {/if}
    </div>
  </div>
</dialog>

<style>
  dialog { border: 0; border-radius: 14px; padding: 0; width: min(1180px, calc(100vw - 32px)); max-height: calc(100vh - 48px); box-shadow: 0 20px 60px rgba(0,0,0,.25); color: var(--ink); }
  dialog::backdrop { background: rgba(10, 16, 24, .55); }
  .inner { padding: 28px; position: relative; }
  .close { position: absolute; top: 14px; right: 14px; width: 36px; height: 36px; border-radius: 50%; border: 0; background: var(--bg); font-size: 22px; cursor: pointer; color: var(--ink-2); }
  .close:hover { background: var(--line); }
  .head { display: grid; grid-template-columns: 300px 1fr; gap: 24px; }
  .head img { width: 100%; aspect-ratio: 4 / 3; object-fit: cover; border-radius: 10px; background: var(--line-2); }
  h2 { font-style: italic; font-size: 26px; font-weight: 900; color: var(--brand); padding-right: 40px; }
  .iucn { margin-top: 6px; font-size: 14px; font-weight: 700; }
  .links { display: flex; gap: 14px; margin: 10px 0; font-weight: 700; }
  .info p { margin: 0 0 8px; }
  .desc { color: var(--ink-2); max-height: 150px; overflow-y: auto; }
  .credits { font-size: 11px; color: var(--ink-3); }
  .seqs { margin-top: 24px; }
  .seq-head { display: flex; flex-wrap: wrap; align-items: baseline; gap: 8px 16px; margin-bottom: 10px; }
  .seq-head h3 { font-size: 17px; font-weight: 800; }
  .switches { margin-left: auto; display: flex; gap: 16px; }
  .seqs :global(.seq) { font-family: ui-monospace, 'SF Mono', Menlo, monospace; font-size: 12px; letter-spacing: .02em; }
  .seqs :global(table) { width: max-content; min-width: 100%; }
  .seqs :global(td:last-child) { max-width: none; overflow: visible; text-overflow: clip; }
  @media (max-width: 760px) {
    .head { grid-template-columns: 1fr; }
    .inner { padding: 18px; }
  }
</style>
