# Navigation

Four tabs, always in this order: Home, Map, Profile, Settings.

## Usage

- **App bar:** `--color-background`, no shadow, a centered `.text-title-large`
  title.
- **Tab bar:** `--color-nav-bar` under a 1px `--color-outline-variant` rule;
  24px icons, `.text-nav-label` labels. The active tab has a
  `--color-nav-indicator` pill behind a filled icon and a 700
  `--color-tertiary-text` label; its icon is `--color-tertiary-text` in light
  mode and `--color-on-secondary-container` in dark. The others are outlined
  icons in `--color-on-surface-variant`.
- **Side tabs:** from 840px wide, the same four tabs stand down the left edge
  instead, in the tab bar's colors, icons, and labels, with the rule on their
  right.
- **iPhone Duo:** closed, or open and sideways, the side tabs fill the 84px strip
  iOS keeps free on the right, below the camera and clock, with the rule on
  their left. Open and upright, the tab bar runs along the bottom.
