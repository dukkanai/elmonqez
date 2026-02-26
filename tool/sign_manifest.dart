import 'dart:convert';
import 'dart:io';

import 'package:flutter_app/features/updates/application/update_service.dart';
import 'package:flutter_app/features/updates/domain/update_models.dart';

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln(
      'Usage: dart run tool/sign_manifest.dart <manifest-path> [signature-key]',
    );
    exitCode = 64;
    return;
  }

  final manifestPath = args[0];
  final key = args.length > 1
      ? args[1]
      : UpdateService.defaultManifestSignatureKey;
  final file = File(manifestPath);
  if (!file.existsSync()) {
    stderr.writeln('Manifest file not found: $manifestPath');
    exitCode = 66;
    return;
  }

  final raw = file.readAsStringSync();
  final decoded = jsonDecode(raw);
  if (decoded is! Map<String, dynamic>) {
    stderr.writeln('Invalid manifest json object');
    exitCode = 65;
    return;
  }

  final normalized = Map<String, dynamic>.from(decoded);
  normalized['signature'] = 'placeholder';
  final manifest = DataUpdateManifest.fromJson(normalized);
  final signature = UpdateService.computeManifestSignature(
    manifest: manifest,
    key: key,
  );

  normalized['signature'] = signature;
  final output = const JsonEncoder.withIndent('  ').convert(normalized);
  file.writeAsStringSync('$output\n');
  stdout.writeln('Manifest signed: $manifestPath');
}
