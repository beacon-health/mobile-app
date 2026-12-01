// Builds the "Beacon Design System" artifact's files into
// build/ds-bundle/project/.
//
//   dart run tool/build_design_bundle.dart [--skip-render]
//
// Beacon's components are Flutter, so the artifact holds the generated tokens
// (design/tokens.json), Inter, the brand book (design/README.md), one set of
// guidelines per card (design/components/), and reference cards made from real
// renders: tool/design/render_references_test.dart for widgets and screens,
// and .design-sync/captures/ for Home and Map (which need Google Maps). Every
// token and type class the docs or cards mention is checked against the tokens
// before this exits. See .design-sync/NOTES.md.
//
// Markup is built from adjacent string literals on purpose; whitespace between
// tags doesn't matter in HTML.
// ignore_for_file: no_adjacent_strings_in_list
import 'dart:convert';
import 'dart:io';

const _out = 'build/ds-bundle/project';
const _renders = 'build/design_references';
const _captures = '.design-sync/captures';
const _mapKitCss = '.design-sync/map-kit.css';
const _guidelines = 'design/components';

/// The artifact's name. The first line of its tokens.css has to carry it.
const _title = 'Beacon Design System';

typedef _Json = Map<String, dynamic>;

Future<void> main(List<String> args) async {
  if (!args.contains('--skip-render')) {
    stdout.writeln('Rendering Flutter references…');
    final result = await Process.run(
      'flutter',
      ['test', 'tool/design/render_references_test.dart'],
      runInShell: true,
    );
    if (result.exitCode != 0) {
      stderr
        ..write(result.stdout)
        ..write(result.stderr);
      exit(result.exitCode);
    }
  }

  final tokens =
      json.decode(File('design/tokens.json').readAsStringSync()) as _Json;
  final out = Directory(_out);
  if (out.existsSync()) out.deleteSync(recursive: true);

  // Tokens. tokens.json is the artifact's own format; tokens/tokens.json is
  // ours as it stands, and tokens/tokens.css what the artifact's format has no
  // place for.
  final artifactTokens = _artifactTokens(tokens);
  _write(
    'tokens.json',
    '${const JsonEncoder.withIndent('  ').convert(artifactTokens)}\n',
  );
  _write('tokens.css', _tokensCss(artifactTokens));
  _write('tokens/tokens.css', _extraTokensCss(tokens));
  _copy('design/tokens.json', 'tokens/tokens.json');
  for (final font in Directory('assets/fonts/inter').listSync()) {
    _copy(font.path, 'fonts/${_name(font.path)}');
  }
  _write('styles.css', _stylesCss);
  _write('components/bundle.css', _bundleCss);
  _write('guidelines/card.css', _cardCss);

  // Map kit: real map backgrounds and pins, usable inside designs because
  // styles.css imports map-kit.css (designs get only that import closure).
  _copy(_mapKitCss, 'map/map-kit.css');
  final pins = Directory('$_renders/map/pins');
  final backgrounds = Directory(_captures)
      .listSync()
      .whereType<File>()
      .where((f) => _name(f.path).startsWith('map_bg_'))
      .toList();
  if (!pins.existsSync() || backgrounds.isEmpty) {
    stderr.writeln(
      'Map kit assets missing — run without --skip-render, and '
      'tool/design/capture_map_backgrounds.dart for the backgrounds.',
    );
    exit(1);
  }
  for (final pin in pins.listSync().whereType<File>()) {
    _copy(pin.path, 'map/pins/${_name(pin.path)}');
  }
  for (final bg in backgrounds) {
    _copy(bg.path, 'map/backgrounds/${_name(bg.path).substring(7)}');
  }

  // Reference images: Flutter renders plus device captures.
  for (final dir in [_renders, _captures]) {
    if (!Directory(dir).existsSync()) {
      stderr.writeln('$dir is missing — run without --skip-render.');
      exit(1);
    }
    for (final file in Directory(dir).listSync().whereType<File>()) {
      if (file.path.endsWith('.png')) {
        _copy(file.path, 'guidelines/references/${_name(file.path)}');
      }
    }
  }

  for (final card in _cards) {
    _copy(
      '$_guidelines/${card.name}.md',
      'components/${card.name}/README.md',
    );
    _write('components/${card.name}/preview.html', card.html);
  }
  _write('components/Cover/preview.html', _cover(tokens));
  _write('guidelines/index.md', _guidelinesIndex());
  _write('README.md', _readme());

  _validate();
  stdout.writeln('Built $_out (${_cards.length} cards and the cover).');
}

// --- Files -----------------------------------------------------------------

void _write(String path, String contents) {
  File('$_out/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(contents);
}

void _copy(String from, String to) {
  File('$_out/$to').parent.createSync(recursive: true);
  File(from).copySync('$_out/$to');
}

String _name(String path) => path.split('/').last;

String _esc(String s) => const HtmlEscape().convert(s);

String _kebab(String camel) => camel.replaceAllMapped(
      RegExp('[A-Z]'),
      (m) => '-${m[0]!.toLowerCase()}',
    );

const _stylesCss = '''
/* Beacon design system entry. Tokens are generated from the Flutter app
   (lib/core/theme/) — see README.md. */
@import url("https://fonts.googleapis.com/icon?family=Material+Icons|Material+Icons+Outlined");
@import "./tokens.css";
@import "./tokens/tokens.css";
@import "./map/map-kit.css";

*, *::before, *::after { box-sizing: border-box; }
body { margin: 0; -webkit-font-smoothing: antialiased; }
''';

const _bundleCss = '''
/* Beacon — loaded after tokens.css: Material Icons, the values tokens.json
   has no place for (onboarding gradient, motion), and the map kit. */
@import url("https://fonts.googleapis.com/icon?family=Material+Icons|Material+Icons+Outlined");
@import url("../tokens/tokens.css");
@import url("../map/map-kit.css");

*, *::before, *::after { box-sizing: border-box; }
body { margin: 0; -webkit-font-smoothing: antialiased; }
''';

const _cardCss = '''
body { padding: var(--space-xxl); }
h1 { margin: 0 0 var(--space-xs); }
h2 { margin: var(--space-xxl) 0 var(--space-md); }
.lede { margin: 0 0 var(--space-lg); color: var(--color-on-surface-variant);
  max-width: 720px; }
.grid { display: grid; gap: var(--space-md);
  grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); }
.swatch { border-radius: var(--radius-md); overflow: hidden;
  border: 1px solid var(--color-outline-variant); background: var(--color-card); }
.swatch .chip { height: 56px; }
.swatch .meta { padding: var(--space-sm); }
.meta code, td code { font-size: 11px; color: var(--color-on-surface-variant); }
.pair { display: flex; flex-wrap: wrap; gap: var(--space-xl);
  align-items: flex-start; }
.pair figure { margin: 0; }
.pair img { width: 390px; max-width: 100%; border-radius: var(--radius-lg);
  border: 1px solid var(--color-outline-variant); display: block; }
.pair figcaption { margin-top: var(--space-xs);
  color: var(--color-on-surface-variant); }
.phone img { width: 300px; }
ul.spec { max-width: 760px; padding-left: var(--space-lg); }
ul.spec li { margin: var(--space-xs) 0; }
table { border-collapse: collapse; }
td { padding: var(--space-sm) var(--space-lg) var(--space-sm) 0;
  vertical-align: middle; border-bottom: 1px solid var(--color-outline-variant); }
.bar { height: 12px; background: var(--color-primary);
  border-radius: var(--radius-pill); }
.box { width: 96px; height: 64px; background: var(--color-card);
  border: 1px solid var(--color-outline-variant); }
''';

// --- Tokens ----------------------------------------------------------------

/// design/tokens.json in the artifact's format: lists of named tokens, a value
/// per theme where the two differ, and the usage note beside each.
_Json _artifactTokens(_Json tokens) {
  final color = tokens['color'] as _Json;
  final usage = tokens['usage'] as _Json;
  _Json token(String name, Object value) =>
      {'name': name, 'value': value, 'usage': usage[name]};
  String hex(Object? value) => (value! as String).toLowerCase();

  final categoryDark = color['categoryDark'] as _Json;
  final light = color['light'] as _Json;
  final dark = color['dark'] as _Json;
  _Json family(String group, String prefix, [String unit = 'px']) => {
        'tokens': [
          for (final e in (tokens[group] as _Json).entries)
            token('$prefix-${_kebab(e.key)}', '${e.value}$unit'),
        ],
      };
  final typography = tokens['typography'] as _Json;
  _Json typeGroup(String name, String key) => {
        'name': name,
        'family': 'family',
        'styles': [
          for (final e in (typography[key] as _Json).entries)
            {
              'name': 'text-${_kebab(e.key)}',
              'fontSize': '${(e.value as _Json)['fontSize']}px',
              'fontWeight': (e.value as _Json)['fontWeight'],
              if ((e.value as _Json)['lineHeight'] case final num height)
                'lineHeight': height,
              if ((e.value as _Json)['letterSpacing'] case final num spacing)
                'letterSpacing': '${spacing}px',
              'usage': usage['text-${_kebab(e.key)}'],
            },
        ],
      };

  return {
    'name': _title,
    'version': 1,
    'color': {
      'themes': [
        {'id': 'light', 'name': 'Light'},
        {'id': 'dark', 'name': 'Dark'},
      ],
      'tokens': [
        for (final e in (color['brand'] as _Json).entries)
          token('color-brand-${_kebab(e.key)}', hex(e.value)),
        for (final e in (color['category'] as _Json).entries)
          token(
            'color-category-${_kebab(e.key)}',
            categoryDark.containsKey(e.key)
                ? {'light': hex(e.value), 'dark': hex(categoryDark[e.key])}
                : hex(e.value),
          ),
        for (final e in (color['status'] as _Json).entries)
          token('color-status-${_kebab(e.key)}', hex(e.value)),
        for (final e in light.entries)
          token(
            'color-${_kebab(e.key)}',
            {'light': hex(e.value), 'dark': hex(dark[e.key])},
          ),
      ],
    },
    'type': {
      'fonts': [
        for (final (weight, file) in _fontFiles)
          {
            'family': typography['fontFamily'],
            'file': 'fonts/$file',
            'weight': '$weight',
            'style': 'normal',
          },
      ],
      'families': {
        'family': "'${typography['fontFamily']}', system-ui, -apple-system, "
            "'Segoe UI', Roboto, sans-serif",
      },
      'groups': [typeGroup('Roles', 'roles'), typeGroup('Special', 'special')],
    },
    'spacing': family('spacing', 'space'),
    'radius': family('radius', 'radius'),
    'shadow': {
      'tokens': [
        for (final e in (tokens['shadow'] as _Json).entries)
          token(
            'shadow-${e.key}',
            (e.value as List)
                .cast<_Json>()
                .map((s) => '${s['offsetX']}px ${s['offsetY']}px '
                    '${s['blur']}px ${hex(s['color'])}')
                .join(', '),
          ),
      ],
    },
    'opacity': family('opacity', 'opacity', ''),
    'iconSize': family('iconSize', 'icon'),
    'size': family('size', 'size'),
  };
}

const _fontFiles = [
  (400, 'Inter-Regular.ttf'),
  (500, 'Inter-Medium.ttf'),
  (600, 'Inter-SemiBold.ttf'),
  (700, 'Inter-Bold.ttf'),
];

/// tokens.css, laid out as the artifact's page compiles it from tokens.json.
String _tokensCss(_Json tokens) {
  List<_Json> list(String family) =>
      ((tokens[family] as _Json)['tokens'] as List).cast<_Json>();
  final b = StringBuffer()
    ..writeln('/* $_title — generated from tokens.json */')
    ..writeln(':root, [data-theme="light"] {');
  for (final t in [...list('color'), ...list('shadow')]) {
    final value = t['value'];
    b.writeln('  --${t['name']}: ${value is Map ? value['light'] : value};');
  }
  b
    ..writeln('}')
    ..writeln('[data-theme="dark"] {');
  for (final t in list('color')) {
    if (t['value'] case {'dark': final Object dark}) {
      b.writeln('  --${t['name']}: $dark;');
    }
  }
  b
    ..writeln('}')
    ..writeln(':root {');
  for (final family in ['spacing', 'radius', 'opacity', 'iconSize', 'size']) {
    for (final t in list(family)) {
      b.writeln('  --${t['name']}: ${t['value']};');
    }
  }
  final type = tokens['type'] as _Json;
  b
    ..writeln('  --font-family: ${(type['families'] as _Json)['family']};')
    ..writeln('}');
  for (final group in (type['groups'] as List).cast<_Json>()) {
    for (final s in (group['styles'] as List).cast<_Json>()) {
      b
        ..write('.${s['name']} { font-family: var(--font-family); '
            'font-size: ${s['fontSize']}; font-weight: ${s['fontWeight']};')
        ..write(
          s['lineHeight'] == null ? '' : ' line-height: ${s['lineHeight']};',
        )
        ..write(
          s['letterSpacing'] == null
              ? ''
              : ' letter-spacing: ${s['letterSpacing']};',
        )
        ..writeln(' }');
    }
  }
  for (final f in (type['fonts'] as List).cast<_Json>()) {
    b.writeln('@font-face { font-family: "${f['family']}"; '
        'src: url("${f['file']}") format("truetype"); '
        'font-weight: ${f['weight']}; font-style: ${f['style']}; '
        'font-display: swap; }');
  }
  return b.toString();
}

/// What the artifact's tokens.json has no place for: the gradient and motion.
String _extraTokensCss(_Json tokens) {
  final gradient = (tokens['color'] as _Json)['gradient'] as _Json;
  final motion = tokens['motion'] as _Json;
  String stops(String key) => (gradient[key] as List).join(', ');
  return '''
/* Generated from lib/core/theme/ by test/design_tokens_test.dart.
 * Do not edit; change the Dart tokens and regenerate with:
 *   flutter test test/design_tokens_test.dart --update-goldens
 */

:root {
  --gradient-onboarding: linear-gradient(180deg, ${stops('onboardingLight')}); /* @kind color */
  --motion-fast: ${motion['fastMs']}ms; /* @kind other */
  --motion-medium: ${motion['mediumMs']}ms; /* @kind other */
  --motion-curve: ${motion['curve']}; /* @kind other */
}

:root[data-theme="dark"] {
  --gradient-onboarding: linear-gradient(180deg, ${stops('onboardingDark')}); /* @kind color */
}

body {
  font-family: var(--font-family);
  background: var(--color-background);
  color: var(--color-on-surface);
}
''';
}

// --- Cover -----------------------------------------------------------------

/// The cover above the brand book: the palette as blocks, a beacon's beam over
/// one of them, and the name. Colors are token references; the geometry is
/// computed from the spacing and radius scales.
String _cover(_Json tokens) {
  final spacing = tokens['spacing'] as _Json;
  final pitch = spacing['huge'] as int;
  final gap = spacing['sm'] as int;
  final bleed = spacing['xl'] as int;
  final strings =
      json.decode(File('lib/l10n/app_en.arb').readAsStringSync()) as _Json;

  const width = 960;
  const band = 112;
  // Widths between the page's edges; the outer two also bleed off the sides.
  const reseda = 384;
  const gray = 280;
  const bitter = 96;
  final grayX = reseda + gap;
  final bitterX = grayX + gray + gap;
  final reliefX = bitterX + bitter + gap;
  final height = band + bleed;
  final arcs = [
    for (var r = pitch; r <= pitch * 5; r += pitch)
      '      <path class="beam" d="M${grayX + r} $band '
          'A$r $r 0 0 0 $grayX ${band - r}"/>',
  ].join('\n');
  String rect(String color, int x, int w) =>
      '<rect class="$color block" x="$x" y="-$bleed" width="$w" '
      'height="$height"/>';

  return '''
<!-- @dsCard height=288 -->
<!doctype html>
<html><head><meta charset="utf-8">
<style>
  html, body { margin: 0; height: 100%; }
  body { background: var(--color-background); font-family: var(--font-family); }
  .cover { position: relative; width: ${width}px; height: 288px; overflow: hidden; background: var(--color-background); }
  .cover svg { position: absolute; left: 0; top: 0; }
  .reseda { fill: var(--color-brand-reseda-green); }
  .gray { fill: var(--color-brand-paynes-gray); }
  .bitter { fill: var(--color-brand-bittersweet); }
  .relief { fill: var(--color-primary-container); }
  .block { rx: var(--radius-xl); ry: var(--radius-xl); }
  .beam { fill: none; stroke: var(--color-brand-honeydew); stroke-width: var(--size-border-selected); }
  .text { position: absolute; left: var(--space-huge); top: 160px; }
  .name { margin: 0; font-size: 64px; font-weight: 700; line-height: .95; letter-spacing: -0.5px; color: var(--color-on-surface); white-space: nowrap; }
  .tagline { margin: var(--space-sm) 0 0; font-size: 14px; line-height: 1.4; color: var(--color-on-surface-variant); }
</style>
</head><body>
<div class="cover">
  <svg width="$width" height="$band" viewBox="0 0 $width $band" aria-hidden="true">
    <!-- blocks: brand-reseda-green, brand-paynes-gray, brand-bittersweet, primary-container; all ${height}h, bleeding off the top by space-xl (and the outer two off the sides) -->
    <!-- arrangement: top-band skeleton (the name is too wide for its zone); a strip of unequal bands, a space-sm gap between them -->
    <!-- pattern: literal motif, arcs — a beacon's beam: five quarter-arcs in brand-honeydew radiating from the gray block's bottom-left corner, clipped to it -->
    <!-- scales: arc pitch space-huge; gaps space-sm; corners radius-xl; arc stroke size-border-selected -->
    <defs><clipPath id="g">${rect('gray', grayX, gray).replaceFirst('gray block', 'block')}</clipPath></defs>
    ${rect('reseda', -bleed, reseda + bleed)}
    ${rect('gray', grayX, gray)}
    ${rect('bitter', bitterX, bitter)}
    ${rect('relief', reliefX, width + bleed - reliefX)}
    <g clip-path="url(#g)">
$arcs
    </g>
  </svg>
  <div class="text">
    <h1 class="name">Beacon design system</h1>
    <p class="tagline">${_esc(strings['brandTagline'] as String)}</p>
  </div>
</div>
</body></html>
''';
}

// --- Cards -----------------------------------------------------------------

/// A component's card: reference renders under the first paragraph of its
/// guidelines. The guidelines say how to use it, so the card doesn't repeat
/// them.
class _Card {
  const _Card(
    this.name,
    this.title,
    this.body, {
    this.group = 'Components',
    this.width = 1000,
    this.height = 800,
  });

  final String name;
  final String group;
  final String title;
  final String body;
  final int width;
  final int height;

  /// A screen rather than a component.
  bool get isPage => group == 'Screens';

  String get _guideline =>
      File('$_guidelines/$name.md').readAsStringSync().trim();

  /// The paragraph between the title and the first section.
  String get lede =>
      _guideline.split('\n## ').first.split('\n').skip(1).join(' ').trim();

  /// The Usage section, or nothing.
  String get usage {
    final parts = _guideline.split('\n## Usage\n');
    return parts.length == 1 ? '' : parts[1].trim();
  }

  String get html {
    final text = _esc(lede).replaceAllMapped(
      RegExp('`([^`]+)`'),
      (m) => '<code>${m[1]}</code>',
    );
    return '''
<!-- @dsCard group="$group" width=$width height=$height${isPage ? ' page' : ''} -->
<!doctype html>
<html><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Beacon · ${_esc(title)}</title>
<link rel="stylesheet" href="../../styles.css">
<link rel="stylesheet" href="../../guidelines/card.css">
</head><body>
<h1 class="text-title-large">${_esc(title)}</h1>
<p class="lede text-body-medium">$text</p>
$body
</body></html>
''';
  }
}

/// Reference images, as (file, caption), side by side.
String _figures(List<(String, String)> images, {bool phone = false}) {
  final figures = images.map(
    (i) => '<figure><img src="../../guidelines/references/${i.$1}.png" '
        'alt="${_esc(i.$2)}"><figcaption class="text-body-small">'
        '${_esc(i.$2)}</figcaption></figure>',
  );
  return '<div class="pair${phone ? ' phone' : ''}">${figures.join()}</div>';
}

String _component(String name) => _figures([
      ('component_${name}_light', 'Light'),
      ('component_${name}_dark', 'Dark'),
    ]);

String _screen(String name) => _figures(
      [('screen_${name}_light', 'Light'), ('screen_${name}_dark', 'Dark')],
      phone: true,
    );

final List<_Card> _cards = [
  _Card('Buttons', 'Buttons', _component('buttons')),
  _Card('Chips', 'Chips and selection', _component('chips')),
  _Card(
    'Lists',
    'Lists, fields, and dialogs',
    _component('lists'),
    height: 1100,
  ),
  _Card(
    'FacilityCard',
    'Facility card',
    _component('facility_card'),
    height: 1100,
  ),
  _Card('Feedback', 'Empty states and sheets', _component('feedback')),
  _Card(
    'Navigation',
    'App bar and tab bar',
    _component('navigation'),
    height: 600,
  ),
  const _Card(
    'MapKit',
    'Map kit',
    _mapKitBody,
    group: 'Map',
    width: 1300,
    height: 1200,
  ),
  _Card(
    'SignIn',
    'Sign in',
    _figures(
      [
        ('screen_login_ios_light', 'iOS'),
        ('screen_login_light', 'Android'),
        ('screen_login_ios_dark', 'iOS, dark'),
        ('screen_login_dark', 'Android, dark'),
      ],
      phone: true,
    ),
    group: 'Screens',
    width: 1300,
    height: 900,
  ),
  for (final (name, title, file) in const [
    ('LocationChoice', 'Location choice', 'location_choice'),
    ('ZipEntry', 'ZIP entry', 'zip_entry'),
    ('Eligibility', 'Eligibility onboarding', 'eligibility_onboarding'),
    ('Settings', 'Settings', 'settings'),
    ('ProfileGuest', 'Profile (guest)', 'profile_guest'),
  ])
    _Card(name, title, _screen(file), group: 'Screens', height: 900),
  _Card(
    'HomeAndMap',
    'Home and Map',
    _figures(
      [
        ('home_light', 'Home'),
        ('home_dark', 'Home, dark'),
        ('map_dark', 'Map, dark'),
        ('map_facility_dark', 'Map, pin selected'),
      ],
      phone: true,
    ),
    group: 'Screens',
    width: 1300,
    height: 900,
  ),
];

const _mapKitBody = '''
<h2 class="text-title-medium">Composed example</h2>
<div class="pair">
<div class="beacon-map beacon-map--neighborhood"
    style="border-radius: var(--radius-lg); --map-inset-bottom: 96px">
  <span class="beacon-pin beacon-pin--community-resources" style="left:180px;top:250px"></span>
  <span class="beacon-pin beacon-pin--mental-health" style="left:292px;top:292px"></span>
  <span class="beacon-pin beacon-pin--health-care" style="left:118px;top:338px"></span>
  <span class="beacon-pin-label" style="left:118px;top:338px">Near North Health Service</span>
  <span class="beacon-pin beacon-pin--basic-needs" style="left:232px;top:402px"></span>
  <span class="beacon-pin beacon-pin--housing-shelter" style="left:84px;top:470px"></span>
  <span class="beacon-cluster beacon-cluster--medium" style="left:300px;top:500px">12</span>
  <div style="position:absolute;left:var(--space-sm);right:var(--space-sm);top:54px;
      height:48px;display:flex;align-items:center;gap:var(--space-md);
      padding:0 var(--space-lg);background:var(--color-card);
      border-radius:var(--radius-pill);box-shadow:var(--shadow-raised)">
    <span class="material-icons" style="color:var(--color-on-surface-variant)">search</span>
    <span class="text-body-large" style="color:var(--color-on-surface-variant)">Search for resources</span>
  </div>
  <div style="position:absolute;left:0;right:0;bottom:0;height:96px;
      padding-top:var(--space-sm);text-align:center;
      background:var(--color-background);box-shadow:var(--shadow-sheet);
      border-radius:var(--radius-xl) var(--radius-xl) 0 0">
    <div style="width:40px;height:4px;margin:0 auto var(--space-sm);
        border-radius:var(--radius-pill);
        background:color-mix(in srgb, var(--color-on-surface) 20%, transparent)"></div>
    <span class="text-title-large">Resources near you</span>
  </div>
</div>
</div>
<h2 class="text-title-medium">Backgrounds</h2>
<div class="pair phone">
<figure><img src="../../map/backgrounds/light_neighborhood.jpg" alt=""><figcaption class="text-body-small">--neighborhood</figcaption></figure>
<figure><img src="../../map/backgrounds/light_city.jpg" alt=""><figcaption class="text-body-small">--city</figcaption></figure>
<figure><img src="../../map/backgrounds/dark_neighborhood.jpg" alt=""><figcaption class="text-body-small">--neighborhood, dark</figcaption></figure>
<figure><img src="../../map/backgrounds/dark_city.jpg" alt=""><figcaption class="text-body-small">--city, dark</figcaption></figure>
</div>
<h2 class="text-title-medium">Pins and clusters</h2>
<div class="pair" style="align-items:center">
<img src="../../map/pins/pin_health-care.png" alt="" style="width:34px;border:0">
<img src="../../map/pins/pin_mental-health.png" alt="" style="width:34px;border:0">
<img src="../../map/pins/pin_basic-needs.png" alt="" style="width:34px;border:0">
<img src="../../map/pins/pin_housing-shelter.png" alt="" style="width:34px;border:0">
<img src="../../map/pins/pin_community-resources.png" alt="" style="width:34px;border:0">
<img src="../../map/pins/pin_specialized-services.png" alt="" style="width:34px;border:0">
<img src="../../map/pins/pin_fallback.png" alt="" style="width:34px;border:0">
<img src="../../map/pins/pin_labeled_example.png" alt="" style="width:80px;border:0">
</div>
<p class="text-body-small" style="color:var(--color-on-surface-variant)">
App bitmaps (left of each pair) vs. <code>.beacon-cluster</code> (right):</p>
<div class="pair" style="align-items:center">
<img src="../../map/pins/cluster_7.png" alt="" style="width:30px;border:0">
<div style="position:relative;width:40px;height:40px"><span class="beacon-cluster" style="left:20px;top:20px">7</span></div>
<img src="../../map/pins/cluster_42.png" alt="" style="width:37px;border:0">
<div style="position:relative;width:44px;height:44px"><span class="beacon-cluster beacon-cluster--medium" style="left:22px;top:22px">42</span></div>
<img src="../../map/pins/cluster_180.png" alt="" style="width:43px;border:0">
<div style="position:relative;width:50px;height:50px"><span class="beacon-cluster beacon-cluster--large" style="left:25px;top:25px">180</span></div>
</div>
''';

// --- README ----------------------------------------------------------------

String _guidelinesIndex() {
  final lines = _cards.map(
    (c) => '- `../components/${c.name}/preview.html` — ${c.title} '
        '(${c.group})',
  );
  return '# Guidelines\n\nReference cards rendered from the Flutter app.\n\n'
      '${lines.join('\n')}\n';
}

/// design/README.md's brand book, with the components' Usage sections in it,
/// then where the artifact's files are. The last section is the one the
/// artifact's page writes about itself when it can be edited there.
String _readme() {
  final source = File('design/README.md').readAsStringSync();
  const start = '<!-- brand-book:start -->';
  const end = '<!-- brand-book:end -->';
  const patterns = '<!-- component-patterns -->';
  if (!source.contains(start) ||
      !source.contains(end) ||
      !source.contains(patterns)) {
    stderr.writeln('design/README.md has lost a brand-book marker.');
    exit(1);
  }
  final mapKit = _cards.firstWhere((c) => c.name == 'MapKit');
  final usages = [
    for (final card in _cards)
      if (card != mapKit && card.usage.isNotEmpty) card.usage,
  ].join('\n');
  final book = source
      .substring(source.indexOf(start) + start.length, source.indexOf(end))
      .trim()
      .replaceFirst('## Brand book', '# Beacon design system')
      .replaceFirst(
        patterns,
        '$usages\n\n## Map screens\n\n${mapKit.usage}',
      );
  final index = _cards
      .map((c) => '- `components/${c.name}/preview.html` — ${c.title}')
      .join('\n');
  final fonts = _fontFiles.map((f) => '`project/fonts/${f.$2}`').toList();
  final pictures = RegExp(r'url\("\./([^"]+)"\)')
      .allMatches(File(_mapKitCss).readAsStringSync())
      .map((m) => '`project/map/${m[1]}`')
      .toList();
  return '''
$book

## Where things are

- `styles.css` — the one stylesheet to link; imports `tokens.css`,
  `tokens/tokens.css`, the map kit, Inter (`fonts/`), and Material Icons.
- `tokens.json` / `tokens.css` — every token with its usage note, generated
  from the Flutter app's `lib/core/theme/`. Dark roles apply under
  `data-theme="dark"`. `tokens/tokens.css` adds the onboarding gradient and
  motion.
- `map/map-kit.css` — the map kit's classes (`.beacon-map`, `.beacon-pin`,
  `.beacon-pin-label`, `.beacon-cluster`), with real map backgrounds in
  `map/backgrounds/` and the app's pin bitmaps in `map/pins/`.
- Guidelines for each component: the README.md beside its card.
- Cards:
$index

---

## Consuming this system (generated — do not edit)

- **Slides deck:** copy ${_and(fonts)} to the same path under the deck’s `project/ds/<folder>/`, and name each in the deck’s faces; a deck loads no stylesheet or script of the system. `project/tokens.json` holds the colors, type styles, spacing and radii as data.
- **Design canvas:** copy `project/tokens.css`, `project/components/bundle.css`, `project/tokens/tokens.css`, `project/map/map-kit.css` and `project/styles.css` in full, each to the same path under the canvas’s `project/ds/<folder>/` (`project/styles.css` lands on `project/ds/<folder>/styles.css`). Load the stylesheets in this order. `project/tokens.json` holds the same tokens as data. A stylesheet names these fonts and pictures by relative path: ${_and([
        ...fonts,
        ...pictures
      ])}. Copy each to the same path under the canvas’s `project/ds/<folder>/` too. There is no component bundle to mount: compose components from the patterns above.
''';
}

String _and(List<String> items) =>
    '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}';

// --- Checks ----------------------------------------------------------------

/// Custom-property prefixes design/tokens.css defines.
const _tokenFamilies =
    'color|space|radius|shadow|icon|size|opacity|motion|font|gradient';

void _validate() {
  final css = [
    for (final path in ['tokens.css', 'tokens/tokens.css'])
      File('$_out/$path').readAsStringSync(),
  ].join('\n');
  final defined =
      RegExp('(--[a-z0-9-]+):').allMatches(css).map((m) => m[1]!).toSet();
  final problems = <String>[];

  // Same tokens, same values, as the file CI holds to the Dart code.
  final source = RegExp('(--[a-z0-9-]+):')
      .allMatches(File('design/tokens.css').readAsStringSync())
      .map((m) => m[1]!)
      .toSet();
  for (final name in source.difference(defined)) {
    problems.add('tokens: $name is in design/tokens.css but not the bundle');
  }
  for (final name in defined.difference(source)) {
    problems.add('tokens: $name is in the bundle but not design/tokens.css');
  }

  final mapKit = File('$_out/map/map-kit.css').readAsStringSync();
  final classes = {
    ...RegExp(r'\.(text-[a-z-]+) \{').allMatches(css).map((m) => m[1]!),
    ...RegExp(r'\.(beacon-[a-z-]+)\b').allMatches(mapKit).map((m) => m[1]!),
  };
  void check(String where, String text) {
    // Only token families are checked: `--neighborhood` in
    // `.beacon-map--neighborhood` is a class modifier, not a variable.
    final tokenName = RegExp(
      '(?<![\\w-])--(?:$_tokenFamilies)(?:-[a-z0-9]+)*',
    );
    for (final m in tokenName.allMatches(text)) {
      // A family written as "--color-category-*" is a pattern, not a name.
      final rest = text.substring(m.end);
      if (rest.startsWith('-*') || rest.startsWith('*')) continue;
      if (!defined.contains(m[0])) problems.add('$where: unknown ${m[0]}');
    }
    for (final m
        in RegExp(r'\.((?:text|beacon)-[a-z]+(?:-[a-z]+)*)').allMatches(text)) {
      if (!classes.contains(m[1])) problems.add('$where: unknown .${m[1]}');
    }
    // Class attributes too (the map kit card uses the classes directly).
    for (final m in RegExp('class="([^"]+)"').allMatches(text)) {
      for (final name in m[1]!.split(' ')) {
        if ((name.startsWith('beacon-') || name.startsWith('text-')) &&
            !classes.contains(name)) {
          problems.add('$where: unknown class $name');
        }
      }
    }
    for (final m in RegExp('src="([^"]+)"').allMatches(text)) {
      final ref = File(
        Uri.file('$_out/$where').resolve(m[1]!).toFilePath(),
      );
      if (!ref.existsSync()) problems.add('$where: missing ${m[1]}');
    }
  }

  final cards = {
    for (final card in _cards) 'components/${card.name}/preview.html',
    'components/Cover/preview.html',
  };
  for (final path in cards) {
    final html = File('$_out/$path').readAsStringSync();
    if (!html.startsWith('<!-- @dsCard ')) {
      problems.add('$path: first line is not a @dsCard marker');
    }
    check(path, html);
  }
  final documented = Directory(_guidelines)
      .listSync()
      .map((f) => _name(f.path))
      .where((name) => name.endsWith('.md'))
      .toSet();
  for (final name
      in documented.difference({for (final c in _cards) '${c.name}.md'})) {
    problems.add('$_guidelines/$name has no card');
  }
  for (final card in _cards) {
    final path = 'components/${card.name}/README.md';
    check(path, File('$_out/$path').readAsStringSync());
  }
  check('README.md', File('$_out/README.md').readAsStringSync());
  check('tokens.json', File('$_out/tokens.json').readAsStringSync());
  check('map/map-kit.css', mapKit);
  for (final m in RegExp(r'url\("\./([^"]+)"\)').allMatches(mapKit)) {
    if (!File('$_out/map/${m[1]}').existsSync()) {
      problems.add('map/map-kit.css: missing ${m[1]}');
    }
  }

  if (problems.isNotEmpty) {
    stderr.writeln(problems.join('\n'));
    exit(1);
  }
}
