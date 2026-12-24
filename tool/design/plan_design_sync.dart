// Compares build/ds-bundle/ with what the "Beacon Design System" artifact
// holds, and prints what a sync would send.
//
//   dart run tool/design/plan_design_sync.dart <dir>
//
// <dir> holds the artifact's `project/` files, downloaded with the Artifact
// tool (read with `paths` and `out_dir`). Writes build/ds-bundle/send.json,
// the `files` argument of the publish. See .design-sync/NOTES.md.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

const _bundle = 'build/ds-bundle';

/// Kept by hand or by the artifact's page, so not being in the bundle doesn't
/// make them stale. The index is merged and sent last.
const _notOurs = {
  'project/design-system.json',
  'project/components/bundle.js',
  'project/assets/notes/MIGRATION-REPORT.md',
};

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('usage: plan_design_sync.dart <dir>');
    exit(64);
  }
  final remote = _hashes(args.single);
  final local = _hashes(_bundle);

  final added = <String>[];
  final changed = <String>[];
  for (final e in local.entries) {
    if (!remote.containsKey(e.key)) {
      added.add(e.key);
    } else if (remote[e.key] != e.value) {
      changed.add(e.key);
    }
  }
  final left = remote.keys
      .where((p) => p.startsWith('project/'))
      .where((p) => !local.containsKey(p) && !_notOurs.contains(p))
      .toList();

  void report(String title, List<String> paths) {
    stdout.writeln('$title (${paths.length})');
    for (final path in paths..sort()) {
      stdout.writeln('  $path');
    }
  }

  report('Add', added);
  report('Replace', changed);
  report('In the artifact only, left alone', left);
  File('$_bundle/send.json').writeAsStringSync(
    json.encode({
      for (final path in [...added, ...changed]) path: path,
    }),
  );
}

/// Every file under `<root>/project/`, by its path from `<root>`.
Map<String, String> _hashes(String root) => {
      for (final file in Directory('$root/project')
          .listSync(recursive: true)
          .whereType<File>())
        file.path.substring(root.length + 1):
            sha256.convert(file.readAsBytesSync()).toString(),
    };
