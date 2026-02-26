import 'dart:convert';
import 'dart:io' show gzip;

import 'package:http/http.dart' as http;

import '../domain/update_models.dart';

class DataUpdateRemoteSource {
  DataUpdateRemoteSource({
    http.Client? client,
    Duration? requestTimeout,
    int maxRetries = 2,
  }) : _client = client ?? http.Client(),
       _requestTimeout = requestTimeout ?? const Duration(seconds: 15),
       _maxRetries = maxRetries < 1 ? 1 : maxRetries;

  final http.Client _client;
  final Duration _requestTimeout;
  final int _maxRetries;

  Future<DataUpdateManifest> fetchManifest(String manifestUrl) async {
    final uri = Uri.parse(manifestUrl);
    final response = await _getWithRetry(uri);
    if (response.statusCode != 200) {
      throw StateError('Manifest request failed: ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid manifest payload');
    }
    return DataUpdateManifest.fromJson(decoded);
  }

  Future<String> fetchPackagePayload({
    required String manifestUrl,
    required String packageUrl,
  }) async {
    final uri = _resolvePackageUri(
      manifestUrl: manifestUrl,
      packageUrl: packageUrl,
    );
    final response = await _getWithRetry(uri);
    if (response.statusCode != 200) {
      throw StateError('Package request failed: ${response.statusCode}');
    }
    final isGzip = uri.path.toLowerCase().endsWith('.gz');
    final bytes = response.bodyBytes;
    if (isGzip) {
      final decoded = gzip.decode(bytes);
      return utf8.decode(decoded);
    }
    return utf8.decode(bytes);
  }

  Uri _resolvePackageUri({
    required String manifestUrl,
    required String packageUrl,
  }) {
    final packageUri = Uri.parse(packageUrl);
    if (packageUri.hasScheme) {
      return packageUri;
    }
    final base = Uri.parse(manifestUrl);
    return base.resolveUri(packageUri);
  }

  Future<http.Response> _getWithRetry(Uri uri) async {
    Object? lastError;
    for (var attempt = 1; attempt <= _maxRetries; attempt++) {
      try {
        return await _client.get(uri).timeout(_requestTimeout);
      } catch (e) {
        lastError = e;
        if (attempt == _maxRetries) {
          rethrow;
        }
      }
    }
    throw StateError('Request failed: $uri error=$lastError');
  }
}
