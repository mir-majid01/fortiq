import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../services/haptics.dart';
import 'state_scope.dart';

/// Shared motion tokens and reduced-motion helpers across Fortiq.
///
/// Every animated widget reads [FortiqMotion.of] so turning on "Reduce motion"
/// in Settings (or the OS accessibility toggle) collapses transitions cleanly.
abstract final class FortiqMotion {
  static const Duration micro = Duration(milliseconds: 140);
  static const Duration fast = Duration(milliseconds: 190);
  static const Duration standard = Duration(milliseconds: 260);
  static const Duration emphasized = Duration(milliseconds: 360);
  static const Duration entrance = Duration(milliseconds: 420);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve easeInOut = Curves.easeInOutCubic;
  static const Curve spring = Curves.easeOutBack;

  /// Returns [Duration.zero] when animations are disabled.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  /// True when the active context allows motion.
  static bool enabled(BuildContext context) =>
      !MediaQuery.disableAnimationsOf(context);
}

/// Tactile scale-down feedback wrapper for cards, chips, and buttons.
///
/// Scales subtly on press and springs back on release without altering layout
/// size or blocking parent hit testing.
class FortiqPressable extends StatefulWidget {
  const FortiqPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.97,
    this.haptic = false,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool haptic;
  final bool enabled;

  @override
  State<FortiqPressable> createState() => _FortiqPressableState();
}

class _FortiqPressableState extends State<FortiqPressable> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (!widget.enabled || widget.onTap == null) return;
    if (_pressed == next) return;
    setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.enabled &&
        (widget.onTap != null || widget.onLongPress != null);
    final duration = FortiqMotion.of(context, FortiqMotion.micro);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: interactive ? (_) => _setPressed(true) : null,
      onTapUp: interactive ? (_) => _setPressed(false) : null,
      onTapCancel: interactive ? () => _setPressed(false) : null,
      onTap: !interactive
          ? null
          : () {
              if (widget.haptic) {
                final state = StateScope.maybeOf(context);
                if (state != null) Haptics.selection(state);
              }
              widget.onTap?.call();
            },
      onLongPress: interactive ? widget.onLongPress : null,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: duration,
        curve: _pressed ? Curves.easeOut : FortiqMotion.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Fade + vertical lift entrance used to stagger sections and list cards.
///
/// Plays once when first mounted and stays invisible/instant-safe under
/// reduced motion and widget tests calling `pumpAndSettle`.
class FortiqEntrance extends StatefulWidget {
  const FortiqEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = FortiqMotion.entrance,
    this.offsetY = 14,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;

  @override
  State<FortiqEntrance> createState() => _FortiqEntranceState();
}

class _FortiqEntranceState extends State<FortiqEntrance>
    with SingleTickerProviderStateMixin {
  late final Duration _totalDuration = widget.delay + widget.duration;
  late final double _startInterval = _totalDuration.inMicroseconds == 0
      ? 0.0
      : (widget.delay.inMicroseconds / _totalDuration.inMicroseconds)
          .clamp(0.0, 0.99);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _totalDuration == Duration.zero
        ? const Duration(milliseconds: 1)
        : _totalDuration,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _startInterval,
      (_startInterval + (1.0 - _startInterval) * 0.85).clamp(0.0, 1.0),
      curve: Curves.easeOut,
    ),
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: Offset(0, widget.offsetY),
    end: Offset.zero,
  ).animate(CurvedAnimation(
    parent: _controller,
    curve: Interval(_startInterval, 1.0, curve: FortiqMotion.easeOut),
  ));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!FortiqMotion.enabled(context) || _totalDuration == Duration.zero) {
      _controller.value = 1.0;
      return;
    }
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!FortiqMotion.enabled(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Opacity(
        opacity: _opacity.value,
        child: Transform.translate(
          offset: _slide.value,
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Smooth diagonal shimmer placeholder respecting dark/light palettes and
/// reduced motion.
class FortiqShimmer extends StatefulWidget {
  const FortiqShimmer({
    super.key,
    this.borderRadius,
    this.child,
    this.baseColor,
    this.highlightColor,
  });

  final BorderRadius? borderRadius;
  final Widget? child;
  final Color? baseColor;
  final Color? highlightColor;

  @override
  State<FortiqShimmer> createState() => _FortiqShimmerState();
}

class _FortiqShimmerState extends State<FortiqShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  );
  bool _animating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allow = FortiqMotion.enabled(context);
    if (allow && !_animating) {
      _animating = true;
      _controller.repeat();
    } else if (!allow && _animating) {
      _animating = false;
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final base = widget.baseColor ?? palette.card;
    final highlight = widget.highlightColor ??
        (palette.isDark
            ? Color.alphaBlend(const Color(0x14FFFFFF), base)
            : Color.alphaBlend(const Color(0x0B000000), base));

    final radius = widget.borderRadius ?? BorderRadius.zero;
    if (!FortiqMotion.enabled(context)) {
      return ClipRRect(
        borderRadius: radius,
        child: ColoredBox(color: base, child: widget.child),
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final slide = _controller.value * 2.4 - 0.7;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(slide - 0.8, -0.35),
                end: Alignment(slide + 0.8, 0.35),
                colors: [base, highlight, base],
                stops: const [0.15, 0.5, 0.85],
              ),
            ),
            child: child,
          );
        },
        child: widget.child ?? const SizedBox.expand(),
      ),
    );
  }
}

/// Smoothly animates a numeric count whenever [value] changes.
class FortiqAnimatedCounter extends StatelessWidget {
  const FortiqAnimatedCounter({
    super.key,
    required this.value,
    required this.style,
    this.suffix = '',
    this.prefix = '',
  });

  final int value;
  final TextStyle style;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final formatted = _formatCount(value);
    if (!FortiqMotion.enabled(context)) {
      return Text('$prefix$formatted$suffix', style: style);
    }
    return AnimatedSwitcher(
      duration: FortiqMotion.fast,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.25),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: FortiqMotion.easeOut,
          )),
          child: child,
        ),
      ),
      child: Text(
        '$prefix$formatted$suffix',
        key: ValueKey<int>(value),
        style: style,
      ),
    );
  }

  static String _formatCount(int n) {
    if (n < 1000) return '$n';
    final s = '$n';
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

/// Crisp fade + subtle upward slide transition for detail/secondary routes.
Route<T> fortiqPageRoute<T>({
  required WidgetBuilder builder,
  bool opaque = true,
  Duration duration = FortiqMotion.standard,
}) =>
    PageRouteBuilder<T>(
      opaque: opaque,
      transitionDuration: duration,
      reverseTransitionDuration: FortiqMotion.fast,
      pageBuilder: (context, _, __) => builder(context),
      transitionsBuilder: (context, animation, _, child) {
        if (!FortiqMotion.enabled(context)) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: FortiqMotion.easeOut,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.035),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
