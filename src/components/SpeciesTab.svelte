<script>
  import { loadSite } from '../lib/data.js';
  import { IUCN } from '../lib/format.js';
  import SpeciesModal from './SpeciesModal.svelte';

  let { site, groups } = $props();

  let species = $state(null);
  let group = $state('all');
  let iucn = $state('all');
  let query = $state('');
  let selected = $state(null);
  let limit = $state(60);

  // svelte-ignore state_referenced_locally
  loadSite(site.slug, 'species').then((d) => (species = d));

  const filtered = $derived.by(() => {
    if (!species) return [];
    const q = query.trim().toLowerCase();
    return species.filter(
      (s) =>
        (group === 'all' || s.group === group) &&
        (iucn === 'all' || s.iucn === iucn) &&
        (!q || s.name.toLowerCase().includes(q) || s.common.some((c) => c.toLowerCase().includes(q)))
    );
  });

  const presentGroups = $derived(species ? groups.filter((g) => species.some((s) => s.group === g.group)) : groups);

  // Progressive rendering: show more cards as the sentinel scrolls into view
  let sentinel = $state();
  $effect(() => {
    filtered;
    limit = 60;
  });
  $effect(() => {
    if (!sentinel) return;
    const io = new IntersectionObserver((e) => {
      if (e[0].isIntersecting) limit += 60;
    }, { rootMargin: '600px' });
    io.observe(sentinel);
    return () => io.disconnect();
  });

  function fallback(e, s) {
    if (e.currentTarget.dataset.fallback) return;
    e.currentTarget.dataset.fallback = '1';
    e.currentTarget.src = s.alt;
  }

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
  <label class="field">
    <span>Search</span>
    <input type="search" placeholder="Scientific or common name" bind:value={query} />
  </label>
  {#if species}
    <span class="count muted small">{filtered.length.toLocaleString('en-US')} of {species.length.toLocaleString('en-US')} species</span>
  {/if}
</div>

<div class="prose intro">
  <p>
    All species detected at this site, ordered by the number of DNA sequences (reads) detected for each species. Click a species to see more about its biology, the samples it was found in, and the DNA sequences the detection was based on.
    Species assignments are automated with manual curation, so some errors may remain. If you spot one, please let us know at <a href="mailto:helpdesk@obis.org">helpdesk@obis.org</a>, mentioning the eDNA dashboard, the site and the species. Thank you for your help!
  </p>
</div>

{#if !species}
  <div class="loading">Loading species…</div>
{:else if filtered.length === 0}
  <div class="loading">No species match these filters.</div>
{:else}
  <div class="gallery">
    {#each filtered.slice(0, limit) as s (s.name)}
      <button class="sp" onclick={() => (selected = s)} title={s.commonEn ?? s.name}>
        <div class="name">
          <span class="sci">{s.name}</span>
        </div>
        <div class="img">
          <img src={s.img ?? s.alt} alt="" loading="lazy" onerror={(e) => fallback(e, s)} title={s.credits} />
          {#if s.iucn && s.iucn !== 'LC'}<span class="badge iucn-{s.iucn}" title={IUCN.find((c) => c.id === s.iucn)?.label}>{s.iucn}</span>{/if}
        </div>
      </button>
    {/each}
  </div>
  {#if limit < filtered.length}<div bind:this={sentinel} class="loading small">Loading more…</div>{/if}
{/if}

{#if selected}
  <SpeciesModal {site} species={selected} onclose={() => (selected = null)} />
{/if}

<style>
  .count { line-height: 1; }
  .intro { font-size: 14px; margin-bottom: 20px; }
  .gallery { display: grid; grid-template-columns: repeat(auto-fill, minmax(170px, 1fr)); gap: 14px; }
  @media (max-width: 520px) { .gallery { grid-template-columns: 1fr 1fr; gap: 10px; } }
  .sp { all: unset; cursor: pointer; display: flex; flex-direction: column; border-radius: 6px; overflow: hidden; background: var(--surface); box-shadow: 0 1px 3px rgba(0,0,0,.14); transition: all .3s ease; border: 3px solid transparent; }
  .sp:hover, .sp:focus-visible { transform: scale(1.05); border-color: white; box-shadow: 0 0 10px rgba(0,0,0,.25); position: relative; z-index: 2; }
  .sp:focus-visible { outline: 2px solid var(--brand); }
  .img { position: relative; aspect-ratio: 4 / 3; background: var(--line-2); overflow: hidden; }
  .img img { width: 100%; height: 100%; object-fit: cover; display: block; }
  .img .badge { position: absolute; top: 8px; right: 8px; }
  .name { padding: 8px 12px; background: rgba(33,37,41,.03); border-bottom: 1px solid rgba(0,0,0,.175); min-width: 0; }
  .sci { display: block; font-style: italic; font-size: 14.5px; color: #373a3c; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
</style>
