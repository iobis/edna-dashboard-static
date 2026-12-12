<script>
  // Value box styled after the original dashboard (R/value_box_gen.R + styles.css)
  let { label, value, icon = null, exclaim = false, vertical = false, big = false } = $props();
</script>

<div class="value-box" class:vertical class:big>
  <div class="icon-column">
    {#if exclaim}
      <svg viewBox="0 0 512 512" width="36" height="36" aria-hidden="true"><path fill="#2b88d0" d="M256 512A256 256 0 1 0 256 0a256 256 0 1 0 0 512zm0-384c13.3 0 24 10.7 24 24V264c0 13.3-10.7 24-24 24s-24-10.7-24-24V152c0-13.3 10.7-24 24-24zM224 352a32 32 0 1 1 64 0 32 32 0 1 1 -64 0z"/></svg>
    {:else if icon}
      <img src={icon} alt="" aria-hidden="true" />
    {/if}
  </div>
  <div class="vb-text-column">
    <div class="vb-title">{label}</div>
    <div class="vb-value">{value ?? '–'}</div>
  </div>
</div>

<style>
  .value-box { display: flex; align-items: center; padding: 20px; border-radius: 8px; background: #f8f9fa; min-width: 0; }
  .value-box.vertical { flex-direction: column; align-items: flex-start; gap: 6px; padding: 16px 18px; }
  .icon-column { flex-shrink: 0; margin-right: 15px; display: flex; align-items: center; }
  .vertical .icon-column { margin-right: 0; }
  img { width: 65px; height: 35px; object-fit: contain; }
  .big img { height: 55px; }
  .vb-text-column { display: flex; flex-direction: column; min-width: 0; }
  .vb-title { font-size: 14px; color: #6c757d; margin-bottom: 5px; }
  .vb-value { font-size: 24px; font-weight: bold; color: #343a40; line-height: 1.1; font-variant-numeric: tabular-nums; }
  @media (max-width: 400px) { .vb-title { font-size: 11px; } }
</style>
