# MapKit

Compose map screens from real parts: a background captured from the app's Google Map in Beacon's map styles, the app's own pin bitmaps, and overlays built from tokens.

## Usage

Never draw a map by hand. Compose it from the map kit (`map/map-kit.css`,
already loaded by `styles.css`):

- `<div class="beacon-map beacon-map--neighborhood">` (or `--city`) is a
  390×844 real Google Map in Beacon's styles; it follows the theme.
- Inside it, place `<span class="beacon-pin beacon-pin--health-care">` with
  `left` / `top`; pins are centered on that point. The others are
  `--mental-health`, `--basic-needs`, `--housing-shelter`,
  `--community-resources`, `--specialized-services` and `--fallback`.
- `.beacon-pin-label` at the same point adds the facility name beneath (street
  zoom only).
- `<span class="beacon-cluster">12</span>` groups facilities (`--medium` for
  10–99, `--large` for 100+).
- Build overlays from tokens on top: a `--radius-pill` search bar with
  `--shadow-raised` and the hint "Search for resources", a row of filter chips,
  and a results panel on `--color-background` with `--radius-xl` top corners
  and `--shadow-sheet`.
- Keep the Google logo (bottom left of the map) visible: under a bottom panel,
  set `style="--map-inset-bottom: <panel height>px"` on the `.beacon-map`,
  which lifts the map above the panel like the app does.
