import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../widgets/state_scope.dart';

/// What happened when a link was handed to the platform.
enum ExternalLinkResult {
  /// The platform accepted the link.
  opened,

  /// The user dismissed the confirmation.
  cancelled,

  /// The platform refused the link.
  failed,
}

/// Opens links outside Fortiq, honouring the user's confirmation preference.
///
/// When "Confirm before opening external links" is enabled the user sees the
/// destination host first and can cancel. The preference is read from the
/// app state when one is available; isolated widgets keep the old behaviour.
abstract final class ExternalLinks {
  /// Opens [url] in the device browser.
  ///
  /// The result says whether the link was opened, the user cancelled, or the
  /// platform refused — callers need the difference to decide whether to
  /// offer a recovery path.
  static Future<ExternalLinkResult> open(
    BuildContext context,
    Uri url, {
    String? title,
    String? message,
  }) async {
    final state = StateScope.maybeOf(context);
    if (state != null && state.settings.confirmExternalLinks) {
      final confirmed = await _confirm(context, url, title, message);
      if (!confirmed) return ExternalLinkResult.cancelled;
    }
    try {
      final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
      return launched ? ExternalLinkResult.opened : ExternalLinkResult.failed;
    } catch (_) {
      return ExternalLinkResult.failed;
    }
  }

  static Future<bool> _confirm(
    BuildContext context,
    Uri url,
    String? title,
    String? message,
  ) async {
    final host = url.host.isEmpty ? url.toString() : url.host;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.palette.card,
        title: Text(
          title ?? 'Leave Fortiq?',
          style: dialogContext.typography.filtersTitle,
        ),
        content: Text(
          message ?? 'This opens $host in your browser.',
          style: dialogContext.typography.verifiedLine.copyWith(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Open'),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
