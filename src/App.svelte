<script>
  import { load } from './lib/data.js';
  import { route, go, TABS } from './lib/router.svelte.js';
  import Header from './components/Header.svelte';
  import MapView from './components/MapView.svelte';
  import Summary from './components/Summary.svelte';
  import SiteGrid from './components/SiteGrid.svelte';
  import SpeciesTab from './components/SpeciesTab.svelte';
  import TaxonomyTab from './components/TaxonomyTab.svelte';
  import DiversityTab from './components/DiversityTab.svelte';
  import SamplesTab from './components/SamplesTab.svelte';
  import ClimateTab from './components/ClimateTab.svelte';
  import Footer from './components/Footer.svelte';

  let index = $state(null);
  let error = $state(null);
  load('index.json').then((d) => (index = d)).catch((e) => (error = e.message));

  const site = $derived(index && route.site ? index.sites.find((s) => s.slug === route.site) ?? null : null);

  $effect(() => {
    document.title = site ? `${site.name} · eDNA Expeditions dashboard` : 'eDNA Expeditions dashboard';
  });

  function selectTab(id) {
    go(site.slug, id);
  }
</script>

<Header />

{#if error}
  <div class="loading">Could not load the dashboard data. {error}</div>
{:else if !index}
  <div class="loading">Loading…</div>
{:else}
  <MapView {index} {site} />

  <div class="sitebar">
    <div class="wrap sitebar-inner">
      <label class="site-field">
        <span>Site:</span>
        <select value={site?.slug ?? ''} onchange={(e) => go(e.currentTarget.value || null, 'species')}>
          <option value="">All sites</option>
          {#each index.sites as s}
            <option value={s.slug}>{s.name}</option>
          {/each}
        </select>
      </label>
      {#if site}
        <div class="whs">
          <span class="whs-label">World Heritage Site {site.whs}</span>
          <a href={site.url} target="_blank" rel="noopener">{site.url.replace(/^https?:\/\//, '')} ↗</a>
        </div>
      {/if}
    </div>
  </div>

  <Summary {index} {site} />

  <section class="results">
    <div class="wrap">
      {#if site}
        <h2 class="results-title">Explore the results</h2>
        <div class="tabbox">
        <nav class="tabs" aria-label="Result sections">
          {#each TABS as t}
            <button class:active={route.tab === t.id} aria-current={route.tab === t.id ? 'page' : undefined} onclick={() => selectTab(t.id)}>{t.label}</button>
          {/each}
        </nav>
        <div class="tab-body">
          {#key site.slug}
            {#if route.tab === 'species'}
              <SpeciesTab {site} groups={index.groups} />
            {:else if route.tab === 'taxonomy'}
              <TaxonomyTab {site} />
            {:else if route.tab === 'diversity'}
              <DiversityTab {site} />
            {:else if route.tab === 'samples'}
              <SamplesTab {site} />
            {:else if route.tab === 'climate'}
              <ClimateTab {site} groups={index.groups} />
            {/if}
          {/key}
        </div>
        </div>
      {:else}
        <h2 class="results-title">Explore the results</h2>
        <p class="muted center">Select a site on the map, from the list at the top of this page, or below to start.</p>
        <SiteGrid {index} />
      {/if}
    </div>
  </section>
{/if}

<Footer />

<style>
  .sitebar { background: #f9f9f9; border-bottom: 1px solid #ececec; }
  .sitebar-inner { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 12px 28px; padding-top: 18px; padding-bottom: 18px; }
  .site-field { display: flex; align-items: center; gap: 12px; font-size: 20px; }
  .site-field select { min-width: min(380px, 70vw); font-size: 16px; }
  .whs { display: flex; flex-wrap: wrap; gap: 4px 8px; align-items: baseline; font-size: 15px; }
  .whs-label { font-weight: 700; color: #343a40; }
  .whs-label::after { content: ' |'; font-weight: 400; color: #999; }
  .results { padding: 30px 0 48px; background: #f9f9f9; }
  .results-title { font-size: 30px; font-weight: 700; color: var(--brand); text-align: center; margin-bottom: 18px; }
  .center { text-align: center; }
  .tabbox { background: white; border: 1px solid #dee2e6; padding: 5px 20px 24px; }
  .tabs { display: flex; gap: 4px; margin-bottom: 20px; overflow-x: auto; padding-bottom: 8px; }
  .tabs button {
    position: relative; font: inherit; font-weight: 500; font-size: 16px; color: #3d3d3d;
    background: none; border: 0; border-bottom: 2px solid transparent;
    padding: 12px 16px 5px; cursor: pointer; white-space: nowrap;
  }
  .tabs button::before {
    content: ''; position: absolute; width: 0; height: 2px; bottom: -2px; left: 50%;
    background: var(--brand); transition: width .4s ease, left .4s ease, box-shadow .4s ease;
  }
  .tabs button:not(.active):hover::before { width: 100%; left: 0; box-shadow: 0 0 4px var(--brand); }
  .tabs button.active { color: var(--brand); border-bottom-color: var(--brand); }
  .tabs button.active::after {
    content: ''; position: absolute; bottom: -7px; left: 50%; transform: translateX(-50%);
    border-left: 5px solid transparent; border-right: 5px solid transparent; border-top: 5px solid var(--brand);
  }
  @media (max-width: 600px) {
    .tabbox { padding: 5px 12px 18px; }
    .site-field { font-size: 16px; width: 100%; }
    .site-field select { min-width: 0; flex: 1; }
  }
</style>
