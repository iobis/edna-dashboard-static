<script>
  import { onMount } from 'svelte';
  import { echarts } from '../lib/echarts.js';

  let { option, height = '360px', label = 'Chart' } = $props();
  let el;
  let chart = $state(null);

  onMount(() => {
    chart = echarts.init(el, null, { renderer: 'canvas' });
    const ro = new ResizeObserver(() => chart.resize());
    ro.observe(el);
    return () => {
      ro.disconnect();
      chart.dispose();
    };
  });

  $effect(() => {
    if (chart && option) chart.setOption(option, true);
  });
</script>

<div class="chart" bind:this={el} style:height role="img" aria-label={label}></div>

<style>
  .chart { width: 100%; }
</style>
