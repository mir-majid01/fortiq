/// Stable, numeric app-version components. Build metadata does not affect
/// precedence; prerelease versions are intentionally not accepted.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  factory AppVersion.parse(String value) {
    final match = RegExp(
      r'^v?(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)'
      r'(?:\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?$',
    ).firstMatch(value);
    if (match == null) {
      throw const FormatException('Expected a stable semantic version');
    }
    return AppVersion(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  final int major;
  final int minor;
  final int patch;

  @override
  int compareTo(AppVersion other) {
    final majorOrder = major.compareTo(other.major);
    if (majorOrder != 0) return majorOrder;
    final minorOrder = minor.compareTo(other.minor);
    if (minorOrder != 0) return minorOrder;
    return patch.compareTo(other.patch);
  }

  @override
  String toString() => '$major.$minor.$patch';
}

enum UpdateFailureCode {
  noRelease,
  invalidRelease,
  untrustedUrl,
  network,
  rateLimited,
  http,
  storage,
  checksumMissing,
  checksumInvalid,
  sizeMismatch,
  checksumMismatch,
  downloadFailed,
  cancelled,
  unsupportedPlatform,
  installerFailed,
  unknown,
}

/// A recoverable updater failure suitable for display by the UI layer.
class UpdateException implements Exception {
  const UpdateException({
    required this.code,
    required this.message,
    this.rateLimitReset,
    this.cause,
  });

  final UpdateFailureCode code;
  final String message;
  final DateTime? rateLimitReset;
  final Object? cause;

  bool get isCancellation => code == UpdateFailureCode.cancelled;

  @override
  String toString() => 'UpdateException($code): $message';
}

/// Only GitHub's public release and asset hosts are accepted.
const trustedUpdateHosts = <String>{
  'api.github.com',
  'github.com',
  'objects.githubusercontent.com',
  'release-assets.githubusercontent.com',
};

/// Validates a URL immediately before it is handed to an HTTP client.
Uri validateUpdateUrl(String rawUrl) {
  final uri = Uri.tryParse(rawUrl);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      !trustedUpdateHosts.contains(uri.host) ||
      uri.userInfo.isNotEmpty ||
      (uri.hasPort && uri.port != 443)) {
    throw const UpdateException(
      code: UpdateFailureCode.untrustedUrl,
      message: 'The update URL is not a trusted HTTPS GitHub URL.',
    );
  }
  return uri;
}

/// One verified downloadable APK asset attached to a GitHub release.
class ApkAssetOption {
  const ApkAssetOption({
    required this.name,
    required this.size,
    required this.url,
    required this.checksumUrl,
    required this.sha256,
    this.abi,
    required this.label,
    required this.subtitle,
    this.isDebug = false,
    this.isRecommended = false,
  });

  final String name;
  final int size;
  final String url;
  final String checksumUrl;
  final String sha256;
  final String? abi;
  final String label;
  final String subtitle;
  final bool isDebug;
  final bool isRecommended;
}

/// Immutable metadata for one stable public GitHub release.
class UpdateInfo {
  const UpdateInfo({
    required this.versionName,
    required this.versionCode,
    required this.publishedAt,
    required this.releaseName,
    required this.notes,
    required this.apkName,
    required this.apkSize,
    required this.apkUrl,
    required this.checksumUrl,
    required this.apkSha256,
    required this.releaseUrl,
    this.apkOptions = const [],
    this.detectedAbi,
  });

  factory UpdateInfo.fromJson(
    Map<String, dynamic> json, {
    List<String> supportedAbis = const [],
  }) {
    try {
      if (json['draft'] != false || json['prerelease'] != false) {
        throw const UpdateException(
          code: UpdateFailureCode.invalidRelease,
          message: 'Only stable, published releases can be used for updates.',
        );
      }

      final rawTag = json['tag_name'];
      if (rawTag is! String) {
        throw const FormatException('tag_name is missing');
      }
      AppVersion.parse(rawTag);
      final versionName = rawTag.startsWith('v') ? rawTag.substring(1) : rawTag;
      final versionCode = _versionCodeFromJson(
        json['version_code'] ?? _buildFromTag(rawTag),
      );

      final rawPublishedAt = json['published_at'];
      final publishedAt =
          rawPublishedAt is String ? DateTime.tryParse(rawPublishedAt) : null;
      if (rawPublishedAt != null && publishedAt == null) {
        throw const FormatException('published_at is invalid');
      }

      final rawAssets = json['assets'];
      if (rawAssets is! List) {
        throw const FormatException('assets are missing');
      }
      final assets = rawAssets
          .whereType<Map>()
          .map((asset) => Map<String, dynamic>.from(asset))
          .toList(growable: false);
      final releaseUrl = _requiredString(json, 'html_url');
      validateUpdateUrl(releaseUrl);

      final options = _parseApkOptions(assets, supportedAbis);
      final preferredName = _preferredApkName(assets, supportedAbis);
      final apk = _assetNamed(assets, preferredName);
      final checksum = _assetNamed(assets, '$preferredName.sha256');
      final apkSize = apk['size'];
      if (apkSize is! int || apkSize <= 0) {
        throw const FormatException('APK byte count is missing or invalid');
      }

      final apkUrl = _requiredString(apk, 'browser_download_url');
      final checksumUrl = _requiredString(checksum, 'browser_download_url');
      validateUpdateUrl(apkUrl);
      validateUpdateUrl(checksumUrl);

      final recommendedAbi = options
          .where((o) => o.name == preferredName)
          .map((o) => o.abi)
          .firstOrNull;

      final rawName = json['name'];
      final rawNotes = json['body'];
      if (rawName != null && rawName is! String) {
        throw const FormatException('release name is invalid');
      }
      if (rawNotes != null && rawNotes is! String) {
        throw const FormatException('release notes are invalid');
      }

      return UpdateInfo(
        versionName: versionName,
        versionCode: versionCode,
        publishedAt: publishedAt,
        releaseName: rawName is String && rawName.trim().isNotEmpty
            ? rawName
            : versionName,
        notes: rawNotes as String? ?? '',
        apkName: preferredName,
        apkSize: apkSize,
        apkUrl: apkUrl,
        checksumUrl: checksumUrl,
        apkSha256: _advertisedDigest(apk['digest']),
        releaseUrl: releaseUrl,
        apkOptions: options,
        detectedAbi: recommendedAbi ??
            (supportedAbis.isNotEmpty ? supportedAbis.first : null),
      );
    } on UpdateException {
      rethrow;
    } catch (error) {
      throw UpdateException(
        code: UpdateFailureCode.invalidRelease,
        message: 'Release metadata is invalid.',
        cause: error,
      );
    }
  }

  final String versionName;
  final int? versionCode;
  final DateTime? publishedAt;
  final String releaseName;
  final String notes;
  final String apkName;
  final int apkSize;
  final String apkUrl;
  final String checksumUrl;

  /// GitHub's advertised digest when supplied. The downloader still fetches
  /// and validates the mandatory `.sha256` asset before enabling install.
  final String apkSha256;
  final String releaseUrl;

  /// Verified APK builds published on the release, ordered with the
  /// recommended build for this device first.
  final List<ApkAssetOption> apkOptions;

  /// Primary device ABI matched (when reported by Android).
  final String? detectedAbi;

  AppVersion get semanticVersion => AppVersion.parse(versionName);

  UpdateInfo copyWithSelectedAsset(ApkAssetOption option) => UpdateInfo(
        versionName: versionName,
        versionCode: versionCode,
        publishedAt: publishedAt,
        releaseName: releaseName,
        notes: notes,
        apkName: option.name,
        apkSize: option.size,
        apkUrl: option.url,
        checksumUrl: option.checksumUrl,
        apkSha256: option.sha256,
        releaseUrl: releaseUrl,
        apkOptions: apkOptions,
        detectedAbi: detectedAbi,
      );
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.latest,
    required this.installedVersion,
    required this.installedBuild,
    required this.isUpdateAvailable,
  });

  final UpdateInfo latest;
  final String installedVersion;
  final int? installedBuild;
  final bool isUpdateAvailable;
}

const _abiToApkName = <String, String>{
  'arm64-v8a': 'app-arm64-v8a-release.apk',
  'armeabi-v7a': 'app-armeabi-v7a-release.apk',
};

/// Chooses the best verified APK for the device's supported ABIs:
/// 1. Exact ABI split release APK (smallest download, ~17-19 MB)
/// 2. Universal ARM-only release APK (`app-release.apk`)
/// 3. Legacy debug APK (`app-debug.apk`)
String _preferredApkName(
  List<Map<String, dynamic>> assets,
  List<String> supportedAbis,
) {
  bool hasPair(String name) =>
      assets.any((a) => a['name'] == name) &&
      assets.any((a) => a['name'] == '$name.sha256');

  for (final abi in supportedAbis) {
    final splitName = _abiToApkName[abi];
    if (splitName != null && hasPair(splitName)) return splitName;
  }
  const release = 'app-release.apk';
  if (hasPair(release)) return release;
  return 'app-debug.apk';
}

List<ApkAssetOption> _parseApkOptions(
  List<Map<String, dynamic>> assets,
  List<String> supportedAbis,
) {
  final byName = <String, Map<String, dynamic>>{};
  for (final asset in assets) {
    final name = asset['name'];
    if (name is String) byName[name] = asset;
  }
  final preferredName = _preferredApkName(assets, supportedAbis);
  const candidateOrder = <String>[
    'app-arm64-v8a-release.apk',
    'app-armeabi-v7a-release.apk',
    'app-release.apk',
    'app-debug.apk',
  ];
  final parsed = <ApkAssetOption>[];
  for (final name in candidateOrder) {
    final apk = byName[name];
    final checksum = byName['$name.sha256'];
    if (apk == null || checksum == null) continue;
    final size = apk['size'];
    final url = apk['browser_download_url'];
    final checksumUrl = checksum['browser_download_url'];
    if (size is! int || size <= 0 || url is! String || checksumUrl is! String) {
      continue;
    }
    try {
      validateUpdateUrl(url);
      validateUpdateUrl(checksumUrl);
    } on UpdateException {
      continue;
    }
    final meta = switch (name) {
      'app-arm64-v8a-release.apk' => (
          'arm64-v8a',
          '64-bit ARM (arm64-v8a)',
          'Smallest download for modern Android phones',
          false,
        ),
      'app-armeabi-v7a-release.apk' => (
          'armeabi-v7a',
          '32-bit ARM (armeabi-v7a)',
          'Smallest download for older 32-bit phones',
          false,
        ),
      'app-release.apk' => (
          null,
          'Universal ARM release',
          'Works on both 32-bit and 64-bit ARM phones',
          false,
        ),
      _ => (
          null,
          'Debug build',
          'Legacy unoptimized build (larger download)',
          true,
        ),
    };
    parsed.add(
      ApkAssetOption(
        name: name,
        size: size,
        url: url,
        checksumUrl: checksumUrl,
        sha256: _advertisedDigest(apk['digest']),
        abi: meta.$1,
        label: meta.$2,
        subtitle: meta.$3,
        isDebug: meta.$4,
        isRecommended: name == preferredName,
      ),
    );
  }
  parsed.sort((a, b) {
    if (a.isRecommended != b.isRecommended) {
      return a.isRecommended ? -1 : 1;
    }
    return a.size.compareTo(b.size);
  });
  return List.unmodifiable(parsed);
}

Map<String, dynamic> _assetNamed(
  List<Map<String, dynamic>> assets,
  String name,
) {
  for (final asset in assets) {
    if (asset['name'] == name) return asset;
  }
  throw FormatException('Required asset $name is missing');
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$key is missing');
  }
  return value;
}

int? _buildFromTag(String tag) {
  final match = RegExp(r'\+(\d+)$').firstMatch(tag);
  return match == null ? null : int.parse(match.group(1)!);
}

int? _versionCodeFromJson(Object? value) {
  if (value == null) return null;
  final parsed = value is int ? value : int.tryParse(value.toString());
  if (parsed == null || parsed < 0) {
    throw const FormatException('version_code is invalid');
  }
  return parsed;
}

String _advertisedDigest(Object? value) {
  if (value == null) return '';
  if (value is! String) {
    throw const FormatException('asset digest is invalid');
  }
  if (value.isEmpty) return '';
  final match = RegExp(
    r'^sha256:([0-9a-fA-F]{64})$',
    caseSensitive: false,
  ).firstMatch(value);
  if (match == null) {
    throw const FormatException('asset digest is invalid');
  }
  return match.group(1)!.toLowerCase();
}
