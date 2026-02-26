import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('flutter_app stays isolated from pwa sources and toolchain', () {
    final root = Directory.current.path;
    final libDir = Directory(p.join(root, 'lib'));
    final pubspecFile = File(p.join(root, 'pubspec.yaml'));

    expect(libDir.existsSync(), isTrue, reason: 'Missing lib/ directory');
    expect(pubspecFile.existsSync(), isTrue, reason: 'Missing pubspec.yaml');

    final forbidden = <Pattern>[
      RegExp(r'\bapps/pwa\b', caseSensitive: false),
      RegExp(r'\bpwa/src\b', caseSensitive: false),
      RegExp(r'virtual:pwa-register', caseSensitive: false),
      RegExp(r'\breact\b', caseSensitive: false),
      RegExp(r'\breact-dom\b', caseSensitive: false),
      RegExp(r'\bvite\b', caseSensitive: false),
      RegExp(r'\.tsx\b', caseSensitive: false),
    ];

    final files = <File>[
      ...libDir
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
      pubspecFile,
    ];

    for (final file in files) {
      final text = file.readAsStringSync();
      for (final marker in forbidden) {
        final matched = _contains(text, marker);
        expect(
          matched,
          isFalse,
          reason: 'Forbidden marker "$marker" found in ${file.path}',
        );
      }
    }
  });
}

bool _contains(String source, Pattern pattern) {
  if (pattern is RegExp) {
    return pattern.hasMatch(source);
  }
  return source.contains(pattern.toString());
}
