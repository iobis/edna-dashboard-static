const cache = new Map();

export function load(path) {
  if (!cache.has(path)) {
    const p = fetch(`data/${path}`).then((r) => {
      if (!r.ok) throw new Error(`Failed to load ${path}: ${r.status}`);
      return r.json();
    });
    p.catch(() => cache.delete(path));
    cache.set(path, p);
  }
  return cache.get(path);
}

export const loadSite = (slug, file) => load(`sites/${slug}/${file}.json`);
