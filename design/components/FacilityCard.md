# FacilityCard

The core unit of the Map list: a short row that opens in place, the whole of the sheet a tapped pin opens, and the page behind "View more details".

## Usage

- **Facility row:** `--color-facility-card`, `--radius-md`; a 24px category
  icon on an 18% tint of its color (`--radius-sm`); the name in
  `.text-title-medium` on one line; under it "0.4 mi • Health center • Open" in
  `.text-body-medium` `--color-on-surface-variant`. A 48px heart sits top right
  (`--color-status-favorite` when saved). The whole row opens and closes it,
  raising the list to make room and lowering it again; the arrow under the heart
  is only a cue.
- **Facts on a row:** at most three, in this order: cost, access, papers to
  bring. Each is a 16px icon and a word or two in `.text-title-small`:
  `--color-primary-text` for what makes a visit easier (Free services, Walk in),
  `--color-secondary` for what to do first (By appointment, Bring 1 paper). They
  wrap at large text sizes and go away once the row opens.
- **Not confirmed:** under the facts, and still there once opened, when a chosen
  filter has no answer on file: a 16px `help_outline` and "Not confirmed:
  Telehealth • Walk-ins" in `.text-title-small` `--color-on-surface-variant`.
  Muted, because it is a gap in the listing and not a fault of the place.
- **Opened:** Directions (filled), Call, Website, and Share (outlined) side by
  side, each an icon over a 600 `.text-label-medium` label. Where a label's
  longest word won't fit, they take two rows of two; at 1.5× text and up they
  stack. Then Before you go; then
  "View more details", outlined and full width.
- **In the list's place:** on tablets and computers the list stands beside or
  under the map, and its rows end in a `chevron_right`. A tapped row or pin opens
  there, under a "Back to list" text button: `--radius-xl` top corners, 640px at
  most, with the details page's sections in place of "View more details".
- **Closed for now or for good:** above the actions, on the open card and the
  details page, a box in `--color-tertiary-text`: 12% as its fill, 30% as its
  outline, `--radius-md`, a 24px `do_not_disturb_on` (outlined) icon, a
  `.text-title-medium` line ("Temporarily closed", with the day it reopens when
  known, or "Permanently closed"), and what to do next in `.text-body-medium`.
  The row says it too, where "Open" would stand.
- **Before you go:** a `--color-card` card, `--radius-md`, `--shadow-card`,
  titled in `.text-title-large`. Under it, between dividers and only when there
  is something to list: You don't need, You'll need, Cost, Good to know, each in
  `.text-title-medium` `--color-secondary`. A line is a 24px icon and
  `.text-body-large`, bold when it is something to bring, with its detail in
  `.text-body-medium`. Never list a fact that isn't on file; with none, say "We
  don't have this information yet."
- **Call and ask:** beneath that card, a 12% `--color-secondary` tint,
  `--radius-md`, whose whole box is the button. The action is underlined in
  `--color-primary-text`, since the coral link color is too faint on the tint in
  dark mode. Without a phone it offers the website.
- **Details page:** the name in `.text-headline-medium`, the row's second line,
  the same actions, and the address, which a tap copies; then sections between
  dividers under `.text-title-medium` headings: At a glance (eligibility tags),
  Services, and Hours in `.text-body-medium`, the week in two columns split by a
  dashed rule.
- **Action link** (rate, correct), at the foot of that page: a 20px icon, a bold
  lead-in, then an underlined action, icon and action in
  `--color-tertiary-text`.
- **Facility sheet:** the opened card full width, `--radius-xl` top corners,
  `--shadow-sheet`, with a drag handle and the name in `.text-title-large`.
