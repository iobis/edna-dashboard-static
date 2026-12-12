// Minimal hash router: #/ (home) or #/site/<slug>/<tab>
export const TABS = [
  { id: 'species', label: 'Species' },
  { id: 'taxonomy', label: 'Taxonomy' },
  { id: 'diversity', label: 'Diversity' },
  { id: 'samples', label: 'Samples' },
  { id: 'climate', label: 'Climate' }
];

function parse() {
  const parts = location.hash.replace(/^#\/?/, '').split('/').filter(Boolean).map(decodeURIComponent);
  if (parts[0] === 'site' && parts[1]) {
    const tab = TABS.some((t) => t.id === parts[2]) ? parts[2] : 'species';
    return { site: parts[1], tab };
  }
  return { site: null, tab: 'species' };
}

export const route = $state(parse());

function track() {
  if (typeof gtag === 'function') {
    gtag('event', 'page_view', { page_path: location.pathname + location.hash, page_title: document.title });
  }
}

window.addEventListener('hashchange', () => {
  const r = parse();
  route.site = r.site;
  route.tab = r.tab;
  track();
});
track();

export function go(site, tab) {
  location.hash = site ? `#/site/${site}/${tab ?? route.tab ?? 'species'}` : '#/';
}
