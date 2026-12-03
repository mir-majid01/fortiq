import 'package:package_info_plus/package_info_plus.dart';

/// The installed build's identity, read from the platform at runtime.
class AppInfo {
  const AppInfo({
    required this.version,
    required this.build,
    this.packageName,
  });

  /// The marketing version, for example `0.1.1`.
  final String version;

  /// The build number, for example `2`.
  final String build;

  /// The platform package identifier, when the platform reports one.
  final String? packageName;

  /// The version string shown in Settings, for example `0.1.1 (2)`.
  String get displayVersion => '$version ($build)';

  /// Reads the installed package information.
  ///
  /// Throws when the platform cannot report it — the caller shows an honest
  /// "unavailable" state rather than a made-up version.
  static Future<AppInfo> load() async {
    final info = await PackageInfo.fromPlatform();
    return AppInfo(
      version: info.version,
      build: info.buildNumber,
      packageName: info.packageName,
    );
  }
}
