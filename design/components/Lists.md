# Lists

Settings-style screens are section headers over cards of rows.

## Usage

- **Section header:** `.text-title-small` in `--color-secondary` with 0.5px
  letter spacing, and an optional `.text-body-small` note at the far edge.
- **Card of rows:** `--color-card`, `--radius-md`, rows divided by 1px
  `--color-outline-variant`, 24px `--color-secondary` leading icons,
  `.text-body-large` titles, trailing values in `.text-body-medium`
  `--color-on-surface-variant`.
- **Switch:** on uses `--color-primary`; off has a `--color-outline` outline.
- **Text input:** `--color-card` fill, 1px `--color-outline` (2px
  `--color-primary` on focus, `--color-error` in error), `--radius-sm`, with a
  label that stays visible while typing and helper or error text beneath.
- **Dialog:** `--color-card`, `--radius-xl`, over `--color-scrim`;
  `.text-title-large` title, `.text-body-medium` content, actions at the bottom
  right, text before filled.
