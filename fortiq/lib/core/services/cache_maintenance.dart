import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path_provider/path_provider.dart';

/// What Fortiq is currently storing on disk.
///
/// The numbers are measured, not estimated: every file is walked and its
/// length read. Nothing here is a placeholder.
class CacheUsage {
  const CacheUsage({
    this.imageFileCount = 0,
    this.imageBytes = 0,
    this.tempFileCount = 0,
    this.tempBytes = 0,
  });

  /// Number of cached preview images held by the image cache.
  final int imageFileCount;

  /// Total size of the cached preview images.
  final int imageBytes;

  /// Number of files Fortiq keeps in its private cache directory.
  final int tempFileCount;

  /// Total size of Fortiq's private cache files.
  final int tempBytes;

  /// True when nothing is stored at all.
  bool get isEmpty => imageBytes == 0 && tempBytes == 0;

  /// Human-readable image cache summary.
  String get imageSummary {
    if (imageFileCount == 0) return 'No cached previews';
    final noun = imageFileCount == 1 ? 'preview' : 'previews';
    return '${_bytes(imageBytes)} · $imageFileCount $noun';
  }

  /// Human-readable temporary cache summary.
  String get tempSummary {
    if (tempFileCount == 0) return 'Nothing to clear';
    final noun = tempFileCount == 1 ? 'file' : 'files';
    return '${_bytes(tempBytes)} · $tempFileCount $noun';
  }

  static String _bytes(int value) {
    if (value >= 1024 * 1024) {
      return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (value >= 1024) return '${(value / 1024).toStringAsFixed(1)} KB';
    return '$value B';
  }
}

/// Inspects and clears the two caches Fortiq owns.
///
/// Fortiq keeps two separate things on disk:
/// * **Preview images** — downloaded by the image cache. Safe to delete at
///   any time; they are re-downloaded on demand.
/// * **Temporary files** — working files in the app-private cache directory,
///   including superseded update APKs. The most recent verified APK is kept
///   so clearing temporary files never destroys an update that is ready to
///   install.
///
/// Saved bases, collections, imported previews and every user preference
/// live in the preferences store and the app-support directory, and are
/// never touched by either operation.
class CacheMaintenanceService {
  const CacheMaintenanceService();

  /// The directory `flutter_cache_manager` stores downloaded images in.
  static const imageCacheDirectoryName = 'libCachedImageData';

  /// The directory the update downloader stages APKs in.
  static const updateCacheDirectoryName = 'fortiq_updates';

  /// Measures both caches.
  Future<CacheUsage> inspect() async {
    final imageUsage = await _measure(await _imageCacheDirectory());
    final tempUsage = await _measure(await _applicationCacheDirectory());
    return CacheUsage(
      imageFileCount: imageUsage.$1,
      imageBytes: imageUsage.$2,
      tempFileCount: tempUsage.$1,
      tempBytes: tempUsage.$2,
    );
  }

  /// Deletes every cached preview image.
  ///
  /// Returns the number of bytes freed. The image cache manager is emptied
  /// first so its own bookkeeping stays consistent with the file system.
  Future<int> clearCachedImages() async {
    final before = (await _measure(await _imageCacheDirectory())).$2;
    try {
      await DefaultCacheManager().emptyCache();
    } catch (_) {
      // The directory sweep below is the authoritative cleanup; a failure in
      // the cache manager must not stop it.
    }
    final directory = await _imageCacheDirectory();
    if (await directory.exists()) {
      await _deleteChildren(directory);
    }
    final after = (await _measure(directory)).$2;
    return before - after;
  }

  /// Deletes Fortiq's temporary working files.
  ///
  /// [keepApkPath] preserves a verified, install-ready APK. Everything else
  /// in the app-private cache directory is removed.
  Future<int> clearTemporaryFiles({String? keepApkPath}) async {
    final root = await _applicationCacheDirectory();
    if (!await root.exists()) return 0;
    final before = (await _measure(root)).$2;

    try {
      await for (final entity in root.list(followLinks: false)) {
        if (entity is! Directory) continue;
        if (entity.path.split(Platform.pathSeparator).last ==
            updateCacheDirectoryName) {
          continue;
        }
        await entity.delete(recursive: true);
      }
    } catch (_) {
      // Keep going: a locked file should not block the rest of the sweep.
    }

    final updateDirectory =
        Directory('${root.path}/$updateCacheDirectoryName');
    if (await updateDirectory.exists()) {
      await _deleteOldUpdateApks(updateDirectory, keepApkPath);
    }

    final after = (await _measure(root)).$2;
    return before - after;
  }

  Future<void> _deleteOldUpdateApks(
    Directory directory,
    String? keepApkPath,
  ) async {
    final pattern = RegExp(r'^fortiq-.+\.apk$');
    try {
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        if (!pattern.hasMatch(name)) {
          // Anything that is not a staged APK is scratch data.
          await entity.delete();
          continue;
        }
        if (keepApkPath != null &&
            await FileSystemEntity.identical(entity.path, keepApkPath)) {
          continue;
        }
        await entity.delete();
      }
    } catch (_) {
      // Best effort — the caller reports the measured result either way.
    }
  }

  Future<Directory> _imageCacheDirectory() async {
    try {
      final root = await getTemporaryDirectory();
      return Directory('${root.path}/$imageCacheDirectoryName');
    } catch (_) {
      return Directory('${Directory.systemTemp.path}/$imageCacheDirectoryName');
    }
  }

  Future<Directory> _applicationCacheDirectory() async {
    try {
      return await getApplicationCacheDirectory();
    } catch (_) {
      return Directory.systemTemp.createTempSync('fortiq_cache');
    }
  }

  Future<(int, int)> _measure(Directory directory) async {
    if (!await directory.exists()) return (0, 0);
    var count = 0;
    var bytes = 0;
    try {
      await for (final entity in directory.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        count++;
        try {
          bytes += await entity.length();
        } catch (_) {
          // A file that vanished mid-walk contributes nothing.
        }
      }
    } catch (_) {
      // Partial results are still better than failing the whole inspection.
    }
    return (count, bytes);
  }

  Future<void> _deleteChildren(Directory directory) async {
    try {
      await for (final entity in directory.list(followLinks: false)) {
        try {
          await entity.delete(recursive: true);
        } catch (_) {
          // Skip locked entries and continue with the rest.
        }
      }
    } catch (_) {
      // Best effort.
    }
  }
}
