<script>
  let { images, index = $bindable() } = $props();
  const img = $derived(images[index]);
  function key(e) {
    if (e.key === 'Escape') index = null;
    if (e.key === 'ArrowRight') index = (index + 1) % images.length;
    if (e.key === 'ArrowLeft') index = (index - 1 + images.length) % images.length;
  }
</script>

<svelte:window onkeydown={key} />

<!-- svelte-ignore a11y_click_events_have_key_events -->
<div class="lb" role="dialog" aria-modal="true" aria-label={img.caption} tabindex="-1" onclick={(e) => e.target === e.currentTarget && (index = null)}>
  <button class="close" aria-label="Close" onclick={() => (index = null)}>×</button>
  {#if images.length > 1}
    <button class="nav prev" aria-label="Previous" onclick={() => (index = (index - 1 + images.length) % images.length)}>‹</button>
    <button class="nav next" aria-label="Next" onclick={() => (index = (index + 1) % images.length)}>›</button>
  {/if}
  <figure>
    <img src={img.src} alt={img.caption} />
    <figcaption><strong>{img.caption}</strong>{#if img.credits} · {img.credits}{/if}</figcaption>
  </figure>
</div>

<style>
  .lb { position: fixed; inset: 0; z-index: 2000; background: rgba(10, 16, 24, .88); display: flex; align-items: center; justify-content: center; padding: 40px; }
  figure { margin: 0; max-width: 100%; max-height: 100%; display: flex; flex-direction: column; align-items: center; }
  img { max-width: 100%; max-height: calc(100vh - 140px); border-radius: 6px; }
  figcaption { color: #dfe4ea; font-size: 13px; margin-top: 10px; text-align: center; }
  button { position: absolute; background: rgba(255,255,255,.12); color: white; border: 0; border-radius: 50%; width: 44px; height: 44px; font-size: 28px; line-height: 1; cursor: pointer; }
  button:hover { background: rgba(255,255,255,.25); }
  .close { top: 16px; right: 16px; }
  .prev { left: 16px; top: 50%; }
  .next { right: 16px; top: 50%; }
</style>
