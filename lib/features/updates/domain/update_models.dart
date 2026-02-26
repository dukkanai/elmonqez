class UpdatesMetaLite {
  UpdatesMetaLite({
    required this.enabled,
    required this.url,
    required this.lastCheckedAt,
    required this.currentVersion,
    required this.failCount,
    required this.backoffUntil,
    this.lastDataVersion,
    this.lastDataCheckAt,
    this.lastDataError,
  });

  final bool enabled;
  final String url;
  final String? lastCheckedAt;
  final String? currentVersion;
  final int failCount;
  final String? backoffUntil;
  final String? lastDataVersion;
  final String? lastDataCheckAt;
  final String? lastDataError;
}

class UpdateCheckDecision {
  UpdateCheckDecision({required this.allowed, required this.reason});

  final bool allowed;
  final String reason;
}

class DataUpdateManifest {
  DataUpdateManifest({
    required this.dataVersion,
    required this.publishedAt,
    required this.minAppVersion,
    required this.enabled,
    required this.rolloutPercent,
    required this.restoreStrategy,
    required this.signature,
    required this.packages,
  });

  final String dataVersion;
  final String publishedAt;
  final String minAppVersion;
  final bool enabled;
  final int rolloutPercent;
  final String restoreStrategy;
  final String signature;
  final List<DataUpdatePackageRef> packages;

  factory DataUpdateManifest.fromJson(Map<String, dynamic> json) {
    final dataVersion = json['data_version'];
    final publishedAt = json['published_at'];
    final minAppVersion = json['min_app_version'];
    final enabled = json['enabled'];
    final rolloutPercent = json['rollout_percent'];
    final restoreStrategy = json['restore_strategy'];
    final signature = json['signature'];
    final packages = json['packages'];

    if (dataVersion is! String || dataVersion.trim().isEmpty) {
      throw const FormatException('Invalid manifest: data_version');
    }
    if (publishedAt is! String || DateTime.tryParse(publishedAt) == null) {
      throw const FormatException('Invalid manifest: published_at');
    }
    if (minAppVersion is! String || minAppVersion.trim().isEmpty) {
      throw const FormatException('Invalid manifest: min_app_version');
    }
    if (enabled is! bool) {
      throw const FormatException('Invalid manifest: enabled');
    }
    if (rolloutPercent is! int || rolloutPercent < 0 || rolloutPercent > 100) {
      throw const FormatException('Invalid manifest: rollout_percent');
    }
    final strategy = restoreStrategy is String
        ? restoreStrategy.trim().toLowerCase()
        : 'merge';
    if (strategy != 'merge' && strategy != 'replace') {
      throw const FormatException('Invalid manifest: restore_strategy');
    }
    if (signature is! String || signature.trim().isEmpty) {
      throw const FormatException('Invalid manifest: signature');
    }
    if (packages is! List || packages.isEmpty) {
      throw const FormatException('Invalid manifest: packages');
    }

    final parsedPackages = packages
        .map((entry) {
          if (entry is! Map<String, dynamic>) {
            throw const FormatException('Invalid manifest: package entry');
          }
          return DataUpdatePackageRef.fromJson(entry);
        })
        .toList(growable: false);

    return DataUpdateManifest(
      dataVersion: dataVersion,
      publishedAt: publishedAt,
      minAppVersion: minAppVersion,
      enabled: enabled,
      rolloutPercent: rolloutPercent,
      restoreStrategy: strategy,
      signature: signature.trim().toLowerCase(),
      packages: parsedPackages,
    );
  }

  String canonicalSigningPayload() {
    final packageParts = packages
        .map((p) {
          final tables = p.tables.join(',');
          return '${p.name}|${p.url}|${p.sha256}|${p.bytes}|$tables';
        })
        .join('||');
    return '$dataVersion|$publishedAt|$minAppVersion|$enabled|$rolloutPercent|$restoreStrategy|$packageParts';
  }
}

class DataUpdatePackageRef {
  DataUpdatePackageRef({
    required this.name,
    required this.url,
    required this.sha256,
    required this.bytes,
    required this.tables,
  });

  final String name;
  final String url;
  final String sha256;
  final int bytes;
  final List<String> tables;

  factory DataUpdatePackageRef.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final url = json['url'];
    final sha256 = json['sha256'];
    final bytes = json['bytes'];
    final tables = json['tables'];

    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Invalid package: name');
    }
    if (url is! String || url.trim().isEmpty) {
      throw const FormatException('Invalid package: url');
    }
    final hash = (sha256 is String) ? sha256.trim().toLowerCase() : '';
    if (hash.length != 64 || !_hex64.hasMatch(hash)) {
      throw const FormatException('Invalid package: sha256');
    }
    if (bytes is! int || bytes <= 0) {
      throw const FormatException('Invalid package: bytes');
    }
    if (tables is! List || tables.isEmpty) {
      throw const FormatException('Invalid package: tables');
    }
    final parsedTables = tables
        .map((entry) {
          if (entry is! String || entry.trim().isEmpty) {
            throw const FormatException('Invalid package: table name');
          }
          return entry;
        })
        .toList(growable: false);

    return DataUpdatePackageRef(
      name: name,
      url: url,
      sha256: hash,
      bytes: bytes,
      tables: parsedTables,
    );
  }

  static final RegExp _hex64 = RegExp(r'^[a-f0-9]{64}$');
}

class DataUpdateRunResult {
  DataUpdateRunResult({
    required this.applied,
    required this.reason,
    this.version,
  });

  final bool applied;
  final String reason;
  final String? version;
}
