import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../state/session_provider.dart';
import '../shared/widgets/brand_mark.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/fade_through_switcher.dart';
import '../shared/widgets/pressable_scale.dart';
import 'widgets/onboarding_illustrations.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.illustration,
  });

  final String eyebrow;
  final String title;
  final String description;
  final Widget illustration;
}

/// First-run onboarding carousel distilled from the web pre-login experience
/// with scroll-driven parallax orbs, card scaling, and staggered micro-motion.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      eyebrow: 'YOUR AI-POWERED GTM WORKSPACE',
      title: 'Turn your website into a growth strategy.',
      description:
          'Understand your market, sharpen your positioning, and move from launch idea to repeatable growth.',
      illustration: GrowthMapIllustration(),
    ),
    _OnboardingSlide(
      eyebrow: 'ONE WORKSPACE, EVERY GTM STAGE',
      title: 'Understand your market & launch with a plan.',
      description:
          'Build customer hypotheses from your website and evidence, then align ICP, channels, and milestones.',
      illustration: MarketAndPlanIllustration(),
    ),
    _OnboardingSlide(
      eyebrow: 'ALWAYS-ON INTELLIGENCE',
      title: 'Watch competitors & run repeatable workflows.',
      description:
          'Organize market signals and run reusable GTM workflows while keeping external actions human-approved.',
      illustration: CompetitorWorkflowIllustration(),
    ),
    _OnboardingSlide(
      eyebrow: 'YOUR NEXT GTM MOVE STARTS HERE',
      title: 'Less guesswork. More deliberate growth.',
      description:
          'Start on the Free plan with 5 AI teammates, website research, and a shared playbook for your team.',
      illustration: FreeWorkspaceIllustration(),
    ),
  ];

  final PageController _pageController = PageController();
  int _page = 0;

  bool get _isLastPage => _page == _slides.length - 1;

  double get _pageOffset {
    if (!_pageController.hasClients) return _page.toDouble();
    final position = _pageController.position;
    if (!position.hasContentDimensions) return _page.toDouble();
    return _pageController.page ?? _page.toDouble();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_isLastPage) {
      await ref
          .read(onboardingSeenProvider.notifier)
          .complete(startInRegisterMode: true);
      return;
    }

    final reduce = AppMotion.reduceMotion(context);
    if (reduce) {
      _pageController.jumpToPage(_page + 1);
    } else {
      await _pageController.nextPage(
        duration: AppMotion.medium,
        curve: AppMotion.standard,
      );
    }
  }

  Future<void> _goToAuth({required bool register}) => ref
      .read(onboardingSeenProvider.notifier)
      .complete(startInRegisterMode: register);

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    final animDuration = reduce ? Duration.zero : AppMotion.normal;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.surface,
                  AppColors.canvas,
                  AppColors.splashBottom,
                ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),
          // Scroll-reactive ambient orbs for subtle depth when swiping slides.
          AnimatedBuilder(
            animation: _pageController,
            builder: (context, _) {
              final offset = reduce ? _page.toDouble() : _pageOffset;
              final progress = (offset / (_slides.length - 1)).clamp(0.0, 1.0);
              return Stack(
                children: [
                  Positioned(
                    top: 60 - (progress * 30),
                    right: -60 + (progress * 80),
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.green.withValues(alpha: 0.10),
                            AppColors.green.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 140 + (progress * 40),
                    left: -70 + (progress * 70),
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.workflowIcon.withValues(alpha: 0.08),
                            AppColors.workflowIcon.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          SafeArea(
            child: Column(
              children: [
                FadeSlideIn(
                  offsetY: -8,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        const BrandMark(compact: true),
                        const Spacer(),
                        AnimatedOpacity(
                          opacity: _isLastPage ? 0 : 1,
                          duration: animDuration,
                          child: IgnorePointer(
                            ignoring: _isLastPage,
                            child: TextButton(
                              onPressed: () => _goToAuth(register: false),
                              child: const Text(
                                'Skip',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) => setState(() => _page = index),
                    itemBuilder: (context, index) {
                      final slide = _slides[index];
                      return AnimatedBuilder(
                        animation: _pageController,
                        builder: (context, child) {
                          final delta = reduce
                              ? 0.0
                              : (index - _pageOffset).clamp(-1.0, 1.0);
                          final absDelta = delta.abs();
                          final scale = (1 - (absDelta * 0.06)).clamp(
                            0.94,
                            1.0,
                          );
                          final opacity = (1 - (absDelta * 0.35)).clamp(
                            0.65,
                            1.0,
                          );

                          return Opacity(
                            opacity: opacity,
                            child: Transform.scale(scale: scale, child: child),
                          );
                        },
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.xxl,
                                  AppSpacing.md,
                                  AppSpacing.xxl,
                                  AppSpacing.md,
                                ),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight - 24,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      FadeSlideIn(
                                        key: ValueKey('slide-art-$index'),
                                        child: slide.illustration,
                                      ),
                                      const SizedBox(height: 30),
                                      FadeSlideIn(
                                        key: ValueKey('slide-eyebrow-$index'),
                                        delay: const Duration(
                                          milliseconds: 50,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.mintTint,
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.pill,
                                            ),
                                          ),
                                          child: Text(
                                            slide.eyebrow,
                                            style: const TextStyle(
                                              color: AppColors.green,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.9,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      FadeSlideIn(
                                        key: ValueKey('slide-title-$index'),
                                        delay: const Duration(
                                          milliseconds: 90,
                                        ),
                                        child: Text(
                                          slide.title,
                                          style: AppTextStyles.displayTitle
                                              .copyWith(fontSize: 28),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      FadeSlideIn(
                                        key: ValueKey('slide-desc-$index'),
                                        delay: const Duration(
                                          milliseconds: 130,
                                        ),
                                        child: Text(
                                          slide.description,
                                          style: AppTextStyles.bodyMedium
                                              .copyWith(fontSize: 15),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        ),
                      );
                    },
                  ),
                ),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 140),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xxl,
                      AppSpacing.sm,
                      AppSpacing.xxl,
                      AppSpacing.xl,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ...List.generate(
                              _slides.length,
                              (index) => AnimatedContainer(
                                duration: animDuration,
                                curve: AppMotion.standard,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                width: index == _page ? 24 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: index == _page
                                      ? AppColors.green
                                      : AppColors.border,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${_page + 1}/${_slides.length}',
                              style: AppTextStyles.small.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        PressableScale(
                          scaleOnly: true,
                          haptic: true,
                          child: SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: FilledButton(
                              onPressed: _next,
                              child: FadeThroughSwitcher(
                                alignment: Alignment.center,
                                child: Row(
                                  key: ValueKey('cta-$_isLastPage'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _isLastPage
                                          ? 'Create free workspace'
                                          : 'Continue',
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => _goToAuth(register: false),
                          child: const Text(
                            'Already have an account? Sign in',
                            style: TextStyle(
                              color: AppColors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
