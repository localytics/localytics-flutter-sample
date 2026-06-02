// ignore_for_file: avoid_print
//
// Reads `.env` at the project root and writes
// `ios/Flutter/LocalyticsEnv.xcconfig` (gitignored) so Xcode can inject
// the iOS Localytics app key into `Info.plist` at build time.
//
// Run after creating or editing `.env`:
//
//   dart run tool/sync_env.dart
//
// Android picks up `.env` automatically — there's no separate sync step
// for it (see android/app/build.gradle.kts).

import 'dart:io';

const _iosKey = 'LOCALYTICS_IOS_APP_KEY';

void main() {
  final root = _findProjectRoot();
  if (root == null) {
    stderr.writeln(
      'Could not locate project root (no pubspec.yaml with '
      '"name: localytics_flutter_tester" found from ${Directory.current.path}).',
    );
    exitCode = 1;
    return;
  }

  final envFile = File('${root.path}/.env');
  if (!envFile.existsSync()) {
    stderr.writeln(
      'Missing ${envFile.path}\n'
      'Copy .env.example to .env and set your app keys.',
    );
    exitCode = 1;
    return;
  }

  final env = _parseDotEnv(envFile.readAsStringSync());
  final iosKey = env[_iosKey];
  if (iosKey == null || iosKey.isEmpty || iosKey == 'YOUR_IOS_APP_KEY') {
    stderr.writeln(
      '$_iosKey is missing, empty, or still the placeholder in '
      '${envFile.path}.',
    );
    exitCode = 1;
    return;
  }

  final xcconfig = File('${root.path}/ios/Flutter/LocalyticsEnv.xcconfig');
  xcconfig.parent.createSync(recursive: true);
  xcconfig.writeAsStringSync('''
// GENERATED — do not edit by hand.
// Source: .env (LOCALYTICS_IOS_APP_KEY)
// Regenerate: dart run tool/sync_env.dart

LOCALYTICS_APP_KEY=$iosKey
''');
  print('Wrote ${xcconfig.path}');
}

Directory? _findProjectRoot() {
  var dir = Directory.current;
  while (true) {
    final pubspec = File('${dir.path}/pubspec.yaml');
    if (pubspec.existsSync() &&
        pubspec
            .readAsStringSync()
            .contains('name: localytics_flutter_tester')) {
      return dir;
    }
    final parent = dir.parent;
    if (parent.path == dir.path) return null;
    dir = parent;
  }
}

Map<String, String> _parseDotEnv(String contents) {
  final map = <String, String>{};
  for (final line in contents.split('\n')) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    final eq = trimmed.indexOf('=');
    if (eq <= 0) continue;
    final key = trimmed.substring(0, eq).trim();
    var value = trimmed.substring(eq + 1).trim();
    if ((value.startsWith('"') && value.endsWith('"')) ||
        (value.startsWith("'") && value.endsWith("'"))) {
      value = value.substring(1, value.length - 1);
    }
    map[key] = value;
  }
  return map;
}
