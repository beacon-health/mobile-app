# Feedback

What people see when a list has nothing in it, and the grab handle on sheets.

## Usage

- **Empty state:** centered; a 48px icon and a `.text-body-medium` message in
  `--color-on-surface-variant`, a `.text-title-medium` title, an optional
  primary action, `--space-xxxl` padding.
- **Couldn't load:** in the map's list, where the places would be: a 24px
  `cloud_off_outlined` icon beside a `.text-body-medium` message, and a
  full-width primary Retry beneath, all visible without scrolling. Search and
  the filters stay where they are.
- **Coverage notice:** a 16px info icon and `.text-body-small`, both
  `--color-on-surface` at 70%. Its states come from the app's data, so never
  write a state's name into a design as fixed copy.
- **Sheet:** `--color-card`, `--radius-xl` top corners, over `--color-scrim`,
  with a 40×4 pill handle in `--color-on-surface` at 20%.
