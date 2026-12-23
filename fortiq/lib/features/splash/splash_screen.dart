import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/icons/fortiq_emblem.dart';
import '../../core/widgets/fortiq_motion.dart';

/// Splash: animated emblem scale/fade reveal, wordmark & tagline, and smooth
/// gold progress sweep. Respects reduced motion and auto-advances after 2s.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.onDone});

  final VoidCallback? onDone;
  static const Duration duration = Duration(milliseconds: 2000);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1450),
  );
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(SplashScreen.duration, () => widget.onDone?.call());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (FortiqMotion.enabled(context)) {
      _anim.forward();
    } else {
      _anim.value = 1.0;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final emblemScale = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(
        parent: _anim,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
      ),
    );
    final emblemFade = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    final textFade = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0.25, 0.72, curve: Curves.easeOut),
    );
    final textSlide = Tween<Offset>(
      begin: const Offset(0, 12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _anim,
        curve: const Interval(0.25, 0.72, curve: FortiqMotion.easeOut),
      ),
    );

    return Scaffold(
      backgroundColor: context.palette.background,
      body: LayoutBuilder(builder: (context, constraints) {
        return Stack(
          children: [
            Positioned(
              top: constraints.maxHeight * 0.377,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _anim,
                builder: (context, _) => Column(
                  children: [
                    Opacity(
                      opacity: emblemFade.value,
                      child: Transform.scale(
                        scale: emblemScale.value,
                        child: const FortiqEmblem(width: 92, height: 118),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Opacity(
                      opacity: textFade.value,
                      child: Transform.translate(
                        offset: textSlide.value,
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(left: 7.68),
                              child: Text(
                                'FORTIQ',
                                style: context.typography.brand(32),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Padding(
                              padding: const EdgeInsets.only(left: 2.64),
                              child: Text(
                                'BUILD. DEFEND. DOMINATE.',
                                style: context.typography.splashTagline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 68,
              child: Center(
                child: AnimatedBuilder(
                  animation: _anim,
                  builder: (context, _) => _DetailedLoadingBar(
                    progress: _anim.value,
                    enabled: FortiqMotion.enabled(context),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _DetailedLoadingBar extends StatelessWidget {
  const _DetailedLoadingBar({
    required this.progress,
    required this.enabled,
  });

  final double progress;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fill = (0.14 + 0.86 * Curves.easeOutCubic.transform(progress))
        .clamp(0.0, 1.0);
    final pct = (fill * 100).round();
    final label = progress < 0.35
        ? 'Initializing Fortiq…'
        : progress < 0.82
            ? 'Preparing base catalogue…'
            : 'Ready';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 196,
          height: 8,
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            color: palette.isDark
                ? const Color(0xFF12161D)
                : const Color(0xFFE6E9EF),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: palette.isDark
                  ? const Color(0x28FFFFFF)
                  : const Color(0x1F000000),
              width: 0.75,
            ),
            boxShadow: [
              BoxShadow(
                color: palette.isDark
                    ? const Color(0x55000000)
                    : const Color(0x14000000),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final barWidth = constraints.maxWidth * fill;
                return Stack(
                  children: [
                    // Subtle segmented tick track for tactical precision feel.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (var i = 0; i < 4; i++)
                          Container(
                            width: 1,
                            height: double.infinity,
                            color: palette.isDark
                                ? const Color(0x14FFFFFF)
                                : const Color(0x14000000),
                          ),
                      ],
                    ),
                    // Multi-stop gold gradient fill bar.
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: barWidth,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(
                            colors: [
                              palette.gold.withValues(alpha: 0.72),
                              palette.gold,
                              Color.lerp(palette.gold, Colors.white, 0.35)!,
                            ],
                            stops: const [0.0, 0.78, 1.0],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: palette.gold.withValues(alpha: 0.45),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Traveling glossy highlight sweep across active fill.
                    if (enabled && progress > 0.05 && progress < 0.98)
                      Positioned(
                        left: (barWidth * 1.15 - 32).clamp(-32.0, barWidth),
                        top: 0,
                        bottom: 0,
                        width: 32,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.0),
                                  Colors.white.withValues(alpha: 0.48),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 11),
        SizedBox(
          width: 196,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: context.typography.cardTime.copyWith(
                    fontSize: 10.5,
                    letterSpacing: 0.2,
                    color: palette.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$pct%',
                style: context.typography.countBadge.copyWith(
                  fontSize: 10,
                  color: palette.gold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
