<script>
  import StatBox from './StatBox.svelte';
  import Lightbox from './Lightbox.svelte';
  import { fmtInt } from '../lib/format.js';

  let { index, site } = $props();
  let panel = $state('stats');
  let lightbox = $state(null);

  // svelte-ignore state_referenced_locally
  const randomImages = [...index.allImages].sort(() => Math.random() - 0.5).slice(0, 6);
  const stats = $derived(site ? site.stats : index.stats);
  const images = $derived(site ? site.images : randomImages);
  const disclaimer = 'Statistics are subject to revision as new reference data become available or as a result of ongoing quality control procedures.';

  const ICONS = {
    stats: 'M0 0h1v15h15v1H0zm14.817 3.113a.5.5 0 0 1 .07.704l-4.5 5.5a.5.5 0 0 1-.74.037L7.06 6.767l-3.656 5.027a.5.5 0 0 1-.808-.588l4-5.5a.5.5 0 0 1 .758-.06l2.609 2.61 4.15-5.073a.5.5 0 0 1 .704-.07',
    pictures: 'M10.5 8.5a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0M2 4a2 2 0 0 0-2 2v6a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V6a2 2 0 0 0-2-2h-1.172a2 2 0 0 1-1.414-.586l-.828-.828A2 2 0 0 0 9.172 2H6.828a2 2 0 0 0-1.414.586l-.828.828A2 2 0 0 1 3.172 4zm.5 2a.5.5 0 1 1 0-1 .5.5 0 0 1 0 1m9 2.5a3.5 3.5 0 1 1-7 0 3.5 3.5 0 0 1 7 0',
    data: 'M8 1c-1.573 0-3.022.289-4.096.777C2.875 2.245 2 2.993 2 4s.875 1.755 1.904 2.223C4.978 6.711 6.427 7 8 7s3.022-.289 4.096-.777C13.125 5.755 14 5.007 14 4s-.875-1.755-1.904-2.223C11.022 1.289 9.573 1 8 1M2 7v3c0 1.007.875 1.755 1.904 2.223C4.978 12.711 6.427 13 8 13s3.022-.289 4.096-.777C13.125 11.755 14 11.007 14 10V7c0 1.007-.875 1.755-1.904 2.223C11.022 9.711 9.573 10 8 10s-3.022-.289-4.096-.777C2.875 8.755 2 8.007 2 7'
  };

  const fmtDate = (d) => (d ? new Date(d + 'T00:00:00').toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric' }) : '–');
</script>

<section class="summary">
  <div class="wrap layout" class:site={!!site}>
    <div class="text">
      <h1>{site ? site.name : index.title}</h1>
      <div class="meta">
        <span><strong>{site ? 'Sampled' : 'Started'}</strong> {fmtDate(site ? site.firstDate : index.startDate)}</span>
        <span><strong>{fmtInt(site ? site.nSamples : index.nSamples)}</strong> samples{site ? '' : ' collected'}</span>
        {#if !site}<span><strong>{index.sites.length}</strong> World Heritage sites</span>{/if}
      </div>
      <div class="prose">
        {#if site}
          <p>{site.description}</p>
        {:else}
          {@html index.description}
        {/if}
      </div>
    </div>

    <div class="side">
      <div class="side-tabs" role="tablist">
        <button role="tab" aria-selected={panel === 'stats'} class:active={panel === 'stats'} onclick={() => (panel = 'stats')}>{@render icon('stats')} Statistics</button>
        <button role="tab" aria-selected={panel === 'pictures'} class:active={panel === 'pictures'} onclick={() => (panel = 'pictures')}>{@render icon('pictures')} Pictures</button>
        <button role="tab" aria-selected={panel === 'data'} class:active={panel === 'data'} onclick={() => (panel = 'data')}>{@render icon('data')} Data</button>
      </div>

      {#if panel === 'stats'}
        <div class="stats">
          <div class="row-2">
            <StatBox big label="Number of species" value={fmtInt(stats?.species)} icon="images/icons/lobster.svg" />
            <StatBox exclaim label="Threatened species" value={fmtInt(stats?.threatened)} />
          </div>
          <div class="group-title">Number of species by groups</div>
          <div class="row-4">
            <StatBox vertical label="Fishes" value={fmtInt(stats?.fish)} icon="images/icons/scombridae.svg" />
            <StatBox vertical label="Mammals" value={fmtInt(stats?.mammals)} icon="images/icons/dolphin.svg" />
            <StatBox vertical label="Sharks & rays" value={fmtInt(stats?.sharks)} icon="images/icons/shark.svg" />
            <StatBox vertical label="Turtles" value={fmtInt(stats?.turtles)} icon="images/icons/turtle.svg" />
          </div>
          <p class="disclaimer">Disclaimer: {disclaimer.charAt(0).toLowerCase() + disclaimer.slice(1)} Threatened species are those in IUCN Red List categories CR, EN and VU.</p>
        </div>
      {:else if panel === 'pictures'}
        <div class="pics">
          {#each images as img, i}
            <button class="pic" onclick={() => (lightbox = i)} title={img.credits}>
              <img src={img.src} alt={img.caption} loading="lazy" />
              {#if !site}<span class="cap">{img.caption}</span>{/if}
            </button>
          {:else}
            <p class="muted">No pictures available for this site.</p>
          {/each}
        </div>
      {:else}
        <div class="data">
          {#if site}
            <p><a href={site.csv} target="_blank" rel="noopener">Download the species list for {site.name} (CSV)</a></p>
          {:else}
            <p>You can download all data from the eDNA Expeditions through our <a href="https://obis-edna-lists.s3.amazonaws.com/index.html" target="_blank" rel="noopener">AWS S3 bucket</a>.</p>
          {/if}
          <p>Technical documentation is available in the <a href="https://github.com/iobis/edna-expeditions" target="_blank" rel="noopener">iobis/edna-expeditions</a> GitHub repository.</p>
          <p>All occurrence data are also published through <a href="https://obis.org" target="_blank" rel="noopener">OBIS</a>.</p>
        </div>
      {/if}
    </div>
  </div>
</section>

{#snippet icon(name)}
  <svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true" style="vertical-align:-2px"><path fill="currentColor" d={ICONS[name]} /></svg>
{/snippet}

{#if lightbox != null}
  <Lightbox images={images} bind:index={lightbox} />
{/if}

<style>
  .summary { padding: 30px 0 40px; background: white; }
  .layout { display: grid; grid-template-columns: minmax(0, 7fr) minmax(0, 5fr); gap: 40px; align-items: start; }
  .layout.site { grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); }
  h1 { font-size: 32px; font-weight: 900; color: var(--brand); }
  .meta { display: flex; flex-wrap: wrap; gap: 4px 22px; margin: 14px 0 16px; color: #8e8e8e; font-size: 15px; }
  .meta strong { color: #6c6c6c; }
  .prose { color: #373a3c; font-size: 15.5px; }
  .prose :global(a) { color: var(--brand) !important; }
  .side { padding: 0 10px; }
  .side-tabs { display: flex; gap: 8px; border-bottom: 1px solid #dee2e6; }
  .side-tabs button { font: inherit; font-size: 16px; background: none; border: 0; color: var(--brand); padding: 8px 5px; cursor: pointer; }
  .side-tabs button:hover, .side-tabs button.active { color: #49c8ff; }
  .stats { margin-top: 16px; display: flex; flex-direction: column; gap: 10px; }
  .row-2 { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
  .row-4 { display: grid; grid-template-columns: repeat(4, 1fr); gap: 10px; }
  .layout:not(.site) .row-4 { grid-template-columns: repeat(2, 1fr); }
  .layout:not(.site) .row-2 { grid-template-columns: 1fr; }
  .group-title { padding: 18px 0 0 20px; color: #8c8c8c; font-size: 14px; font-weight: 600; }
  .disclaimer { font-size: 0.8em; color: #6c757d; margin: 6px 0 0; }
  .pics { margin-top: 16px; display: grid; grid-template-columns: repeat(2, 1fr); gap: 12px; }
  .pic { position: relative; padding: 0; border: 0; border-radius: 6px; overflow: hidden; cursor: zoom-in; aspect-ratio: 4 / 3; background: var(--line-2); box-shadow: 0 1px 3px rgba(0,0,0,.12); }
  .pic img { width: 100%; height: 100%; object-fit: cover; display: block; transition: transform .25s; }
  .pic:hover img { transform: scale(1.04); }
  .cap { position: absolute; left: 0; right: 0; bottom: 0; padding: 14px 8px 6px; font-size: 11px; font-weight: 700; color: white; text-align: left; background: linear-gradient(transparent, rgba(0,0,0,.65)); }
  .data { margin-top: 16px; font-size: 15px; }
  @media (max-width: 900px) {
    .layout, .layout.site { grid-template-columns: 1fr; gap: 24px; }
  }
  @media (max-width: 520px) {
    .row-4 { grid-template-columns: repeat(2, 1fr); }
  }
</style>
