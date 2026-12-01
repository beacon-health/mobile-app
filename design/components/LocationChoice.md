# LocationChoice

The first onboarding step: share a location, or enter a ZIP code.

## Usage

- **Onboarding step:** on `--gradient-onboarding` with
  `--space-onboarding-gutter` margins; a back arrow; a
  `.text-headline-medium` title in `--color-secondary` over a
  `.text-body-large` line in `--color-on-surface-variant`; primary actions are
  filled in `--color-primary`. Someone signed in also sees a segmented progress
  bar in `--color-secondary` with "Step 1 of 2" under it; a guest has one step
  and no count.
- **Choice card:** `--color-card`, `--radius-md`; a 48px tile with a 28px icon
  (`--color-brand-paynes-gray` on `--color-brand-honeydew`; in dark mode
  `--color-on-secondary-container` on `--color-secondary-container`), a
  `.text-title-medium` title, a `.text-body-medium` line, and a chevron.
