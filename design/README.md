# Beacon design system

The Flutter code is the source of truth. Tokens live in `lib/core/theme/`
(import everything with `package:beacon_app/core/theme/theme.dart`); this folder
holds a generated, platform-neutral copy for Claude Design and other tools that
can't read Dart.

| File | What it is |
|---|---|
| The [brand book](#brand-book) below | How to design with Beacon, for people and design agents |
| `components/*.md` | Guidelines, one per card in Claude Design |
| `tokens.json` | Every token value, light and dark color roles and usage notes included. **Generated.** |
| `tokens.css` | The same tokens as CSS custom properties, `.text-*` type classes, and `@font-face` for Inter. **Generated.** |

The generated two are rebuilt from the Dart tokens and checked in CI:

```bash
flutter test test/design_tokens_test.dart --update-goldens   # regenerate
flutter test test/design_tokens_test.dart                    # what CI runs
```

Never edit them by hand. Change the Dart token, regenerate, and commit both
together. A new token also needs a usage note in
`test/helpers/design_token_usage.dart`; the test fails without one.

## Tokens

| Group | Dart | CSS prefix | Notes |
|---|---|---|---|
| Brand + category colors | `AppColors` | `--color-brand-*`, `--color-category-*` | Map pins keep one color in both modes. As icons and labels, four category tones lighten in dark mode (`MarkerUtils.getColorForCategory(group, brightness:)`). |
| Semantic color roles | `Theme.of(context).colorScheme` | `--color-*` | Light mode uses the brand colors verbatim: primary = reseda green, secondary = Payne's gray, tertiary = bittersweet. Dark mode uses lighter tonal variants of the same hues, which stay legible on navy. |
| Roles Material has no slot for | `ColorSchemeExt` on the scheme | `--color-primary-text`, `--color-tertiary-text`, `--color-facility-card`, `--color-nav-indicator`, `--color-focus-ring`, `--color-scrim` | See "Color roles" below. |
| Opacity | `AppOpacity`, `.tint` / `.tintStrong` / `.tintBorder`, `ColorSchemeExt` | `--opacity-*` | Tinted chips, selected states, muted text. |
| Spacing | `AppSpacing` (`xxs` 2 → `huge` 48) | `--space-*` | Plus `pageGutter` 16, `onboardingGutter` 24, `sheetGutter` 20. |
| Radius | `AppRadii` (`sm` 8, `md` 12, `lg` 16, `xl` 20, `pill`) | `--radius-*` | sm: controls. md: cards and chips. lg: large cards. xl: sheets and dialogs. |
| Shadow | `AppShadows.card` / `raised` / `sheet` | `--shadow-*` | A shadow means "floats", never decoration. |
| Type | `Theme.of(context).textTheme.<role>` | `.text-<role>` | Inter, 10 roles plus the tab label; see the table in `app_typography.dart`. Nothing under 11pt. |
| Icons, sizes, motion | `AppIconSize`, `AppSizes`, `AppMotion` | `--icon-*`, `--size-*`, `--motion-*` | 48dp minimum touch target on both platforms. Durations go through `AppMotion.of(context, …)`, which is zero when the OS asks for reduced motion. |

### Color roles

Each color has one job. Where two look alike, this is the difference:

| Color | Job | Not for |
|---|---|---|
| Bittersweet (`tertiary`) | Fills and icons: the Food & Essentials category, the active tab's pill | Text (2.7:1 on white), anything destructive |
| `tertiaryText` | Inline links, the active tab label, chip text | Fills |
| Reseda green (`primary`) | Filled buttons, selected outlines, icons | Text on the onboarding gradient (3.5:1) |
| `primaryText` | Text buttons, outlined-button labels, selected options, chip text | Fills |
| `error` | Destructive actions and error text | Links |
| `AppColors.favorite` | The filled heart, and nothing else | — |
| Payne's gray (`secondary`) | Headings, section headers, row icons, the focus ring | — |
| `AppColors.userLocation` | The "use my location" control: the platform's location blue, matching the map's dot | — |
| `AppColors.googleBlue` | Google's mark | — |

The three gutters are deliberate: `pageGutter` (16) for tabbed pages,
`sheetGutter` (20) inside sheets, `onboardingGutter` (24) on the full-bleed
onboarding screens.

**Dark mode is navy, on purpose**, not a darkened Payne's gray: the map's dark
style is navy, and the app's surfaces match it. Surfaces step up in lightness
as they rise — page, card, tab bar — and cards take a hairline outline
(`colorScheme.cardOutline`), because a shadow can't be seen there.

When the OS asks for more contrast, `MaterialApp` switches to
`AppTheme.highContrastLightTheme` / `highContrastDarkTheme`, in which every
outline steps up to the next stronger tone.

## Components

Build from these before writing a new widget:

| Widget | Use |
|---|---|
| `TagChip` | Tinted label: services, eligibility attributes, request status. Its color is its text color, so pass a `*Text` role |
| `SectionHeader` | Group label above a card of settings rows, with an optional note |
| `VisitOverview`, `VisitFactsLine` | "Before you go" on an open facility, and the same facts, at most three, on a result row |
| `OnboardingScaffold`, `OnboardingHeading` | The frame of an onboarding step: gradient, back button, title and subtitle |
| `CategoryIcon` | A category's icon on its tinted tile, in the tone for the current mode |
| `EmptyState` | Icon + title + message (+ optional action) for an empty page |
| `DragHandle` | Grab handle for custom sheets and panels |
| `CustomFilterChip`, `SelectionTile` | Map filter bar pills and the filter sheet's category options |
| `BeaconLogo` | The wordmark, in brand colors on light and white on dark. No tagline in the artwork: that is the `brandTagline` string |
| `AppleMark` | Apple's logo, for the sign-in button and the Profile badge; never `Icons.apple` |
| `DashedVerticalDivider` | A light dashed rule between columns of one list (the two halves of a week's hours) |
| `NativeSignInButtons` | The only sign-in buttons; Apple above Google on iOS, Google alone on Android, each in its brand's light and dark style |
| `AppTheme.destructiveTextButton` / `destructiveFilledButton` | Deleting an account, removing a rating |
| `FocusRingBorder` | The ring a button draws while it holds keyboard focus (applied by the theme) |

Buttons, cards, inputs, dialogs, sheets, switches, list tiles, and the nav bar
are styled through the theme. Use the stock Material widget and don't restyle
it per call site.

## iOS and Android

Everything visual is pinned in `AppTheme` so both platforms render the same
design:
- One bundled typeface (Inter 4.1, OFL). Canvas-drawn map marker labels set it
  explicitly.
- The same typography base, ink ripple, visual density, and centered app-bar
  titles.
- Status- and navigation-bar icons follow the in-app theme, not the OS setting.

Two things stay native on purpose:
- **Navigation behavior:** page transitions, iOS back-swipe, and scroll physics
  (iOS bounce, Android stretch).
- **Sign-in buttons:** they use the platform font (SF Pro for Apple, Roboto for
  Google), because each brand's guidelines require it.

Chinese text falls back to each platform's Simplified Chinese font, named in
`AppTypography.fontFamilyFallback`, and gets taller lines
(`AppTheme.adapted`).

## Enforcement

`test/design_system_lint_test.dart` fails CI on any of these outside
`lib/core/theme/`:
- hex colors
- Material palette colors other than white, black, and transparent
- literal font sizes, radii, padding, gaps, and alphas
- hand-rolled `BoxShadow`s

Each failure names the token to use instead.

## Claude Design

Claude Design builds with React/HTML, so it can't run these Flutter widgets.
The "Beacon Design System" artifact holds the tokens, Inter, the brand book
below, `components/*.md`, and reference cards rendered from the real widgets
and screens, all generated from this repository:

```bash
dart run tool/build_design_bundle.dart
```

`.design-sync/NOTES.md` covers publishing and what can go stale. Its page on
claude.ai is for reading: change the system here, then run `/design-sync`.

1. **Design → code:** mock the screen in Claude Design against the system,
   then hand the link to Claude Code to rebuild it in Flutter with the same
   tokens.
2. **Code → Design:** after any change under `lib/core/theme/` or `design/`, or
   to a component's look, re-sync before finishing.

Between the two markers below is the artifact's README. It speaks the design
agent's language (CSS names, the artifact's paths), and the bundle builder
fails when it names a token or class that doesn't exist.
`component-patterns` is where the builder puts the Usage sections of
`components/*.md`.

<!-- brand-book:start -->

## Brand book

Beacon is a mobile app (iOS and Android, built in Flutter) that helps people
find free and low-cost healthcare and social services. Designs made here are
blueprints: Claude Code rebuilds them in Flutter with these same tokens, so
stay inside this system.

## Setup

- Link `styles.css`. It loads the tokens (`tokens.css`), the Inter
  font, and Google's Material Icons; `body` already uses
  `var(--font-family)`.
- Design phone screens at **390×844**, portrait. Light mode first; add dark
  mode with `<html data-theme="dark">` when it matters.
- There are no importable web components. Build with plain HTML/React styled
  only by these tokens, following the component patterns below. The cards in
  `components/` are renders of the real app: match them.

## Styling vocabulary

Use these, never raw hex or pixel values:

- **Color roles:** `--color-primary` (reseda green: filled buttons,
  selection, switches), `--color-secondary` (Payne's gray: onboarding
  titles, section headers, list icons, selected filter chips),
  `--color-tertiary` (bittersweet: fills and icons only), `--color-error`
  (destructive actions and error text), `--color-background`, `--color-card`,
  `--color-facility-card` (facility rows and the facility sheet),
  `--color-on-surface`, `--color-on-surface-variant` (secondary text),
  `--color-outline` (input and chip borders), `--color-outline-variant`
  (dividers). Text on a filled role uses its `--color-on-*` pair
  (`--color-on-primary`, `--color-on-secondary`, …).
- **Colored text** never uses a brand color directly — bittersweet is 2.7:1
  on white. Use `--color-tertiary-text` (links, the active tab label, chip
  text) and `--color-primary-text` (text buttons, outlined-button labels,
  selected options, chip text). All text is at least 11px and 4.5:1.
- **Facility categories** (map pins, quick-action icons, category tiles):
  `--color-category-health-care`, `-mental-health`, `-basic-needs`,
  `-housing-shelter`, `-community-resources`, `-specialized-services`. Icons
  only: labels beside them stay `--color-on-surface`. Three are named for
  older groups: `-basic-needs` is Food & Essentials, `-community-resources`
  Money, Jobs & Legal Help, and `-specialized-services` Family & Community.
- **Type classes:** `.text-headline-medium` (onboarding titles),
  `.text-title-large` (section headings, app bar, dialogs),
  `.text-title-medium`, `.text-title-small` (list-row titles),
  `.text-body-large` / `-medium` / `-small`, `.text-label-large` (buttons),
  `.text-label-medium` (links, quick-action labels), `.text-label-small`
  (badges, hours), `.text-nav-label` (tab labels; the active one is 700).
- **Spacing:** `--space-xxs` … `--space-huge` (2, 4, 8, 12, 16, 20, 24, 32,
  48). Page gutter `--space-page-gutter`; onboarding
  `--space-onboarding-gutter`.
- **Radius:** `--radius-sm` (buttons, inputs), `--radius-md` (cards, chips),
  `--radius-lg`, `--radius-xl` (sheets, dialogs), `--radius-pill`.
- **Shadow:** `--shadow-card` (resting), `--shadow-raised` (floating over the
  map), `--shadow-sheet` (casts upward). Everything else is flat.
- **Tints:** selected and chip backgrounds are the color at 12%, outlines at
  30%: `color-mix(in srgb, var(--color-primary) 12%, transparent)`.
- **Icons:** Material Icons (`<span class="material-icons">home</span>`,
  outlined via `material-icons-outlined`): 24px in rows, tabs and tiles, 20px
  in chips and action links, 16px beside small text, 14px in tag chips.

## Component patterns

<!-- component-patterns -->

## Rules

- Touch targets are at least 48px (`--size-min-touch-target`), and every
  icon-only control has a name.
- Sentence case ("Open now", "Delete account"), except the category groups and
  their chips, which are title case ("Food & Essentials"). "ZIP code" is always
  spelled that way.
- Dark mode: surfaces step up in lightness as they rise (background, card,
  tab bar) and cards take a 1px `--color-outline-variant` outline, since
  shadows don't show.
- iOS and Android look the same, except the sign-in buttons.
- Mobile only: no hover-only affordances, sidebars, or desktop navigation.
- Copy is short and plain. The app ships in English, Spanish, and Chinese, so
  leave room for strings about 30% longer.

## Example

```html
<div style="background: var(--color-facility-card); border-radius: var(--radius-md);
            box-shadow: var(--shadow-card); padding: var(--space-lg);">
  <div class="text-title-medium">Near North Health Service</div>
  <div class="text-body-medium" style="color: var(--color-on-surface-variant)">
    0.4 mi • Health center • Open
  </div>
  <div class="text-title-small" style="display: flex; flex-wrap: wrap;
      gap: var(--space-md); margin-top: var(--space-sm);">
    <span style="color: var(--color-primary-text); display: flex;
        align-items: center; gap: var(--space-xs);">
      <span class="material-icons" style="font-size: var(--icon-sm)">directions_walk</span>
      Walk in
    </span>
    <span style="color: var(--color-secondary); display: flex;
        align-items: center; gap: var(--space-xs);">
      <span class="material-icons-outlined" style="font-size: var(--icon-sm)">description</span>
      Bring 1 paper
    </span>
  </div>
</div>
```

<!-- brand-book:end -->
