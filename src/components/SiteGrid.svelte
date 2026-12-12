<script>
  import { go } from '../lib/router.svelte.js';
  import { fmtInt } from '../lib/format.js';
  let { index } = $props();
</script>

<div class="grid">
  {#each index.sites as s}
    <a class="site card" href={`#/site/${s.slug}/species`} onclick={(e) => { e.preventDefault(); go(s.slug, 'species'); window.scrollTo({ top: 0, behavior: 'smooth' }); }}>
      <div class="img">
        {#if s.images[0]}<img src={s.images[0].src} alt="" loading="lazy" />{:else}<div class="ph" aria-hidden="true">{s.name.split(' ').filter((w) => /^[A-Z]/.test(w)).slice(0, 2).map((w) => w[0]).join('')}</div>{/if}
      </div>
      <div class="body">
        <h3>{s.name}</h3>
        <div class="facts">
          <span><strong>{fmtInt(s.stats?.species)}</strong> species</span>
          <span><strong>{s.nSamples}</strong> samples</span>
        </div>
      </div>
    </a>
  {/each}
</div>

<style>
  .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); gap: 18px; margin-top: 20px; }
  .site { overflow: hidden; color: inherit; display: flex; flex-direction: column; transition: transform .15s, box-shadow .15s; }
  .site:hover { text-decoration: none; transform: translateY(-2px); box-shadow: 0 6px 18px rgba(16,24,40,.1); }
  .img { aspect-ratio: 16 / 9; background: var(--line-2); overflow: hidden; }
  .img img { width: 100%; height: 100%; object-fit: cover; display: block; }
  .ph { width: 100%; height: 100%; display: flex; align-items: center; justify-content: center; font-size: 40px; font-weight: 900; color: rgba(255,255,255,.85); background: linear-gradient(135deg, #0277d4, #58b0e8); }
  .body { padding: 12px 14px 14px; display: flex; flex-direction: column; gap: 6px; flex: 1; }
  h3 { font-size: 15px; font-weight: 800; color: var(--ink); }
  .facts { display: flex; gap: 14px; font-size: 13px; color: var(--ink-2); margin-top: auto; }
  .facts strong { color: var(--brand); }
</style>
