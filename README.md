# eDNA Expeditions dashboard (static)

A static rebuild of the [eDNA Expeditions dashboard](https://github.com/iobis/edna-dashboard) (originally Shiny/Quarto). The data no longer changes, so everything the Shiny server used to compute is exported once to JSON and the frontend is a plain Svelte 5 + Vite app.

## Layout

```
export/export_data.R   R script that exports all data from the original app to JSON (run on the server)
export/fix_images.py   post-processing: points species images at local .webp files
public/data/           exported JSON (index.json, sites.geojson, sites/<slug>/*.json)
public/images/         species gallery (webp), front page photos (resized), icons, placeholders
public/krona/          Krona pie charts (self-contained HTML, copied as-is)
assets-src/            original images that were converted/resized (not in git, not deployed)
src/                   Svelte app
deploy/                nginx config and deploy / image fetch scripts
```

## Development

```
npm install
npm run dev        # http://localhost:5173
npm run build      # outputs dist/ (about 1.1 GB, mostly images)
```

## Deploy

Live at https://edna-dashboard-static.obis.org, served by nginx on the OBIS portal server from `/var/www/edna-dashboard-static` (config: `deploy/nginx.conf`, also in iobis/portal-nginx).

```
deploy/deploy.sh            # builds and rsyncs dist/ to root@portal.obis.org
```

Routing is hash based (`#/site/wadden_sea/species`), so the site also works from a sub-path.

### Images are not in git

The species photos (`public/images/gallery`, ~900 MB webp) and front page photos (`public/images/front_gallery`) are excluded from the repository. To work on a fresh checkout, fetch them from the server:

```
deploy/fetch-images.sh
```

`deploy.sh` never deletes remote photos, so deploying from a checkout without them is safe.

## Regenerating the data

Only needed if the source data changes. On the server, from the original app directory:

```
Rscript export_data.R /tmp/edna-export
```

then locally:

```
rsync -az --delete root@shiny.obis.org:/tmp/edna-export/ public/data/
python3 export/fix_images.py
```

The export reads `generated.json` from iobis/edna-tracker-data on GitHub, plus the precomputed files under `data/` of the original app (occurrence parquet, site stats, diversity metrics, bar plot data, climate parquets, FishBase info, vernacular names, image tables).

## Differences from the Shiny version

- Each site and tab has its own URL (`#/site/<slug>/<tab>`), so views can be shared and the back button works.
- No server round-trips or loading dialogs; each site loads ~1–2 MB of JSON on demand.
- The map uses MapLibre GL with the default OBIS land and coastline vector tiles (tiles.obis.org), with native clustering of samples.
- Charts use one library (ECharts) with hover tooltips everywhere, including the climate bar chart (previously a static image).
- Chart colors and styling follow the original ggplot2 versions (viridis composition bars, Blues diversity plots, Set2 temperature lines, the original scenario colors and RdBu thermal-risk heatmap, Dark2 sample plots).
- Species gallery: search by scientific or common name, IUCN badges, English common names, progressive loading without the two-pass workaround.
- Home page shows a grid of all sites; the home page statistics boxes are filled from the overall stats row.
- Google Analytics (G-F20G736SGB) is kept, with a page view per route change.
