import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

class ClopsSplashScreen extends StatefulWidget {
  const ClopsSplashScreen({
    super.key,
    required this.nextScreen,
    this.duration = const Duration(milliseconds: 3500),
  });

  // Pass your existing authentication gate or destination screen.
  final WidgetBuilder nextScreen;
  final Duration duration;

  @override
  State<ClopsSplashScreen> createState() => _ClopsSplashScreenState();
}

class _ClopsSplashScreenState extends State<ClopsSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool _started = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_started) return;
    _started = true;

    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _start();
  }

  Future<void> _start() async {
    try {
      if (_reduceMotion) {
        _controller.value = 1;
        await Future<void>.delayed(
          const Duration(milliseconds: 300),
        );
      } else {
        await _controller.forward().orCancel;
      }

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: Duration(
            milliseconds: _reduceMotion ? 0 : 450,
          ),
          pageBuilder: (context, animation, secondaryAnimation) {
            return widget.nextScreen(context);
          },
          transitionsBuilder: (
            context,
            animation,
            secondaryAnimation,
            child,
          ) {
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
        ),
      );
    } on TickerCanceled {
      // The splash was removed before its animation finished.
    }
  }

  double _progress(double start, double end) {
    final value =
        ((_controller.value - start) / (end - start)).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(value);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Semantics(
        label: 'Clops GTM. Your next move starts here.',
        child: ExcludeSemantics(
          child: Stack(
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
                    stops: [0.0, 0.52, 1.0],
                  ),
                ),
              ),
              Positioned.fill(
                child: Align(
                  alignment: const Alignment(0, -0.22),
                  child: Container(
                    width: 300,
                    height: 300,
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
              ),
              SafeArea(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final logo = _progress(0.02, 0.45);
                    final title = _progress(0.25, 0.60);
                    final tagline = _progress(0.40, 0.75);

                    return Column(
                      children: [
                        const Spacer(flex: 5),
                        Opacity(
                          opacity: logo,
                          child: Transform.scale(
                            scale: _reduceMotion ? 1 : 0.85 + (logo * 0.15),
                            child: SizedBox(
                              width: 210,
                              height: 210,
                              child: CustomPaint(
                                painter: _ClopsMarkPainter(
                                  progress: logo,
                                  rotation: _reduceMotion
                                      ? 0
                                      : _controller.value * math.pi * 0.7,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Opacity(
                          opacity: title,
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              _reduceMotion ? 0 : 18 * (1 - title),
                            ),
                            child: const Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 10,
                              children: [
                                Text(
                                  'clops',
                                  style: TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 46,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.8,
                                    height: 1.1,
                                  ),
                                ),
                                _GtmBadge(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Opacity(
                          opacity: tagline,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              'Your next move starts here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(flex: 5),
                        Opacity(
                          opacity: tagline,
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface.withValues(
                                    alpha: 0.9,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified_user_outlined,
                                      size: 13,
                                      color: AppColors.green,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Encrypted Workspace',
                                      style: TextStyle(
                                        color: AppColors.ink,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              SizedBox(
                                width: 124,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    // Visual intro progress, not network progress.
                                    value: _controller.value,
                                    minHeight: 3.5,
                                    backgroundColor: AppColors.border,
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                      AppColors.green,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'RESEARCH  •  PLAN  •  GROW',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 36),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GtmBadge extends StatelessWidget {
  const _GtmBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.mintTint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.green.withValues(alpha: 0.25),
        ),
      ),
      child: const Text(
        'GTM',
        style: TextStyle(
          color: AppColors.green,
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.8,
        ),
      ),
    );
  }
}

class _ClopsMarkPainter extends CustomPainter {
  const _ClopsMarkPainter({
    required this.progress,
    required this.rotation,
  });

  final double progress;
  final double rotation;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    // Soft mint ambient halo behind the centerpiece tile.
    canvas.drawCircle(
      center,
      radius * 0.68,
      Paint()
        ..color = AppColors.splashHalo
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
    );

    final orbitPaint = Paint()
      ..color = AppColors.splashOrbit
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    canvas.drawCircle(center, radius * 0.90, orbitPaint);
    canvas.drawCircle(center, radius * 0.73, orbitPaint);

    // Moving orbit dots.
    for (var i = 0; i < 3; i++) {
      final angle = rotation + (i * math.pi * 2 / 3);
      final position = center +
          Offset(math.cos(angle), math.sin(angle)) * (radius * 0.90);

      if (i == 0) {
        canvas.drawCircle(
          position,
          7,
          Paint()..color = AppColors.green.withValues(alpha: 0.16),
        );
      }
      canvas.drawCircle(
        position,
        i == 0 ? 4 : 2.5,
        Paint()
          ..color = i == 0 ? AppColors.green : AppColors.splashOrbitDot,
      );
    }

    final tile = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: radius * 1.08,
        height: radius * 1.08,
      ),
      const Radius.circular(30),
    );

    // Soft elevation shadow matching light-theme cards.
    canvas.drawRRect(
      tile.shift(const Offset(0, 10)),
      Paint()
        ..color = AppColors.heroShadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    canvas.drawRRect(
      tile,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.heroStart, AppColors.heroEnd],
        ).createShader(tile.outerRect),
    );

    canvas.drawRRect(
      tile,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Original growth mark, drawn progressively.
    final path = Path()
      ..moveTo(center.dx - 28, center.dy + 20)
      ..lineTo(center.dx - 8, center.dy)
      ..lineTo(center.dx + 6, center.dy + 11)
      ..lineTo(center.dx + 29, center.dy - 22);

    final stroke = Paint()
      ..color = AppColors.brandArrow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * progress),
        stroke,
      );
    }

    if (progress > 0.85) {
      final arrow = Path()
        ..moveTo(center.dx + 10, center.dy - 21)
        ..lineTo(center.dx + 29, center.dy - 22)
        ..lineTo(center.dx + 30, center.dy - 3);

      canvas.drawPath(
        arrow,
        Paint()
          ..color = AppColors.brandArrow.withValues(
            alpha: ((progress - 0.85) / 0.15).clamp(0.0, 1.0),
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ClopsMarkPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.rotation != rotation;
  }
}
