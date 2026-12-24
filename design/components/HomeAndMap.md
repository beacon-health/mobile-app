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
- **Wide map:** from 840px, search, filters (wrapped onto a second line) and
  results stand in a 400px `--color-background` pane beside the map, with no
  handle or shadow. A tapped pin's facility takes the list's place under a
  "Back to list" button.
- **Half open on a folding phone:** the list and the map meet at the fold. Like a
  book, the pane ends where the fold starts; like a laptop, the map and its
  chrome stand above the fold and the list lies below it.
