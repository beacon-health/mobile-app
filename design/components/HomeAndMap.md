# HomeAndMap

Captured on device, signed out. Home is a map preview, six quick actions, then recents and favorites. The map is Google Maps under a floating search bar and a row of filter chips, with a sliding results panel and a facility sheet when a pin is tapped.

## Usage

- **Quick action:** `--radius-md`, its category color at 12%, a 24px icon in
  that color over a `.text-label-medium` label in `--color-on-surface`; three
  across.
- **Open map:** a `--radius-pill` `--color-card` button with `--shadow-raised`
  on the map preview.
- **Results panel:** `--color-background`, `--radius-xl` top corners,
  `--shadow-sheet`, a drag handle and a centered `.text-title-large` heading.
- **Medium map:** from 600px, if at least 600px tall, the map keeps the top 45%
  with search and the filter chips over it, and the results stand below on
  `--color-background`, with no handle or shadow. From 720px they run in two
  columns.
- **Wide map:** from 840px, search, filters (wrapped onto a second line) and
  results stand in a 400px `--color-background` pane beside the map, with no
  handle or shadow.
- **In the list's place:** on medium and wide maps an open facility, and the
  filters, take the results' place until they are closed. Never cover the map
  with a sheet there.
- **Half open on a folding phone:** the list and the map meet at the fold. Like a
  book, the pane ends where the fold starts; like a laptop, the map and its
  chrome stand above the fold and the list lies below it.
