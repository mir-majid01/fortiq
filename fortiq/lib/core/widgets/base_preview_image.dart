import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../app/settings/app_settings.dart';
import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../icons/fortiq_icons.dart';
import 'fortiq_motion.dart';
import 'state_scope.dart';

class BasePreviewImage extends StatelessWidget {
  const BasePreviewImage({
    super.key,
    this.imageUrl,
    this.thumbnailUrl,
    this.localImagePath,
    this.onRetry,
    this.retryKey = 0,
    this.useFullSize = false,
  });

  final String? imageUrl;
  final String? thumbnailUrl;
  final String? localImagePath;
  final VoidCallback? onRetry;
  final int retryKey;
  final bool useFullSize;

  @override
  Widget build(BuildContext context) {
    final localPath = localImagePath?.trim();
    if (localPath != null && localPath.isNotEmpty) {
      return Image.file(
        File(localPath),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) =>
            FortiqPreviewError(onRetry: onRetry),
      );
    }
    final thumbnail = thumbnailUrl?.trim();
    final full = imageUrl?.trim();
    final mode = StateScope.maybeOf(context)?.settings.imageLoading ??
        ImageLoadingMode.automatic;
    final preferFull = mode == ImageLoadingMode.full;
    final url = switch (mode) {
      ImageLoadingMode.reduced =>
        (thumbnail != null && thumbnail.isNotEmpty) ? thumbnail : full,
      ImageLoadingMode.full => full ?? thumbnail,
      ImageLoadingMode.automatic =>
        (!useFullSize && thumbnail != null && thumbnail.isNotEmpty)
            ? thumbnail
            : full,
    };
    if (url == null || url.isEmpty) {
      return const FortiqPreviewError(
        message: 'No cleared preview is available.',
        showRetry: false,
      );
    }
    final usingThumbnail = !preferFull &&
        thumbnail != null &&
        thumbnail.isNotEmpty &&
        thumbnail != full &&
        url == thumbnail;
    final fadeDuration =
        FortiqMotion.of(context, const Duration(milliseconds: 160));
    return LayoutBuilder(
      builder: (context, constraints) {
        final pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
        final width = constraints.maxWidth;
        final maxDecode = mode == ImageLoadingMode.reduced ? 720 : 1600;
        final decodeWidth = width.isFinite && width > 0
            ? (width * pixelRatio).ceil().clamp(240, maxDecode)
            : null;
        return CachedNetworkImage(
          imageUrl: url,
          cacheKey: '$url#$retryKey',
          fit: BoxFit.cover,
          memCacheWidth: decodeWidth,
          fadeInDuration: fadeDuration,
          fadeOutDuration: Duration.zero,
          progressIndicatorBuilder: (context, url, progress) =>
              FortiqPreviewPlaceholder(
            progress: progress.totalSize == null ? null : progress.progress,
          ),
          errorWidget: (context, url, error) {
            if (usingThumbnail && full != null && full.isNotEmpty) {
              return CachedNetworkImage(
                imageUrl: full,
                cacheKey: '$full#$retryKey',
                fit: BoxFit.cover,
                memCacheWidth: decodeWidth,
                fadeInDuration: fadeDuration,
                fadeOutDuration: Duration.zero,
                progressIndicatorBuilder: (context, url, progress) =>
                    FortiqPreviewPlaceholder(
                  progress:
                      progress.totalSize == null ? null : progress.progress,
                ),
                errorWidget: (context, url, error) =>
                    FortiqPreviewError(onRetry: onRetry),
              );
            }
            return FortiqPreviewError(onRetry: onRetry);
          },
        );
      },
    );
  }
}

/// Shimmering preview placeholder with optional subtle bottom progress bar.
class FortiqPreviewPlaceholder extends StatelessWidget {
  const FortiqPreviewPlaceholder({super.key, this.progress});

  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const FortiqShimmer(),
        Center(
          child: Opacity(
            opacity: 0.45,
            child: FortiqIcon(
              FortiqIcons.castle,
              size: 24,
              color: context.palette.textSecondary,
              strokeWidth: 1.5,
            ),
          ),
        ),
        if (progress != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 10,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                minHeight: 3,
                color: context.palette.gold,
                backgroundColor: context.palette.border,
              ),
            ),
          ),
      ],
    );
  }
}

class FortiqPreviewError extends StatelessWidget {
  const FortiqPreviewError({
    super.key,
    this.message = 'Preview could not be loaded.',
    this.onRetry,
    this.showRetry = true,
  });

  final String message;
  final VoidCallback? onRetry;
  final bool showRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.card,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxHeight < 120 || constraints.maxWidth < 120) {
            return Semantics(
              label: 'Preview unavailable. $message',
              child: Center(
                child: FortiqIcon(FortiqIcons.image,
                    size: 20, color: context.palette.textSecondary),
              ),
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: context.palette.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Center(
                      child: FortiqIcon(FortiqIcons.image,
                          size: 20, color: context.palette.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Preview unavailable',
                    style: context.typography.resultName,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    message,
                    style: context.typography.cardSubtitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (showRetry && onRetry != null) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: onRetry,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: context.palette.goldWash12,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: context.palette.gold.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          'Retry',
                          style: context.typography.detailChipActive,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
