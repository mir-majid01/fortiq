import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_palette.dart';
import '../../app/theme/app_typography.dart';
import '../../core/icons/fortiq_emblem.dart';
import '../../core/widgets/badges.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/fortiq_motion.dart';
import '../../features/base_preview/base_preview.dart';

class _OnboardingPage {
  const _OnboardingPage({
    required this.kicker,
    required this.title,
    required this.body,
    required this.frontSeed,
    required this.frontHall,
    required this.frontName,
    required this.frontMeta,
    required this.backSeed,
  });

  final String kicker, title, body, frontHall, frontName, frontMeta;
  final int frontSeed, backSeed;
}

const List<_OnboardingPage> _pages = [
  _OnboardingPage(
    kicker: 'DISCOVER BASES',
    title: 'The right layout for every Town Hall',
    body:
        'Home Village and Builder Base layouts, sorted by level, purpose and style.',
    frontSeed: 3,
    frontHall: 'TH 17',
    frontName: 'Obsidian Ring',
    frontMeta: 'War · Anti 3 Star · Sample layout',
    backSeed: 6,
  ),
  _OnboardingPage(
    kicker: 'STAY CURRENT',
    title: 'Fresh layouts for every meta shift',
    body:
        'Save the layouts you trust, organize them into custom folders, and compare defensive specs side by side.',
    frontSeed: 11,
    frontHall: 'TH 15',
    frontName: 'Ashfall Core',
    frontMeta: 'Trophy · Sample layout',
    backSeed: 8,
  ),
  _OnboardingPage(
    kicker: 'COPY WITH CONFIDENCE',
    title: 'From Fortiq straight into your village',
    body:
        'Import an official layout link with your own preview, then open the unchanged link in Clash of Clans whenever you are ready.',
    frontSeed: 5,
    frontHall: 'TH 16',
    frontName: 'Hollow Crown',
    frontMeta: 'Legend League · Sample layout',
    backSeed: 14,
  ),
];

/// Onboarding with swipeable PageView, animated card transitions, smooth copy
/// cross-fade, and clear Get Started final action.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _pages.length - 1) {
      widget.onFinished();
    } else if (_pageController.hasClients) {
      _pageController.nextPage(
        duration: FortiqMotion.of(context, FortiqMotion.emphasized),
        curve: FortiqMotion.easeOut,
      );
    } else {
      setState(() => _page++);
    }
  }

  static const double _topInset = 12;
  static const double _gapAboveStack = 32;
  static const double _stackHeight = 360;
  static const double _backHeight = 340;
  static const double _frontHeight = 342;
  static const double _buttonBottom = 44;
  static const double _scrollThreshold = 600;

  @override
  Widget build(BuildContext context) {
    final page = _pages[_page];
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, viewport) => viewport.maxHeight < _scrollThreshold
              ? _scrollingLayout(page, viewport.maxWidth)
              : _pinnedLayout(page),
        ),
      ),
    );
  }

  Widget _pinnedLayout(_OnboardingPage page) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: _topInset),
        _header(),
        const SizedBox(height: _gapAboveStack),
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: _stackHeight),
                child: _cardStack(_pages[i], height: double.infinity),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _copy(page),
        const SizedBox(height: 28),
        _cta(),
      ],
    );
  }

  Widget _scrollingLayout(_OnboardingPage page, double width) {
    return ListView(
      padding: EdgeInsets.only(
        right: math.max(0, (width - 480) / 2),
        left: math.max(0, (width - 480) / 2),
      ),
      children: [
        const SizedBox(height: _topInset),
        _header(),
        const SizedBox(height: _gapAboveStack),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: _cardStack(page, height: 280),
        ),
        const SizedBox(height: 40),
        _copy(page),
        const SizedBox(height: 36),
        _cta(),
      ],
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          const FortiqEmblem(width: 22, height: 28),
          const SizedBox(width: 8),
          Text('FORTIQ', style: context.typography.brand(14)),
          const Spacer(),
          Semantics(
            button: true,
            child: FortiqPressable(
              pressedScale: 0.94,
              onTap: widget.onFinished,
              child: Container(
                height: 40,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('Skip', style: context.typography.skipLabel),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardStack(_OnboardingPage page, {required double height}) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FractionallySizedBox(
            alignment: Alignment.topCenter,
            heightFactor: _backHeight / _stackHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Opacity(
                opacity: 0.5,
                child: _PreviewCard(
                  seed: page.backSeed,
                  border: Border.all(color: context.palette.border),
                ),
              ),
            ),
          ),
          FractionallySizedBox(
            alignment: Alignment.bottomCenter,
            heightFactor: _frontHeight / _stackHeight,
            child: _PreviewCard(
              seed: page.frontSeed,
              border: Border.all(color: context.palette.borderEmphasis),
              badge: page.frontHall,
              name: page.frontName,
              meta: page.frontMeta,
            ),
          ),
        ],
      ),
    );
  }

  Widget _copy(_OnboardingPage page) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: AnimatedSwitcher(
        duration: FortiqMotion.of(context, FortiqMotion.standard),
        switchInCurve: FortiqMotion.easeOut,
        child: Column(
          key: ValueKey<int>(_page),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(page.kicker, style: context.typography.onboardingKicker),
            const SizedBox(height: 10),
            Text(page.title, style: context.typography.onboardingTitle),
            const SizedBox(height: 10),
            Text(page.body, style: context.typography.onboardingBody),
          ],
        ),
      ),
    );
  }

  Widget _cta() {
    final isLast = _page == _pages.length - 1;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: _buttonBottom),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _dots(),
            const SizedBox(height: 22),
            PrimaryButton(
              label: isLast ? 'Get Started' : 'Continue',
              onTap: _next,
            ),
          ],
        ),
      ),
    );
  }

  Widget _dots() {
    return Row(
      children: [
        for (var i = 0; i < _pages.length; i++)
          AnimatedContainer(
            duration: FortiqMotion.of(context, FortiqMotion.fast),
            curve: FortiqMotion.easeOut,
            width: i == _page ? 24 : 6,
            height: 4,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color:
                  i == _page ? context.palette.gold : context.palette.chipInactive,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
      ],
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.seed,
    required this.border,
    this.badge,
    this.name,
    this.meta,
  });

  final int seed;
  final Border border;
  final String? badge, name, meta;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(16));
    return Container(
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: radius,
        border: border,
      ),
      child: ClipRRect(
        borderRadius: radius.subtract(
          const BorderRadius.all(Radius.circular(1)),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            BasePreview(seed: seed),
            if (name != null)
              PreviewScrim(
                colors: [
                  context.palette.previewScrim30,
                  Colors.transparent,
                  context.palette.previewScrim85,
                ],
                stops: const [0.0, 0.25, 1.0],
              ),
            if (badge != null)
              Positioned(left: 12, top: 12, child: HallBadge(label: badge!)),
            if (name != null)
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typography.featuredTitle.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: context.palette.textOnImage,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      meta ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typography.featuredSubtle.copyWith(
                        color:
                            context.palette.textOnImage.withValues(alpha: 0.80),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
