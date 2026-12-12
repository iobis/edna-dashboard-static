<script>
  // Generic sortable / filterable / paginated table.
  // columns: [{ key, label, width?, align?, filter?: bool, sort?: bool (default true),
  //             value?: (row) => any, html?: (row) => string, style?: (row) => string, title?: (row) => string }]
  let { columns, rows, pageSize = 10, sortKey = null, sortDesc = true, search = false, empty = 'No rows.', dense = false } = $props();

  // svelte-ignore state_referenced_locally
  let sort = $state({ key: sortKey, desc: sortDesc });
  let filters = $state({});
  let query = $state('');
  let page = $state(0);

  const val = (c, r) => (c.value ? c.value(r) : r[c.key]);

  const filtered = $derived.by(() => {
    const active = Object.entries(filters).filter(([, v]) => v && v.trim());
    const q = query.trim().toLowerCase();
    let out = rows;
    if (active.length) {
      out = out.filter((r) =>
        active.every(([k, v]) => {
          const c = columns.find((c) => c.key === k);
          return String(val(c, r) ?? '').toLowerCase().includes(v.trim().toLowerCase());
        })
      );
    }
    if (q) out = out.filter((r) => columns.some((c) => String(val(c, r) ?? '').toLowerCase().includes(q)));
    if (sort.key) {
      const c = columns.find((c) => c.key === sort.key);
      const dir = sort.desc ? -1 : 1;
      out = [...out].sort((a, b) => {
        const x = val(c, a), y = val(c, b);
        if (x == null && y == null) return 0;
        if (x == null) return 1;
        if (y == null) return -1;
        return (typeof x === 'number' && typeof y === 'number' ? x - y : String(x).localeCompare(String(y))) * dir;
      });
    }
    return out;
  });

  const pages = $derived(pageSize ? Math.max(1, Math.ceil(filtered.length / pageSize)) : 1);
  const visible = $derived(pageSize ? filtered.slice(page * pageSize, (page + 1) * pageSize) : filtered);

  $effect(() => {
    if (page >= pages) page = 0;
  });

  function toggle(c) {
    if (c.sort === false) return;
    if (sort.key === c.key) sort.desc = !sort.desc;
    else sort = { key: c.key, desc: typeof val(c, rows[0] ?? {}) === 'number' };
    page = 0;
  }
  const hasFilters = $derived(columns.some((c) => c.filter));
</script>

{#if search}
  <div class="search">
    <input type="search" placeholder="Search all columns…" bind:value={query} oninput={() => (page = 0)} aria-label="Search table" />
  </div>
{/if}

<div class="scroll">
  <table class:dense>
    <thead class:has-filters={hasFilters}>
      <tr>
        {#each columns as c}
          <th style:width={c.width} style:text-align={c.align} class:sortable={c.sort !== false}
            aria-sort={sort.key === c.key ? (sort.desc ? 'descending' : 'ascending') : undefined}>
            <button onclick={() => toggle(c)} disabled={c.sort === false}>
              {c.label}{#if sort.key === c.key}<span class="arrow">{sort.desc ? '↓' : '↑'}</span>{/if}
            </button>
          </th>
        {/each}
      </tr>
      {#if hasFilters}
        <tr class="filters">
          {#each columns as c}
            <th>
              {#if c.filter}
                <input type="text" placeholder="Filter" aria-label={`Filter ${c.label}`} bind:value={filters[c.key]} oninput={() => (page = 0)} />
              {/if}
            </th>
          {/each}
        </tr>
      {/if}
    </thead>
    <tbody>
      {#each visible as r}
        <tr>
          {#each columns as c}
            <td style:text-align={c.align} style={c.style ? c.style(r) : undefined} title={c.title ? c.title(r) : undefined}>
              {#if c.html}{@html c.html(r)}{:else}{val(c, r) ?? '–'}{/if}
            </td>
          {/each}
        </tr>
      {:else}
        <tr><td colspan={columns.length} class="empty">{empty}</td></tr>
      {/each}
    </tbody>
  </table>
</div>

{#if pageSize && filtered.length > pageSize}
  <div class="pager">
    <span class="muted small">{page * pageSize + 1}–{Math.min(filtered.length, (page + 1) * pageSize)} of {filtered.length.toLocaleString('en-US')}</span>
    <div class="btns">
      <button onclick={() => (page = 0)} disabled={page === 0} aria-label="First page">«</button>
      <button onclick={() => page--} disabled={page === 0} aria-label="Previous page">‹</button>
      <span class="small">Page {page + 1} of {pages}</span>
      <button onclick={() => page++} disabled={page >= pages - 1} aria-label="Next page">›</button>
      <button onclick={() => (page = pages - 1)} disabled={page >= pages - 1} aria-label="Last page">»</button>
    </div>
  </div>
{:else if filtered.length !== rows.length}
  <div class="pager"><span class="muted small">{filtered.length} of {rows.length} rows</span></div>
{/if}

<style>
  .search { margin-bottom: 10px; }
  .search input { width: min(360px, 100%); }
  .scroll { overflow-x: auto; border: 1px solid var(--line); border-radius: 8px; }
  table { width: 100%; border-collapse: collapse; font-size: 14px; }
  th { background: #f8fafb; text-align: left; font-weight: 800; color: var(--ink-2); font-size: 12.5px; border-bottom: 1px solid var(--line); padding: 0; white-space: nowrap; }
  th button { all: unset; display: block; width: 100%; box-sizing: border-box; padding: 10px 12px; cursor: pointer; text-align: inherit; }
  th button:disabled { cursor: default; }
  th.sortable button:hover { color: var(--ink); }
  .arrow { color: var(--brand); margin-left: 4px; }
  thead.has-filters tr:first-child th { border-bottom: 0; }
  thead.has-filters tr:first-child th button { padding-bottom: 6px; }
  .filters th { padding: 4px 8px 12px; }
  .filters input { width: 100%; min-width: 60px; font-size: 12.5px; padding: 5px 8px; border-radius: 6px; font-weight: 400; }
  td { padding: 8px 12px; border-bottom: 1px solid var(--line-2); vertical-align: top; max-width: 380px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-variant-numeric: tabular-nums; }
  tbody tr:last-child td { border-bottom: 0; }
  tbody tr:hover td { background: #fafcfe; }
  .dense td { padding: 5px 10px; font-size: 13px; }
  .empty { text-align: center; color: var(--ink-3); padding: 24px; }
  .pager { display: flex; justify-content: space-between; align-items: center; margin-top: 10px; gap: 12px; flex-wrap: wrap; }
  .btns { display: flex; align-items: center; gap: 6px; }
  .btns button { font: inherit; border: 1px solid var(--line); background: var(--surface); border-radius: 6px; width: 30px; height: 30px; cursor: pointer; color: var(--ink-2); }
  .btns button:disabled { opacity: 0.4; cursor: default; }
</style>
