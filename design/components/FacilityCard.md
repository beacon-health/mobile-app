# FacilityCard

The core unit of the Map list: a short row that opens in place, and the whole of the sheet a tapped pin opens.

## Usage

- **Facility row:** `--color-facility-card`, `--radius-md`; a 24px category
  icon on an 18% tint of its color (`--radius-sm`); the name in
  `.text-title-small` on one line; under it "Chicago, IL • Community Health
  Center" in `.text-body-small` `--color-on-surface-variant`. A 48px heart sits
  top right (`--color-status-favorite` when saved). The whole row opens and
  closes it; the arrow under the heart is only a cue. The street address waits
  in the details.
- **Facility details:** Directions (filled), Call and Website (outlined) side
  by side, each an icon over a 600 `.text-label-medium` label; the address,
  which a tap copies; then sections between dividers under `.text-title-medium` headings:
  At a glance (eligibility tags), Services, and Hours in `.text-label-small`,
  the week in two columns split by a dashed rule.
- **Action link** (rate, correct): a 20px icon, a bold lead-in, then an
  underlined action, icon and action in `--color-tertiary-text`.
- **Facility sheet:** the same card full width, `--radius-xl` top corners,
  `--shadow-sheet`, with a drag handle and the name in `.text-title-medium`.
