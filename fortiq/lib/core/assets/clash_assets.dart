import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../data/models/base_layout.dart';

/// Verified public Clash of Clans icon URLs served by ClashKingAssets
/// (`https://assets.clashk.ing/`, Cloudflare-cached WebP).
///
/// Credited in Credits & legal notices (`AboutScreen`), `NOTICE.md`, and
/// `fortiq/README.md` per ClashKingAssets' attribution request.
abstract final class ClashAssets {
  static const String _baseUrl = 'https://assets.clashk.ing';

  /// Official Town Hall (1–19) or Builder Hall (1–10) icon URL.
  static String? hallIconUrl(Village? village, int? level) {
    if (level == null || level <= 0) return null;
    if (village == Village.home && level <= 19) {
      return '$_baseUrl/buildings/home-village/town_hall/level_$level.webp';
    }
    if (village == Village.builder && level <= 10) {
      return '$_baseUrl/buildings/builder-base/builder_hall/level_$level.webp';
    }
    return null;
  }

  static const Set<String> _heroIds = {
    'archer-queen',
    'barbarian-king',
    'battle-copter',
    'battle-machine',
    'dragon-duke',
    'grand-warden',
    'minion-prince',
    'royal-champion',
  };

  static const Set<String> _troopIds = {
    'apprentice-warden',
    'archer',
    'baby-dragon',
    'balloon',
    'barbarian',
    'bowler',
    'dragon',
    'dragon-rider',
    'druid',
    'electro-dragon',
    'electro-titan',
    'furnace',
    'giant',
    'goblin',
    'golem',
    'headhunter',
    'healer',
    'hog-rider',
    'ice-golem',
    'ice-hound',
    'inferno-dragon',
    'lava-hound',
    'meteor-golem',
    'miner',
    'minion',
    'pekka',
    'rocket-balloon',
    'root-rider',
    'ruin-witch',
    'sneaky-goblin',
    'super-archer',
    'super-barbarian',
    'super-bowler',
    'super-dragon',
    'super-giant',
    'super-hog-rider',
    'super-miner',
    'super-minion',
    'super-valkyrie',
    'super-wall-breaker',
    'super-witch',
    'super-wizard',
    'super-yeti',
    'thrower',
    'valkyrie',
    'wall-breaker',
    'witch',
    'wizard',
    'yeti',
  };

  /// Official icon URL for any Clan Castle troop, super troop, or hero.
  static String? unitIconUrl(String troopId, {String? kind}) {
    final normalized = troopId.trim().toLowerCase();
    final slug = normalized.replaceAll('-', '_');
    if ((kind == 'hero' && _heroIds.contains(normalized)) ||
        _heroIds.contains(normalized)) {
      return '$_baseUrl/heroes/$slug/icon.webp';
    }
    if (_troopIds.contains(normalized)) {
      return '$_baseUrl/troops/$slug/icon.webp';
    }
    return null;
  }
}

/// Crisp cached Town Hall or Builder Hall WebP thumbnail with graceful fallback
/// when offline or in headless widget tests.
class HallIconImage extends StatelessWidget {
  const HallIconImage({
    super.key,
    required this.village,
    required this.level,
    this.size = 20,
    this.fallback,
  });

  final Village? village;
  final int? level;
  final double size;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final url = ClashAssets.hallIconUrl(village, level);
    final fb = fallback ?? const SizedBox.shrink();
    if (url == null) return fb;
    final cacheSize = (size * 3).round().clamp(32, 256);
    return SizedBox(
      width: size,
      height: size,
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.contain,
        memCacheWidth: cacheSize,
        memCacheHeight: cacheSize,
        fadeInDuration: const Duration(milliseconds: 140),
        placeholder: (_, __) => fb,
        errorWidget: (_, __, ___) => fb,
      ),
    );
  }
}
