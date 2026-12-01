# Site Model Builder

A browser app for architecture and landscape students: pick any place on the map and get a 3D site model with terrain, buildings, roads, sun and shadows, wind, sections and area analysis. Upload your own plans, schemes and sections, and use any AI (ChatGPT, Gemini, Claude…) through a copy-and-paste helper to turn them into layers on the model.

Open it: https://ik-lsa.github.io/site-model-builder/

## What it does
- **Choose a site** by search or map click (0.6–2 km square).
- **3D model** built live: terrain with contours, OpenStreetMap buildings and roads, water, labels, optional aerial photo.
- **Sun & shadows** for any date and time (moon and night included); drag the sun along its arc.
- **Wind**: typical wind by month and hour from three years of hourly records, wind rose, sheltered zones behind buildings.
- **Sections** (save as PNG/SVG) and **area analysis** (size, slope arrows and slope colours, buildings, roads, what OpenStreetMap maps inside, links to Google Maps / Earth / OSM).
- **Your plans, schemes and sections** (images or PDF), aligned with two points.
- **AI helper**: copy a ready-made prompt to your own AI, paste its answer back, and the app draws it.

Everything you upload stays in your browser.

## Data sources
- Terrain: AWS Terrain Tiles (Terrarium; SRTM and other sources)
- Buildings, roads, places: © OpenStreetMap contributors (Overpass API, Nominatim)
- Wind: Open-Meteo historical archive (ERA5 reanalysis), free for non-commercial use
- Aerial photo: Esri World Imagery
- 3D: three.js; map: Leaflet; PDF: pdf.js
