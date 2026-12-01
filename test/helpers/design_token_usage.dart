/// What each design token is for, in the app as it is today. Keyed by its CSS
/// name (without `--`) or type class (without `.`).
///
/// `test/design_tokens_test.dart` writes these into `design/tokens.json` and
/// fails when a token has no note or a note has no token. Keep them to facts a
/// reader can check in `lib/`: a token nothing uses says so.
const designTokenUsage = <String, String>{
  // --- Brand ---------------------------------------------------------------
  'color-brand-reseda-green':
      'Brand reseda green, for fixed meanings: map cluster bubbles. Style UI '
          'with color-primary.',
  'color-brand-paynes-gray':
      "Brand Payne's gray, for fixed meanings: the icon on a honeydew tile. "
          'Style UI with color-secondary.',
  'color-brand-bittersweet':
      'Brand bittersweet; fills and icons only (2.7:1 on white, never text). '
          'Style UI with color-tertiary.',
  'color-brand-honeydew':
      'Brand honeydew, for fixed meanings: the icon tile on a light choice '
          'card. Facility rows and the tab bar reach it through '
          'color-facility-card and color-nav-bar.',

  // --- Categories ----------------------------------------------------------
  // Token names are older than three of the groups now using them.
  'color-category-health-care':
      'Health Care: map pins, quick-action icons, category tiles. Icons only; '
          'labels beside them stay color-on-surface. Pins keep the light '
          'value in dark mode.',
  'color-category-mental-health':
      'Mental Health & Recovery: map pins, quick-action icons, category '
          'tiles. Icons only; labels beside them stay color-on-surface. Pins '
          'keep the light value in dark mode.',
  'color-category-basic-needs':
      'Food & Essentials (the token keeps an older name): map pins, '
          'quick-action icons, category tiles. Icons only; labels beside them '
          'stay color-on-surface.',
  'color-category-housing-shelter':
      'Housing & Shelter: map pins, quick-action icons, category tiles. Icons '
          'only; labels beside them stay color-on-surface.',
  'color-category-community-resources':
      'Money, Jobs & Legal Help (the token keeps an older name): map pins, '
          'quick-action icons, category tiles. Icons only; labels beside them '
          'stay color-on-surface.',
  'color-category-specialized-services':
      'Family & Community (the token keeps an older name): map pins, '
          'quick-action icons, category tiles. Icons only; labels beside them '
          'stay color-on-surface. Pins keep the light value in dark mode.',
  'color-category-fallback':
      'Facilities with no known category: map pins and icons. Pins keep the '
          'light value in dark mode.',

  // --- Status --------------------------------------------------------------
  'color-status-favorite': 'The filled heart on a saved facility, and nothing '
      'else.',
  'color-status-warning':
      'Background of a non-blocking warning message, such as location access '
          'being off. White text on it is 4.7:1.',
  'color-status-user-location':
      'The "use my location" control: the platform location blue, matching '
          'the dot the map draws.',

  // --- Roles ---------------------------------------------------------------
  'color-background':
      'Page, app-bar and map results panel background; the ground for text in '
          'color-on-surface.',
  'color-card': 'Cards, inputs, filter chips, sheets and dialogs.',
  'color-nav-bar': 'The bottom tab bar.',
  'color-nav-indicator':
      "The pill behind the active tab's icon. The icon on it is "
          'color-tertiary-text in light mode and color-on-secondary-container '
          'in dark.',
  'color-primary':
      'Filled buttons (onboarding included), switches, progress, the '
          "secondary button's outline, the focused input and the "
          'selected-option outline. Text on it is color-on-primary.',
  'color-on-primary':
      'Text and icons on color-primary (4.5:1 light, 7.7:1 dark).',
  'color-primary-container':
      'The chip that opens the filter sheet, and its border.',
  'color-on-primary-container': 'Text and icons on color-primary-container.',
  'color-secondary':
      'Section headers, list icons, selected filter chips, onboarding titles '
          'and completed onboarding steps. Text on it is '
          'color-on-secondary.',
  'color-on-secondary': 'Text and icons on color-secondary.',
  'color-secondary-container':
      'The icon tile on a dark choice card; behind the active tab in dark '
          'mode, through color-nav-indicator.',
  'color-on-secondary-container':
      'Icons on color-secondary-container, the active tab icon in dark mode '
          'among them.',
  'color-tertiary':
      'Bittersweet fills and icons, such as a thumbs-down rating; never text. '
          'Colored text uses color-tertiary-text.',
  'color-on-tertiary':
      'Paired with color-tertiary by Material; the app sets nothing on it. '
          'White on bittersweet is 2.7:1, below the 4.5:1 text floor.',
  'color-primary-text':
      'Green text on color-background, color-card, color-nav-bar, '
          'color-facility-card and the onboarding gradient: text buttons, '
          'outlined-button labels, selected options, eligibility tags.',
  'color-tertiary-text':
      'Bittersweet text on color-background, color-card, color-nav-bar and '
          'color-facility-card: links, the active tab label, service tags.',
  'color-facility-card': 'Facility rows and the facility sheet.',
  'color-focus-ring': 'The ring a button draws while it holds keyboard focus.',
  'color-scrim': 'Behind sheets and dialogs.',
  'color-error':
      'Destructive actions and error text on color-background and color-card.',
  'color-on-error': 'Text and icons on color-error.',
  'color-surface': "Material's surface role, the same color as the page. Use "
      'color-background or color-card.',
  'color-on-surface':
      'Body text on color-background, color-card, color-facility-card and '
          'color-nav-bar; labels beside category icons.',
  'color-on-surface-variant':
      'Secondary text, trailing row values and inactive tabs on '
          'color-background, color-card, color-facility-card and '
          'color-nav-bar.',
  'color-surface-container-highest': "The lock tile on a guest's Profile.",
  'color-outline': 'Borders of inputs, filter chips and filter-sheet options.',
  'color-outline-variant':
      'Dividers between rows, the rule above the tab bar, onboarding steps '
          'still to come, and the 1px outline on dark-mode cards.',
  'color-inverse-surface': 'Background of a plain snack-bar message.',
  'color-on-inverse-surface': 'Text on a snack bar.',
  'gradient-onboarding':
      'Background of sign-in and every onboarding step, top to bottom.',

  // --- Opacity -------------------------------------------------------------
  'opacity-tint':
      'Selected options, tag chips and quick-action tiles: the color at 12%.',
  'opacity-tint-strong':
      'Category icon tiles and the status tile on a rating or request: the '
          'color at 18%.',
  'opacity-tint-border': 'Tag-chip outlines: the color at 30%.',
  'opacity-disabled': 'Disabled controls: their content at 38%.',
  'opacity-focus':
      "Keyboard-focus wash on rows and tiles, which can't carry a ring.",
  'opacity-on-surface-faded': 'color-on-surface at 50%. Nothing uses it today.',
  'opacity-on-surface-muted':
      "color-on-surface at 60%: the second line of a person's identity on "
          "Profile, an empty list's icon.",
  'opacity-on-surface-secondary': 'color-on-surface at 70%: coverage notices.',
  'opacity-on-surface-strong':
      'color-on-surface at 85%. Nothing uses it today.',

  // --- Spacing -------------------------------------------------------------
  'space-xxs': 'Spacing step: between a name and the caption under it.',
  'space-xs': 'Spacing step: tag-chip vertical padding, icon-to-label gaps.',
  'space-sm': 'Spacing step: tag-chip horizontal padding, gaps between chips.',
  'space-md': 'Spacing step: icon-to-text gaps in rows.',
  'space-lg': 'Spacing step: card padding.',
  'space-xl': 'Spacing step: between groups on a page.',
  'space-xxl': 'Spacing step: above a section header.',
  'space-xxxl': 'Spacing step: empty-state padding.',
  'space-huge': 'Spacing step: above the sign-in buttons.',
  'space-page-gutter': 'Side gutter of tabbed pages, cards and lists.',
  'space-onboarding-gutter': 'Side gutter of onboarding screens.',
  'space-sheet-gutter': 'Side gutter inside bottom sheets.',

  // --- Radius --------------------------------------------------------------
  'radius-sm': 'Buttons, inputs, filter-sheet options, category icon tiles.',
  'radius-md':
      'Cards, chips, quick-action tiles, the Home map preview, avatar tiles.',
  'radius-lg': 'Reserved: nothing uses it today.',
  'radius-xl': 'Dialogs; the top corners of sheets and the map results panel.',
  'radius-pill':
      'Pills: the map search bar, floating map buttons, sheet handles.',

  // --- Icons and sizes -----------------------------------------------------
  'icon-xs': 'Tag-chip icons.',
  'icon-sm': 'Icons beside small text: addresses, facts, coverage notices.',
  'icon-md': 'Icons in filter chips, filter-sheet options and action links.',
  'icon-lg': 'Default: tab bar, list rows, category tiles, quick actions.',
  'icon-xl': 'Icons on avatar tiles.',
  'icon-xxl': 'Icons in an empty list or panel.',
  'icon-hero': 'Icons of a full empty state and of the sign-in prompt.',
  'size-min-touch-target': 'Minimum touch target for every control.',
  'size-avatar':
      'Avatar tiles: the provider badge, a choice card, the guest lock.',
  'size-border': 'Default border width.',
  'size-border-selected': 'Selected-option and focused-input borders.',
  'size-handle-width': 'Sheet handle width.',
  'size-handle-height': 'Sheet handle height; onboarding progress segments.',
  'size-focus-ring-width': 'Focus ring width.',
  'size-focus-ring-gap': 'Gap between a control and its focus ring.',

  // --- Shadow --------------------------------------------------------------
  'shadow-card':
      'Resting containers on a page: Home lists, the Home map preview, filter '
          'chips.',
  'shadow-raised':
      'Pills floating over a map: the search bar, "Search this area", "Open '
          'map".',
  'shadow-sheet':
      'Sheets, the map results panel and sticky footers; casts upward.',

  // --- Motion --------------------------------------------------------------
  'motion-fast': 'Small state changes. No time at all under reduced motion.',
  'motion-medium':
      'Sheets and panels moving. No time at all under reduced motion.',
  'motion-curve': 'The one easing curve.',

  // --- Type ----------------------------------------------------------------
  'text-headline-medium': 'Onboarding titles.',
  'text-title-large':
      'Page section headings, the app bar, dialog titles, the map results '
          'heading.',
  'text-title-medium':
      'Empty-state and choice-card titles; headings inside an expanded '
          'facility card; the facility name in its sheet.',
  'text-title-small': 'List-row titles; section headers.',
  'text-body-large': 'List-tile titles, inputs, filter chips, lead paragraphs.',
  'text-body-medium': 'Default body text; trailing row values.',
  'text-body-small': 'Captions: place lines, helper text, notices.',
  'text-label-large': 'Buttons.',
  'text-label-medium':
      'Inline links and actions, quick-action labels, facility action '
          'buttons, onboarding step counts.',
  'text-label-small': 'Tag chips and hours.',
  'text-nav-label': 'Tab labels; the active one is 700.',
  'text-zip-input': 'The ZIP code input.',
};
