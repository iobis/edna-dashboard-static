<script>
  import { go } from '../lib/router.svelte.js';
</script>

<header>
  <div class="wrap inner">
    <img src="logos/ioc_white_small.png" alt="UNESCO IOC" />
    <a href="#/" onclick={(e) => { e.preventDefault(); go(null); }}>eDNA Expeditions Dashboard</a>
  </div>
</header>

<style>
  header { background: var(--brand); color: white; }
  .inner { display: flex; align-items: center; gap: 18px; height: 68px; }
  img { height: 44px; }
  a { color: white; font-weight: 900; font-size: clamp(17px, 2.2vw, 26px); white-space: nowrap; letter-spacing: -0.01em; }
  a:hover { text-decoration: none; opacity: .9; }
</style>
