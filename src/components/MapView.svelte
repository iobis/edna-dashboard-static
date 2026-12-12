<script>
  import { onMount } from 'svelte';
  import * as maplibregl from 'maplibre-gl';
  import workerUrl from 'maplibre-gl/dist/maplibre-gl-worker.mjs?worker&url';

  maplibregl.setWorkerUrl(workerUrl);
  import { load } from '../lib/data.js';
  import { go } from '../lib/router.svelte.js';
  import { esc } from '../lib/format.js';

  let { index, site } = $props();

  // Default OBIS basemap (as in iobis/mapper-svelte): land and surface in one color, thin coastline
  const OBIS = {
    land: 'https://tiles.obis.org/land_tiles/{z}/{x}/{y}.pbf',
    coastlines: 'https://tiles.obis.org/coastlines_tiles/{z}/{x}/{y}.pbf',
    maxZoom: 12,
    surface: '#f8fafc',
    coastline: '#334155',
    glyphs: 'https://protomaps.github.io/basemaps-assets/fonts/{fontstack}/{range}.pbf'
  };
  const BRAND = '#0277d4';
  // World view: the largest zoom at which 360° of longitude fill the width and the sites'
  // latitude range (-56° to 58°) fits the height, centred on that range (Web Mercator).
  const mercY = (lat) => Math.log(Math.tan(Math.PI / 4 + (lat * Math.PI) / 360)) / (2 * Math.PI);
  const LAT_S = -56, LAT_N = 58;
  function worldView() {
    const w = el?.clientWidth || 1024, h = el?.clientHeight || 400;
    const zw = Math.log2(w / 512);
    const zh = Math.log2((h - 20) / (512 * (mercY(LAT_N) - mercY(LAT_S))));
    const yMid = (mercY(LAT_N) + mercY(LAT_S)) / 2;
    const latMid = (Math.atan(Math.sinh(yMid * 2 * Math.PI)) * 180) / Math.PI;
    return { center: [25, latMid], zoom: Math.max(0.3, Math.min(zw, zh)) };
  }

  let el;
  let map;
  let ready = $state(false);

  // svelte-ignore state_referenced_locally
  const bySiteName = new Map(index.sites.map((s) => [s.name, s]));
  // svelte-ignore state_referenced_locally
  const samples = {
    type: 'FeatureCollection',
    features: index.localities.map((l) => ({
      type: 'Feature',
      geometry: { type: 'Point', coordinates: [l.lon, l.lat] },
      properties: { name: l.name, area: l.area ?? l.station ?? '', site: l.site }
    }))
  };

  onMount(() => {
    map = new maplibregl.Map({
      container: el,
      ...worldView(),
      minZoom: 0.3,
      maxZoom: 14,
      attributionControl: { compact: true, customAttribution: 'Basemap © <a href="https://obis.org" target="_blank" rel="noopener">OBIS</a>' },
      dragRotate: false,
      pitchWithRotate: false,
      style: {
        version: 8,
        glyphs: OBIS.glyphs,
        sources: {
          land: { type: 'vector', tiles: [OBIS.land], minzoom: 0, maxzoom: OBIS.maxZoom },
          coastlines: { type: 'vector', tiles: [OBIS.coastlines], minzoom: 0, maxzoom: OBIS.maxZoom },
          sites: { type: 'geojson', data: { type: 'FeatureCollection', features: [] }, promoteId: 'name' },
          samples: { type: 'geojson', data: samples, cluster: true, clusterRadius: 28, clusterMaxZoom: 11 }
        },
        layers: [
          { id: 'background', type: 'background', paint: { 'background-color': OBIS.surface } },
          { id: 'land', type: 'fill', source: 'land', 'source-layer': 'land', paint: { 'fill-color': OBIS.surface, 'fill-opacity': 1 } },
          {
            id: 'sites-fill', type: 'fill', source: 'sites',
            paint: {
              'fill-color': '#efa16e',
              'fill-opacity': ['case', ['boolean', ['feature-state', 'selected'], false], 0.45, ['boolean', ['feature-state', 'hover'], false], 0.4, 0.25]
            }
          },
          { id: 'coastlines', type: 'line', source: 'coastlines', 'source-layer': 'coastlines', paint: { 'line-color': OBIS.coastline, 'line-width': 0.4, 'line-opacity': 0.85 } },
          {
            id: 'sites-line', type: 'line', source: 'sites',
            paint: {
              'line-color': ['case', ['boolean', ['feature-state', 'selected'], false], '#c85f12', '#e8833a'],
              'line-width': ['case', ['boolean', ['feature-state', 'selected'], false], 2, 1]
            }
          },
          {
            id: 'clusters', type: 'circle', source: 'samples', filter: ['has', 'point_count'],
            paint: {
              'circle-color': BRAND,
              'circle-radius': ['step', ['get', 'point_count'], 11, 10, 13, 25, 15],
              'circle-stroke-width': 5,
              'circle-stroke-color': 'rgba(2,119,212,0.25)'
            }
          },
          {
            id: 'cluster-count', type: 'symbol', source: 'samples', filter: ['has', 'point_count'],
            layout: { 'text-field': ['get', 'point_count_abbreviated'], 'text-font': ['Noto Sans Medium'], 'text-size': 11, 'text-allow-overlap': true },
            paint: { 'text-color': '#ffffff' }
          },
          {
            id: 'samples', type: 'circle', source: 'samples', filter: ['!', ['has', 'point_count']],
            paint: { 'circle-color': BRAND, 'circle-radius': 5.5, 'circle-stroke-width': 2, 'circle-stroke-color': '#ffffff' }
          }
        ]
      }
    });
    map.addControl(new maplibregl.NavigationControl({ showCompass: false }), 'top-left');

    const popup = new maplibregl.Popup({ closeButton: false, closeOnClick: false, offset: 10, className: 'map-tip' });
    let hovered = null;
    const setHover = (id) => {
      if (hovered === id) return;
      if (hovered != null) map.setFeatureState({ source: 'sites', id: hovered }, { hover: false });
      hovered = id;
      if (id != null) map.setFeatureState({ source: 'sites', id }, { hover: true });
    };

    map.on('mousemove', (e) => {
      const f = map.queryRenderedFeatures(e.point, { layers: ['clusters', 'samples', 'sites-fill'] })[0];
      map.getCanvas().style.cursor = f ? 'pointer' : '';
      if (!f) { popup.remove(); setHover(null); return; }
      if (f.layer.id === 'sites-fill') {
        setHover(f.properties.name);
        popup.setLngLat(e.lngLat).setHTML(`<strong>${esc(f.properties.name)}</strong>`).addTo(map);
      } else if (f.layer.id === 'samples') {
        setHover(null);
        const p = f.properties;
        popup.setLngLat(f.geometry.coordinates).setHTML(`<strong>${esc(p.name)}</strong> · ${esc(p.area)}<br><span class="tip-site">${esc(p.site)}</span>`).addTo(map);
      } else {
        setHover(null);
        popup.setLngLat(f.geometry.coordinates).setHTML(`${f.properties.point_count} samples`).addTo(map);
      }
    });
    map.on('mouseout', () => { popup.remove(); setHover(null); });

    map.on('click', async (e) => {
      const f = map.queryRenderedFeatures(e.point, { layers: ['clusters', 'samples', 'sites-fill'] })[0];
      if (!f) return;
      if (f.layer.id === 'clusters') {
        const zoom = await map.getSource('samples').getClusterExpansionZoom(f.properties.cluster_id);
        map.easeTo({ center: f.geometry.coordinates, zoom: Math.min(zoom, 13) });
        return;
      }
      const s = bySiteName.get(f.layer.id === 'samples' ? f.properties.site : f.properties.name);
      if (s) go(s.slug, f.layer.id === 'samples' ? undefined : 'species');
    });

    map.on('load', async () => {
      map.getSource('sites').setData(await load('sites.geojson'));
      ready = true;
    });

    const ro = new ResizeObserver(() => map.resize());
    ro.observe(el);
    return () => { ro.disconnect(); map.remove(); };
  });

  let selected = null;
  $effect(() => {
    const s = site;
    if (!ready) return;
    if (selected != null) map.setFeatureState({ source: 'sites', id: selected }, { selected: false });
    selected = s?.name ?? null;
    if (selected != null) map.setFeatureState({ source: 'sites', id: selected }, { selected: true });
    if (s?.bbox) {
      const [x1, y1, x2, y2] = s.bbox;
      map.fitBounds([[x1, y1], [x2, y2]], { padding: 40, maxZoom: 10, duration: 1200 });
    } else {
      map.flyTo({ ...worldView(), duration: 1200 });
    }
  });
</script>

<div class="map" bind:this={el} aria-label="Map of eDNA Expeditions sites and samples"></div>

<style>
  .map { height: clamp(320px, 50vh, 540px); background: #f8fafc; position: relative; }
  :global(.map-tip .maplibregl-popup-content) {
    font-family: 'Mulish', sans-serif; font-size: 13px; color: #373a3c; padding: 6px 10px;
    border-radius: 6px; box-shadow: 0 2px 10px rgba(0, 0, 0, 0.15); pointer-events: none;
  }
  :global(.map-tip .tip-site) { color: #6c757d; }
  :global(.map-tip.maplibregl-popup) { pointer-events: none; }
</style>
