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
              bottom: 84,
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: Container(
                    width: 112,
                    height: 3,
                    color: context.palette.isDark
                        ? const Color(0x14FFFFFF)
                        : const Color(0x14000000),
                    child: AnimatedBuilder(
                      animation: _anim,
                      builder: (context, _) => FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: 0.18 + 0.82 * _anim.value,
                        child: ColoredBox(color: context.palette.gold),
                      ),
                    ),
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
